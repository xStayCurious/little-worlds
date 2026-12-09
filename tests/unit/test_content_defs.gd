extends TestCase

const TEMP_PATH := "user://test_content_defs_roundtrip.tres"


func _has_error(errors: PackedStringArray, fragment: String) -> bool:
	for message: String in errors:
		if message.contains(fragment):
			return true
	return false


func _expect_error(errors: PackedStringArray, fragment: String) -> void:
	assert_true(_has_error(errors, fragment), "expected an error containing '%s', got %s" % [fragment, errors])


func test_id_rules() -> void:
	for ok: String in ["core:lamp", "a:b", "my_pack:thing_2"]:
		assert_true(ContentUtil.is_valid_id(StringName(ok)), ok)
	for bad: String in ["lamp", "Core:lamp", "core:Lamp", "core:", ":lamp", "core:la mp", "1core:lamp", "core:lamp:x", "core:2lamp", "", "core:lamp\n", "core:lamp\r\n", "core:lamp\n\n"]:
		assert_false(ContentUtil.is_valid_id(StringName(bad)), "'%s' must be invalid" % bad)


func test_item_valid_and_invalid() -> void:
	assert_eq(ContentFixtures.item("core:box").validate().size(), 0)
	var bad: ItemDef = ContentFixtures.item("Box")
	bad.texture = null
	bad.material = &"glass"
	var errors: PackedStringArray = bad.validate()
	_expect_error(errors, "id 'Box'")
	_expect_error(errors, "no texture")
	_expect_error(errors, "material")


func test_entity_def_rejects_duplicate_and_null_caps() -> void:
	var def: ItemDef = ContentFixtures.item("core:x", [DraggableCap.new(), DraggableCap.new(), null] as Array[Capability])
	var errors: PackedStringArray = def.validate()
	_expect_error(errors, "repeats a capability kind")
	_expect_error(errors, "is null")


func test_draggable_and_holdable_valid() -> void:
	assert_eq(DraggableCap.new().validate().size(), 0)
	assert_eq(HoldableCap.new().validate().size(), 0)
	assert_eq(Capability.new().validate().size(), 0)


func test_surface_cap() -> void:
	assert_eq(ContentFixtures.surface().validate().size(), 0)
	var odd := SurfaceCap.new()
	odd.segments = PackedVector2Array([Vector2(0, 0), Vector2(10, 0), Vector2(20, 0)])
	_expect_error(odd.validate(), "odd point count")
	var slanted := SurfaceCap.new()
	slanted.segments = PackedVector2Array([Vector2(0, 0), Vector2(10, 5)])
	_expect_error(slanted.validate(), "not horizontal")
	_expect_error(SurfaceCap.new().validate(), "empty")


func test_container_cap() -> void:
	assert_eq(ContentFixtures.container(1).validate().size(), 0)
	_expect_error(ContentFixtures.container(0).validate(), "capacity")
	var cols: ContainerCap = ContentFixtures.container()
	cols.peek_columns = 0
	_expect_error(cols.validate(), "peek_columns")


func test_stateful_cap() -> void:
	assert_eq(ContentFixtures.stateful().validate().size(), 0)
	_expect_error(StatefulCap.new().validate(), "empty")
	var dup: StatefulCap = ContentFixtures.stateful()
	dup.states = [ContentFixtures.state("on"), ContentFixtures.state("on")] as Array[StateSpec]
	_expect_error(dup.validate(), "duplicate id 'on'")
	_expect_error(ContentFixtures.state("").validate(), "empty")


func test_anchor_cap() -> void:
	assert_eq(ContentFixtures.anchors().validate().size(), 0)
	var bad_pose := AnchorCap.new()
	bad_pose.anchors = [ContentFixtures.anchor("seat", &"stand")] as Array[AnchorSpec]
	_expect_error(bad_pose.validate(), "pose 'stand'")
	var dup := AnchorCap.new()
	dup.anchors = [ContentFixtures.anchor("seat"), ContentFixtures.anchor("seat", &"lie")] as Array[AnchorSpec]
	_expect_error(dup.validate(), "duplicate id 'seat'")
	_expect_error(AnchorCap.new().validate(), "empty")
	_expect_error(ContentFixtures.anchor("").validate(), "AnchorSpec.id is empty")


