class_name WorldCommands
extends RefCounted
## The ONLY mutation path (D-006). Pure: it takes the registry and never names an autoload.
## Every refused command leaves the state untouched, emits one REJECTED event and returns a Result with
## ok=false (commands that return nothing or a uid only emit the event). Nothing here ever holds a
## "dragged" state: a drag is view-only and ends in one command (D-021).
##
## Draggability: `attach` and `detach` of a child without DraggableCap are refused (`not_draggable`).
## `move`, `move_to_room`, `bring_to_front` and `set_flip` never check it, because furniture placement
## is authored by seeds and lives at top level. `attach_authored` / `detach_authored` skip the check
## for seeding and reset only.

signal event(e: WorldEvent)

const SURFACE: StringName = &"surface"
const CONTENTS: StringName = &"contents"

var state: WorldState
var content: ContentRegistry


func _init(world_state: WorldState, registry: ContentRegistry) -> void:
	state = world_state
	content = registry


## Swaps the state object (Save load) and tells every listener to rebuild.
func rebind(new_state: WorldState) -> void:
	state = new_state
	_emit(WorldEvent.Kind.RESET, 0)


func spawn(def_id: StringName, room_id: StringName, pos: Vector2, props: Dictionary = {}) -> int:
	return spawn_seeded(def_id, room_id, pos, props, &"")


## spawn() that also records the seed id. Used by seeding; returns 0 on rejection.
func spawn_seeded(def_id: StringName, room_id: StringName, pos: Vector2, props: Dictionary, seed_id: StringName) -> int:
	var args: Dictionary = {"def_id": def_id, "room_id": room_id}
	if content.get_def(def_id) == null:
		_reject(&"spawn", 0, &"unknown_def", args)
		return 0
	if room_id == &"" or not WorldRules.is_json_safe(props):
		_reject(&"spawn", 0, &"bad_value", args)
		return 0
	var clean: Dictionary = WorldRules.clean_props(props)
	if clean.has("state") and not String(clean["state"]) in WorldRules.state_ids(content, def_id):
		_reject(&"spawn", 0, &"bad_value", args)
		return 0
	var e := EntityState.new()
	e.uid = state.next_uid
	state.next_uid += 1
	e.def_id = def_id
	e.seed_id = seed_id
	e.room_id = room_id
	e.pos = pos
	e.z = state.top_z(room_id) + 1
	e.props = clean
	state.entities[e.uid] = e
	_emit(WorldEvent.Kind.SPAWNED, e.uid, {"def_id": def_id, "room_id": room_id, "seed_id": seed_id, "to_parent": 0, "slot": &""})
	return e.uid


## Children fall to the floor: each becomes top-level in the same room, stacked above existing
## entities in its previous order. Its room position is the despawned entity's room position plus the
## child's own offset when it rested on a surface (mirrored if the parent was flipped); worn, held,
## seated and contained children land at the parent's pivot. Its own subtree stays attached to it.
func despawn(uid: int) -> Result:
	var e: EntityState = state.get_entity(uid)
	if e == null:
		return _reject(&"despawn", uid, &"unknown_entity")
	for child: EntityState in state.children_of(uid):
		var landing: Vector2 = RoomGeometry.room_position(state, child.uid)
		var old_slot: StringName = child.slot
		_to_top_level(child, landing)
		_emit(WorldEvent.Kind.DETACHED, child.uid, {"from_parent": uid, "to_parent": 0, "slot": old_slot})
	var old_parent: int = e.parent_uid
	state.entities.erase(uid)
	if old_parent != 0:
		_compact(old_parent)
	_emit(WorldEvent.Kind.DESPAWNED, uid, {"def_id": e.def_id, "room_id": e.room_id, "from_parent": old_parent, "slot": e.slot})
	return Result.success()


## Top-level placement; a `surface` child may slide along its parent (span-checked). Other slots
## are refused with `bad_slot`: use detach or attach. Always emits MOVED, even for the same position,
## so a view that was showing a drag returns to the model.
func move(uid: int, pos: Vector2) -> Result:
	return _move(uid, pos, &"move")


func bring_to_front(uid: int) -> void:
	var e: EntityState = state.get_entity(uid)
	if e == null:
		_reject(&"bring_to_front", uid, &"unknown_entity")
		return
	var top: int = state.top_z(e.room_id, e.parent_uid, uid)
	if e.z > top:
		return
	e.z = top + 1
	if e.parent_uid != 0:
		_compact(e.parent_uid)
	_emit(WorldEvent.Kind.MOVED, uid, {"room_id": e.room_id, "z": e.z})


func attach(uid: int, parent_uid: int, slot: StringName, pos: Vector2 = Vector2.ZERO) -> Result:
	return _attach(uid, parent_uid, slot, pos, true)


## attach() without the draggable check, for seeds (authored placement of lamps, chests...).
func attach_authored(uid: int, parent_uid: int, slot: StringName, pos: Vector2 = Vector2.ZERO) -> Result:
	return _attach(uid, parent_uid, slot, pos, false)


