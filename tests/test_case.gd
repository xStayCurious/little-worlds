class_name TestCase
extends RefCounted
## Base class for tests. Methods named test_* are run by tests/run_tests.gd.
## Assertions record failures instead of aborting, so a test reports every problem.

const VIEWPORT_SIZE := Vector2i(1920, 1080)

var failures: Array[String] = []
## Set by the runner: a node inside the scene tree that owns anything the test mounts.
var host: Node
var _owned: Array[Node] = []


func assert_true(condition: bool, message: String = "expected true") -> void:
	if not condition:
		failures.append(message)


func assert_false(condition: bool, message: String = "expected false") -> void:
	if condition:
		failures.append(message)


func assert_eq(actual: Variant, expected: Variant, message: String = "") -> void:
	if typeof(actual) != typeof(expected) or actual != expected:
		failures.append("%sexpected %s, got %s" % [_prefix(message), var_to_str(expected), var_to_str(actual)])


func assert_ne(actual: Variant, unexpected: Variant, message: String = "") -> void:
	if typeof(actual) == typeof(unexpected) and actual == unexpected:
		failures.append("%sdid not expect %s" % [_prefix(message), var_to_str(actual)])


func assert_null(value: Variant, message: String = "expected null") -> void:
	if value != null:
		failures.append(message)


func assert_not_null(value: Variant, message: String = "expected a value, got null") -> void:
	if value == null:
		failures.append(message)


func assert_almost_eq(actual: float, expected: float, tolerance: float = 0.0001, message: String = "") -> void:
	if absf(actual - expected) > tolerance:
		failures.append("%sexpected %s +/- %s, got %s" % [_prefix(message), expected, tolerance, actual])


## Mounts a fixed-size SubViewport (C9 rule 7). The headless root window is 64x64 and would distort
## input coordinates, so scene and input tests mount their content here and use push_input on it.
func make_viewport(size: Vector2i = VIEWPORT_SIZE) -> SubViewport:
	var viewport := SubViewport.new()
	viewport.size = size
	viewport.disable_3d = true
	viewport.handle_input_locally = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	host.add_child(viewport)
	_owned.append(viewport)
	return viewport


func cleanup() -> void:
	for node: Node in _owned:
		if is_instance_valid(node):
			node.queue_free()
	_owned.clear()


func _prefix(message: String) -> String:
	return message + ": " if message != "" else ""
