class_name AnimationRules
extends RefCounted
## CONTRACTS C6: animations key rotation and scale, plus position on `hip` only.
## Scanned: `.tres` files (Animation, AnimationLibrary) and `.tscn` scenes with embedded Animation
## sub-resources, under assets/, content/, animations/ and scenes/.

const ROOTS: Array[String] = ["assets", "content", "animations", "scenes"]
const POSITION_NODE := "hip"
const POSITION_PROPERTIES: Array[String] = ["position", "global_position"]


static func check(root: String) -> Array[String]:
	var findings: Array[String] = []
	for top: String in ROOTS:
		for file: String in ValidatorFiles.list_files(root.path_join(top)):
			var extension: String = file.get_extension()
			if extension != "tres" and extension != "tscn":
				continue
			var text: String = ValidatorFiles.read_text(file)
			if not text.contains('type="Animation'):
				continue
			var relative: String = ValidatorFiles.rel(root, file)
			if extension == "tscn":
				findings.append_array(_check_scene_text(relative, text))
			else:
				findings.append_array(_check_resource(relative, file))
	return findings


static func _check_resource(relative: String, file: String) -> Array[String]:
	var findings: Array[String] = []
	var loaded: Dictionary = ValidatorFiles.load_logged(file)
	for message: String in loaded["errors"]:
		findings.append("%s: %s" % [relative, message])
	var resource: Resource = loaded["resource"]
	if resource is Animation:
		findings.append_array(_check_animation(relative, "", resource as Animation))
	elif resource is AnimationLibrary:
		var library: AnimationLibrary = resource
		for animation_name: StringName in library.get_animation_list():
			findings.append_array(_check_animation(relative, String(animation_name), library.get_animation(animation_name)))
	return findings


static func _check_animation(relative: String, label: String, animation: Animation) -> Array[String]:
	var findings: Array[String] = []
	for i: int in animation.get_track_count():
		var path: NodePath = animation.track_get_path(i)
		var is_3d: bool = animation.track_get_type(i) == Animation.TYPE_POSITION_3D
		var message: String = _violation(i, String(path.get_concatenated_names()), String(path.get_concatenated_subnames()), is_3d)
		if message != "":
			findings.append("%s: %s" % [relative if label == "" else "%s [%s]" % [relative, label], message])
	return findings


## Scenes embed animations as text; read each Animation sub-resource's `tracks/N/path` and `tracks/N/type` lines.
static func _check_scene_text(relative: String, text: String) -> Array[String]:
	var findings: Array[String] = []
	var in_animation: bool = false
	var paths: Dictionary = {}
	var types: Dictionary = {}
	var animation_id: String = ""
	var lines: PackedStringArray = text.split("\n")
	lines.append("[end]")
	for line: String in lines:
		if line.begins_with("["):
			if in_animation:
				findings.append_array(_scene_tracks(relative, animation_id, paths, types))
			in_animation = line.begins_with('[sub_resource type="Animation"')
			animation_id = ValidatorFiles.attribute(line, "id")
			paths = {}
			types = {}
			continue
		if not in_animation or not line.begins_with("tracks/"):
			continue
		var parts: PackedStringArray = line.split("/", true, 2)
		var rest: String = parts[2] if parts.size() > 2 else ""
		if rest.begins_with("path = NodePath(\""):
			paths[parts[1]] = rest.trim_prefix("path = NodePath(\"").trim_suffix("\")")
		elif rest.begins_with("type = \""):
			types[parts[1]] = rest.trim_prefix("type = \"").trim_suffix("\"")
	return findings


static func _scene_tracks(relative: String, animation_id: String, paths: Dictionary, types: Dictionary) -> Array[String]:
	var findings: Array[String] = []
	for track: String in paths:
		var full: String = paths[track]
		var split: int = full.find(":")
		var node: String = full if split < 0 else full.substr(0, split)
		var subnames: String = "" if split < 0 else full.substr(split + 1)
		var message: String = _violation(int(track), node, subnames, types.get(track, "") == "position_3d")
		if message != "":
			findings.append("%s [%s]: %s" % [relative, animation_id, message])
	return findings


static func _violation(track: int, node_path: String, subnames: String, is_position_3d: bool) -> String:
	var is_position: bool = is_position_3d
	for property: String in POSITION_PROPERTIES:
		is_position = is_position or subnames == property or subnames.begins_with(property + ":")
	if is_position and node_path.get_file() != POSITION_NODE:
		return "position track %d on '%s' (only '%s' may key position)" % [track, node_path + (":" + subnames if subnames != "" else ""), POSITION_NODE]
	return ""
