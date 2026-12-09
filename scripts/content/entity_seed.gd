class_name EntitySeed
extends Resource

@export var seed_id: StringName
@export var def: StringName
@export var pos: Vector2
## &"" = top-level.
@export var parent_seed: StringName
@export var slot: StringName
## JSON-native values only (validated).
@export var props: Dictionary


func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if seed_id == &"":
		errors.append("EntitySeed.seed_id is empty")
	if not ContentUtil.is_valid_id(def):
		errors.append("EntitySeed '%s' def '%s' is not a valid id" % [seed_id, def])
	if parent_seed == seed_id and seed_id != &"":
		errors.append("EntitySeed '%s' is its own parent" % seed_id)
	if parent_seed != &"" and slot == &"":
		errors.append("EntitySeed '%s' has a parent_seed but no slot" % seed_id)
	if parent_seed == &"" and slot != &"":
		errors.append("EntitySeed '%s' has slot '%s' but no parent_seed (top-level seeds have no slot)" % [seed_id, slot])
	if not ContentUtil.is_json_native(props):
		errors.append("EntitySeed '%s' props are not JSON-native (bool, int, float, String, StringName, Array, Dictionary only)" % seed_id)
	return errors
