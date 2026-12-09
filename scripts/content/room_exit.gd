class_name RoomExit
extends Resource
## Phase 2.

@export var rect: Rect2
@export var to: StringName
@export var arrive: Vector2


func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if not ContentUtil.is_valid_id(to):
		errors.append("RoomExit.to '%s' is not a valid room id" % to)
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		errors.append("RoomExit.rect is empty")
	return errors
