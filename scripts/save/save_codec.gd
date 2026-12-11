class_name SaveCodec
extends RefCounted
## WorldState <-> save dictionary (CONTRACTS C4). Pure: no files, no autoloads.
## decode is strict about types (a wrong-typed field makes the whole file invalid, so the loader falls
## back to .bak) and lenient about meaning (duplicate uids are dropped here, everything else is left to
## `repair`). JSON reads every number back as a float, so integers are converted explicitly; integral
## numbers inside `props` come back as int (the only ambiguity JSON leaves, documented in C4).

const SCHEMA: int = 2
const KNOWN_KEYS: Array[String] = ["schema", "game_version", "saved_at", "next_uid", "active_room", "seeded", "entities"]
const MAX_EXACT_INT: int = 9007199254740991


## Outcome of decode_full. `state` is null when the file is unusable; `newer` marks a schema above SCHEMA.
class Decoded:
	extends RefCounted
	var state: WorldState = null
	var error: String = ""
	var newer: bool = false
	var saved_at: int = 0
	## The file's schema when it had to be migrated on the way in, else 0.
	var migrated_from: int = 0
	var notes: Array[String] = []


static func encode(s: WorldState, saved_at: int = -1) -> Dictionary:
	var out: Dictionary = {}
	for key: Variant in s.extra:
		if not String(key) in KNOWN_KEYS:
			out[String(key)] = _copy_json(s.extra[key])
	out["schema"] = SCHEMA
	out["game_version"] = str(ProjectSettings.get_setting("application/config/version", "0.0.1"))
	out["saved_at"] = saved_at if saved_at >= 0 else int(Time.get_unix_time_from_system())
	out["next_uid"] = s.next_uid
	out["active_room"] = String(s.active_room)
	var seeded: Array = []
	for key: StringName in s.seeded:
		seeded.append(String(key))
	out["seeded"] = seeded
	var uids: Array = s.entities.keys()
	uids.sort()
	var rows: Array = []
	for uid: int in uids:
		rows.append(_encode_entity(s.entities[uid] as EntityState))
	out["entities"] = rows
	return out


## JSON text for a state, or "" when something in it cannot be written (a non-finite number: Godot
## would silently turn NaN into null and INF into 1e99999).
static func to_text(s: WorldState, saved_at: int = -1) -> String:
	var d: Dictionary = encode(s, saved_at)
	if not WorldRules.is_json_safe(d) or s.next_uid < 1 or s.next_uid > MAX_EXACT_INT:
		return ""
	for row: Dictionary in d["entities"]:
		var uid: int = int(row["uid"])
		if uid < 1 or uid >= MAX_EXACT_INT:
			return ""
	return JSON.stringify(d)


## Parsed dictionary, or null when the text is not a JSON object. Uses a JSON instance because
## JSON.parse_string logs an engine error on bad input.
static func parse_text(text: String) -> Variant:
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary:
		return null
	return json.data


static func decode(d: Dictionary, migrations: SaveMigrations = null) -> WorldState:
	return decode_full(d, migrations).state


static func decode_full(d: Dictionary, migrations: SaveMigrations = null) -> Decoded:
	var out := Decoded.new()
	var schema: Variant = to_int(d.get("schema"))
	if schema == null:
		out.error = "missing or invalid schema"
		return out
	if int(schema) > SCHEMA:
		out.error = "schema %d is newer than this build supports (%d)" % [int(schema), SCHEMA]
		out.newer = true
		return out
	var data: Dictionary = d
	if int(schema) < SCHEMA:
		var chain: SaveMigrations = migrations if migrations != null else SaveMigrations.new()
		var migrated: Dictionary = chain.migrate(d, int(schema), SCHEMA)
		if not bool(migrated["ok"]):
			out.error = String(migrated["error"])
			return out
		data = migrated["data"]
		out.migrated_from = int(schema)
		out.notes.append("migrated schema %d -> %d" % [int(schema), SCHEMA])
	out.error = _fill(out, data)
	if out.error != "":
		out.state = null
	return out


