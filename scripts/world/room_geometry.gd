class_name RoomGeometry
extends RefCounted
## Pure geometry over WorldState and content: no nodes, no autoloads.
## Frames: a child's `pos` is an offset in its parent's *local* (unflipped) frame. A flipped parent
## mirrors only the x of the offsets of its surface children and of its own SurfaceCap segments.
## A child's own flip never moves its own position.

const SURFACE: StringName = &"surface"
const MAX_DEPTH: int = 256


## Room-space position of an entity's pivot. Children that are not resting on a surface (worn, held,
## in contents, seated) sit at their parent's pivot.
static func room_position(state: WorldState, uid: int, depth: int = 0) -> Vector2:
	var e: EntityState = state.get_entity(uid)
	if e == null:
		return Vector2.ZERO
	if e.parent_uid == 0 or depth > MAX_DEPTH:
		return e.pos
	var parent: EntityState = state.get_entity(e.parent_uid)
	if parent == null:
		return e.pos
	var base: Vector2 = room_position(state, parent.uid, depth + 1)
	if e.slot == SURFACE:
		return base + Vector2(-e.pos.x if parent.flip else e.pos.x, e.pos.y)
	return base


## Room-level surfaces first, then each top-level entity's SurfaceCap segments and, recursively, those
## of entities resting on a `surface` slot (a ball on a table does not matter, a shelf on a table does).
static func surfaces(state: WorldState, content: ContentRegistry, room_id: StringName) -> Array[Surface]:
	var out: Array[Surface] = []
	var room: RoomDef = content.get_room(room_id)
	if room != null:
		_append(out, 0, room.surfaces, Vector2.ZERO, false)
	for e: EntityState in state.in_room(room_id):
		_collect(state, content, e, out, 0)
	return out


## The nearest surface under a point: its span contains p.x and it is at most `tolerance` above p
## (a pivot up to `tolerance` BELOW a surface top still lands on it). Lowest y wins, i.e. the first
## thing the item would hit when falling. `excluded` lists owner uids to ignore (the dragged subtree).
static func surface_below(list: Array[Surface], p: Vector2, tolerance: float, excluded: PackedInt64Array = PackedInt64Array()) -> Surface:
	var best: Surface = null
	for s: Surface in list:
		if s.owner_uid != 0 and excluded.has(s.owner_uid):
			continue
		if not s.spans(p.x) or s.a.y < p.y - tolerance:
			continue
		if best == null or s.a.y < best.a.y:
			best = s
	return best


static func _collect(state: WorldState, content: ContentRegistry, e: EntityState, out: Array[Surface], depth: int) -> void:
	if depth > MAX_DEPTH:
		return
	var def: EntityDef = content.get_def(e.def_id)
	if def == null:
		return
	var cap: SurfaceCap = content.get_cap(def, SurfaceCap) as SurfaceCap
	if cap != null:
		_append(out, e.uid, cap.segments, room_position(state, e.uid), e.flip)
	for child: EntityState in state.children_of(e.uid, SURFACE):
		_collect(state, content, child, out, depth + 1)


static func _append(out: Array[Surface], owner: int, segments: PackedVector2Array, origin: Vector2, flip: bool) -> void:
	for i: int in range(0, segments.size() - 1, 2):
		var a: Vector2 = segments[i]
		var b: Vector2 = segments[i + 1]
		if flip:
			a.x = -a.x
			b.x = -b.x
		out.append(Surface.make(owner, origin + a, origin + b))
