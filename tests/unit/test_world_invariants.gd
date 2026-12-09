extends WorldTestCase
## The invariant checker must be able to fail: hand-corrupt a healthy world one way at a time.


func _healthy() -> WorldRig:
	var rig := WorldRig.new()
	rig.commands.set_active_room(WorldRig.DEN)
	var kid: int = rig.seeded_uid(&"kid")
	rig.commands.attach(rig.spawn("t:hat"), kid, &"head")
	rig.commands.attach(rig.spawn("t:ball"), kid, &"hand")
	rig.commands.attach(rig.spawn("t:book"), rig.seeded_uid(&"chest"), &"contents")
	return rig


func _violations(rig: WorldRig, strict: bool = true) -> String:
	return "; ".join(WorldInvariants.check(rig.state, rig.registry, strict))


func _expect(rig: WorldRig, fragment: String, label: String) -> void:
	var text: String = _violations(rig)
	assert_true(text.contains(fragment), "%s: expected a violation containing '%s', got '%s'" % [label, fragment, text])


func test_healthy_world_has_no_violations() -> void:
	assert_eq(_violations(_healthy()), "")


func test_detects_a_parent_cycle() -> void:
	var rig := _healthy()
	var a: EntityState = rig.get_e(rig.seeded_uid(&"table"))
	var b: EntityState = rig.get_e(rig.seeded_uid(&"ball_on_table"))
	a.parent_uid = b.uid
	a.slot = &"surface"
	_expect(rig, "cycle", "cycle")


func test_detects_room_mismatch_and_missing_parent() -> void:
	var rig := _healthy()
	rig.get_e(rig.seeded_uid(&"ball_on_table")).room_id = WorldRig.ATTIC
	_expect(rig, "its parent is in", "room mismatch")
	rig = _healthy()
	rig.get_e(rig.seeded_uid(&"ball_on_table")).parent_uid = 4040
	_expect(rig, "missing parent", "missing parent")


func test_detects_capacity_tag_and_living_violations() -> void:
	var rig := _healthy()
	var chest: int = rig.seeded_uid(&"chest")
	var extra: EntityState = rig.get_e(rig.spawn("t:block"))
	extra.parent_uid = chest
	extra.slot = &"contents"
	extra.z = 9
	_expect(rig, "capacity", "capacity")
	rig = _healthy()
	var shelf: EntityState = rig.get_e(rig.spawn("t:shelf"))
	shelf.parent_uid = rig.seeded_uid(&"chest")
	shelf.slot = &"contents"
	shelf.z = 9
	_expect(rig, "(tag)", "tag")
	rig = _healthy()
	var kid: EntityState = rig.get_e(rig.seeded_uid(&"kid"))
	kid.parent_uid = rig.seeded_uid(&"chest")
	kid.slot = &"contents"
	kid.z = 9
	_expect(rig, "living", "character in a container")
	rig = _healthy()
	var tent: int = rig.spawn("t:tent")
	var bag: int = rig.spawn("t:bag")
	rig.commands.attach(tent, bag, &"contents")
	var inside: EntityState = rig.get_e(rig.seeded_uid(&"kid"))
	inside.parent_uid = tent
	inside.slot = &"seat"
	inside.z = 0
	_expect(rig, "living", "character in the subtree of a contents child")


