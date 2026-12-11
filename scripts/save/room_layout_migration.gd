class_name RoomLayoutMigration
extends RefCounted
## Schema 1 -> 2 (T26): both rooms grew from 2560 to 7680 px, so every top-level entity gets a new position.
##  - Still at its old default seed position, in its home room: it moves to the new default of the same seed.
##  - Anything else (moved by the player, carried to the other room, unseeded): its x goes through the room's
##    piecewise-linear remap (RoomLayoutTables.ANCHORS), then it is pushed out of furniture and clamped.
##  - Children (on surfaces, in containers, held, seated, worn) store relative data and follow their parent.
## Works on the raw dictionary, touches only `pos`, and tolerates malformed rows (they are left alone for the
## codec to judge). The `room_layout` marker makes a second run a no-op even outside the schema chain.

const MARKER: String = "room_layout"
const VERSION: int = 2
const SAME_POS: float = 0.5


static func apply(d: Dictionary) -> Dictionary:
	if _int_of(d.get(MARKER)) >= VERSION:
		return d
	var rows: Variant = d.get("entities")
	if rows is Array:
		for row: Variant in (rows as Array):
			if row is Dictionary:
				_migrate_row(row as Dictionary)
	d[MARKER] = VERSION
	return d


static func _migrate_row(row: Dictionary) -> void:
	if _int_of(row.get("parent", 0)) != 0:
		return
	var room: StringName = StringName(str(row.get("room", "")))
	var pos: Variant = _pos_of(row.get("pos"))
	if not RoomLayoutTables.NEW.has(room) or pos == null:
		return
	var old: Vector2 = pos
	var seed_id: StringName = StringName(str(row.get("seed", "")))
	var at_default: bool = seed_id != &"" and StringName(str(row.get("seed_room", ""))) == room \
			and (RoomLayoutTables.OLD[room] as Dictionary).has(seed_id) \
			and ((RoomLayoutTables.OLD[room] as Dictionary)[seed_id] as Vector2).distance_to(old) <= SAME_POS
	var target: Vector2
	if at_default and (RoomLayoutTables.NEW[room] as Dictionary).has(seed_id):
		target = (RoomLayoutTables.NEW[room] as Dictionary)[seed_id]
	else:
		target = remap_position(room, old)
	row["pos"] = [target.x, target.y]


## Where a player-placed item of the old room ends up in the new one.
static func remap_position(room: StringName, old: Vector2) -> Vector2:
	var x: float = clampf(_map_x(room, old.x), RoomLayoutTables.EDGE_MARGIN, RoomLayoutTables.NEW_WIDTH - RoomLayoutTables.EDGE_MARGIN)
	for _i: int in 4:
		var moved: float = _push_out(room, x, old.y)
		if moved == x:
			return Vector2(x, old.y)
		x = clampf(moved, RoomLayoutTables.EDGE_MARGIN, RoomLayoutTables.NEW_WIDTH - RoomLayoutTables.EDGE_MARGIN)
	if _blocking(room, x, old.y) >= 0:
		x = float(RoomLayoutTables.OPEN_SPOT[room])
	return Vector2(x, old.y)


static func _map_x(room: StringName, x: float) -> float:
	var anchors: Array = RoomLayoutTables.ANCHORS[room]
	var first: Vector2 = anchors[0]
	var last: Vector2 = anchors[anchors.size() - 1]
	if x <= first.x:
		return first.y
	if x >= last.x:
		return last.y
	for i: int in range(1, anchors.size()):
		var a: Vector2 = anchors[i - 1]
		var b: Vector2 = anchors[i]
		if x <= b.x:
			return lerpf(a.y, b.y, (x - a.x) / (b.x - a.x))
	return last.y


## Index of the footprint containing (x, y), or -1.
static func _blocking(room: StringName, x: float, y: float) -> int:
	var list: Array = RoomLayoutTables.FOOTPRINTS[room]
	for i: int in list.size():
		var f: Array = list[i]
		var centre: float = ((RoomLayoutTables.NEW[room] as Dictionary)[f[0]] as Vector2).x
		var reach: float = float(f[1]) + RoomLayoutTables.CLEARANCE
		if y >= float(f[2]) and y <= float(f[3]) and absf(x - centre) < reach:
			return i
	return -1


static func _push_out(room: StringName, x: float, y: float) -> float:
	var i: int = _blocking(room, x, y)
	if i < 0:
		return x
	var f: Array = (RoomLayoutTables.FOOTPRINTS[room] as Array)[i]
	var centre: float = ((RoomLayoutTables.NEW[room] as Dictionary)[f[0]] as Vector2).x
	var reach: float = float(f[1]) + RoomLayoutTables.CLEARANCE
	return centre - reach if x < centre else centre + reach


## Whole JSON number as int, else 0 (the marker and `parent` are small whole numbers).
static func _int_of(v: Variant) -> int:
	if typeof(v) == TYPE_INT:
		return v
	if typeof(v) == TYPE_FLOAT and is_finite(v as float) and absf(v as float) < 1.0e15:
		return int(v as float)
	return 0


static func _pos_of(v: Variant) -> Variant:
	if not v is Array or (v as Array).size() != 2:
		return null
	var a: Variant = (v as Array)[0]
	var b: Variant = (v as Array)[1]
	if (typeof(a) != TYPE_FLOAT and typeof(a) != TYPE_INT) or (typeof(b) != TYPE_FLOAT and typeof(b) != TYPE_INT):
		return null
	var p := Vector2(float(a), float(b))
	return p if is_finite(p.x) and is_finite(p.y) else null
