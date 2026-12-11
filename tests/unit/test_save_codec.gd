extends SaveTestCase
## SaveCodec: lossless typed round trip, unknown keys, orphans, strict typing (CONTRACTS C4).


func test_round_trip_is_lossless_through_json_text() -> void:
	var rig: WorldRig = rich_rig()
	var back: WorldState = round_trip(rig.state)
	assert_not_null(back)
	assert_eq(SaveCompare.diff(rig.state, back), "", "state differs after a round trip")
	assert_true(rig.state.entities.size() > 10, "the rich world is rich")
	assert_true(back.seeded.size() > 3 and back.seeded[0] is StringName, "seeded stays a typed StringName array")


func test_decoded_values_have_the_right_types() -> void:
	var back: WorldState = round_trip(rich_rig().state)
	for e: EntityState in back.entities.values():
		assert_eq(typeof(e.uid), TYPE_INT)
		assert_eq(typeof(e.z), TYPE_INT)
		assert_eq(typeof(e.parent_uid), TYPE_INT)
		assert_eq(typeof(e.def_id), TYPE_STRING_NAME)
		assert_eq(typeof(e.slot), TYPE_STRING_NAME)
		assert_eq(typeof(e.pos), TYPE_VECTOR2)
		assert_eq(typeof(e.flip), TYPE_BOOL)
	assert_eq(typeof(back.next_uid), TYPE_INT)
	assert_eq(typeof(back.active_room), TYPE_STRING_NAME)


func test_float32_positions_survive_exactly() -> void:
	var s := WorldState.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	for i: int in 300:
		var e := EntityState.new()
		e.uid = i + 1
		e.def_id = &"t:ball"
		e.room_id = &"t:den"
		e.z = i
		e.pos = Vector2(rng.randf_range(-4000.0, 4000.0), rng.randf_range(-4000.0, 4000.0))
		s.entities[e.uid] = e
	s.next_uid = 301
	var back: WorldState = round_trip(s)
	assert_eq(SaveCompare.diff(s, back), "")


func test_seed_fields_z_flip_and_props_round_trip() -> void:
	var rig: WorldRig = rich_rig()
	var lamp: EntityState = rig.get_e(rig.seeded_uid(&"lamp"))
	var back: WorldState = round_trip(rig.state)
	var again: EntityState = back.get_entity(lamp.uid)
	assert_eq(again.seed_id, &"lamp")
	assert_eq(again.seed_room, WorldRig.DEN)
	assert_eq(again.props, {"state": "on"})
	var flipped: EntityState = null
	for e: EntityState in back.entities.values():
		if e.flip:
			flipped = e
	assert_not_null(flipped, "the flip survived")
	assert_true(back.seeded.has(&"t:den/lamp"), "seeded keys survive")
	var table: EntityState = back.get_entity(rig.seeded_uid(&"table"))
	assert_eq(table.z, rig.get_e(table.uid).z)


func test_props_integral_numbers_come_back_as_int_and_others_as_float() -> void:
	var back: WorldState = round_trip(rich_rig().state)
	for e: EntityState in back.entities.values():
		if e.props.has("n"):
			assert_eq(typeof(e.props["n"]), TYPE_INT)
			assert_eq(typeof(e.props["f"]), TYPE_FLOAT)
			assert_eq(e.props["f"], 2.5)
			assert_eq(e.props["l"], [1, "a", [2.25]])


func test_unknown_top_level_keys_are_preserved() -> void:
	var rig: WorldRig = rich_rig()
	var back: WorldState = round_trip(rig.state)
	assert_eq(back.extra["note"], "keep me")
	assert_eq(back.extra["future_feature"], {"a": [1.5, "x", true]})
	var text: String = SaveCodec.to_text(back, 5)
	var twice: Variant = SaveCodec.parse_text(text)
	assert_eq((twice as Dictionary)["note"], "keep me", "written again by the next save")
	assert_false(back.extra.has("schema"), "known keys never leak into extra")


