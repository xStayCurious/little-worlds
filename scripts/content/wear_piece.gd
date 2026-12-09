class_name WearPiece
extends Resource

## A rig part name such as &"torso" or &"arm_upper_l".
@export var rig_part: StringName
@export var texture: Texture2D
@export var offset: Vector2
## -1 behind the part, +1 in front.
@export var z_rel: int


func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if rig_part == &"":
		errors.append("WearPiece.rig_part is empty")
	elif not rig_part in ContentUtil.RIG_PARTS:
		errors.append("WearPiece.rig_part '%s' is not a rig part" % rig_part)
	if texture == null:
		errors.append("WearPiece '%s' has no texture" % rig_part)
	if z_rel != -1 and z_rel != 1:
		errors.append("WearPiece '%s' z_rel must be -1 or 1 (got %d)" % [rig_part, z_rel])
	return errors
