class_name WorldRules
extends RefCounted
## Pure placement rules shared by WorldCommands and the invariant checker. Never mutates anything.

const SURFACE: StringName = &"surface"
const CONTENTS: StringName = &"contents"
const HAND: StringName = &"hand"


static func is_character(content: ContentRegistry, def_id: StringName) -> bool:
	return content.get_def(def_id) is CharacterDef


static func cap_of(content: ContentRegistry, def_id: StringName, cap_type: Script) -> Capability:
	return content.get_cap(content.get_def(def_id), cap_type)


static func finite(v: Vector2) -> bool:
	return is_finite(v.x) and is_finite(v.y)


static func is_wear_slot(slot: StringName) -> bool:
	return slot in ContentUtil.WEAR_SLOTS


static func segments_span(segments: PackedVector2Array, x: float) -> bool:
	for i: int in range(0, segments.size() - 1, 2):
		if x >= minf(segments[i].x, segments[i + 1].x) and x <= maxf(segments[i].x, segments[i + 1].x):
			return true
	return false


static func accepts(ccap: ContainerCap, child_def: EntityDef) -> bool:
	if ccap.accepts_tags.is_empty():
		return not child_def is CharacterDef and not "furniture" in child_def.tags
	for tag: String in child_def.tags:
		if tag in ccap.accepts_tags:
			return true
	return false


static func is_descendant(state: WorldState, uid: int, ancestor_uid: int) -> bool:
	var cur: EntityState = state.get_entity(uid)
	var guard: int = state.entities.size() + 1
	while cur != null and cur.parent_uid != 0 and guard > 0:
		if cur.parent_uid == ancestor_uid:
			return true
		cur = state.get_entity(cur.parent_uid)
		guard -= 1
	return false


## `uid` and every descendant, breadth first.
static func subtree(state: WorldState, uid: int) -> Array[int]:
	var out: Array[int] = [uid]
	var i: int = 0
	while i < out.size():
		for child: EntityState in state.children_of(out[i]):
			if not out.has(child.uid):
				out.append(child.uid)
		i += 1
	return out


static func subtree_has_character(state: WorldState, content: ContentRegistry, uid: int) -> bool:
	for id: int in subtree(state, uid):
		var e: EntityState = state.get_entity(id)
		if e != null and is_character(content, e.def_id):
			return true
	return false


## True when `uid` or any ancestor sits in a `contents` or `hand` slot: no character may live below
## such an edge (a held tent with a kid inside is as impossible as a kid in a chest).
static func in_contents_chain(state: WorldState, uid: int) -> bool:
	var cur: EntityState = state.get_entity(uid)
	var guard: int = state.entities.size() + 1
	while cur != null and guard > 0:
		if cur.slot == CONTENTS or cur.slot == HAND:
			return true
		cur = state.get_entity(cur.parent_uid)
		guard -= 1
	return false


static func occupant(state: WorldState, parent_uid: int, slot: StringName, except_uid: int) -> EntityState:
	for e: EntityState in state.children_of(parent_uid, slot):
		if e.uid != except_uid:
			return e
	return null


