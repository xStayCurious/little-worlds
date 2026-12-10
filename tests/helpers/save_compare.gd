class_name SaveCompare
extends RefCounted
## Structural equality of two WorldStates for round-trip tests. Numbers inside props and extra are
## normalised first (JSON cannot tell 3 from 3.0), everything else must match exactly, including the
## float32 bits of every position.


## "" when equal, else the first difference.
static func diff(a: WorldState, b: WorldState) -> String:
	if a.next_uid != b.next_uid:
		return "next_uid %d != %d" % [a.next_uid, b.next_uid]
	if a.active_room != b.active_room:
		return "active_room %s != %s" % [a.active_room, b.active_room]
	if a.seeded != b.seeded:
		return "seeded %s != %s" % [str(a.seeded), str(b.seeded)]
	if canon(a.extra) != canon(b.extra):
		return "extra %s != %s" % [canon(a.extra), canon(b.extra)]
	var ua: Array = a.entities.keys()
	var ub: Array = b.entities.keys()
	ua.sort()
	ub.sort()
	if ua != ub:
		return "uids %s != %s" % [str(ua), str(ub)]
	for uid: int in ua:
		var d: String = entity_diff(a.entities[uid] as EntityState, b.entities[uid] as EntityState)
		if d != "":
			return "uid %d: %s" % [uid, d]
	return ""


static func entity_diff(x: EntityState, y: EntityState) -> String:
	for field: String in ["uid", "def_id", "seed_id", "seed_room", "room_id", "parent_uid", "slot", "z", "flip"]:
		if x.get(field) != y.get(field) or typeof(x.get(field)) != typeof(y.get(field)):
			return "%s %s != %s" % [field, str(x.get(field)), str(y.get(field))]
	if x.pos != y.pos:
		return "pos %s != %s" % [str(x.pos), str(y.pos)]
	if canon(x.props) != canon(y.props):
		return "props %s != %s" % [canon(x.props), canon(y.props)]
	return ""


## Key-sorted JSON of the number-normalised value.
static func canon(v: Variant) -> String:
	return JSON.stringify(_plain(SaveCodec.normalize_numbers(v)), "", true)


static func _plain(v: Variant) -> Variant:
	match typeof(v):
		TYPE_STRING_NAME:
			return String(v)
		TYPE_ARRAY:
			var arr: Array = []
			for x: Variant in (v as Array):
				arr.append(_plain(x))
			return arr
		TYPE_DICTIONARY:
			var dict: Dictionary = {}
			for k: Variant in (v as Dictionary):
				dict[String(k)] = _plain((v as Dictionary)[k])
			return dict
	return v