func test_wearable_cap() -> void:
	assert_eq(ContentFixtures.wearable().validate().size(), 0)
	for slot: String in ["head", "top", "bottom", "feet", "face"]:
		assert_eq(ContentFixtures.wearable(slot).validate().size(), 0, slot)
	_expect_error(ContentFixtures.wearable("hat").validate(), "slot 'hat'")
	var bad := WearableCap.new()
	bad.slot = &"top"
	var no_part: WearPiece = ContentFixtures.piece("", 1)
	var zero_z: WearPiece = ContentFixtures.piece("torso", 0)
	var no_tex: WearPiece = ContentFixtures.piece("head", 1)
	no_tex.texture = null
	bad.pieces = [no_part, zero_z, no_tex] as Array[WearPiece]
	var errors: PackedStringArray = bad.validate()
	_expect_error(errors, "rig_part is empty")
	_expect_error(errors, "z_rel must be -1 or 1")
	_expect_error(errors, "no texture")
	_expect_error(ContentFixtures.piece("tail").validate(), "not a rig part")
	_expect_error(WearableCap.new().validate(), "pieces is empty")


func test_character_def() -> void:
	assert_eq(ContentFixtures.character().validate().size(), 0)
	var bad: CharacterDef = ContentFixtures.character("Kid")
	bad.parts.erase(&"hip")
	bad.parts[&"tail"] = ContentFixtures.texture()
	bad.parts[&"head"] = null
	bad.palette.erase(&"hair")
	bad.expressions.clear()
	bad.joints[&"wing"] = Vector2.ZERO
	bad.body_shape = &""
	var errors: PackedStringArray = bad.validate()
	_expect_error(errors, "missing rig part 'hip'")
	_expect_error(errors, "unknown rig part 'tail'")
	_expect_error(errors, "'head'] has no texture")
	_expect_error(errors, "missing 'hair'")
	_expect_error(errors, "no 'neutral'")
	_expect_error(errors, "joints has unknown rig part 'wing'")
	_expect_error(errors, "body_shape")
	_expect_error(errors, "id 'Kid'")
	var half := ExpressionSet.new()
	_expect_error(half.validate(), "eyes")
	_expect_error(half.validate(), "mouth")


func test_rig_part_list_matches_art_guide() -> void:
	var expected: Array[StringName] = [
		&"hip", &"torso", &"neck", &"head", &"hair_back", &"hair_front", &"eyes", &"mouth",
		&"arm_upper_l", &"arm_lower_l", &"hand_l", &"arm_upper_r", &"arm_lower_r", &"hand_r",
		&"leg_upper_l", &"leg_lower_l", &"foot_l", &"leg_upper_r", &"leg_lower_r", &"foot_r",
	]
	assert_eq(ContentUtil.RIG_PARTS, expected)


func test_pack_id_rejects_trailing_newline() -> void:
	assert_true(ContentUtil.is_valid_pack_id(&"core"))
	assert_false(ContentUtil.is_valid_pack_id(StringName("core\n")))


func test_seed_slot_and_cycle_and_reserved_anchor_rules() -> void:
	var floaty: EntitySeed = ContentFixtures.make_seed("a", "t:x")
	floaty.slot = &"surface"
	_expect_error(floaty.validate(), "no parent_seed")
	var cyc: RoomDef = ContentFixtures.room()
	cyc.seeds = [ContentFixtures.make_seed("a", "t:x", "b"), ContentFixtures.make_seed("b", "t:y", "a")] as Array[EntitySeed]
	_expect_error(cyc.validate(), "parent_seed cycle")
	var anchors := AnchorCap.new()
	var spec := AnchorSpec.new()
	spec.id = &"surface"
	spec.pose = &"sit"
	anchors.anchors = [spec] as Array[AnchorSpec]
	_expect_error(anchors.validate(), "reserved slot name")


func test_json_native_rejects_non_finite_floats() -> void:
	assert_false(ContentUtil.is_json_native({"v": NAN}))
	assert_false(ContentUtil.is_json_native([INF]))
	assert_true(ContentUtil.is_json_native({"v": 1.5}))


func test_entity_seed_props_json_native() -> void:
	var good: EntitySeed = ContentFixtures.make_seed("lamp", "core:lamp")
	good.props = {"state": "on", "n": 3, "f": 1.5, "b": true, "list": [1, "a", [2]], "d": {"k": &"v"}}
	assert_eq(good.validate().size(), 0)
	for bad_value: Variant in [Vector2(1, 2), Object.new(), Color.RED, [Vector2.ZERO], {"k": Vector2.ZERO}, Callable()]:
		var bad: EntitySeed = ContentFixtures.make_seed("x", "core:lamp")
		bad.props = {"v": bad_value}
		_expect_error(bad.validate(), "not JSON-native")
		if bad_value is Object:
			(bad_value as Object).free()
	var int_keys: EntitySeed = ContentFixtures.make_seed("x", "core:lamp")
	int_keys.props = {1: "a"}
	_expect_error(int_keys.validate(), "not JSON-native")


