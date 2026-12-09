class_name ValidatorFiles
extends RefCounted
## File-system helpers shared by the validator rules. Every path is a `res://` style path.

const IMAGE_EXTENSIONS: Array[String] = ["png", "jpg", "jpeg", "webp", "svg", "bmp", "tga"]
const SIDECAR_EXTENSIONS: Array[String] = ["import", "uid"]


## All files below `dir_path` (recursive, hidden files included), sorted for stable output.
static func list_files(dir_path: String) -> Array[String]:
	var out: Array[String] = []
	_collect(dir_path, out)
	out.sort()
	return out


static func list_dirs(dir_path: String) -> Array[String]:
	var out: Array[String] = []
	_collect_dirs(dir_path, out)
	out.sort()
	return out


static func is_sidecar(path: String) -> bool:
	return path.get_extension() in SIDECAR_EXTENSIONS


## `path` relative to `root`, for `path: message` findings.
static func rel(root: String, path: String) -> String:
	var prefix: String = root if root.ends_with("/") else root + "/"
	return path.trim_prefix(prefix)


static func is_image(path: String) -> bool:
	return path.get_extension().to_lower() in IMAGE_EXTENSIONS


static func not_imported(root: String, path: String) -> String:
	return "%s: not imported or not loadable as a texture (run godot --import)" % rel(root, path)


static func read_text(path: String) -> String:
	return FileAccess.get_file_as_string(path)


## [{"type": String, "path": String}] for every ext_resource header in a text resource or scene.
static func ext_resources(text: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for line: String in text.split("\n"):
		if not line.begins_with("[ext_resource"):
			continue
		var type: String = attribute(line, "type")
		var path: String = attribute(line, "path")
		if path != "":
			out.append({"type": type, "path": path})
	return out


## Loads a resource and returns {"resource": Resource or null, "errors": Array[String]} where errors are the
## engine errors logged during the load. Unlike LoadLogger.load_capturing it never reads the file as text.
static func load_logged(path: String) -> Dictionary:
	var capture := LoadLogger.new()
	OS.add_logger(capture)
	var resource: Resource = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
	OS.remove_logger(capture)
	var errors: Array[String] = capture.messages.duplicate()
	if resource == null and errors.is_empty():
		errors.append("could not load " + path)
	return {"resource": resource, "errors": errors}


static func attribute(line: String, key: String) -> String:
	var needle: String = key + '="'
	var start: int = line.find(" " + needle)
	if start < 0:
		return ""
	start += needle.length() + 1
	return line.substr(start, line.find('"', start) - start)


static func _collect(dir_path: String, out: Array[String]) -> void:
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return
	dir.include_hidden = true
	for name: String in dir.get_files():
		out.append(dir_path.path_join(name))
	for name: String in dir.get_directories():
		_collect(dir_path.path_join(name), out)


static func _collect_dirs(dir_path: String, out: Array[String]) -> void:
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return
	dir.include_hidden = true
	for name: String in dir.get_directories():
		var child: String = dir_path.path_join(name)
		out.append(child)
		_collect_dirs(child, out)
