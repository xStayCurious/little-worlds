class_name EntityDef
extends Resource
## Shared base of items and characters.

@export var id: StringName
## "toy" "clothing" "soft" "furniture" "character"
@export var tags: PackedStringArray
## wood cloth plastic metal soft paper (empty = unspecified)
@export var material: StringName
## Bottom-centre convention, texture px.
@export var pivot: Vector2
## Relative to the pivot; empty = texture rect.
@export var hitbox: Rect2
@export var capabilities: Array[Capability]


func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if not ContentUtil.is_valid_id(id):
		errors.append("id '%s' does not match pack:name (lowercase letters, digits, underscores)" % id)
	if material != &"" and not material in ContentUtil.MATERIALS:
		errors.append("material '%s' is not one of wood cloth plastic metal soft paper" % material)
	if hitbox.size.x < 0.0 or hitbox.size.y < 0.0:
		errors.append("hitbox has a negative size")
	var seen: Dictionary = {}
	for i: int in capabilities.size():
		var cap: Capability = capabilities[i]
		if cap == null:
			errors.append("capabilities[%d] is null" % i)
			continue
		var script: Script = cap.get_script()
		if seen.has(script):
			errors.append("capabilities[%d] repeats a capability kind" % i)
		seen[script] = true
		errors.append_array(ContentUtil.prefixed(cap.validate(), "capabilities[%d]" % i))
	return errors
