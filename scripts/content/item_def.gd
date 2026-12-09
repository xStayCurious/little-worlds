class_name ItemDef
extends EntityDef

@export var texture: Texture2D


func validate() -> PackedStringArray:
	var errors: PackedStringArray = super.validate()
	if texture == null:
		errors.append("ItemDef has no texture")
	return errors
