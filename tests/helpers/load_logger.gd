class_name LoadLogger
extends Logger
## Loads a resource while capturing engine errors (a wrongly-typed element silently empties a typed
## array and only logs a line), and compares element counts in a .tres text against the loaded sizes.
## Engine errors still reach every other registered Logger, so the test runner fails any test that
## triggers one; tests therefore use `load_capturing` only on files expected to load cleanly and
## cover wrong-kind elements at text level with `check_text`.

var messages: Array[String] = []
var _mutex: Mutex = Mutex.new()


func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
	if error_type == ERROR_TYPE_WARNING:
		return
	_mutex.lock()
	messages.append("%s (%s:%d in %s)" % [rationale if rationale != "" else code, file, line, function])
	_mutex.unlock()


## Returns {"resource": Resource or null, "errors": Array[String]} (errors also include count mismatches).
static func load_capturing(path: String) -> Dictionary:
	var capture := LoadLogger.new()
	OS.add_logger(capture)
	var resource: Resource = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
	OS.remove_logger(capture)
	var errors: Array[String] = capture.messages.duplicate()
	if resource == null:
		errors.append("could not load " + path)
	else:
		var text: String = FileAccess.get_file_as_string(path)
		errors.append_array(check_text(text, resource, path))
	return {"resource": resource, "errors": errors}


## Compares the element count of every typed array / typed dictionary written in `text` with the
## loaded object graph rooted at `main`. `path` identifies embedded sub-resources ("<path>::<id>").
static func check_text(text: String, main: Resource, path: String) -> Array[String]:
	var errors: Array[String] = []
	var sections: Dictionary = text_counts(text)
	var objects: Dictionary = {"resource": main}
	_collect_embedded(main, path, objects)
	for section: String in sections:
		var counts: Dictionary = sections[section]
		if not objects.has(section):
			errors.append("section '%s' of the file did not load" % section)
			continue
		var object: Resource = objects[section]
		for prop: String in counts:
			var loaded: Variant = object.get(prop)
			var size: int = -1
			if loaded is Array:
				size = (loaded as Array).size()
			elif loaded is Dictionary:
				size = (loaded as Dictionary).size()
			if size != counts[prop]:
				errors.append("section '%s' property '%s': text has %d elements, loaded %d" % [section, prop, counts[prop], size])
	return errors


## {section id -> {property -> element count}} for single-property `Array[...]( [...] )` and
## `Dictionary[...]( {...} )` values. The main resource section is "resource".
static func text_counts(text: String) -> Dictionary:
	var result: Dictionary = {}
	var section: String = ""
	var lines: PackedStringArray = text.split("\n")
	var i: int = 0
	while i < lines.size():
		var line: String = lines[i]
		i += 1
		if line.begins_with("["):
			section = _section_id(line)
			continue
		if section == "":
			continue
		var eq: int = line.find(" = ")
		if eq < 0:
			continue
		var prop: String = line.substr(0, eq)
		var value: String = line.substr(eq + 3)
		if not (value.begins_with("Array[") or value.begins_with("Dictionary[")):
			continue
		while _depth(value) > 0 and i < lines.size():
			value += "\n" + lines[i]
			i += 1
		var count: int = _top_level_elements(value)
		if not result.has(section):
			result[section] = {}
		result[section][prop] = count
	return result


static func _section_id(header: String) -> String:
	if header.begins_with("[resource]"):
		return "resource"
	if header.begins_with("[sub_resource"):
		var start: int = header.find('id="')
		if start >= 0:
			start += 4
			return header.substr(start, header.find('"', start) - start)
	return ""


static func _depth(value: String) -> int:
	var depth: int = 0
	var in_string: bool = false
	var escaped: bool = false
	for c: String in value:
		if escaped:
			escaped = false
			continue
		if in_string and c == "\\":
			escaped = true
			continue
		if c == '"':
			in_string = not in_string
		elif not in_string:
			if c == "(" or c == "[" or c == "{":
				depth += 1
			elif c == ")" or c == "]" or c == "}":
				depth -= 1
	return depth


## Elements are the top-level comma-separated entries inside the first `([` or `({` bracket pair.
static func _top_level_elements(value: String) -> int:
	var open: int = value.find("([")
	if open < 0:
		open = value.find("({")
	if open < 0:
		return 0
	var depth: int = 0
	var in_string: bool = false
	var commas: int = 0
	var has_content: bool = false
	var escaped: bool = false
	for idx: int in range(open + 2, value.length()):
		var c: String = value[idx]
		if escaped:
			escaped = false
			continue
		if in_string and c == "\\":
			escaped = true
			continue
		if c == '"':
			in_string = not in_string
			has_content = true
			continue
		if in_string:
			continue
		if c == "(" or c == "[" or c == "{":
			depth += 1
			has_content = true
		elif c == ")" or c == "]" or c == "}":
			if depth == 0:
				break
			depth -= 1
		elif c == "," and depth == 0:
			commas += 1
		elif c != " " and c != "\n" and c != "\t":
			has_content = true
	return commas + 1 if has_content else 0


static func _collect_embedded(value: Variant, path: String, out: Dictionary) -> void:
	if value is Resource:
		var res: Resource = value
		if res.resource_path.begins_with(path + "::"):
			var id: String = res.resource_path.substr(path.length() + 2)
			if out.has(id):
				return
			out[id] = res
		for info: Dictionary in res.get_property_list():
			if info["usage"] & PROPERTY_USAGE_STORAGE:
				_collect_embedded(res.get(info["name"]), path, out)
	elif value is Array:
		for element: Variant in (value as Array):
			_collect_embedded(element, path, out)
	elif value is Dictionary:
		var dict: Dictionary = value
		for key: Variant in dict:
			_collect_embedded(dict[key], path, out)
