class_name WorldTestCase
extends TestCase
## Shared assertions for the world tests.


## The command must have failed with `reason`, emitted exactly one REJECTED event carrying it, and left
## the state byte-for-byte as it was when `before` was taken with rig.mark().
func assert_rejected(rig: WorldRig, before: String, result: Result, reason: StringName, label: String) -> void:
	assert_false(result.ok, "%s: should be rejected" % label)
	assert_eq(result.reason, reason, "%s: reason" % label)
	assert_rejection_event(rig, before, reason, label)


## For commands that return no Result (spawn, bring_to_front, set_flip, set_active_room, reset_room).
func assert_rejection_event(rig: WorldRig, before: String, reason: StringName, label: String) -> void:
	assert_eq(rig.events.size(), 1, "%s: exactly one event" % label)
	var ev: WorldEvent = rig.last(WorldEvent.Kind.REJECTED)
	assert_not_null(ev, "%s: REJECTED event" % label)
	if ev != null:
		assert_eq(ev.data.get("reason"), reason, "%s: event reason" % label)
	assert_eq(rig.state.fingerprint(), before, "%s: state must be unchanged" % label)


func assert_healthy(rig: WorldRig, label: String = "invariants") -> void:
	var problems: PackedStringArray = WorldInvariants.check(rig.state, rig.registry)
	assert_eq(problems.size(), 0, "%s: %s" % [label, "; ".join(problems)])