## Typed conversion into out.state. Returns "" on success, else the reason the file is unusable.
static func _fill(out: Decoded, d: Dictionary) -> String:
	var s := WorldState.new()
	var next_uid: Variant = to_int(d.get("next_uid"))
	if next_uid == null:
		return "next_uid missing or invalid"
	s.next_uid = int(next_uid)
	var room: Variant = to_name(d.get("active_room"))
	if room == null:
		return "active_room missing or invalid"
	s.active_room = room
	if not d.get("seeded") is Array:
		return "seeded missing or not an array"
	var seeded: Array[StringName] = []
	for item: Variant in (d["seeded"] as Array):
		var key: Variant = to_name(item)
		if key == null:
			return "seeded holds a non-string"
		seeded.append(key)
	s.seeded.assign(seeded)
	if d.has("saved_at"):
		var saved: Variant = to_int(d["saved_at"])
		if saved == null:
			return "saved_at is not a number"
		out.saved_at = int(saved)
	if not d.get("entities") is Array:
		return "entities missing or not an array"
	for row: Variant in (d["entities"] as Array):
		var e: EntityState = _decode_entity(row)
		if e == null:
			return "entity %s is malformed" % str(row).substr(0, 80)
		if s.entities.has(e.uid):
			out.notes.append("dropped duplicate uid %d (%s)" % [e.uid, e.def_id])
			continue
		s.entities[e.uid] = e
	for key: Variant in d:
		if String(key) in KNOWN_KEYS:
			continue
		if not WorldRules.is_json_safe(d[key]):
			return "unknown key '%s' holds non-JSON data" % str(key)
		s.extra[String(key)] = _copy_json(d[key])
	out.state = s
	return ""


static func _encode_entity(e: EntityState) -> Dictionary:
	return {
		"uid": e.uid, "def": String(e.def_id), "seed": String(e.seed_id), "seed_room": String(e.seed_room),
		"room": String(e.room_id), "parent": e.parent_uid, "slot": String(e.slot), "pos": [e.pos.x, e.pos.y],
		"z": e.z, "flip": e.flip, "props": WorldRules.clean_props(e.props),
	}


static func _decode_entity(row: Variant) -> EntityState:
	if not row is Dictionary:
		return null
	var r: Dictionary = row
	var e := EntityState.new()
	var uid: Variant = to_int(r.get("uid"))
	var parent: Variant = to_int(r.get("parent", 0))
	var z: Variant = to_int(r.get("z", 0))
	var def: Variant = to_name(r.get("def"))
	var room: Variant = to_name(r.get("room"))
	var seed_id: Variant = to_name(r.get("seed", ""))
	var seed_room: Variant = to_name(r.get("seed_room", ""))
	var slot: Variant = to_name(r.get("slot", ""))
	if uid == null or int(uid) < 1 or int(uid) >= MAX_EXACT_INT or parent == null or int(parent) < 0 or z == null:
		return null
	if def == null or def == &"" or room == null or seed_id == null or seed_room == null or slot == null:
		return null
	var flip: Variant = r.get("flip", false)
	var props: Variant = r.get("props", {})
	var pos: Variant = r.get("pos")
	if typeof(flip) != TYPE_BOOL or not props is Dictionary or not pos is Array or (pos as Array).size() != 2:
		return null
	var x: Variant = to_float((pos as Array)[0])
	var y: Variant = to_float((pos as Array)[1])
	if x == null or y == null or not WorldRules.is_json_safe(props):
		return null
	e.uid = int(uid)
	e.parent_uid = int(parent)
	e.z = int(z)
	e.def_id = def
	e.room_id = room
	e.seed_id = seed_id
	e.seed_room = seed_room
	e.slot = slot
	e.flip = bool(flip)
	e.pos = Vector2(float(x), float(y))
	if not WorldRules.finite(e.pos):
		return null
	e.props = normalize_numbers(WorldRules.clean_props(props as Dictionary)) as Dictionary
	return e


## int from a JSON number (float or int, finite, whole, exactly representable), else null.
static func to_int(v: Variant) -> Variant:
	if typeof(v) == TYPE_INT:
		return v if v >= -MAX_EXACT_INT and v <= MAX_EXACT_INT else null
	if typeof(v) == TYPE_FLOAT:
		var f: float = v
		if is_finite(f) and f == floorf(f) and absf(f) <= MAX_EXACT_INT:
			return int(f)
	return null


static func to_float(v: Variant) -> Variant:
	if typeof(v) == TYPE_FLOAT and is_finite(v as float):
		return v
	if typeof(v) == TYPE_INT:
		return float(v as int)
	return null


static func to_name(v: Variant) -> Variant:
	if typeof(v) == TYPE_STRING or typeof(v) == TYPE_STRING_NAME:
		return StringName(v as String)
	return null


## Integral floats become ints, recursively (JSON cannot tell 3 from 3.0). Used for props and by tests.
static func normalize_numbers(v: Variant) -> Variant:
	match typeof(v):
		TYPE_FLOAT:
			var n: Variant = to_int(v)
			return n if n != null else v
		TYPE_ARRAY:
			var arr: Array = []
			for x: Variant in (v as Array):
				arr.append(normalize_numbers(x))
			return arr
		TYPE_DICTIONARY:
			var dict: Dictionary = {}
			for k: Variant in (v as Dictionary):
				dict[k] = normalize_numbers((v as Dictionary)[k])
			return dict
	return v


static func _copy_json(v: Variant) -> Variant:
	return WorldRules.copy_value(v)


static func repair(s: WorldState, content: ContentRegistry) -> PackedStringArray:
	return SaveRepair.run(s, content)
