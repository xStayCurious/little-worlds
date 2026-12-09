class_name ContentIndex
extends Resource

@export var packs: Array[PackManifest]


func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	var seen: Dictionary = {}
	for i: int in packs.size():
		var pack: PackManifest = packs[i]
		if pack == null:
			errors.append("packs[%d] is null" % i)
			continue
		errors.append_array(ContentUtil.prefixed(pack.validate(), "pack '%s'" % pack.id))
		if seen.has(pack.id):
			errors.append("duplicate pack id '%s'" % pack.id)
		seen[pack.id] = true
	return errors