static func anchor_ids(content: ContentRegistry, def_id: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	var cap: AnchorCap = cap_of(content, def_id, AnchorCap) as AnchorCap
	if cap != null:
		for spec: AnchorSpec in cap.anchors:
			if spec != null:
				out.append(spec.id)
	return out


## Can `uid` be attached to `parent_uid` in `slot`? ok=false carries the reason. On success `displaced`
## holds the occupant a wear slot or hand swap would push out (anchors reject with `occupied` instead).
## `enforce_draggable` is false only for authored placement (seeds): it skips the DraggableCap and
## HoldableCap checks, never the character rules.
static func check_attach(state: WorldState, content: ContentRegistry, uid: int, parent_uid: int, slot: StringName, pos: Vector2, enforce_draggable: bool) -> Result:
	var e: EntityState = state.get_entity(uid)
	var p: EntityState = state.get_entity(parent_uid)
	if e == null or p == null:
		return Result.fail(&"unknown_entity")
	var def: EntityDef = content.get_def(e.def_id)
	var pdef: EntityDef = content.get_def(p.def_id)
	if def == null or pdef == null:
		return Result.fail(&"unknown_def")
	if enforce_draggable and content.get_cap(def, DraggableCap) == null:
		return Result.fail(&"not_draggable")
	if uid == parent_uid or is_descendant(state, parent_uid, uid):
		return Result.fail(&"cycle")
	if (slot == CONTENTS or slot == HAND or in_contents_chain(state, parent_uid)) and subtree_has_character(state, content, uid):
		return Result.fail(&"living")
	var plan := Result.success()
	if slot == SURFACE:
		var scap: SurfaceCap = content.get_cap(pdef, SurfaceCap) as SurfaceCap
		if scap == null:
			return Result.fail(&"bad_slot")
		if not segments_span(scap.segments, pos.x):
			return Result.fail(&"span")
	elif slot == CONTENTS:
		var ccap: ContainerCap = content.get_cap(pdef, ContainerCap) as ContainerCap
		if ccap == null:
			return Result.fail(&"bad_slot")
		if not accepts(ccap, def):
			return Result.fail(&"tag")
		var others: int = 0
		for c: EntityState in state.children_of(parent_uid, CONTENTS):
			if c.uid != uid:
				others += 1
		if others >= ccap.capacity:
			return Result.fail(&"capacity")
	elif is_wear_slot(slot):
		if not pdef is CharacterDef:
			return Result.fail(&"not_character")
		var wcap: WearableCap = content.get_cap(def, WearableCap) as WearableCap
		if wcap == null or wcap.slot != slot:
			return Result.fail(&"bad_slot")
		_plan_swap(state, plan, parent_uid, slot, uid)
	elif slot == HAND:
		if not pdef is CharacterDef:
			return Result.fail(&"not_character")
		if enforce_draggable and content.get_cap(def, HoldableCap) == null:
			return Result.fail(&"bad_slot")
		_plan_swap(state, plan, parent_uid, slot, uid)
	else:
		if not slot in anchor_ids(content, p.def_id):
			return Result.fail(&"bad_slot")
		if not def is CharacterDef:
			return Result.fail(&"not_character")
		if occupant(state, parent_uid, slot, uid) != null:
			return Result.fail(&"occupied")
	return plan


static func _plan_swap(state: WorldState, plan: Result, parent_uid: int, slot: StringName, uid: int) -> void:
	var old: EntityState = occupant(state, parent_uid, slot, uid)
	if old != null:
		plan.displaced.append(old.uid)


## JSON-native (ContentUtil) and every float finite, so Save can always write it.
static func is_json_safe(value: Variant) -> bool:
	return ContentUtil.is_json_native(value) and _finite(value)


static func _finite(value: Variant) -> bool:
	match typeof(value):
		TYPE_FLOAT:
			return is_finite(value)
		TYPE_ARRAY:
			for x: Variant in (value as Array):
				if not _finite(x):
					return false
		TYPE_DICTIONARY:
			var dict: Dictionary = value
			for k: Variant in dict:
				if not _finite(dict[k]):
					return false
	return true


## Deep copy with String keys, so stored props never alias caller data.
static func clean_props(props: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for key: Variant in props:
		out[String(key)] = copy_value(props[key])
	return out


static func copy_value(value: Variant) -> Variant:
	if value is Dictionary:
		return clean_props(value)
	if value is Array:
		var arr: Array = []
		for x: Variant in (value as Array):
			arr.append(copy_value(x))
		return arr
	if value is StringName:
		return String(value)
	return value


static func state_ids(content: ContentRegistry, def_id: StringName) -> Array[String]:
	var out: Array[String] = []
	var cap: StatefulCap = cap_of(content, def_id, StatefulCap) as StatefulCap
	if cap != null:
		for spec: StateSpec in cap.states:
			if spec != null:
				out.append(String(spec.id))
	return out
