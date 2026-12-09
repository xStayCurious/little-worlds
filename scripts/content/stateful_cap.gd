class_name StatefulCap
extends Capability

## First = default.
@export var states: Array[StateSpec]
@export var tap_cycles: bool = true


func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if states.is_empty():
		errors.append("StatefulCap.states is empty")
	var seen: Dictionary = {}
	for i: int in states.size():
		var state: StateSpec = states[i]
		if state == null:
			errors.append("StatefulCap.states[%d] is null" % i)
			continue
		errors.append_array(ContentUtil.prefixed(state.validate(), "states[%d]" % i))
		if seen.has(state.id):
			errors.append("StatefulCap.states has duplicate id '%s'" % state.id)
		seen[state.id] = true
	return errors
