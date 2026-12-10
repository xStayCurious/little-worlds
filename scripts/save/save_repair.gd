class_name SaveRepair
extends RefCounted
## Re-seats a decoded state so WorldInvariants.check(state, content, false) is clean for every entity
## with a known def (CONTRACTS C4). Orphans (unknown defs) are never deleted: they keep their record,
## stay where they are and are only hidden by the view. A child of an orphan, however, cannot be
## validated against its parent's capabilities, so it falls to the floor at the parent's room position.
## Fixes are applied in dependency order and every one is reported.

const MAX_PASSES: int = 32


static func run(state: WorldState, content: ContentRegistry) -> PackedStringArray:
	var report := PackedStringArray()
	_fix_keys(state, report)
	_fix_next_uid(state, report)
	_fix_structure(state, report)
	_fix_rooms(state, report)
	_fix_placement(state, content, report)
	_fix_props(state, content, report)
	_fix_z(state, report)
	return report


static func _tag(e: EntityState) -> String:
	return "uid %d (%s)" % [e.uid, e.def_id]


static func _sorted_uids(state: WorldState) -> Array[int]:
	var out: Array[int] = []
	for key: Variant in state.entities:
		out.append(int(key))
	out.sort()
	return out


static func _to_floor(state: WorldState, e: EntityState, pos: Vector2) -> void:
	e.parent_uid = 0
	e.slot = &""
	e.pos = pos
	e.z = state.top_z(e.room_id, 0, e.uid) + 1


static func _fix_keys(state: WorldState, report: PackedStringArray) -> void:
	var fixed: Dictionary = {}
	for key: Variant in state.entities.keys():
		var e: EntityState = state.entities[key] as EntityState
		if e == null or e.uid < 1:
			report.append("dropped invalid entity stored under key %s" % str(key))
		elif fixed.has(e.uid):
			report.append("dropped duplicate uid %d (%s)" % [e.uid, e.def_id])
		else:
			fixed[e.uid] = e
			if int(key) != e.uid:
				report.append("re-keyed %s (was stored under %s)" % [_tag(e), str(key)])
	state.entities = fixed


static func _fix_next_uid(state: WorldState, report: PackedStringArray) -> void:
	var needed: int = 1
	for uid: int in state.entities:
		needed = maxi(needed, uid + 1)
	if state.next_uid < needed:
		report.append("next_uid %d raised to %d" % [state.next_uid, needed])
		state.next_uid = needed


static func _fix_structure(state: WorldState, report: PackedStringArray) -> void:
	var uids: Array[int] = _sorted_uids(state)
	for uid: int in uids:
		var e: EntityState = state.get_entity(uid)
		if e.parent_uid == 0:
			if e.slot != &"":
				report.append("%s is top-level: cleared slot '%s'" % [_tag(e), e.slot])
				e.slot = &""
		elif e.parent_uid == e.uid or state.get_entity(e.parent_uid) == null:
			report.append("%s has missing parent %d: moved to the floor" % [_tag(e), e.parent_uid])
			_to_floor(state, e, e.pos)
	for uid: int in uids:
		var e: EntityState = state.get_entity(uid)
		var cur: EntityState = e
		for i: int in state.entities.size() + 1:
			cur = state.get_entity(cur.parent_uid)
			if cur == null:
				break
			if cur.uid == e.uid:
				report.append("%s was in a parent cycle: moved to the floor" % _tag(e))
				_to_floor(state, e, e.pos)
				break


static func _fix_rooms(state: WorldState, report: PackedStringArray) -> void:
	var children: Dictionary = {}
	for uid: int in _sorted_uids(state):
		var e: EntityState = state.get_entity(uid)
		var bucket: Array = children.get(e.parent_uid, [])
		bucket.append(e)
		children[e.parent_uid] = bucket
	var queue: Array = children.get(0, []).duplicate()
	var i: int = 0
	while i < queue.size():
		var parent: EntityState = queue[i]
		i += 1
		for child: EntityState in children.get(parent.uid, []):
			if child.room_id != parent.room_id:
				report.append("%s moved to its parent's room '%s' (was '%s')" % [_tag(child), parent.room_id, child.room_id])
				child.room_id = parent.room_id
			queue.append(child)


