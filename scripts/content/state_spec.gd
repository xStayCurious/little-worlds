class_name StateSpec
extends Resource

@export var id: StringName
## null = keep the default texture.
@export var texture: Texture2D


func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if id == &"":
		errors.append("StateSpec.id is empty")
	return errors
