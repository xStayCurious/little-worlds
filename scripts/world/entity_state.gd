class_name EntityState
extends RefCounted
## One thing in the world. Only WorldCommands mutates it.

var uid: int = 0
var def_id: StringName = &""
## Set for entities spawned from a RoomDef seed.
var seed_id: StringName = &""
## The room whose RoomDef seeded this entity (with seed_id it identifies the seed, wherever the entity is now).
var seed_room: StringName = &""
var room_id: StringName = &""
var parent_uid: int = 0
var slot: StringName = &""
## Room coordinates when top-level, offset from the parent's pivot for surface children, else zero.
var pos: Vector2 = Vector2.ZERO
## Sibling order: higher draws on top and is hit-tested first.
var z: int = 0
var flip: bool = false
## JSON-native values only. A stateful entity stores its state id as a String under "state".
var props: Dictionary = {}


func to_dict() -> Dictionary:
	return {
		"uid": uid, "def": def_id, "seed": seed_id, "seed_room": seed_room, "room": room_id, "parent": parent_uid,
		"slot": slot, "pos": pos, "z": z, "flip": flip, "props": props.duplicate(true),
	}