## Children are visited from the highest z down, so when a container is over capacity or two entities
## claim one slot, the entity lowest in the stack keeps the place.
static func _fix_placement(state: WorldState, content: ContentRegistry, report: PackedStringArray) -> void:
	for pass_number: int in MAX_PASSES:
		var children: Array[EntityState] = []
		for e: EntityState in state.entities.values():
			if e.parent_uid != 0:
				children.append(e)
		children.sort_custom(func(a: EntityState, b: EntityState) -> bool: return WorldState._by_z(b, a))
		var changed: bool = false
		for e: EntityState in children:
			if e.parent_uid == 0:
				continue
			var why: String = _misplaced(state, content, e)
			if why != "":
				var parent_uid: int = e.parent_uid
				report.append("%s detached from parent %d slot '%s' (%s)" % [_tag(e), parent_uid, e.slot, why])
				_to_floor(state, e, RoomGeometry.room_position(state, parent_uid))
				changed = true
		if not changed:
			return


static func _misplaced(state: WorldState, content: ContentRegistry, e: EntityState) -> String:
	var parent: EntityState = state.get_entity(e.parent_uid)
	if content.get_def(e.def_id) == null:
		if e.slot != WorldRules.CONTENTS and e.slot != WorldRules.SURFACE \
				and WorldRules.occupant(state, parent.uid, e.slot, e.uid) != null:
			return "slot already taken"
		return ""
	if content.get_def(parent.def_id) == null:
		return "parent is an orphan"
	var r: Result = WorldRules.check_attach(state, content, e.uid, parent.uid, e.slot, e.pos, false)
	if not r.ok:
		return String(r.reason)
	if not r.displaced.is_empty():
		return "slot already taken"
	return ""


static func _fix_props(state: WorldState, content: ContentRegistry, report: PackedStringArray) -> void:
	for uid: int in _sorted_uids(state):
		var e: EntityState = state.get_entity(uid)
		if not WorldRules.finite(e.pos):
			report.append("%s had a non-finite position: reset to the origin" % _tag(e))
			e.pos = Vector2.ZERO
		if not WorldRules.is_json_safe(e.props):
			report.append("%s had props that cannot be saved: cleared" % _tag(e))
			e.props = {}
		if content.get_def(e.def_id) == null or not e.props.has("state"):
			continue
		var ids: Array[String] = WorldRules.state_ids(content, e.def_id)
		if typeof(e.props["state"]) == TYPE_STRING and String(e.props["state"]) in ids:
			continue
		if ids.is_empty():
			e.props.erase("state")
			report.append("%s has no states: dropped props.state" % _tag(e))
		else:
			e.props["state"] = ids[0]
			report.append("%s had an unknown state: set to '%s'" % [_tag(e), ids[0]])


static func _fix_z(state: WorldState, report: PackedStringArray) -> void:
	var groups: Dictionary = {}
	for e: EntityState in state.entities.values():
		var key: String = "p%d" % e.parent_uid if e.parent_uid != 0 else "r%s" % e.room_id
		var bucket: Array = groups.get(key, [])
		bucket.append(e)
		groups[key] = bucket
	for key: String in groups:
		var group: Array = groups[key]
		var seen: Dictionary = {}
		var duplicated: bool = false
		for e: EntityState in group:
			duplicated = duplicated or seen.has(e.z)
			seen[e.z] = true
		if not duplicated:
			continue
		group.sort_custom(WorldState._by_z)
		for i: int in group.size():
			(group[i] as EntityState).z = i
		report.append("renumbered duplicate z among %d siblings (%s)" % [group.size(), key])