func test_entity_seed_fields() -> void:
	_expect_error(ContentFixtures.make_seed("", "core:lamp").validate(), "seed_id is empty")
	_expect_error(ContentFixtures.make_seed("a", "lamp").validate(), "not a valid id")
	_expect_error(ContentFixtures.make_seed("a", "core:lamp", "a").validate(), "own parent")
	var no_slot: EntitySeed = ContentFixtures.make_seed("a", "core:lamp", "b")
	no_slot.slot = &""
	_expect_error(no_slot.validate(), "no slot")


func test_room_def() -> void:
	assert_eq(ContentFixtures.room().validate().size(), 0)
	var small: RoomDef = ContentFixtures.room()
	small.size = Vector2(1920, 1080)
	_expect_error(small.validate(), "minimum 1920x1440")
	var exact: RoomDef = ContentFixtures.room()
	exact.size = Vector2(1920, 1440)
	assert_eq(exact.validate().size(), 0)
	var no_bg: RoomDef = ContentFixtures.room()
	no_bg.background = null
	_expect_error(no_bg.validate(), "background")
	var floor_bad: RoomDef = ContentFixtures.room()
	floor_bad.floor_y = 5000.0
	_expect_error(floor_bad.validate(), "floor_y")
	var odd: RoomDef = ContentFixtures.room()
	odd.surfaces = PackedVector2Array([Vector2(0, 100)])
	_expect_error(odd.validate(), "odd point count")
	_expect_error(ContentFixtures.room("Room").validate(), "id 'Room'")


func test_room_seeds() -> void:
	var dup: RoomDef = ContentFixtures.room()
	dup.seeds = [ContentFixtures.make_seed("a", "t:x"), ContentFixtures.make_seed("a", "t:y")] as Array[EntitySeed]
	_expect_error(dup.validate(), "duplicate seed_id 'a'")
	var dangling: RoomDef = ContentFixtures.room()
	dangling.seeds = [ContentFixtures.make_seed("a", "t:x", "nope")] as Array[EntitySeed]
	_expect_error(dangling.validate(), "parent_seed 'nope' does not exist")
	var ok: RoomDef = ContentFixtures.room()
	ok.seeds = [ContentFixtures.make_seed("a", "t:x"), ContentFixtures.make_seed("b", "t:y", "a")] as Array[EntitySeed]
	assert_eq(ok.validate().size(), 0)


func test_room_exit() -> void:
	var exit := RoomExit.new()
	exit.to = &"t:other"
	exit.rect = Rect2(0, 0, 100, 100)
	assert_eq(exit.validate().size(), 0)
	exit.to = &"other"
	exit.rect = Rect2()
	var errors: PackedStringArray = exit.validate()
	_expect_error(errors, "not a valid room id")
	_expect_error(errors, "rect is empty")


func test_feedback_cue() -> void:
	assert_eq(ContentFixtures.cue().validate().size(), 0)
	_expect_error(ContentFixtures.cue("explode").validate(), "not a known feedback event")
	var bad: FeedbackCueDef = ContentFixtures.cue()
	bad.material = &"glass"
	bad.pitch_jitter = -1.0
	bad.haptic_ms = -5
	bad.squash = -0.5
	bad.sounds = [null] as Array[AudioStream]
	var errors: PackedStringArray = bad.validate()
	for fragment: String in ["material", "pitch_jitter", "haptic_ms", "squash", "sounds[0]"]:
		_expect_error(errors, fragment)


func test_def_set_pack_and_index() -> void:
	assert_eq(ContentFixtures.full_set().validate().size(), 0)
	var bad := DefSet.new()
	bad.items = [ContentFixtures.item("Bad")] as Array[ItemDef]
	_expect_error(bad.validate(), "item 'Bad'")
	var pack := PackManifest.new()
	pack.id = &"Core"
	pack.sets = [null] as Array[DefSet]
	var errors: PackedStringArray = pack.validate()
	_expect_error(errors, "pack id 'Core'")
	_expect_error(errors, "sets[0] is null")
	var index := ContentIndex.new()
	var one := PackManifest.new()
	one.id = &"a"
	var two := PackManifest.new()
	two.id = &"a"
	index.packs = [one, two] as Array[PackManifest]
	_expect_error(index.validate(), "duplicate pack id")


func test_manifest_aliases_reserved() -> void:
	var pack := PackManifest.new()
	var aliases: Dictionary[StringName, StringName] = {&"old:thing": &"core:thing"}
	pack.aliases = aliases
	assert_eq(pack.aliases[&"old:thing"], &"core:thing")
	pack.id = &"core"
	assert_eq(pack.validate().size(), 0)


