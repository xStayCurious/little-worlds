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
	emit_event(WorldEvent.Kind.RESET, 0)


func spawn(def_id: StringName, room_id: StringName, pos: Vector2, props: Dictionary = {}) -> int:
	return spawn_seeded(def_id, room_id, pos, props, &"")


## spawn() that also records the seed id. Used by seeding; returns 0 on rejection.
func spawn_seeded(def_id: StringName, room_id: StringName, pos: Vector2, props: Dictionary, seed_id: StringName) -> int:
	var args: Dictionary = {"def_id": def_id, "room_id": room_id}
	if content.get_def(def_id) == null:
		reject(&"spawn", 0, &"unknown_def", args)
		return 0
	if room_id == &"" or not WorldRules.is_json_safe(props) or not WorldRules.finite(pos):
		reject(&"spawn", 0, &"bad_value", args)
		return 0
	if content.get_room(room_id) == null:
		reject(&"spawn", 0, &"unknown_room", args)
		return 0
	var clean: Dictionary = WorldRules.clean_props(props)
	if clean.has("state") and not String(clean["state"]) in WorldRules.state_ids(content, def_id):
		reject(&"spawn", 0, &"bad_value", args)
		return 0
	var e: EntityState = _add_entity(def_id, room_id, pos, clean, seed_id)
	_emit_spawned(e)
	return e.uid


func pick_apple(tree_uid: int, index: int, pos: Vector2) -> int:
	var tree: EntityState = state.get_entity(tree_uid)
	if tree == null or tree.def_id != AppleOrchard.TREE or tree.room_id != state.active_room:
		return 0
	if index < 0 or index >= AppleOrchard.REPLENISH or not WorldRules.finite(pos):
		return 0
	if content.get_cap(content.get_def(AppleOrchard.APPLE), DraggableCap) == null:
		return 0
	var mask: int = AppleOrchard.picked(tree)
	var fruit: int = 1 << index
	if (mask & fruit) != 0:
		return 0
	var apple: EntityState = _add_entity(AppleOrchard.APPLE, tree.room_id, pos, {}, &"")
	tree.props[AppleOrchard.PICKED] = mask | fruit
	_emit_spawned(apple)
	emit_event(WorldEvent.Kind.STATE_CHANGED, tree.uid, {"key": AppleOrchard.PICKED, "from": mask, "value": mask | fruit})
	return apple.uid


func _add_entity(def_id: StringName, room_id: StringName, pos: Vector2, props: Dictionary, seed_id: StringName) -> EntityState:
	var e := EntityState.new()
	e.uid = state.next_uid
	state.next_uid += 1
	e.def_id = def_id
	e.seed_id = seed_id
	e.seed_room = room_id if seed_id != &"" else &""
	e.room_id = room_id
	e.pos = pos
	e.z = state.top_z(room_id) + 1
	e.props = props
	state.entities[e.uid] = e
	return e


func _emit_spawned(e: EntityState) -> void:
	emit_event(WorldEvent.Kind.SPAWNED, e.uid, {"def_id": e.def_id, "room_id": e.room_id, "seed_id": e.seed_id, "to_parent": 0, "slot": &""})


## Children fall to the floor: each becomes top-level in the same room, stacked above existing
## entities in its previous order. Its room position is the despawned entity's room position plus the
## child's own offset when it rested on a surface (mirrored if the parent was flipped); worn, held,
## seated and contained children land at the parent's pivot. Its own subtree stays attached to it.
func despawn(uid: int) -> Result:
	var e: EntityState = state.get_entity(uid)
	if e == null:
		return reject(&"despawn", uid, &"unknown_entity")
	for child: EntityState in state.children_of(uid):
		var landing: Vector2 = RoomGeometry.room_position(state, child.uid)
		var old_slot: StringName = child.slot
		_to_top_level(child, landing)
		emit_event(WorldEvent.Kind.DETACHED, child.uid, {"from_parent": uid, "to_parent": 0, "slot": old_slot})
	var old_parent: int = e.parent_uid
	state.entities.erase(uid)
	if old_parent != 0:
		_compact(old_parent)
	emit_event(WorldEvent.Kind.DESPAWNED, uid, {"def_id": e.def_id, "room_id": e.room_id, "from_parent": old_parent, "slot": e.slot})
	return Result.success()


