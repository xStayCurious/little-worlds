class_name Result
extends RefCounted
## Outcome of a WorldCommands call. `reason` is set only when `ok` is false.
## Reasons: capacity tag occupied cycle unknown_def not_draggable living span bad_slot not_character (C3),
## plus unknown_entity, unknown_room, bad_value and not_stateful (added by T04, see HANDOFF).

var ok: bool = true
var reason: StringName = &""
## Uids pushed out by a swap. Each is already detached to the floor.
var displaced: Array[int] = []


static func success() -> Result:
	return Result.new()


static func fail(why: StringName) -> Result:
	var r := Result.new()
	r.ok = false
	r.reason = why
	return r
