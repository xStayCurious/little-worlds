class_name AnchorSpec
extends Resource

@export var id: StringName
## Relative to the pivot.
@export var pos: Vector2
## &"sit" or &"lie".
@export var pose: StringName


func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if id == &"":
		errors.append("AnchorSpec.id is empty")
	if not pose in ContentUtil.POSES:
		errors.append("AnchorSpec '%s' has pose '%s'; expected sit or lie" % [id, pose])
	return errors