func test_extra_cannot_overwrite_known_keys() -> void:
	var s := WorldState.new()
	s.extra = {"schema": 99, "next_uid": 500, "entities": "x"}
	var d: Dictionary = SaveCodec.encode(s, 1)
	assert_eq(d["schema"], SaveCodec.SCHEMA)
	assert_eq(d["next_uid"], 1)
	assert_true(d["entities"] is Array)


func test_orphans_survive_with_their_children() -> void:
	var rig: WorldRig = rich_rig()
	var orphans: Array[int] = []
	for e: EntityState in rig.state.entities.values():
		if e.def_id == &"gone:thing":
			orphans.append(e.uid)
	assert_eq(orphans.size(), 2)
	var back: WorldState = round_trip(rig.state)
	for uid: int in orphans:
		assert_not_null(back.get_entity(uid), "orphan %d kept" % uid)
	assert_eq(back.get_entity(orphans[1]).parent_uid, orphans[0])
	assert_eq(back.get_entity(orphans[0]).props, {"keep": [1, 2]})


func test_encode_is_deterministic_apart_from_saved_at() -> void:
	var rig: WorldRig = rich_rig()
	assert_eq(SaveCodec.to_text(rig.state, 7), SaveCodec.to_text(rig.state, 7))
	assert_eq(SaveCodec.encode(rig.state, 7)["saved_at"], 7)


func test_to_text_refuses_non_finite_numbers() -> void:
	var rig: WorldRig = rich_rig()
	rig.get_e(rig.seeded_uid(&"lamp")).pos = Vector2(NAN, 1.0)
	assert_eq(SaveCodec.to_text(rig.state, 1), "")
	rig.get_e(rig.seeded_uid(&"lamp")).pos = Vector2(INF, 1.0)
	assert_eq(SaveCodec.to_text(rig.state, 1), "")


func _valid() -> Dictionary:
	return SaveCodec.encode(rich_rig().state, 1)


func test_decode_rejects_wrong_types_and_missing_fields() -> void:
	var cases: Dictionary = {}
	var d: Dictionary = _valid()
	d["next_uid"] = "42"
	cases["next_uid string"] = d
	d = _valid()
	d["entities"] = {"a": 1}
	cases["entities not array"] = d
	d = _valid()
	d["seeded"] = [1, 2]
	cases["seeded numbers"] = d
	d = _valid()
	(d["entities"] as Array)[0]["pos"] = [1.0]
	cases["pos too short"] = d
	d = _valid()
	(d["entities"] as Array)[0]["pos"] = ["a", "b"]
	cases["pos strings"] = d
	d = _valid()
	(d["entities"] as Array)[0]["uid"] = 1.5
	cases["uid fractional"] = d
	d = _valid()
	(d["entities"] as Array)[0]["uid"] = 0
	cases["uid zero"] = d
	d = _valid()
	(d["entities"] as Array)[0]["flip"] = 1
	cases["flip int"] = d
	d = _valid()
	(d["entities"] as Array)[0]["props"] = [1]
	cases["props array"] = d
	d = _valid()
	(d["entities"] as Array)[0]["def"] = 5
	cases["def number"] = d
	d = _valid()
	(d["entities"] as Array)[0] = "x"
	cases["entity string"] = d
	d = _valid()
	d.erase("schema")
	cases["no schema"] = d
	d = _valid()
	d["schema"] = "1"
	cases["schema string"] = d
	for label: String in cases:
		assert_null(SaveCodec.decode(cases[label] as Dictionary), "%s must be rejected" % label)
	assert_not_null(SaveCodec.decode(_valid()), "the unmodified save is accepted")


