class_name PackManifest
extends Resource

## e.g. &"core"
@export var id: StringName
## One DefSet file per owning task or theme.
@export var sets: Array[DefSet]
## Reserved; resolution is Phase 2.
@export var aliases: Dictionary[StringName, StringName]


func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if not ContentUtil.is_valid_pack_id(id):
		errors.append("pack id '%s' must be lowercase letters, digits and underscores" % id)
	for i: int in sets.size():
		if sets[i] == null:
			errors.append("sets[%d] is null" % i)
		else:
			errors.append_array(ContentUtil.prefixed(sets[i].validate(), "sets[%d]" % i))
	return errors
