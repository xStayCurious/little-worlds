class_name WorldSeeder
extends RefCounted
## Room seeding for WorldCommands (set_active_room and reset_room). Short-lived: WorldCommands creates
## one per call, so there is no reference cycle. It only mutates through WorldCommands' public methods.
##
## An entity remembers its `seed_id` but not the room it came from, so a seeded entity is recognised by
## (seed_id, def_id). One that lives in another room counts as a visitor of that room, not as a seed
## of it, unless that room has no seed with the same id and def (then it is "away from home").

var _c: WorldCommands


func _init(commands: WorldCommands) -> void:
	_c = commands


## Spawns every seed of the room whose "room/seed" key is unseen, parents first, and records the keys.
func activate(room_id: StringName) -> void:
	var made: Dictionary = {}
	var by_id: Dictionary = _by_id(room_id)
	for s: EntitySeed in _ordered(room_id):
		var uid: int = _place(room_id, s, made, by_id, false) if not _c.state.seeded.has(_key(room_id, s.seed_id)) else 0
		if uid != 0:
			made[s.seed_id] = uid
			_c.state.seeded.append(_key(room_id, s.seed_id))


## Removes the room's seeded entities and spawns the seeds again. Characters, and seeded entities that
## currently live in another room, are recalled to their seed instead of duplicated. Visitors are
## untouched; those that rested on or in a removed seeded entity fall to the floor.
func reset(room_id: StringName) -> void:
	var by_id: Dictionary = _by_id(room_id)
	var victims: Array[EntityState] = []
	for e: EntityState in _c.state.entities.values():
		var s: EntitySeed = by_id.get(e.seed_id) as EntitySeed
		if e.room_id == room_id and s != null and s.def == e.def_id and not WorldRules.is_character(_c.content, e.def_id):
			victims.append(e)
	victims.sort_custom(func(a: EntityState, b: EntityState) -> bool: return _depth(a) > _depth(b))
	for e: EntityState in victims:
		if _c.state.get_entity(e.uid) != null:
			_c.despawn(e.uid)
	var made: Dictionary = {}
	for s: EntitySeed in _ordered(room_id):
		var uid: int = _place(room_id, s, made, by_id, true)
		if uid != 0:
			made[s.seed_id] = uid
			var key: StringName = _key(room_id, s.seed_id)
			if not _c.state.seeded.has(key):
				_c.state.seeded.append(key)


func _place(room_id: StringName, s: EntitySeed, made: Dictionary, by_id: Dictionary, recall: bool) -> int:
	var parent_uid: int = 0
	if s.parent_seed != &"":
		parent_uid = int(made.get(s.parent_seed, 0))
		if parent_uid == 0:
			var parent_seed: EntitySeed = by_id.get(s.parent_seed) as EntitySeed
			var found: EntityState = _find(room_id, parent_seed) if parent_seed != null else null
			parent_uid = found.uid if found != null else 0
		if parent_uid == 0:
			return 0
	var existing: EntityState = _find(room_id, s)
	if existing != null:
		if recall:
			_recall(existing, room_id, s)
			_seat(existing.uid, parent_uid, s)
		return existing.uid
	var uid: int = _c.spawn_seeded(s.def, room_id, s.pos, s.props, s.seed_id)
	if uid != 0 and parent_uid != 0 and not _seat(uid, parent_uid, s):
		_c.despawn(uid)
		return 0
	return uid


func _seat(uid: int, parent_uid: int, s: EntitySeed) -> bool:
	return parent_uid == 0 or _c.attach_authored(uid, parent_uid, s.slot, s.pos).ok


func _recall(e: EntityState, room_id: StringName, s: EntitySeed) -> void:
	if e.parent_uid != 0:
		_c.detach_authored(e.uid, s.pos)
	if e.room_id != room_id:
		_c.move_to_room(e.uid, room_id, s.pos)
	else:
		_c.move(e.uid, s.pos)
	_c.set_flip(e.uid, false)
	_c.restore_props(e.uid, s.props)


## The existing entity for a seed: any entity of the def for a character (unique per def_id),
## otherwise one with the same (seed_id, def_id), preferring this room.
func _find(room_id: StringName, s: EntitySeed) -> EntityState:
	var away: EntityState = null
	var is_char: bool = WorldRules.is_character(_c.content, s.def)
	for e: EntityState in _c.state.entities.values():
		if e.def_id != s.def or (not is_char and e.seed_id != s.seed_id):
			continue
		if e.room_id == room_id:
			return e
		if away == null and (is_char or not _is_home_elsewhere(e)):
			away = e
	return away


func _is_home_elsewhere(e: EntityState) -> bool:
	var room: RoomDef = _c.content.get_room(e.room_id)
	if room == null:
		return false
	for s: EntitySeed in room.seeds:
		if s != null and s.seed_id == e.seed_id and s.def == e.def_id:
			return true
	return false


func _by_id(room_id: StringName) -> Dictionary:
	var out: Dictionary = {}
	for s: EntitySeed in _c.content.get_room(room_id).seeds:
		if s != null:
			out[s.seed_id] = s
	return out


## Seeds with every parent before its children; seeds with a missing or cyclic parent are dropped.
func _ordered(room_id: StringName) -> Array[EntitySeed]:
	var out: Array[EntitySeed] = []
	var placed: Dictionary = {}
	var pending: Array[EntitySeed] = []
	for s: EntitySeed in _c.content.get_room(room_id).seeds:
		if s != null:
			pending.append(s)
	var progress: bool = true
	while progress and not pending.is_empty():
		progress = false
		var rest: Array[EntitySeed] = []
		for s: EntitySeed in pending:
			if s.parent_seed == &"" or placed.has(s.parent_seed):
				out.append(s)
				placed[s.seed_id] = true
				progress = true
			else:
				rest.append(s)
		pending = rest
	return out


func _depth(e: EntityState) -> int:
	var n: int = 0
	var cur: EntityState = e
	while cur != null and cur.parent_uid != 0 and n < _c.state.entities.size():
		cur = _c.state.get_entity(cur.parent_uid)
		n += 1
	return n


static func _key(room_id: StringName, seed_id: StringName) -> StringName:
	return StringName("%s/%s" % [room_id, seed_id])
