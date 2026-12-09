extends WorldTestCase
## set_state, cycle_state, set_prop, restore_props and STATE_CHANGED events.


func test_set_state_stores_a_string_and_emits() -> void:
	var rig := WorldRig.new()
	var lamp: int = rig.spawn("t:lamp")
	rig.events.clear()
	assert_true(rig.commands.set_state(lamp, &"on").ok)
	assert_eq(rig.get_e(lamp).props["state"], "on")
	assert_eq(typeof(rig.get_e(lamp).props["state"]), TYPE_STRING, "JSON-safe String, not StringName")
	var ev: WorldEvent = rig.last(WorldEvent.Kind.STATE_CHANGED)
	assert_eq([ev.uid, ev.data["key"], ev.data["from"], ev.data["value"]], [lamp, "state", "off", "on"])
	rig.events.clear()
	assert_true(rig.commands.set_state(lamp, &"on").ok)
	assert_eq(rig.events.size(), 0, "no change, no event")
	assert_healthy(rig)


func test_set_state_rejections() -> void:
	var rig := WorldRig.new()
	var lamp: int = rig.spawn("t:lamp")
	var ball: int = rig.spawn("t:ball")
	var before: String = rig.mark()
	assert_rejected(rig, before, rig.commands.set_state(lamp, &"broken"), &"bad_value", "unknown state id")
	before = rig.mark()
	assert_rejected(rig, before, rig.commands.set_state(ball, &"on"), &"not_stateful", "no StatefulCap")
	before = rig.mark()
	assert_rejected(rig, before, rig.commands.set_state(404, &"on"), &"unknown_entity", "unknown uid")


func test_cycle_state_follows_declared_order_and_wraps() -> void:
	var rig := WorldRig.new()
	var lamp: int = rig.spawn("t:lamp")
	var seen: Array[String] = []
	for i: int in 4:
		assert_true(rig.commands.cycle_state(lamp).ok)
		seen.append(rig.get_e(lamp).props["state"])
	assert_eq(seen, ["on", "dim", "off", "on"], "default is the first state, so the first cycle gives the second")
	assert_eq(rig.count(WorldEvent.Kind.STATE_CHANGED), 4)
	assert_healthy(rig)


func test_cycle_state_rejections() -> void:
	var rig := WorldRig.new()
	var ball: int = rig.spawn("t:ball")
	var before: String = rig.mark()
	assert_rejected(rig, before, rig.commands.cycle_state(ball), &"not_stateful", "no StatefulCap")
	before = rig.mark()
	assert_rejected(rig, before, rig.commands.cycle_state(404), &"unknown_entity", "unknown uid")


func test_seeded_state_prop_is_respected_by_cycle() -> void:
	var rig := WorldRig.new()
	var lamp: int = rig.spawn("t:lamp", Vector2.ZERO, WorldRig.DEN, {"state": &"dim"})
	assert_eq(rig.get_e(lamp).props["state"], "dim")
	rig.commands.cycle_state(lamp)
	assert_eq(rig.get_e(lamp).props["state"], "off")


func test_set_prop_stores_a_deep_copy_and_emits() -> void:
	var rig := WorldRig.new()
	var ball: int = rig.spawn("t:ball")
	var value: Array = [1, "two", {"k": 3.5}]
	rig.events.clear()
	assert_true(rig.commands.set_prop(ball, "note", value).ok)
	value.append(9)
	assert_eq((rig.get_e(ball).props["note"] as Array).size(), 3, "no aliasing")
	var ev: WorldEvent = rig.last(WorldEvent.Kind.STATE_CHANGED)
	assert_eq([ev.data["key"], ev.uid], ["note", ball])
	assert_healthy(rig)


func test_set_prop_rejects_values_that_json_cannot_hold() -> void:
	var rig := WorldRig.new()
	var ball: int = rig.spawn("t:ball")
	var bad_values: Array[Variant] = [Vector2.ONE, Color.RED, null, NAN, INF, [1, Vector2.ZERO], {"k": RefCounted.new()}, {1: "int key"}, rig.get_e(ball)]
	for value: Variant in bad_values:
		var before: String = rig.mark()
		assert_rejected(rig, before, rig.commands.set_prop(ball, "x", value), &"bad_value", "value %s" % str(value))
	var before: String = rig.mark()
	assert_rejected(rig, before, rig.commands.set_prop(ball, "", 1), &"bad_value", "empty key")
	before = rig.mark()
	assert_rejected(rig, before, rig.commands.set_prop(404, "x", 1), &"unknown_entity", "unknown uid")


func test_set_prop_state_key_is_validated_like_set_state() -> void:
	var rig := WorldRig.new()
	var lamp: int = rig.spawn("t:lamp")
	var ball: int = rig.spawn("t:ball")
	assert_true(rig.commands.set_prop(lamp, "state", "dim").ok)
	assert_eq(rig.get_e(lamp).props["state"], "dim")
	var before: String = rig.mark()
	assert_rejected(rig, before, rig.commands.set_prop(lamp, "state", "nope"), &"bad_value", "invalid state id")
	before = rig.mark()
	assert_rejected(rig, before, rig.commands.set_prop(lamp, "state", 3), &"bad_value", "state must be a string")
	before = rig.mark()
	assert_rejected(rig, before, rig.commands.set_prop(ball, "state", "on"), &"not_stateful", "non-stateful")
	assert_healthy(rig)


func test_restore_props_replaces_everything_or_nothing() -> void:
	var rig := WorldRig.new()
	var lamp: int = rig.spawn("t:lamp", Vector2.ZERO, WorldRig.DEN, {"a": 1})
	assert_true(rig.commands.restore_props(lamp, {"state": "dim"}).ok)
	assert_eq(rig.get_e(lamp).props, {"state": "dim"})
	var before: String = rig.mark()
	assert_rejected(rig, before, rig.commands.restore_props(lamp, {"state": "nope"}), &"bad_value", "bad state")
	before = rig.mark()
	assert_rejected(rig, before, rig.commands.restore_props(lamp, {"v": Vector2.ONE}), &"bad_value", "non-JSON")
	before = rig.mark()
	assert_rejected(rig, before, rig.commands.restore_props(404, {}), &"unknown_entity", "unknown uid")
