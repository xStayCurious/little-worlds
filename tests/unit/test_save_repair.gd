extends SaveTestCase
## SaveCodec.repair: each drift case ends with a clean WorldInvariants.check (CONTRACTS C4).

var rig: WorldRig = WorldRig.new()
var s: WorldState = WorldState.new()


func _mk(uid: int, def: String, parent: int = 0, slot: StringName = &"", pos: Vector2 = Vector2.ZERO, z: int = 0, room: StringName = WorldRig.DEN) -> EntityState:
	var e := EntityState.new()
	e.uid = uid
	e.def_id = StringName(def)
	e.room_id = room
	e.parent_uid = parent
	e.slot = slot
	e.pos = pos
	e.z = z
	s.entities[uid] = e
	s.next_uid = maxi(s.next_uid, uid + 1)
	return e


## Repairs, asserts a clean check, and that a second repair finds nothing left to do.
func _repair() -> PackedStringArray:
	var report: PackedStringArray = SaveCodec.repair(s, rig.registry)
	var problems: PackedStringArray = WorldInvariants.check(s, rig.registry, false)
	assert_eq(problems.size(), 0, "after repair: " + "; ".join(problems))
	assert_eq(SaveCodec.repair(s, rig.registry).size(), 0, "repair is idempotent")
	return report


func test_a_healthy_state_is_left_alone() -> void:
	var rich: WorldRig = rich_rig()
	var before: String = rich.state.fingerprint()
	assert_eq(SaveCodec.repair(rich.state, rich.registry).size(), 0)
	assert_eq(rich.state.fingerprint(), before)


func test_invalid_slot_detaches_to_the_parents_room_position() -> void:
	_mk(1, "t:kid", 0, &"", Vector2(500, 600))
	_mk(2, "t:ball", 1, &"head")
	_mk(3, "t:chest", 0, &"", Vector2(900, 700), 1)
	_mk(4, "t:ball", 3, &"surface", Vector2(0, 0))
	var report: PackedStringArray = _repair()
	assert_eq(report.size(), 2)
	assert_eq(s.get_entity(2).parent_uid, 0)
	assert_eq(s.get_entity(2).pos, Vector2(500, 600))
	assert_eq(s.get_entity(4).pos, Vector2(900, 700))
	assert_eq(s.get_entity(4).slot, &"")


func test_capacity_overflow_keeps_the_lowest_in_the_stack() -> void:
	_mk(1, "t:chest", 0, &"", Vector2(900, 700))
	_mk(2, "t:ball", 1, &"contents", Vector2.ZERO, 0)
	_mk(3, "t:ball", 1, &"contents", Vector2.ZERO, 1)
	_mk(4, "t:ball", 1, &"contents", Vector2.ZERO, 2)
	_repair()
	assert_eq(s.children_of(1, &"contents").size(), 2)
	assert_eq(s.get_entity(2).parent_uid, 1)
	assert_eq(s.get_entity(3).parent_uid, 1)
	assert_eq(s.get_entity(4).parent_uid, 0, "the top one fell out")
	assert_eq(s.get_entity(4).pos, Vector2(900, 700))


func test_tag_violation_in_a_container_detaches() -> void:
	_mk(1, "t:bag", 0, &"", Vector2(10, 20))
	_mk(2, "t:book", 1, &"contents")
	_repair()
	assert_eq(s.get_entity(2).parent_uid, 0)


func test_orphan_parent_detaches_children_but_keeps_the_orphan() -> void:
	_mk(1, "gone:box", 0, &"", Vector2(333, 444), 0)
	_mk(2, "t:ball", 1, &"contents")
	_mk(3, "gone:inner", 1, &"contents", Vector2(1, 1), 1)
	var report: PackedStringArray = _repair()
	assert_eq(report.size(), 1)
	assert_not_null(s.get_entity(1), "orphan kept")
	assert_eq(s.get_entity(2).parent_uid, 0)
	assert_eq(s.get_entity(2).pos, Vector2(333, 444))
	assert_eq(s.get_entity(3).parent_uid, 1, "an orphan child of an orphan is left alone")


