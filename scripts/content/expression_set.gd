class_name ExpressionSet
extends Resource

@export var eyes: Texture2D
@export var mouth: Texture2D


func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if eyes == null:
		errors.append("ExpressionSet.eyes is null")
	if mouth == null:
		errors.append("ExpressionSet.mouth is null")
	return errors
