extends WorldTestCase
## Slot identity, appearance validity, random creation, edit and reset (T25). Uses the fixture world (t:kid, t:kid2).


func _rng(seed_value: int = 7) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func _slot(rig: WorldRig, uid: int) -> int:
	return CharacterSlots.slot_of(rig.get_e(uid))


func test_parse_slot_accepts_only_whole_numbers_one_to_five() -> void:
	assert_eq(CharacterSlots.parse_slot(3), 3)
	assert_eq(CharacterSlots.parse_slot(2.0), 2, "a json round trip turns ints into floats")
	for bad: Variant in [0, 6, -1, 1.5, "2", true, null, [1], {}, INF, NAN]:
		assert_eq(CharacterSlots.parse_slot(bad), 0, str(bad))


func test_ensure_gives_every_character_a_unique_slot_and_a_valid_look() -> void:
	var rig := WorldRig.new()
	var a: int = rig.spawn("t:kid")
	var b: int = rig.spawn("t:kid")
	var c: int = rig.spawn("t:kid2")
	assert_true(CharacterSlots.ensure(rig.commands) > 0)
	assert_eq([_slot(rig, a), _slot(rig, b), _slot(rig, c)], [1, 2, 3], "by uid, sharing templates is fine")
	for uid: int in [a, b, c]:
		assert_true(AppearanceOptions.is_complete(rig.get_e(uid).props["appearance"]))
		assert_eq(rig.get_e(uid).props["appearance"], rig.get_e(uid).props["appearance_origin"], "origin recorded once")
	assert_eq(CharacterSlots.ensure(rig.commands), 0, "idempotent: a second pass writes nothing")
	assert_healthy(rig)


func test_duplicate_and_invalid_slots_are_repaired_without_touching_good_ones() -> void:
	var rig := WorldRig.new()
	var keep: int = rig.spawn("t:kid", Vector2.ZERO, WorldRig.DEN, {"slot": 2})
	var dup: int = rig.spawn("t:kid", Vector2.ZERO, WorldRig.DEN, {"slot": 2})
	var junk: int = rig.spawn("t:kid", Vector2.ZERO, WorldRig.DEN, {"slot": "banana"})
	var big: int = rig.spawn("t:kid2", Vector2.ZERO, WorldRig.DEN, {"slot": 99})
	var good: int = rig.spawn("t:kid2", Vector2.ZERO, WorldRig.DEN, {"slot": 5})
	CharacterSlots.ensure(rig.commands)
	assert_eq(_slot(rig, keep), 2, "the lowest uid keeps a contested slot")
	assert_eq(_slot(rig, good), 5)
	var seen: Dictionary = {}
	for uid: int in [keep, dup, junk, big, good]:
		var slot: int = _slot(rig, uid)
		assert_true(slot >= 1 and slot <= 5, "uid %d has a valid slot" % uid)
		assert_false(seen.has(slot), "slot %d is unique" % slot)
		seen[slot] = true
	assert_eq(CharacterSlots.ensure(rig.commands), 0)


func test_more_than_five_characters_leave_the_extras_unmanaged_not_deleted() -> void:
	var rig := WorldRig.new()
	var uids: Array[int] = []
	for i: int in 7:
		uids.append(rig.spawn("t:kid"))
	CharacterSlots.ensure(rig.commands)
	var managed: int = 0
	for uid: int in uids:
		managed += 1 if _slot(rig, uid) != 0 else 0
		assert_not_null(rig.state.get_entity(uid), "nobody is removed")
	assert_eq(managed, 5)
	assert_eq(CharacterSlots.ensure(rig.commands), 0)


func test_slots_survive_a_save_round_trip() -> void:
	var rig := WorldRig.new()
	rig.spawn("t:kid")
	rig.spawn("t:kid2")
	CharacterSlots.ensure(rig.commands)
	var before: Array = []
	for e: EntityState in CharacterSlots.characters(rig.state, rig.registry):
		before.append([e.uid, CharacterSlots.slot_of(e), e.props["appearance"]])
	var text: String = SaveCodec.to_text(rig.state)
	var loaded: WorldState = SaveCodec.decode(SaveCodec.parse_text(text) as Dictionary)
	var rig2 := WorldRig.new()
	rig2.commands.rebind(loaded)
	var after: Array = []
	for e: EntityState in CharacterSlots.characters(loaded, rig2.registry):
		after.append([e.uid, CharacterSlots.slot_of(e), e.props["appearance"]])
	assert_eq(after, before)
	assert_eq(CharacterSlots.ensure(rig2.commands), 0, "nothing to repair after a reload")


func test_random_looks_are_always_valid_and_deterministic_per_seed() -> void:
	var first: Array = []
	for i: int in 200:
		var look: Dictionary = AppearanceOptions.random(_rng(i))
		assert_true(AppearanceOptions.is_complete(look), "look %d" % i)
		assert_true(AppearanceOptions.SKIN.has(look["skin"]) and AppearanceOptions.HAIR.has(look["hair"]))
		assert_true(AppearanceOptions.EYES.has(look["eyes"]) and AppearanceOptions.STYLES.has(look["style"]))
		assert_true(AppearanceOptions._distance(look["skin"], look["hair"]) >= AppearanceOptions.MIN_HAIR_SKIN_DISTANCE, "hair stays visible on the head")
		first.append(look)
	for i: int in 20:
		assert_eq(AppearanceOptions.random(_rng(i)), first[i], "same seed, same look")