func test_child_of_a_surface_child_of_an_orphan_lands_at_the_room_position() -> void:
	_mk(1, "gone:box", 0, &"", Vector2(100, 200))
	_mk(2, "t:table", 1, &"surface", Vector2(7, -3))
	_mk(3, "t:ball", 2, &"surface", Vector2(-60, -200))
	_repair()
	assert_eq(s.get_entity(2).parent_uid, 0)
	assert_eq(s.get_entity(2).pos, Vector2(100, 200))
	assert_eq(s.get_entity(3).parent_uid, 2, "a valid placement below stays")


func test_bad_next_uid_is_raised_never_lowered() -> void:
	_mk(5, "t:ball")
	_mk(9, "t:ball", 0, &"", Vector2.ZERO, 1)
	s.next_uid = 1
	var report: PackedStringArray = _repair()
	assert_eq(s.next_uid, 10)
	assert_eq(report.size(), 1)
	s.next_uid = 0
	SaveCodec.repair(s, rig.registry)
	assert_eq(s.next_uid, 10)
	s.next_uid = 50
	assert_eq(SaveCodec.repair(s, rig.registry).size(), 0)
	assert_eq(s.next_uid, 50, "ids are never reused, so a larger next_uid stays")


func test_next_uid_of_an_empty_world_is_at_least_one() -> void:
	s.next_uid = -4
	_repair()
	assert_eq(s.next_uid, 1)


func test_duplicate_and_mis_keyed_entities_are_dropped_or_rekeyed() -> void:
	var a: EntityState = _mk(1, "t:ball")
	var dup: EntityState = EntityState.new()
	dup.uid = 1
	dup.def_id = &"t:block"
	dup.room_id = WorldRig.DEN
	s.entities[7] = dup
	_mk(2, "t:ball", 0, &"", Vector2.ZERO, 1)
	var stray: EntityState = EntityState.new()
	stray.uid = 3
	stray.def_id = &"t:ball"
	stray.room_id = WorldRig.DEN
	stray.z = 2
	s.entities[40] = stray
	s.next_uid = 4
	var report: PackedStringArray = _repair()
	assert_eq(report.size(), 2, "; ".join(report))
	assert_true(s.entities[1] == a, "the first holder keeps the uid")
	assert_false(s.entities.has(7) or s.entities.has(40))
	assert_not_null(s.get_entity(3))


func test_duplicate_sibling_z_is_renumbered_in_order() -> void:
	_mk(1, "t:chest", 0, &"", Vector2.ZERO, 0)
	_mk(2, "t:ball", 1, &"contents", Vector2.ZERO, 4)
	_mk(3, "t:ball", 1, &"contents", Vector2.ZERO, 4)
	_mk(4, "t:ball", 0, &"", Vector2.ZERO, 0)
	_mk(5, "t:ball", 0, &"", Vector2.ZERO, 0)
	_repair()
	assert_eq(s.get_entity(2).z, 0)
	assert_eq(s.get_entity(3).z, 1)
	var tops: Array[EntityState] = s.in_room(WorldRig.DEN)
	assert_eq(tops.size(), 3)
	assert_eq([tops[0].uid, tops[1].uid, tops[2].uid], [1, 4, 5], "order by (z, uid) is kept")


func test_parent_cycles_and_missing_parents_fall_to_the_floor() -> void:
	_mk(1, "t:chest", 2, &"contents", Vector2(1, 1))
	_mk(2, "t:chest", 1, &"contents", Vector2(2, 2), 1)
	_mk(3, "t:ball", 3, &"contents", Vector2(3, 3), 2)
	_mk(4, "t:ball", 77, &"contents", Vector2(4, 4), 3)
	_repair()
	assert_eq(s.get_entity(1).parent_uid, 0, "lowest uid of the cycle is cut loose")
	assert_eq(s.get_entity(2).parent_uid, 0, "furniture does not belong in a chest either")
	assert_eq(s.get_entity(3).parent_uid, 0)
	assert_eq(s.get_entity(4).parent_uid, 0)
	assert_eq(s.get_entity(4).pos, Vector2(4, 4))


