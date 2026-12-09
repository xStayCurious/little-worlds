extends SceneTree
## Headless test runner (D-008, CONTRACTS C9).
##   godot --headless --path . --script res://tests/run_tests.gd [-- --filter <substr>]
## Exit code is min(failures, 1); the count is printed.

const TEST_TIMEOUT_MSEC := 10_000
const SKIPPED_DIRS: Array[String] = ["build", "node_modules"]

var _logger: ErrorCollector = ErrorCollector.new()
var _failed: int = 0
var _passed: int = 0


class ErrorCollector:
	extends Logger
	var messages: Array[String] = []
	var _mutex: Mutex = Mutex.new()

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		_mutex.lock()
		messages.append("%s (%s:%d in %s)" % [rationale if rationale != "" else code, file, line, function])
		_mutex.unlock()

	func take() -> Array[String]:
		_mutex.lock()
		var out: Array[String] = messages.duplicate()
		messages.clear()
		_mutex.unlock()
		return out


func _initialize() -> void:
	_run()


func _run() -> void:
	# Autoloads are not in the tree during _initialize, and this runner never names them.
	await process_frame
	OS.add_logger(_logger)
	var filter: String = _parse_filter()

	_load_all_scripts()
	for path: String in _discover_tests():
		await _run_file(path, filter)

	OS.remove_logger(_logger)
	print("")
	print("%d passed, %d failed" % [_passed, _failed])
	quit(mini(_failed, 1))


func _parse_filter() -> String:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var idx: int = args.find("--filter")
	if idx >= 0 and idx + 1 < args.size():
		return args[idx + 1]
	return ""


func _fail(name: String, reason: String) -> void:
	_failed += 1
	print("FAIL  %s: %s" % [name, reason])


func _load_all_scripts() -> void:
	for path: String in _collect("res://", ".gd"):
		var script: Resource = load(path)
		var errors: Array[String] = _logger.take()
		if script == null or not script is Script:
			_fail("load " + path, "script failed to load")
		elif not errors.is_empty():
			_fail("load " + path, "; ".join(errors))


func _discover_tests() -> Array[String]:
	var found: Array[String] = []
	for path: String in _collect("res://tests/", ".gd"):
		var file: String = path.get_file()
		if file.begins_with("test_") and file != "test_case.gd":
			found.append(path)
	return found


func _collect(dir_path: String, suffix: String) -> Array[String]:
	var out: Array[String] = []
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return out
	var entries: Array[String] = []
	for name: String in dir.get_files():
		entries.append(name)
	entries.sort()
	for name: String in entries:
		if name.ends_with(suffix):
			out.append(dir_path.path_join(name))
	var subdirs: Array[String] = []
	for name: String in dir.get_directories():
		subdirs.append(name)
	subdirs.sort()
	for name: String in subdirs:
		if name.begins_with(".") or name in SKIPPED_DIRS or dir.file_exists(name.path_join(".gdignore")):
			continue
		out.append_array(_collect(dir_path.path_join(name), suffix))
	return out


func _run_file(path: String, filter: String) -> void:
	var script: Resource = load(path)
	if script == null or not script is GDScript:
		return
	_logger.take()
	var probe: Object = (script as GDScript).new()
	var init_errors: Array[String] = _logger.take()
	if not init_errors.is_empty():
		_fail(path, "error while constructing the test class: " + init_errors[0])
		return
	if not probe is TestCase:
		_fail(path, "does not extend TestCase")
		return
	var methods: Array[String] = []
	for info: Dictionary in probe.get_method_list():
		var method_name: String = info["name"]
		if method_name.begins_with("test_"):
			methods.append(method_name)
	methods.sort()
	for method_name: String in methods:
		var label: String = "%s::%s" % [path, method_name]
		if filter != "" and not label.contains(filter):
			continue
		await _run_test(script as GDScript, method_name, label)


func _run_test(script: GDScript, method_name: String, label: String) -> void:
	var test: TestCase = script.new()
	test.host = root
	_logger.take()
	var state: Dictionary = {"done": false}
	_execute(test, method_name, state)
	var deadline: int = Time.get_ticks_msec() + TEST_TIMEOUT_MSEC
	while not state["done"] and Time.get_ticks_msec() < deadline:
		await process_frame
	await process_frame
	var errors: Array[String] = _logger.take()
	var problems: Array[String] = test.failures.duplicate()
	if not state["done"]:
		problems.append("timed out after %d s" % (TEST_TIMEOUT_MSEC / 1000))
	for message: String in errors:
		problems.append("engine error logged: " + message)
	test.cleanup()
	if problems.is_empty():
		_passed += 1
		print("ok    " + label)
	else:
		_fail(label, "; ".join(problems))


func _execute(test: TestCase, method_name: String, state: Dictionary) -> void:
	await test.call(method_name)
	state["done"] = true
