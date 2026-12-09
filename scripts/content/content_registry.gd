class_name ContentRegistry
extends RefCounted
## Indexes every def of a ContentIndex. Plain RefCounted: no autoload names, so tests build it from fixtures.
## Defs that fail validation are reported and NOT served; the valid ones stay available.

var _defs: Dictionary[StringName, EntityDef] = {}
var _rooms: Dictionary[StringName, RoomDef] = {}
var _cues: Array[FeedbackCueDef] = []
var _errors: PackedStringArray = PackedStringArray()


func load_index(index: ContentIndex) -> void:
	_defs.clear()
	_rooms.clear()
	_cues.clear()
	_errors = PackedStringArray()
	if index == null:
		_errors.append("content index is null")
		return
	_errors.append_array(_index_level_errors(index))
	for pack: PackManifest in index.packs:
		if pack == null:
			continue
		for set_index: int in pack.sets.size():
			var def_set: DefSet = pack.sets[set_index]
			if def_set == null:
				continue
			var where: String = "pack '%s' sets[%d]" % [pack.id, set_index]
			for def: ItemDef in def_set.items:
				_add_def(pack.id, def, where)
			for def: CharacterDef in def_set.characters:
				_add_def(pack.id, def, where)
			for room: RoomDef in def_set.rooms:
				_add_room(pack.id, room, where)
			for cue: FeedbackCueDef in def_set.cues:
				_add_cue(cue, where)


func get_def(id: StringName) -> EntityDef:
	return _defs.get(id)


func get_room(id: StringName) -> RoomDef:
	return _rooms.get(id)


func has_def(id: StringName) -> bool:
	return _defs.has(id)


func get_cap(def: EntityDef, cap_type: Script) -> Capability:
	if def == null:
		return null
	for cap: Capability in def.capabilities:
		if cap != null and is_instance_of(cap, cap_type):
			return cap
	return null


func def_ids() -> Array[StringName]:
	return _defs.keys()


func room_ids() -> Array[StringName]:
	return _rooms.keys()


func cues() -> Array[FeedbackCueDef]:
	return _cues


## Errors found while loading plus dangling references. Empty = OK.
func validate() -> PackedStringArray:
	var errors: PackedStringArray = _errors.duplicate()
	for room_id: StringName in _rooms:
		var room: RoomDef = _rooms[room_id]
		for entry: EntitySeed in room.seeds:
			if entry != null and not _defs.has(entry.def):
				errors.append("room '%s' seed '%s' references unknown def '%s'" % [room_id, entry.seed_id, entry.def])
		for exit: RoomExit in room.exits:
			if exit != null and not _rooms.has(exit.to):
				errors.append("room '%s' has an exit to unknown room '%s'" % [room_id, exit.to])
	return errors


func _index_level_errors(index: ContentIndex) -> PackedStringArray:
	var errors := PackedStringArray()
	var seen: Dictionary = {}
	for i: int in index.packs.size():
		var pack: PackManifest = index.packs[i]
		if pack == null:
			errors.append("packs[%d] is null" % i)
			continue
		if not ContentUtil.is_valid_pack_id(pack.id):
			errors.append("pack id '%s' must be lowercase letters, digits and underscores" % pack.id)
		if seen.has(pack.id):
			errors.append("duplicate pack id '%s'" % pack.id)
		seen[pack.id] = true
		for set_index: int in pack.sets.size():
			if pack.sets[set_index] == null:
				errors.append("pack '%s' sets[%d] is null" % [pack.id, set_index])
	return errors


func _add_def(pack_id: StringName, def: EntityDef, where: String) -> void:
	if def == null:
		_errors.append("%s: null def" % where)
		return
	var problems: PackedStringArray = def.validate()
	if not _check_prefix(pack_id, def.id, where, problems):
		return
	if not problems.is_empty():
		_errors.append_array(ContentUtil.prefixed(problems, "%s def '%s'" % [where, def.id]))
		return
	if _claimed(def.id, where):
		return
	_defs[def.id] = def


func _add_room(pack_id: StringName, room: RoomDef, where: String) -> void:
	if room == null:
		_errors.append("%s: null room" % where)
		return
	var problems: PackedStringArray = room.validate()
	if not _check_prefix(pack_id, room.id, where, problems):
		return
	if not problems.is_empty():
		_errors.append_array(ContentUtil.prefixed(problems, "%s room '%s'" % [where, room.id]))
		return
	if _claimed(room.id, where):
		return
	_rooms[room.id] = room


func _add_cue(cue: FeedbackCueDef, where: String) -> void:
	if cue == null:
		_errors.append("%s: null cue" % where)
		return
	var problems: PackedStringArray = cue.validate()
	if not problems.is_empty():
		_errors.append_array(ContentUtil.prefixed(problems, "%s cue '%s/%s'" % [where, cue.event, cue.material]))
		return
	for existing: FeedbackCueDef in _cues:
		if existing.event == cue.event and existing.material == cue.material:
			_errors.append("%s: duplicate cue for event '%s' material '%s'" % [where, cue.event, cue.material])
			return
	_cues.append(cue)


## A def's id prefix must equal the id of the pack that lists it. Appends to `problems` if it is invalid too.
func _check_prefix(pack_id: StringName, id: StringName, where: String, problems: PackedStringArray) -> bool:
	if ContentUtil.is_valid_id(id) and ContentUtil.pack_of(id) != pack_id:
		_errors.append("%s: id '%s' does not start with its pack id '%s:'" % [where, id, pack_id])
		return false
	if not ContentUtil.is_valid_id(id):
		_errors.append_array(ContentUtil.prefixed(problems, "%s '%s'" % [where, id]))
		return false
	return true


## Cross-pack duplicates cannot pass the prefix rule, so a repeated id is always inside one pack
## (or the same pack listed twice, which the index-level check also reports).
func _claimed(id: StringName, where: String) -> bool:
	if not (_defs.has(id) or _rooms.has(id)):
		return false
	_errors.append("%s: duplicate id '%s'" % [where, id])
	return true