func test_wear_slot_conflict_anchor_conflict_and_living_rule() -> void:
	_mk(1, "t:kid", 0, &"", Vector2(10, 10))
	_mk(2, "t:hat", 1, &"head", Vector2.ZERO, 0)
	_mk(3, "t:cap", 1, &"head", Vector2.ZERO, 1)
	_mk(4, "t:bed", 0, &"", Vector2(800, 800), 1)
	_mk(5, "t:kid2", 4, &"seat", Vector2.ZERO, 0)
	_mk(6, "t:kid", 4, &"seat", Vector2.ZERO, 1)
	_mk(7, "t:chest", 0, &"", Vector2(50, 50), 2)
	_mk(8, "t:tent", 7, &"contents", Vector2.ZERO, 0)
	_mk(9, "t:kid", 8, &"seat", Vector2.ZERO, 0)
	_repair()
	assert_eq(s.get_entity(2).parent_uid, 1, "the lower hat stays")
	assert_eq(s.get_entity(3).parent_uid, 0)
	assert_eq(s.get_entity(5).parent_uid, 4)
	assert_eq(s.get_entity(6).parent_uid, 0)
	assert_true(s.get_entity(9).parent_uid == 0 or s.get_entity(8).parent_uid == 0, "no kid below a contents edge")


func test_surface_span_room_mismatch_top_level_slot_and_bad_state() -> void:
	_mk(1, "t:table", 0, &"", Vector2(400, 1000), 0)
	_mk(2, "t:ball", 1, &"surface", Vector2(0, -200), 0)
	_mk(3, "t:ball", 1, &"surface", Vector2(60, -200), 1, WorldRig.ATTIC)
	var lamp: EntityState = _mk(4, "t:lamp", 0, &"", Vector2.ZERO, 1)
	lamp.props = {"state": "sparkly"}
	var top: EntityState = _mk(5, "t:ball", 0, &"head", Vector2.ZERO, 2)
	var plain: EntityState = _mk(6, "t:ball", 0, &"", Vector2.ZERO, 3)
	plain.props = {"state": "on", "other": 1}
	_repair()
	assert_eq(s.get_entity(2).parent_uid, 0, "x 0 is in the gap of the table")
	assert_eq(s.get_entity(3).room_id, WorldRig.DEN)
	assert_eq(s.get_entity(3).parent_uid, 1)
	assert_eq(lamp.props["state"], "off")
	assert_eq(top.slot, &"")
	assert_false(plain.props.has("state"))
	assert_eq(plain.props["other"], 1)


func test_orphans_never_disappear_and_checks_skip_them() -> void:
	var rich: WorldRig = rich_rig()
	var orphans: int = 0
	for e: EntityState in rich.state.entities.values():
		if e.def_id == &"gone:thing":
			orphans += 1
	rich.state.get_entity(rich.seeded_uid(&"chest")).props["junk"] = 1
	SaveCodec.repair(rich.state, rich.registry)
	var after: int = 0
	for e: EntityState in rich.state.entities.values():
		if e.def_id == &"gone:thing":
			after += 1
	assert_eq(after, orphans)
	assert_eq(WorldInvariants.check(rich.state, rich.registry, false).size(), 0)


func test_content_drift_after_a_round_trip_is_repaired_through_decode() -> void:
	var fresh: WorldRig = WorldRig.new()
	fresh.commands.set_active_room(WorldRig.DEN)
	var chest: int = fresh.seeded_uid(&"chest")
	fresh.commands.attach(fresh.spawn("t:ball"), chest, &"contents")
	var back: WorldState = round_trip(fresh.state)
	back.get_entity(chest).def_id = &"gone:chest"
	var report: PackedStringArray = SaveCodec.repair(back, fresh.registry)
	assert_true(report.size() >= 2, "both contents fell out: " + "; ".join(report))
	assert_eq(WorldInvariants.check(back, fresh.registry, false).size(), 0)



func test_repairs_an_orphan_slot_conflict_without_discarding_records() -> void:
	var parent: EntityState = _mk(1, "gone:kid", 0, &"", Vector2(300, 100))
	var left: EntityState = _mk(2, "gone:toy", parent.uid, &"hand", Vector2.ZERO, 0)
	var right: EntityState = _mk(3, "gone:book", parent.uid, &"hand", Vector2.ZERO, 1)
	_repair()
	assert_eq(s.get_entity(parent.uid), parent)
	assert_eq(s.get_entity(left.uid), left)
	assert_eq(s.get_entity(right.uid), right)
	assert_eq(left.parent_uid, parent.uid, "the lower orphan keeps its original relationship")
	assert_eq(right.parent_uid, 0)
	assert_eq(right.pos, parent.pos)