func test_normalized_replaces_only_the_broken_keys() -> void:
	var fallback: Dictionary = AppearanceOptions.random(_rng(1))
	var fixed: Dictionary = AppearanceOptions.normalized({"skin": "#e8b08a", "hair": "nope", "eyes": 5, "style": "mohawk"}, fallback)
	assert_eq(fixed["skin"], "#E8B08A", "valid colours are kept and upper-cased")
	assert_eq(fixed["hair"], fallback["hair"])
	assert_eq(fixed["eyes"], fallback["eyes"])
	assert_eq(fixed["style"], fallback["style"])
	assert_true(AppearanceOptions.is_complete(AppearanceOptions.normalized(null, fallback)))


func test_create_in_slot_makes_a_persistent_random_occupant() -> void:
	var rig := WorldRig.new()
	rig.spawn("t:kid")
	CharacterSlots.ensure(rig.commands)
	var uid: int = CharacterSlots.create_in_slot(rig.commands, 3, WorldRig.DEN, Vector2(500, 900), _rng(11), &"t:kid2")
	assert_ne(uid, 0)
	var e: EntityState = rig.get_e(uid)
	assert_eq([CharacterSlots.slot_of(e), e.def_id, e.pos], [3, &"t:kid2", Vector2(500, 900)])
	assert_eq(e.props["appearance"], e.props["appearance_origin"])
	assert_eq(CharacterSlots.create_in_slot(rig.commands, 3, WorldRig.DEN, Vector2.ZERO, _rng(12), &"t:kid2"), 0, "a taken slot is never overwritten")
	assert_eq(CharacterSlots.create_in_slot(rig.commands, 6, WorldRig.DEN, Vector2.ZERO, _rng(12), &"t:kid2"), 0)
	assert_eq(CharacterSlots.create_in_slot(rig.commands, 4, WorldRig.DEN, Vector2.ZERO, _rng(12), &"t:ball"), 0, "the template must be a character")
	assert_healthy(rig)


func test_edits_are_independent_and_reset_restores_only_the_look() -> void:
	var rig := WorldRig.new()
	var a: int = rig.spawn("t:kid")
	var b: int = rig.spawn("t:kid")
	CharacterSlots.ensure(rig.commands)
	var ball: int = rig.spawn("t:ball")
	rig.commands.attach(ball, a, &"hand")
	rig.commands.move(a, Vector2(321, 654))
	var origin_b: Dictionary = rig.get_e(b).props["appearance"].duplicate()
	var origin_a: Dictionary = rig.get_e(a).props["appearance"].duplicate()
	var edit: Dictionary = {"skin": AppearanceOptions.SKIN[5], "hair": AppearanceOptions.HAIR[6], "eyes": AppearanceOptions.EYES[2], "style": "topknot"}
	assert_true(CharacterSlots.set_appearance(rig.commands, a, edit).ok)
	assert_eq(rig.get_e(a).props["appearance"], edit)
	assert_eq(rig.get_e(b).props["appearance"], origin_b, "another character sharing the template is untouched")
	assert_eq(rig.get_e(a).props["appearance_origin"], origin_a, "the origin never changes on edit")
	assert_true(CharacterSlots.reset_appearance(rig.commands, a).ok)
	assert_eq(rig.get_e(a).props["appearance"], origin_a)
	assert_eq([rig.get_e(a).uid, CharacterSlots.slot_of(rig.get_e(a)), rig.get_e(a).pos, rig.get_e(ball).parent_uid], [a, 1, Vector2(321, 654), a], "identity, slot, place and items survive")
	assert_false(CharacterSlots.set_appearance(rig.commands, ball, edit).ok, "only characters have a look")
	assert_healthy(rig)


func test_a_partial_edit_keeps_the_rest_of_the_look() -> void:
	var rig := WorldRig.new()
	var a: int = rig.spawn("t:kid")
	CharacterSlots.ensure(rig.commands)
	var before: Dictionary = rig.get_e(a).props["appearance"].duplicate()
	CharacterSlots.set_appearance(rig.commands, a, {"hair": AppearanceOptions.HAIR[3]})
	var after: Dictionary = rig.get_e(a).props["appearance"]
	assert_eq(after["hair"], AppearanceOptions.HAIR[3])
	assert_eq([after["skin"], after["eyes"], after["style"]], [before["skin"], before["eyes"], before["style"]])


func test_style_options_match_the_rig_and_shipped_looks_are_authored() -> void:
	var ids: Array[String] = []
	for id: StringName in HairStyles.IDS:
		ids.append(String(id))
	assert_eq(AppearanceOptions.STYLES, ids)
	var juniper: CharacterDef = Content.registry.get_def(&"core:juniper") as CharacterDef
	var theo: CharacterDef = Content.registry.get_def(&"core:theo") as CharacterDef
	var kid: CharacterDef = Content.registry.get_def(&"core:kid") as CharacterDef
	assert_eq(AppearanceOptions.from_def(juniper)["style"], "puffs")
	assert_eq(AppearanceOptions.from_def(theo)["style"], "swoop")
	assert_eq(AppearanceOptions.from_def(kid)["style"], "bob")
	assert_true(AppearanceOptions.is_complete(AppearanceOptions.from_def(juniper)))
