class_name RoomPanel
extends Resource
## One piece of a room's static backdrop, drawn at `rect` in room space (CONTRACTS C3). The texture is
## scaled to fill the rect, so a far layer can be authored at half resolution to save texture memory.
## Panels draw in list order (back to front) and never take input.

@export var texture: Texture2D
@export var rect: Rect2


func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if texture == null:
		errors.append("RoomPanel.texture is null")
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		errors.append("RoomPanel.rect is empty")
	return errors
