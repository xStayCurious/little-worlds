class_name ContentRules
extends RefCounted
## Content graph rules: references exist, resources load without engine errors or lost typed-array
## elements, DefSets are listed by their pack, the registry validates, textures obey their limits.


static func check(root: String) -> Array[String]:
	var findings: Array[String] = []
	var referenced: Dictionary = {}
	var backgrounds: Dictionary = {}
	var loaded_ok: bool = false
	var index_path: String = root.path_join("content/index.tres")
	if not FileAccess.file_exists(index_path):
		findings.append("content/index.tres: missing")
	else:
		var graph: Dictionary = {"ok": {}, "order": [] as Array[String]}
		_scan(root, index_path, graph, findings)
		findings.append_array(_pack_layout(root, index_path))
		if graph["ok"].get(index_path, false):
			loaded_ok = _load_all(root, index_path, graph, findings, referenced, backgrounds)
	findings.append_array(TextureRules.check(root, referenced, backgrounds, loaded_ok))
	return findings


## Records in graph["ok"] whether `path` and everything it references exist; `graph["order"]` lists the
## .tres files leaf-first. Nothing with a missing dependency is ever loaded (it would only log engine errors).
static func _scan(root: String, path: String, graph: Dictionary, findings: Array[String]) -> bool:
	var ok_map: Dictionary = graph["ok"]
	if ok_map.has(path):
		return ok_map[path]
	ok_map[path] = true
	var ok: bool = true
	for ref: Dictionary in ValidatorFiles.ext_resources(ValidatorFiles.read_text(path)):
		var ref_path: String = ref["path"]
		if not FileAccess.file_exists(ref_path):
			findings.append("%s: references missing file '%s'" % [ValidatorFiles.rel(root, path), ValidatorFiles.rel(root, ref_path)])
			ok = false
		elif ValidatorFiles.is_image(ref_path) and not ResourceLoader.exists(ref_path):
			findings.append(ValidatorFiles.not_imported(root, ref_path))
			ok = false
		elif ref_path.get_extension() in ["tres", "tscn"]:
			ok = _scan(root, ref_path, graph, findings) and ok
	ok_map[path] = ok
	if path.get_extension() == "tres":
		(graph["order"] as Array[String]).append(path)
	return ok


static func _load_all(root: String, index_path: String, graph: Dictionary, findings: Array[String], referenced: Dictionary, backgrounds: Dictionary) -> bool:
	var reported: Dictionary = {}
	var index: ContentIndex = null
	for path: String in graph["order"]:
		if not graph["ok"][path]:
			continue
		var loaded: Dictionary = LoadLogger.load_capturing(path)
		for message: String in loaded["errors"]:
			if reported.has(message):
				continue
			reported[message] = true
			findings.append("%s: %s" % [ValidatorFiles.rel(root, path), message])
		if path == index_path:
			index = loaded["resource"] as ContentIndex
	if index == null:
		findings.append("content/index.tres: did not load as a ContentIndex")
		return false
	var registry := ContentRegistry.new()
	registry.load_index(index)
	for message: String in registry.validate():
		findings.append("registry: %s" % message)
	_collect_textures(index, referenced, {})
	for pack: PackManifest in index.packs:
		if pack == null:
			continue
		for def_set: DefSet in pack.sets:
			if def_set == null:
				continue
			for room: RoomDef in def_set.rooms:
				if room != null and room.background != null and room.background.resource_path.begins_with("res://"):
					backgrounds[room.background.resource_path] = true
	for path: String in backgrounds:
		referenced.erase(path)
	return true


## Every pack file must be indexed and sit in a folder named after its id; every DefSet file next to it must be listed.
static func _pack_layout(root: String, index_path: String) -> Array[String]:
	var findings: Array[String] = []
	var indexed: Dictionary = {}
	for ref: Dictionary in ValidatorFiles.ext_resources(ValidatorFiles.read_text(index_path)):
		if ref["path"].ends_with("/pack.tres") or ref["type"] == "Resource":
			indexed[ref["path"]] = true
	for path: String in indexed:
		if not FileAccess.file_exists(path):
			continue
		var pack_dir: String = path.get_base_dir()
		var pack_id: String = _pack_id(ValidatorFiles.read_text(path))
		if pack_dir.get_file() != pack_id:
			findings.append("%s: pack id '%s' must match its folder name '%s'" % [ValidatorFiles.rel(root, path), pack_id, pack_dir.get_file()])
		var listed: Dictionary = {}
		for ref: Dictionary in ValidatorFiles.ext_resources(ValidatorFiles.read_text(path)):
			listed[ref["path"]] = true
		for file: String in ValidatorFiles.list_files(pack_dir.path_join("sets")):
			if file.get_extension() == "tres" and not listed.has(file):
				findings.append("%s: DefSet is not listed by %s" % [ValidatorFiles.rel(root, file), ValidatorFiles.rel(root, path)])
	for file: String in ValidatorFiles.list_files(root.path_join("content")):
		if file.get_file() == "pack.tres" and not indexed.has(file):
			findings.append("%s: pack is not listed by content/index.tres" % ValidatorFiles.rel(root, file))
	return findings


static func _pack_id(text: String) -> String:
	for line: String in text.split("\n"):
		if line.begins_with("id = &\""):
			return line.trim_prefix("id = &\"").trim_suffix("\"")
	return ""


static func _collect_textures(value: Variant, out: Dictionary, seen: Dictionary) -> void:
	if value is Resource:
		var res: Resource = value
		if seen.has(res.get_instance_id()):
			return
		seen[res.get_instance_id()] = true
		if res is Texture2D:
			if res.resource_path.begins_with("res://") and not res.resource_path.contains("::"):
				out[res.resource_path] = true
			return
		for info: Dictionary in res.get_property_list():
			if info["usage"] & PROPERTY_USAGE_STORAGE:
				_collect_textures(res.get(info["name"]), out, seen)
	elif value is Array:
		for element: Variant in (value as Array):
			_collect_textures(element, out, seen)
	elif value is Dictionary:
		var dict: Dictionary = value
		for key: Variant in dict:
			_collect_textures(dict[key], out, seen)
