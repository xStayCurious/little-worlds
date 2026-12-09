class_name TextureRules
extends RefCounted
## Texture limits (ART_GUIDE): no side over 2048 px, except room backgrounds, which must cover
## at least 1920x1440 (ARCHITECTURE 4.10) and stay within 4096 px.

const MAX_SIDE := 2048
const MAX_BACKGROUND_SIDE := 4096
const MIN_BACKGROUND := Vector2i(1920, 1440)


## `referenced` and `backgrounds` are {res:// path -> true}; image files under assets/ are checked too.
## `limit_sides` is false when the content graph did not load: backgrounds are then unknown and the
## generic side limit would wrongly judge them, so only loadability is checked.
static func check(root: String, referenced: Dictionary, backgrounds: Dictionary, limit_sides: bool = true) -> Array[String]:
	var paths: Dictionary = {}
	for path: String in referenced:
		paths[path] = true
	for path: String in backgrounds:
		paths[path] = true
	for file: String in ValidatorFiles.list_files(root.path_join("assets")):
		if ValidatorFiles.is_image(file):
			paths[file] = true
	var sorted: Array = paths.keys()
	sorted.sort()
	var findings: Array[String] = []
	for entry: Variant in sorted:
		var path: String = String(entry)
		var relative: String = ValidatorFiles.rel(root, path)
		if not ResourceLoader.exists(path):
			findings.append(ValidatorFiles.not_imported(root, path))
			continue
		var loaded: Dictionary = ValidatorFiles.load_logged(path)
		for message: String in loaded["errors"]:
			findings.append("%s: %s" % [relative, message])
		var texture: Texture2D = loaded["resource"] as Texture2D
		if texture == null:
			if loaded["errors"].is_empty():
				findings.append("%s: not a loadable texture" % relative)
			continue
		var size: Vector2i = Vector2i(texture.get_size())
		if backgrounds.has(path):
			if size.x < MIN_BACKGROUND.x or size.y < MIN_BACKGROUND.y:
				findings.append("%s: background is %dx%d, minimum is %dx%d" % [relative, size.x, size.y, MIN_BACKGROUND.x, MIN_BACKGROUND.y])
			if size.x > MAX_BACKGROUND_SIDE or size.y > MAX_BACKGROUND_SIDE:
				findings.append("%s: background is %dx%d, no side may exceed %d px" % [relative, size.x, size.y, MAX_BACKGROUND_SIDE])
		elif limit_sides and (size.x > MAX_SIDE or size.y > MAX_SIDE):
			findings.append("%s: texture is %dx%d, no side may exceed %d px" % [relative, size.x, size.y, MAX_SIDE])
	return findings
