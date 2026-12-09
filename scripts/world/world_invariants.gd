class_name WorldInvariants
extends RefCounted
## Checks every C3 invariant on a state and returns human-readable violations (empty = healthy).
## Used by the property test after every step and reusable by Save tests. Entities whose def is
## unknown (orphans) are skipped for def-based checks, as C3 requires; structural checks still apply.
## `strict_compact` additionally requires children's z to be exactly 0..n-1, which WorldCommands
## guarantees but a freshly decoded save may not (Save.repair restores uniqueness only).

static func check(state: WorldState, content: ContentRegistry, strict_compact: bool = true) -> PackedStringArray:
	var out := PackedStringArray()
	var by_parent: Dictionary = {}
	for key: Variant in state.entities:
		var e: EntityState = state.entities[key] as EntityState
		if e == null or e.uid != int(key):
			out.append("entity stored under key %s is missing or has a different uid" % str(key))
			continue
		if e.uid <= 0 or e.uid >= state.next_uid:
			out.append("uid %d is not in 1..next_uid-1 (next_uid %d)" % [e.uid, state.next_uid])
		var bucket: Array = by_parent.get(e.parent_uid, [])
		bucket.append(e)
		by_parent[e.parent_uid] = bucket
	for key: Variant in state.entities:
		var e: EntityState = state.entities[key] as EntityState
		if e != null:
			_check_entity(state, content, e, out)
	for parent_key: Variant in by_parent:
		_check_siblings(state, by_parent[parent_key], int(parent_key), strict_compact, out)
	return out


static func _check_entity(state: WorldState, content: ContentRegistry, e: EntityState, out: PackedStringArray) -> void:
	var tag: String = "uid %d (%s)" % [e.uid, e.def_id]
	if not WorldRules.finite(e.pos):
		out.append("%s has a non-finite pos" % tag)
	if not WorldRules.is_json_safe(e.props):
		out.append("%s props are not JSON-safe" % tag)
	if _has_cycle(state, e):
		out.append("%s is in a parent cycle" % tag)
		return
	var def: EntityDef = content.get_def(e.def_id)
	if e.parent_uid == 0:
		if e.slot != &"":
			out.append("%s is top-level but has slot '%s'" % [tag, e.slot])
		_check_state_prop(content, e, def, tag, out)
		return
	var parent: EntityState = state.get_entity(e.parent_uid)
	if parent == null:
		out.append("%s has missing parent %d" % [tag, e.parent_uid])
		return
	if parent.room_id != e.room_id:
		out.append("%s is in room '%s' but its parent is in '%s'" % [tag, e.room_id, parent.room_id])
	_check_state_prop(content, e, def, tag, out)
	var pdef: EntityDef = content.get_def(parent.def_id)
	if def == null or pdef == null:
		return
	_check_slot(state, content, e, def, parent, pdef, tag, out)


static func _check_slot(state: WorldState, content: ContentRegistry, e: EntityState, def: EntityDef, parent: EntityState, pdef: EntityDef, tag: String, out: PackedStringArray) -> void:
	var slot: StringName = e.slot
	if slot == WorldRules.SURFACE:
		var scap: SurfaceCap = content.get_cap(pdef, SurfaceCap) as SurfaceCap
		if scap == null:
			out.append("%s rests on a parent without SurfaceCap" % tag)
		elif not WorldRules.segments_span(scap.segments, e.pos.x):
			out.append("%s pos.x %s lies outside every segment of its parent (span)" % [tag, e.pos.x])
	elif slot == WorldRules.CONTENTS:
		var ccap: ContainerCap = content.get_cap(pdef, ContainerCap) as ContainerCap
		if ccap == null:
			out.append("%s is in contents of a non-container" % tag)
		else:
			if state.children_of(parent.uid, WorldRules.CONTENTS).size() > ccap.capacity:
				out.append("container uid %d holds more than its capacity %d" % [parent.uid, ccap.capacity])
			if not WorldRules.accepts(ccap, def):
				out.append("%s is not accepted by container uid %d (tag)" % [tag, parent.uid])
	elif WorldRules.is_wear_slot(slot):
		var wcap: WearableCap = content.get_cap(def, WearableCap) as WearableCap
		if not pdef is CharacterDef:
			out.append("%s is worn by a non-character" % tag)
		if wcap == null or wcap.slot != slot:
			out.append("%s sits in wear slot '%s' it does not fit" % [tag, slot])
	elif slot == WorldRules.HAND:
		if not pdef is CharacterDef:
			out.append("%s is held by a non-character" % tag)
	elif slot in WorldRules.anchor_ids(content, parent.def_id):
		if not def is CharacterDef:
			out.append("%s occupies anchor '%s' but is not a character" % [tag, slot])
	else:
		out.append("%s has unknown slot '%s' for its parent" % [tag, slot])
	if WorldRules.in_contents_chain(state, e.uid) and WorldRules.subtree_has_character(state, content, e.uid):
		out.append("%s has a character below a contents or hand edge (living)" % tag)


static func _check_state_prop(content: ContentRegistry, e: EntityState, def: EntityDef, tag: String, out: PackedStringArray) -> void:
	if def == null or not e.props.has("state"):
		return
	if typeof(e.props["state"]) != TYPE_STRING or not String(e.props["state"]) in WorldRules.state_ids(content, e.def_id):
		out.append("%s has an invalid props.state" % tag)


static func _check_siblings(state: WorldState, siblings: Array, parent_uid: int, strict_compact: bool, out: PackedStringArray) -> void:
	var seen_z: Dictionary = {}
	var seen_slot: Dictionary = {}
	for e: EntityState in siblings:
		var group: String = "room '%s'" % e.room_id if parent_uid == 0 else "parent %d" % parent_uid
		var zkey: String = "%s|%d" % [group, e.z]
		if seen_z.has(zkey):
			out.append("two siblings of %s share z %d (uids %d, %d)" % [group, e.z, seen_z[zkey], e.uid])
		seen_z[zkey] = e.uid
		if parent_uid != 0 and e.slot != WorldRules.CONTENTS and e.slot != WorldRules.SURFACE:
			if seen_slot.has(e.slot):
				out.append("parent %d has two entities in slot '%s'" % [parent_uid, e.slot])
			seen_slot[e.slot] = e.uid
	if strict_compact and parent_uid != 0:
		var zs: Array[int] = []
		for e: EntityState in siblings:
			zs.append(e.z)
		zs.sort()
		for i: int in zs.size():
			if zs[i] != i:
				out.append("children of parent %d are not compact (z %s)" % [parent_uid, str(zs)])
				break


static func _has_cycle(state: WorldState, e: EntityState) -> bool:
	var cur: EntityState = e
	var steps: int = 0
	while cur != null and cur.parent_uid != 0:
		cur = state.get_entity(cur.parent_uid)
		steps += 1
		if steps > state.entities.size():
			return true
	return false