func test_detects_duplicate_slot_occupants_and_wrong_wearers() -> void:
	var rig := _healthy()
	var kid: int = rig.seeded_uid(&"kid")
	var second: EntityState = rig.get_e(rig.spawn("t:cap"))
	second.parent_uid = kid
	second.slot = &"head"
	second.z = 9
	_expect(rig, "two entities in slot 'head'", "wear slot")
	rig = _healthy()
	var ball2: EntityState = rig.get_e(rig.spawn("t:block"))
	ball2.parent_uid = rig.seeded_uid(&"kid")
	ball2.slot = &"hand"
	ball2.z = 9
	_expect(rig, "two entities in slot 'hand'", "hand")
	rig = _healthy()
	var bed: int = rig.seeded_uid(&"bed")
	var kid2: EntityState = rig.get_e(rig.spawn("t:kid2"))
	var kid1: EntityState = rig.get_e(rig.seeded_uid(&"kid"))
	kid1.parent_uid = bed
	kid1.slot = &"seat"
	kid1.z = 0
	kid2.parent_uid = bed
	kid2.slot = &"seat"
	kid2.z = 1
	_expect(rig, "two entities in slot 'seat'", "anchor")
	rig = _healthy()
	var hat: EntityState = rig.get_e(rig.spawn("t:hat"))
	hat.parent_uid = rig.seeded_uid(&"ball_on_table")
	hat.slot = &"head"
	_expect(rig, "worn by a non-character", "non-character wearer")
	rig = _healthy()
	var ball: EntityState = rig.get_e(rig.spawn("t:ball"))
	ball.parent_uid = bed
	ball.slot = &"seat"
	_expect(rig, "not a character", "non-character on an anchor")
	rig = _healthy()
	var shirt: EntityState = rig.get_e(rig.spawn("t:shirt"))
	shirt.parent_uid = rig.seeded_uid(&"kid")
	shirt.slot = &"head"
	shirt.z = 9
	_expect(rig, "does not fit", "wrong wear slot")


func test_detects_span_and_unknown_slots() -> void:
	var rig := _healthy()
	rig.get_e(rig.seeded_uid(&"ball_on_table")).pos = Vector2(0, -200)
	_expect(rig, "span", "gap in the surface")
	rig = _healthy()
	rig.get_e(rig.seeded_uid(&"ball_on_table")).slot = &"wobble"
	_expect(rig, "unknown slot", "unknown slot")
	rig = _healthy()
	var ball: EntityState = rig.get_e(rig.seeded_uid(&"ball_on_table"))
	ball.parent_uid = rig.seeded_uid(&"chest")
	_expect(rig, "without SurfaceCap", "surface on a chest")


func test_detects_uid_and_z_problems() -> void:
	var rig := _healthy()
	rig.state.next_uid = 3
	_expect(rig, "next_uid", "uid >= next_uid")
	rig = _healthy()
	var a: EntityState = rig.get_e(rig.seeded_uid(&"table"))
	var b: EntityState = rig.get_e(rig.seeded_uid(&"bed"))
	b.z = a.z
	_expect(rig, "share z", "duplicate sibling z")
	rig = _healthy()
	rig.state.entities[500] = rig.get_e(rig.seeded_uid(&"bed"))
	_expect(rig, "different uid", "key mismatch")


func test_compactness_is_strict_only_when_asked() -> void:
	var rig := _healthy()
	var kid: int = rig.seeded_uid(&"kid")
	rig.get_e(rig.state.children_of(kid)[1].uid).z = 7
	assert_true(_violations(rig).contains("not compact"))
	assert_eq(_violations(rig, false), "", "unique but gappy z is fine for a freshly decoded save")


func test_detects_bad_props() -> void:
	var rig := _healthy()
	rig.get_e(rig.seeded_uid(&"lamp")).props["state"] = "exploded"
	_expect(rig, "invalid props.state", "state id")
	rig = _healthy()
	rig.get_e(rig.seeded_uid(&"lamp")).props["state"] = &"on"
	_expect(rig, "invalid props.state", "StringName state is not JSON-stable")
	rig = _healthy()
	rig.get_e(rig.seeded_uid(&"bed")).props["v"] = Vector2.ONE
	_expect(rig, "JSON-safe", "non-JSON value")


func test_orphans_are_skipped_for_definition_based_checks() -> void:
	var rig := _healthy()
	var ghost := EntityState.new()
	ghost.uid = rig.state.next_uid
	rig.state.next_uid += 1
	ghost.def_id = &"t:gone"
	ghost.room_id = WorldRig.DEN
	ghost.parent_uid = rig.seeded_uid(&"chest")
	ghost.slot = &"surface"
	ghost.props["state"] = "whatever"
	rig.state.entities[ghost.uid] = ghost
	ghost.z = 50
	assert_eq(_violations(rig, false), "")


func test_detects_non_finite_positions() -> void:
	var rig := _healthy()
	rig.get_e(rig.seeded_uid(&"bed")).pos = Vector2(NAN, 0)
	_expect(rig, "non-finite pos", "NaN pos")
