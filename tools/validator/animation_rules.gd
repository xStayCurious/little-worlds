class_name AnimationRules
extends RefCounted
## CONTRACTS C6: animations key rotation and scale, plus position on `hip` only.

const ROOTS: Array[String] = ["assets", "content", "animations"]
const POSITION_NODE := "hip"


static func check(root: String) -> Array[String]:
	var findings: Array[String] = []
	for top: String in ROOTS:
		for file: String in ValidatorFiles.list_files(root.path_join(top)):
			if file.get_extension() != "tres" or not _declares_animation(file):
				continue
			var relative: String = ValidatorFiles.rel(root, file)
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


static func _declares_animation(file: String) -> bool:
	var text: String = ValidatorFiles.read_text(file)
	return text.contains('type="Animation')


static func _check_animation(relative: String, label: String, animation: Animation) -> Array[String]:
	var findings: Array[String] = []
	for i: int in animation.get_track_count():
		var path: NodePath = animation.track_get_path(i)
		var node: String = String(path.get_concatenated_names()).get_file()
		var is_position: bool = animation.track_get_type(i) == Animation.TYPE_POSITION_3D \
			or path.get_concatenated_subnames().begins_with("position")
		if is_position and node != POSITION_NODE:
			var where: String = relative if label == "" else "%s [%s]" % [relative, label]
			findings.append("%s: position track %d on '%s' (only '%s' may key position)" % [where, i, String(path), POSITION_NODE])
	return findings