## Top-level placement; a `surface` child may slide along its parent (span-checked). Other slots
## are refused with `bad_slot`: use detach or attach. Always emits MOVED, even for the same position,
## so a view that was showing a drag returns to the model.
func move(uid: int, pos: Vector2) -> Result:
	return _move(uid, pos, &"move")


func bring_to_front(uid: int) -> void:
	var e: EntityState = state.get_entity(uid)
	if e == null:
		reject(&"bring_to_front", uid, &"unknown_entity")
		return
	var top: int = state.top_z(e.room_id, e.parent_uid, uid)
	if e.z > top:
		return
	e.z = top + 1
	if e.parent_uid != 0:
		_compact(e.parent_uid)
	emit_event(WorldEvent.Kind.MOVED, uid, {"room_id": e.room_id, "z": e.z})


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


## Stores the id as a String under props["state"] (JSON-safe, C3). The props/state commands live in
## WorldProps to keep this file small.
func set_state(uid: int, state_id: StringName) -> Result:
	return WorldProps.new(self).set_state(uid, state_id)


func cycle_state(uid: int) -> Result:
	return WorldProps.new(self).cycle_state(uid)


## Key "state" goes through set_state so the stored id is always valid.
func set_prop(uid: int, key: String, value: Variant) -> Result:
	return WorldProps.new(self).set_prop(uid, key, value)


## Replaces every prop (used when a seeded entity is reset). Rejects non-JSON values or a bad state id.
func restore_props(uid: int, props: Dictionary) -> Result:
	return WorldProps.new(self).restore_props(uid, props)


func set_flip(uid: int, flip: bool) -> void:
	var e: EntityState = state.get_entity(uid)
	if e == null:
		reject(&"set_flip", uid, &"unknown_entity")
		return
	if e.flip != flip:
		e.flip = flip
		emit_event(WorldEvent.Kind.MOVED, uid, {"room_id": e.room_id, "flip": flip})


## Carries the whole subtree; descendants keep their relative positions. Like an attach into a parent
## in another room, this rewrites the room of every descendant: views must derive a child's room from
## its parent chain, and ROOM_CHANGED lists the carried descendants in `moved`. Only top-level entities may
## cross rooms (`bad_slot` otherwise: detach first). Into the same room it is a plain move.
func move_to_room(uid: int, room_id: StringName, pos: Vector2) -> Result:
	var e: EntityState = state.get_entity(uid)
	if e == null:
		return reject(&"move_to_room", uid, &"unknown_entity")
	if room_id == &"" or not WorldRules.finite(pos):
		return reject(&"move_to_room", uid, &"bad_value")
	if content.get_room(room_id) == null:
		return reject(&"move_to_room", uid, &"unknown_room", {"to_room": room_id})
	if e.parent_uid != 0:
		return reject(&"move_to_room", uid, &"bad_slot", {"to_room": room_id})
	if e.room_id == room_id:
		return _move(uid, pos, &"move_to_room")
	var from_room: StringName = e.room_id
	var ids: Array[int] = WorldRules.subtree(state, uid)
	e.z = state.top_z(room_id, 0, uid) + 1
	e.pos = pos
	for id: int in ids:
		state.get_entity(id).room_id = room_id
	ids.erase(uid)
	emit_event(WorldEvent.Kind.ROOM_CHANGED, uid, {"from_room": from_room, "to_room": room_id, "moved": ids})
	return Result.success()


## Brings a character to `pos` in `room_id` from anywhere (seated, lying, in another room). See CharacterCommands.
func summon_character(uid: int, room_id: StringName, pos: Vector2) -> Result:
	return CharacterCommands.new(self).summon(uid, room_id, pos)


func set_active_room(room_id: StringName) -> void:
	if content.get_room(room_id) == null:
		reject(&"set_active_room", 0, &"unknown_room", {"to_room": room_id})
		return
	var from_room: StringName = state.active_room
	WorldSeeder.new(self).activate(room_id)
	state.active_room = room_id
	emit_event(WorldEvent.Kind.ROOM_CHANGED, 0, {"from_room": from_room, "to_room": room_id})


func reset_room(room_id: StringName) -> void:
	if content.get_room(room_id) == null:
		reject(&"reset_room", 0, &"unknown_room", {"to_room": room_id})
		return
	WorldSeeder.new(self).reset(room_id)


