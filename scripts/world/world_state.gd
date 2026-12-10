class_name WorldState
extends RefCounted
## Plain data (D-006). Reads are free; writes go through WorldCommands.

var next_uid: int = 1
var active_room: StringName = &""
## "room_id/seed_id" keys already spawned.
var seeded: Array[StringName] = []
## uid -> EntityState
var entities: Dictionary = {}
## Unknown top-level save keys, kept so a newer or older build's data survives a round trip (C4).
## Owned by SaveCodec; WorldCommands never touches it.
var extra: Dictionary = {}


func get_entity(uid: int) -> EntityState:
	return entities.get(uid) as EntityState


## Children of `uid` in z order (uid breaks ties). &"" = every slot.
func children_of(uid: int, slot: StringName = &"") -> Array[EntityState]:
	var out: Array[EntityState] = []
	for e: EntityState in entities.values():
		if e.parent_uid == uid and uid != 0 and (slot == &"" or e.slot == slot):
			out.append(e)
	out.sort_custom(_by_z)
	return out


## Top-level entities of a room, in z order.
func in_room(room_id: StringName) -> Array[EntityState]:
	var out: Array[EntityState] = []
	for e: EntityState in entities.values():
		if e.parent_uid == 0 and e.room_id == room_id:
			out.append(e)
	out.sort_custom(_by_z)
	return out


## Highest z among the siblings, or -1 when there are none. `exclude_uid` leaves one entity out,
## which is how a command computes the z an entity gets when it re-joins a sibling list.
func top_z(room_id: StringName, parent_uid: int = 0, exclude_uid: int = 0) -> int:
	var best: int = -1
	var siblings: Array[EntityState] = children_of(parent_uid) if parent_uid != 0 else in_room(room_id)
	for e: EntityState in siblings:
		if e.uid != exclude_uid and e.z > best:
			best = e.z
	return best


## Deterministic text form for before/after comparisons in tests.
func fingerprint() -> String:
	var uids: Array = entities.keys()
	uids.sort()
	var rows: Array[Dictionary] = []
	for uid: int in uids:
		rows.append((entities[uid] as EntityState).to_dict())
	return var_to_str({"next_uid": next_uid, "active_room": active_room, "seeded": seeded, "entities": rows})


static func _by_z(a: EntityState, b: EntityState) -> bool:
	return a.uid < b.uid if a.z == b.z else a.z < b.z