func test_roundtrip_every_capability_kind() -> void:
	var original: DefSet = ContentFixtures.full_set()
	# PlaceholderTexture2D is not saveable by path, so swap in the real placeholder textures.
	var tex: Texture2D = load("res://assets/core/_placeholder/box.svg")
	_retexture(original, tex)
	assert_eq(ResourceSaver.save(original, TEMP_PATH), OK)
	var loaded: Dictionary = LoadLogger.load_capturing(TEMP_PATH)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEMP_PATH))
	assert_eq(loaded["errors"], [] as Array[String], "clean load")
	var copy: DefSet = loaded["resource"]
	assert_not_null(copy)
	if copy == null:
		return
	assert_eq(copy.items.size(), 2)
	assert_eq(copy.characters.size(), 1)
	assert_eq(copy.rooms.size(), 1)
	assert_eq(copy.cues.size(), 1)
	var sink: ItemDef = copy.items[0]
	assert_eq(sink.capabilities.size(), 7)
	var kinds: Array[Script] = [DraggableCap, SurfaceCap, ContainerCap, StatefulCap, AnchorCap, WearableCap, HoldableCap]
	for i: int in kinds.size():
		assert_true(is_instance_of(sink.capabilities[i], kinds[i]), "capability %d kind" % i)
	assert_eq((sink.capabilities[1] as SurfaceCap).segments, PackedVector2Array([Vector2(-50, -100), Vector2(50, -100)]))
	assert_eq((sink.capabilities[3] as StatefulCap).states.size(), 2)
	assert_eq((sink.capabilities[4] as AnchorCap).anchors.size(), 2)
	assert_eq((sink.capabilities[5] as WearableCap).pieces.size(), 2)
	var kid: CharacterDef = copy.characters[0]
	assert_eq(kid.parts.size(), ContentUtil.RIG_PARTS.size())
	assert_eq(kid.palette, original.characters[0].palette)
	assert_eq(kid.expressions.size(), 1)
	assert_true(kid.parts.is_typed(), "parts stays a typed dictionary")
	assert_eq(kid.parts.get_typed_key_builtin(), TYPE_STRING_NAME)
	assert_eq(copy.rooms[0].seeds.size(), 2)
	assert_eq(copy.rooms[0].seeds[1].parent_seed, &"a")
	assert_eq(copy.validate().size(), 0)


func _retexture(set: DefSet, tex: Texture2D) -> void:
	for def: ItemDef in set.items:
		def.texture = tex
		for cap: Capability in def.capabilities:
			if cap is WearableCap:
				for p: WearPiece in (cap as WearableCap).pieces:
					p.texture = tex
	for kid: CharacterDef in set.characters:
		for part: StringName in kid.parts:
			kid.parts[part] = tex
		for key: StringName in kid.expressions:
			kid.expressions[key].eyes = tex
			kid.expressions[key].mouth = tex
	for room: RoomDef in set.rooms:
		room.background = tex


func test_wrong_kind_element_is_detected_at_text_level() -> void:
	# The engine would log an error and empty `items`; loading that file here would fail the run
	# (runner rule 4), so the same condition is checked on the text the way the validator does.
	var text: String = """[gd_resource type="Resource" script_class="DefSet" format=3]

[ext_resource type="Script" path="res://scripts/content/def_set.gd" id="1_a"]
[ext_resource type="Script" path="res://scripts/content/character_def.gd" id="2_b"]

[sub_resource type="Resource" id="Resource_x"]
script = ExtResource("2_b")

[resource]
script = ExtResource("1_a")
items = Array[ExtResource("1_a")]([SubResource("Resource_x")])
"""
	var counts: Dictionary = LoadLogger.text_counts(text)
	assert_eq(counts["resource"]["items"], 1, "text has one element")
	var as_engine_would_load := DefSet.new()
	var errors: Array[String] = LoadLogger.check_text(text, as_engine_would_load, "user://nothing.tres")
	assert_eq(errors.size(), 1)
	if errors.size() == 1:
		assert_true(errors[0].contains("text has 1 elements, loaded 0"), errors[0])


func test_text_counting_handles_dictionaries_and_empty() -> void:
	var text: String = """[resource]
items = Array[ExtResource("1")]([])
parts = Dictionary[StringName, Texture2D]({
&"a": ExtResource("2"),
&"b, c": ExtResource("3")
})
tags = PackedStringArray("a", "b")
"""
	var counts: Dictionary = LoadLogger.text_counts(text)["resource"]
	assert_eq(counts["items"], 0)
	assert_eq(counts["parts"], 2)
	assert_false(counts.has("tags"))


func test_text_counting_handles_escaped_quotes() -> void:
	var text: String = '[resource]\nprops = Dictionary[StringName, String]({\n&"a": "he said \\"hi, there\\"",\n&"b": "c"\n})\n'
	assert_eq(LoadLogger.text_counts(text)["resource"]["props"], 2)
