class_name WorldProps
extends RefCounted
## The props and state commands of WorldCommands, split out for size. Short-lived (one per call), so
## there is no reference cycle; it mutates only through the commands object it is given.

var _c: WorldCommands


func _init(commands: WorldCommands) -> void:
	_c = commands


func set_state(uid: int, state_id: StringName) -> Result:
	var e: EntityState = _c.state.get_entity(uid)
	if e == null:
		return _c.reject(&"set_state", uid, &"unknown_entity")
	var ids: Array[String] = WorldRules.state_ids(_c.content, e.def_id)
	if ids.is_empty():
		return _c.reject(&"set_state", uid, &"not_stateful")
	if not String(state_id) in ids:
		return _c.reject(&"set_state", uid, &"bad_value", {"value": String(state_id)})
	_store_state(e, String(state_id), ids)
	return Result.success()


func cycle_state(uid: int) -> Result:
	var e: EntityState = _c.state.get_entity(uid)
	if e == null:
		return _c.reject(&"cycle_state", uid, &"unknown_entity")
	var ids: Array[String] = WorldRules.state_ids(_c.content, e.def_id)
	if ids.is_empty():
		return _c.reject(&"cycle_state", uid, &"not_stateful")
	var at: int = maxi(ids.find(_current_state(e, ids)), 0)
	_store_state(e, ids[(at + 1) % ids.size()], ids)
	return Result.success()


func set_prop(uid: int, key: String, value: Variant) -> Result:
	var e: EntityState = _c.state.get_entity(uid)
	if e == null:
		return _c.reject(&"set_prop", uid, &"unknown_entity")
	if key == "state" and (value is String or value is StringName):
		return set_state(uid, StringName(String(value)))
	if key == "" or key == "state" or not WorldRules.is_json_safe(value):
		return _c.reject(&"set_prop", uid, &"bad_value", {"key": key})
	var old: Variant = e.props.get(key)
	e.props[key] = WorldRules.copy_value(value)
	_c.emit_event(WorldEvent.Kind.STATE_CHANGED, uid, {"key": key, "from": old, "value": e.props[key]})
	return Result.success()


func restore_props(uid: int, props: Dictionary) -> Result:
	var e: EntityState = _c.state.get_entity(uid)
	if e == null:
		return _c.reject(&"restore_props", uid, &"unknown_entity")
	var clean: Dictionary = WorldRules.clean_props(props)
	var bad_state: bool = clean.has("state") and not String(clean["state"]) in WorldRules.state_ids(_c.content, e.def_id)
	if not WorldRules.is_json_safe(props) or bad_state:
		return _c.reject(&"restore_props", uid, &"bad_value")
	e.props = clean
	_c.emit_event(WorldEvent.Kind.STATE_CHANGED, uid, {"key": "*", "value": clean.duplicate(true)})
	return Result.success()


func _current_state(e: EntityState, ids: Array[String]) -> String:
	var current: String = String(e.props.get("state", ""))
	return current if current in ids else ids[0]


func _store_state(e: EntityState, new_state: String, ids: Array[String]) -> void:
	var old: String = _current_state(e, ids)
	if new_state == old and e.props.has("state"):
		return
	e.props["state"] = new_state
	_c.emit_event(WorldEvent.Kind.STATE_CHANGED, e.uid, {"key": "state", "from": old, "value": new_state})