func _move(uid: int, pos: Vector2, command: StringName) -> Result:
	var e: EntityState = state.get_entity(uid)
	if e == null:
		return reject(command, uid, &"unknown_entity")
	if not WorldRules.finite(pos):
		return reject(command, uid, &"bad_value")
	if e.parent_uid != 0:
		if e.slot != SURFACE:
			return reject(command, uid, &"bad_slot")
		var parent: EntityState = state.get_entity(e.parent_uid)
		var scap: SurfaceCap = WorldRules.cap_of(content, parent.def_id, SurfaceCap) as SurfaceCap if parent != null else null
		if scap != null and not WorldRules.segments_span(scap.segments, pos.x):
			return reject(command, uid, &"span")
	var from_pos: Vector2 = e.pos
	e.pos = pos
	emit_event(WorldEvent.Kind.MOVED, uid, {"room_id": e.room_id, "from_pos": from_pos, "to_pos": pos})
	return Result.success()


func _detach(uid: int, pos: Vector2, enforce_draggable: bool) -> Result:
	var e: EntityState = state.get_entity(uid)
	if e == null:
		return reject(&"detach", uid, &"unknown_entity")
	if not WorldRules.finite(pos):
		return reject(&"detach", uid, &"bad_value")
	if e.parent_uid == 0:
		return _move(uid, pos, &"detach")
	var def: EntityDef = content.get_def(e.def_id)
	if def == null:
		return reject(&"detach", uid, &"unknown_def")
	if enforce_draggable and content.get_cap(def, DraggableCap) == null:
		return reject(&"detach", uid, &"not_draggable")
	var from_parent: int = e.parent_uid
	var from_slot: StringName = e.slot
	_to_top_level(e, pos)
	emit_event(WorldEvent.Kind.DETACHED, uid, {"from_parent": from_parent, "to_parent": 0, "slot": from_slot})
	return Result.success()


func _attach(uid: int, parent_uid: int, slot: StringName, pos: Vector2, enforce_draggable: bool) -> Result:
	if not WorldRules.finite(pos):
		return reject(&"attach", uid, &"bad_value", {"to_parent": parent_uid, "slot": slot})
	var plan: Result = WorldRules.check_attach(state, content, uid, parent_uid, slot, pos, enforce_draggable)
	if not plan.ok:
		return reject(&"attach", uid, plan.reason, {"to_parent": parent_uid, "slot": slot})
	var e: EntityState = state.get_entity(uid)
	var parent: EntityState = state.get_entity(parent_uid)
	var from_parent: int = e.parent_uid
	var from_slot: StringName = e.slot
	for old_uid: int in plan.displaced:
		var old: EntityState = state.get_entity(old_uid)
		_to_top_level(old, RoomGeometry.room_position(state, parent_uid))
		emit_event(WorldEvent.Kind.DETACHED, old_uid, {"from_parent": parent_uid, "to_parent": 0, "slot": slot})
	var z: int = state.top_z(parent.room_id, parent_uid, uid) + 1
	var from_room: StringName = e.room_id
	var carried: Array[int] = []
	if from_room != parent.room_id:
		carried = WorldRules.subtree(state, uid)
		for id: int in carried:
			state.get_entity(id).room_id = parent.room_id
		carried.erase(uid)
	e.parent_uid = parent_uid
	e.slot = slot
	e.pos = pos if slot == SURFACE else Vector2.ZERO
	e.z = z
	if from_parent != 0:
		_compact(from_parent)
	_compact(parent_uid)
	if from_room != parent.room_id:
		emit_event(WorldEvent.Kind.ROOM_CHANGED, uid, {"from_room": from_room, "to_room": parent.room_id, "moved": carried})
	emit_event(WorldEvent.Kind.ATTACHED, uid, {"from_parent": from_parent, "to_parent": parent_uid, "slot": slot, "from_slot": from_slot, "displaced": plan.displaced.duplicate()})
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


## Public for the helper classes of this module (WorldProps, WorldSeeder); nothing else should call it.
func emit_event(kind: WorldEvent.Kind, uid: int, data: Dictionary = {}) -> void:
	event.emit(WorldEvent.make(kind, uid, data))


func reject(command: StringName, uid: int, reason: StringName, extra: Dictionary = {}) -> Result:
	var data: Dictionary = extra.duplicate()
	data["command"] = command
	data["reason"] = reason
	emit_event(WorldEvent.Kind.REJECTED, uid, data)
	return Result.fail(reason)
