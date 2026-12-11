extends WorldTestCase
## summon_character: atomic transport of the exact character from anywhere (T25).


func _kid_with_items(rig: WorldRig) -> Array[int]:
	var kid: int = rig.spawn("t:kid", Vector2(200, 900))
	var hat: int = rig.spawn("t:hat")
	var ball: int = rig.spawn("t:ball")
	rig.commands.attach(hat, kid, &"head")
	rig.commands.attach(ball, kid, &"hand")
	return [kid, hat, ball]


func test_summon_from_another_room_keeps_identity_and_attached_items() -> void:
	var rig := WorldRig.new()
	var items: Array[int] = _kid_with_items(rig)
	rig.commands.move_to_room(items[0], WorldRig.ATTIC, Vector2(50, 60))
	var count_before: int = rig.state.entities.size()
	assert_true(rig.commands.summon_character(items[0], WorldRig.DEN, Vector2(640, 1000)).ok)
	assert_eq(rig.state.entities.size(), count_before, "nothing duplicated, nothing removed")
	for uid: int in items:
		assert_eq(rig.get_e(uid).room_id, WorldRig.DEN, "uid %d travelled" % uid)
	assert_eq(rig.get_e(items[0]).pos, Vector2(640, 1000))
	assert_eq([rig.get_e(items[1]).parent_uid, rig.get_e(items[2]).parent_uid], [items[0], items[0]], "worn and held items stay attached")
	assert_healthy(rig)


func test_summon_a_seated_character_stands_it_up_atomically() -> void:
	var rig := WorldRig.new()
	var kid: int = rig.spawn("t:kid", Vector2(200, 900))
	var bed: int = rig.spawn("t:bed", Vector2(300, 1000), WorldRig.ATTIC)
	assert_true(rig.commands.move_to_room(kid, WorldRig.ATTIC, Vector2(300, 1000)).ok)
	assert_true(rig.commands.attach(kid, bed, &"seat").ok)
	assert_eq(rig.get_e(kid).parent_uid, bed)
	assert_true(rig.commands.summon_character(kid, WorldRig.DEN, Vector2(700, 1000)).ok)
	var e: EntityState = rig.get_e(kid)
	assert_eq([e.parent_uid, e.slot, e.room_id, e.pos], [0, &"", WorldRig.DEN, Vector2(700, 1000)])
	assert_eq(rig.get_e(bed).room_id, WorldRig.ATTIC, "the furniture stays put")
	assert_healthy(rig)


func test_summon_within_the_same_room_just_repositions() -> void:
	var rig := WorldRig.new()
	var items: Array[int] = _kid_with_items(rig)
	assert_true(rig.commands.summon_character(items[0], WorldRig.DEN, Vector2(900, 1000)).ok)
	assert_eq(rig.get_e(items[0]).pos, Vector2(900, 1000))
	assert_eq(rig.get_e(items[2]).parent_uid, items[0])


func test_rejected_summons_change_nothing() -> void:
	var rig := WorldRig.new()
	var items: Array[int] = _kid_with_items(rig)
	var ball: int = items[2]
	for case: Array in [[9999, WorldRig.DEN, Vector2.ZERO, &"unknown_entity"], [ball, WorldRig.DEN, Vector2.ZERO, &"not_character"],
			[items[0], &"t:nowhere", Vector2.ZERO, &"unknown_room"], [items[0], &"", Vector2.ZERO, &"bad_value"],
			[items[0], WorldRig.DEN, Vector2(INF, 0), &"bad_value"], [items[0], WorldRig.DEN, Vector2(NAN, 3), &"bad_value"]]:
		rig.events.clear()
		var before: String = rig.mark()
		var result: Result = rig.commands.summon_character(case[0], case[1], case[2])
		assert_rejected(rig, before, result, case[3], str(case[3]))


func test_repeated_travel_never_duplicates_or_loses_the_character() -> void:
	var rig := WorldRig.new()
	var items: Array[int] = _kid_with_items(rig)
	var total: int = rig.state.entities.size()
	for i: int in 12:
		var room: StringName = WorldRig.ATTIC if i % 2 == 0 else WorldRig.DEN
		assert_true(rig.commands.summon_character(items[0], room, Vector2(100 + i * 10, 500)).ok)
		assert_eq(rig.state.entities.size(), total)
	assert_eq(CharacterSlots.characters(rig.state, rig.registry).size(), 1)
	assert_healthy(rig)