func test_decode_rejects_non_finite_numbers() -> void:
	var d: Dictionary = _valid()
	(d["entities"] as Array)[0]["pos"] = [NAN, 1.0]
	assert_null(SaveCodec.decode(d), "NaN position")
	d = _valid()
	(d["entities"] as Array)[0]["pos"] = [1.0, INF]
	assert_null(SaveCodec.decode(d), "INF position")
	d = _valid()
	(d["entities"] as Array)[0]["pos"] = [1e100, 0.0]
	assert_null(SaveCodec.decode(d), "finite double overflows a float32 position")
	d = _valid()
	(d["entities"] as Array)[0]["props"] = {"x": NAN}
	assert_null(SaveCodec.decode(d), "NaN prop")
	d = _valid()
	d["next_uid"] = INF
	assert_null(SaveCodec.decode(d), "INF next_uid")
	d = _valid()
	d["junk"] = [NAN]
	assert_null(SaveCodec.decode(d), "NaN in an unknown key")


func test_non_json_text_is_not_an_object() -> void:
	for text: String in ["", "   ", "{", "[1,2]", "null", "{\"a\": NaN}", "{\"a\": Infinity}", "garbage\u00ff", "{\"schema\": 1,"]:
		assert_null(SaveCodec.parse_text(text), "'%s' is not a save object" % text.c_escape())


func test_duplicate_uids_are_dropped_with_a_note() -> void:
	var d: Dictionary = _valid()
	var rows: Array = d["entities"]
	var dup: Dictionary = (rows[0] as Dictionary).duplicate(true)
	dup["def"] = "t:other"
	rows.append(dup)
	var result: SaveCodec.Decoded = SaveCodec.decode_full(d)
	assert_not_null(result.state)
	assert_eq(result.state.entities.size(), rows.size() - 1)
	assert_eq(result.state.get_entity(int((rows[0] as Dictionary)["uid"])).def_id, StringName((rows[0] as Dictionary)["def"]), "first one wins")
	assert_eq(result.notes.size(), 1)


func test_newer_schema_is_flagged_not_decoded() -> void:
	var d: Dictionary = _valid()
	d["schema"] = SaveCodec.SCHEMA + 1
	var result: SaveCodec.Decoded = SaveCodec.decode_full(d)
	assert_null(result.state)
	assert_true(result.newer)


func test_decode_leaves_an_outdated_uid_counter_for_repair() -> void:
	var d: Dictionary = _valid()
	d["next_uid"] = 0
	var world: WorldState = SaveCodec.decode(d)
	assert_not_null(world)
	if world == null:
		return
	var expected: int = int(world.entities.keys().max()) + 1
	SaveCodec.repair(world, WorldRig.new().registry)
	assert_eq(world.next_uid, expected)


func test_codec_rejects_uids_that_cannot_keep_their_successor_in_json() -> void:
	var d: Dictionary = _valid()
	(d["entities"] as Array)[0]["uid"] = 9007199254740992
	var parsed: Variant = SaveCodec.parse_text(JSON.stringify(d))
	assert_null(SaveCodec.decode(parsed as Dictionary))



func test_highest_supported_uid_preserves_its_reserved_successor() -> void:
	var s := WorldState.new()
	var e := EntityState.new()
	e.uid = SaveCodec.MAX_EXACT_INT - 1
	e.def_id = &"t:ball"
	e.room_id = &"t:den"
	s.entities[e.uid] = e
	s.next_uid = SaveCodec.MAX_EXACT_INT
	var parsed: Variant = SaveCodec.parse_text(SaveCodec.to_text(s, 5))
	assert_not_null(parsed)
	if parsed == null:
		return
	var world: WorldState = SaveCodec.decode(parsed as Dictionary)
	assert_not_null(world)
	if world == null:
		return
	assert_eq(world.next_uid, s.next_uid)
	assert_eq(world.entities.size(), 1)
	assert_not_null(world.get_entity(e.uid))
	s.next_uid += 1
	assert_eq(SaveCodec.to_text(s, 5), "", "an exhausted counter cannot overwrite a save")