## To top level at `pos` in the parent's room. A top-level entity is simply moved.
func detach(uid: int, pos: Vector2) -> Result:
	return _detach(uid, pos, true)


func detach_authored(uid: int, pos: Vector2) -> Result:
	return _detach(uid, pos, false)


## Stores the id as a String under props["state"] (JSON-safe, C3).
func set_state(uid: int, state_id: StringName) -> Result:
	var e: EntityState = state.get_entity(uid)
	if e == null:
		return _reject(&"set_state", uid, &"unknown_entity")
	var ids: Array[String] = WorldRules.state_ids(content, e.def_id)
	if ids.is_empty():
		return _reject(&"set_state", uid, &"not_stateful")
	if not String(state_id) in ids:
		return _reject(&"set_state", uid, &"bad_value", {"value": String(state_id)})
	_store_state(e, String(state_id), ids)
	return Result.success()


func cycle_state(uid: int) -> Result:
	var e: EntityState = state.get_entity(uid)
	if e == null:
		return _reject(&"cycle_state", uid, &"unknown_entity")
	var ids: Array[String] = WorldRules.state_ids(content, e.def_id)
	if ids.is_empty():
		return _reject(&"cycle_state", uid, &"not_stateful")
	var at: int = maxi(ids.find(_current_state(e, ids)), 0)
	_store_state(e, ids[(at + 1) % ids.size()], ids)
	return Result.success()


## Key "state" goes through set_state so the stored id is always valid.
func set_prop(uid: int, key: String, value: Variant) -> Result:
	var e: EntityState = state.get_entity(uid)
	if e == null:
		return _reject(&"set_prop", uid, &"unknown_entity")
	if key == "state" and (value is String or value is StringName):
		return set_state(uid, StringName(String(value)))
	if key == "" or key == "state" or not WorldRules.is_json_safe(value):
		return _reject(&"set_prop", uid, &"bad_value", {"key": key})
	var old: Variant = e.props.get(key)
	e.props[key] = WorldRules.copy_value(value)
	_emit(WorldEvent.Kind.STATE_CHANGED, uid, {"key": key, "from": old, "value": e.props[key]})
	return Result.success()


## Replaces every prop (used when a seeded entity is reset). Rejects non-JSON values or a bad state id.
func restore_props(uid: int, props: Dictionary) -> Result:
	var e: EntityState = state.get_entity(uid)
	if e == null:
		return _reject(&"restore_props", uid, &"unknown_entity")
	var clean: Dictionary = WorldRules.clean_props(props)
	var bad_state: bool = clean.has("state") and not String(clean["state"]) in WorldRules.state_ids(content, e.def_id)
	if not WorldRules.is_json_safe(props) or bad_state:
		return _reject(&"restore_props", uid, &"bad_value")
	e.props = clean
	_emit(WorldEvent.Kind.STATE_CHANGED, uid, {"key": "*", "value": clean.duplicate(true)})
	return Result.success()


func set_flip(uid: int, flip: bool) -> void:
	var e: EntityState = state.get_entity(uid)
	if e == null:
		_reject(&"set_flip", uid, &"unknown_entity")
		return
	if e.flip != flip:
		e.flip = flip
		_emit(WorldEvent.Kind.MOVED, uid, {"room_id": e.room_id, "flip": flip})


## Carries the whole subtree; descendants keep their relative positions. Only top-level entities may
## cross rooms (`bad_slot` otherwise: detach first). Into the same room it is a plain move.
func move_to_room(uid: int, room_id: StringName, pos: Vector2) -> Result:
	var e: EntityState = state.get_entity(uid)
	if e == null:
		return _reject(&"move_to_room", uid, &"unknown_entity")
	if room_id == &"":
		return _reject(&"move_to_room", uid, &"bad_value")
	if e.parent_uid != 0:
		return _reject(&"move_to_room", uid, &"bad_slot", {"to_room": room_id})
	if e.room_id == room_id:
		return _move(uid, pos, &"move_to_room")
	var from_room: StringName = e.room_id
	var ids: Array[int] = WorldRules.subtree(state, uid)
	e.z = state.top_z(room_id, 0, uid) + 1
	e.pos = pos
	for id: int in ids:
		state.get_entity(id).room_id = room_id
	ids.erase(uid)
	_emit(WorldEvent.Kind.ROOM_CHANGED, uid, {"from_room": from_room, "to_room": room_id, "moved": ids})
	return Result.success()


func set_active_room(room_id: StringName) -> void:
	if content.get_room(room_id) == null:
		_reject(&"set_active_room", 0, &"unknown_room", {"to_room": room_id})
		return
	var from_room: StringName = state.active_room
	WorldSeeder.new(self).activate(room_id)
	state.active_room = room_id
	_emit(WorldEvent.Kind.ROOM_CHANGED, 0, {"from_room": from_room, "to_room": room_id})


