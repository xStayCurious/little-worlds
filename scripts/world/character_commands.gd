class_name CharacterCommands
extends RefCounted
## Character transport (T25). Short-lived: WorldCommands creates one per call. A character keeps its uid, so
## clothing, held items and everything else attached to it travel with it and nothing is ever duplicated.

var _c: WorldCommands


func _init(commands: WorldCommands) -> void:
	_c = commands


## Brings the exact character `uid` to `pos` in `room_id`: detaches it first when it is seated, lying or otherwise
## parented, then moves it across rooms. Everything is validated before anything changes, so a rejection leaves the
## world untouched.
func summon(uid: int, room_id: StringName, pos: Vector2) -> Result:
	var e: EntityState = _c.state.get_entity(uid)
	if e == null:
		return _c.reject(&"summon_character", uid, &"unknown_entity")
	if not WorldRules.is_character(_c.content, e.def_id):
		return _c.reject(&"summon_character", uid, &"not_character")
	if room_id == &"" or not WorldRules.finite(pos):
		return _c.reject(&"summon_character", uid, &"bad_value")
	if _c.content.get_room(room_id) == null:
		return _c.reject(&"summon_character", uid, &"unknown_room", {"to_room": room_id})
	if e.parent_uid != 0:
		var freed: Result = _c.detach_authored(uid, pos)
		if not freed.ok:
			return freed
	return _c.move_to_room(uid, room_id, pos)
