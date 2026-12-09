class_name ContainerCap
extends Capability

@export var capacity: int = 8
## Empty = any draggable non-character, non-furniture.
@export var accepts_tags: PackedStringArray
@export var peek_columns: int = 4


func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if capacity < 1:
		errors.append("ContainerCap.capacity must be >= 1 (got %d)" % capacity)
	if peek_columns < 1:
		errors.append("ContainerCap.peek_columns must be >= 1 (got %d)" % peek_columns)
	return errors