func reset_room(room_id: StringName) -> void:
	if content.get_room(room_id) == null:
		_reject(&"reset_room", 0, &"unknown_room", {"to_room": room_id})
		return
	WorldSeeder.new(self).reset(room_id)


func _move(uid: int, pos: Vector2, command: StringName) -> Result:
	var e: EntityState = state.get_entity(uid)
	if e == null:
		return _reject(command, uid, &"unknown_entity")
	if e.parent_uid != 0:
		if e.slot != SURFACE:
			return _reject(command, uid, &"bad_slot")
		var parent: EntityState = state.get_entity(e.parent_uid)
		var scap: SurfaceCap = WorldRules.cap_of(content, parent.def_id, SurfaceCap) as SurfaceCap if parent != null else null
		if scap != null and not WorldRules.segments_span(scap.segments, pos.x):
			return _reject(command, uid, &"span")
	var from_pos: Vector2 = e.pos
	e.pos = pos
	_emit(WorldEvent.Kind.MOVED, uid, {"room_id": e.room_id, "from_pos": from_pos, "to_pos": pos})
	return Result.success()


func _detach(uid: int, pos: Vector2, enforce_draggable: bool) -> Result:
	var e: EntityState = state.get_entity(uid)
	if e == null:
		return _reject(&"detach", uid, &"unknown_entity")
	if e.parent_uid == 0:
		return _move(uid, pos, &"detach")
	var def: EntityDef = content.get_def(e.def_id)
	if def == null:
		return _reject(&"detach", uid, &"unknown_def")
	if enforce_draggable and content.get_cap(def, DraggableCap) == null:
		return _reject(&"detach", uid, &"not_draggable")
	var from_parent: int = e.parent_uid
	var from_slot: StringName = e.slot
	_to_top_level(e, pos)
	_emit(WorldEvent.Kind.DETACHED, uid, {"from_parent": from_parent, "to_parent": 0, "slot": from_slot})
	return Result.success()


func _attach(uid: int, parent_uid: int, slot: StringName, pos: Vector2, enforce_draggable: bool) -> Result:
	var plan: Result = WorldRules.check_attach(state, content, uid, parent_uid, slot, pos, enforce_draggable)
	if not plan.ok:
		return _reject(&"attach", uid, plan.reason, {"to_parent": parent_uid, "slot": slot})
	var e: EntityState = state.get_entity(uid)
	var parent: EntityState = state.get_entity(parent_uid)
	var from_parent: int = e.parent_uid
	var from_slot: StringName = e.slot
	for old_uid: int in plan.displaced:
		var old: EntityState = state.get_entity(old_uid)
		_to_top_level(old, RoomGeometry.room_position(state, parent_uid))
		_emit(WorldEvent.Kind.DETACHED, old_uid, {"from_parent": parent_uid, "to_parent": 0, "slot": slot})
	var z: int = state.top_z(parent.room_id, parent_uid, uid) + 1
	if e.room_id != parent.room_id:
		for id: int in WorldRules.subtree(state, uid):
			state.get_entity(id).room_id = parent.room_id
	e.parent_uid = parent_uid
	e.slot = slot
	e.pos = pos if slot == SURFACE else Vector2.ZERO
	e.z = z
	if from_parent != 0:
		_compact(from_parent)
	_compact(parent_uid)
	_emit(WorldEvent.Kind.ATTACHED, uid, {"from_parent": from_parent, "to_parent": parent_uid, "slot": slot, "from_slot": from_slot, "displaced": plan.displaced.duplicate()})
	return plan


func _to_top_level(e: EntityState, pos: Vector2) -> void:
	var old_parent: int = e.parent_uid
	e.z = state.top_z(e.room_id, 0, e.uid) + 1
	e.parent_uid = 0
	e.slot = &""
	e.pos = pos
	if old_parent != 0:
		_compact(old_parent)


## Sibling z of a parent's children becomes 0..n-1 in the existing order (C1: kept compact).
func _compact(parent_uid: int) -> void:
	var i: int = 0
	for child: EntityState in state.children_of(parent_uid):
		child.z = i
		i += 1


func _current_state(e: EntityState, ids: Array[String]) -> String:
	var current: String = String(e.props.get("state", ""))
	return current if current in ids else ids[0]


func _store_state(e: EntityState, new_state: String, ids: Array[String]) -> void:
	var old: String = _current_state(e, ids)
	if new_state == old and e.props.has("state"):
		return
	e.props["state"] = new_state
	_emit(WorldEvent.Kind.STATE_CHANGED, e.uid, {"key": "state", "from": old, "value": new_state})


func _emit(kind: WorldEvent.Kind, uid: int, data: Dictionary = {}) -> void:
	event.emit(WorldEvent.make(kind, uid, data))


func _reject(command: StringName, uid: int, reason: StringName, extra: Dictionary = {}) -> Result:
	var data: Dictionary = extra.duplicate()
	data["command"] = command
	data["reason"] = reason
	_emit(WorldEvent.Kind.REJECTED, uid, data)
	return Result.fail(reason)
