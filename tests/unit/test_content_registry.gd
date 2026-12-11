extends TestCase

const PLACEHOLDER_ITEMS: Array[StringName] = [&"core:box", &"core:lamp", &"core:chest", &"core:table", &"core:ball"]


func _has_error(errors: PackedStringArray, fragment: String) -> bool:
	for message: String in errors:
		if message.contains(fragment):
			return true
	return false


func _expect_error(errors: PackedStringArray, fragment: String) -> void:
	assert_true(_has_error(errors, fragment), "expected an error containing '%s', got %s" % [fragment, errors])


func assert_same(actual: Object, expected: Object, message: String = "expected the same object") -> void:
	assert_true(actual == expected, message)


func _set_of(items: Array[ItemDef]) -> DefSet:
	var set := DefSet.new()
	set.items = items
	return set


func _registry(pack_id: String, sets: Array[DefSet]) -> ContentRegistry:
	var registry := ContentRegistry.new()
	registry.load_index(ContentFixtures.index(pack_id, sets))
	return registry


func test_fixture_registry_lookup() -> void:
	var lamp: ItemDef = ContentFixtures.item("t:lamp", [ContentFixtures.stateful()] as Array[Capability])
	var set: DefSet = _set_of([lamp, ContentFixtures.item("t:box")] as Array[ItemDef])
	var room: RoomDef = ContentFixtures.room("t:room")
	room.seeds = [ContentFixtures.make_seed("lamp", "t:lamp")] as Array[EntitySeed]
	set.rooms = [room] as Array[RoomDef]
	set.characters = [ContentFixtures.character("t:kid")] as Array[CharacterDef]
	var registry: ContentRegistry = _registry("t", [set] as Array[DefSet])
	assert_eq(registry.validate().size(), 0)
	assert_true(registry.has_def(&"t:lamp"))
	assert_same(registry.get_def(&"t:lamp"), lamp)
	assert_not_null(registry.get_def(&"t:kid"))
	assert_same(registry.get_room(&"t:room"), room)
	assert_false(registry.has_def(&"t:missing"))
	assert_null(registry.get_def(&"t:missing"))
	assert_null(registry.get_room(&"t:missing"))
	assert_null(registry.get_def(&""))


func test_get_cap() -> void:
	var cap: StatefulCap = ContentFixtures.stateful()
	var lamp: ItemDef = ContentFixtures.item("t:lamp", [DraggableCap.new(), cap] as Array[Capability])
	var registry: ContentRegistry = _registry("t", [_set_of([lamp] as Array[ItemDef])] as Array[DefSet])
	assert_same(registry.get_cap(lamp, StatefulCap), cap)
	assert_not_null(registry.get_cap(lamp, DraggableCap))
	assert_null(registry.get_cap(lamp, SurfaceCap))
	assert_null(registry.get_cap(null, SurfaceCap))
	assert_not_null(registry.get_cap(lamp, Capability), "base class matches any capability")


func test_duplicate_id_in_same_pack() -> void:
	var a: ItemDef = ContentFixtures.item("t:box")
	var b: ItemDef = ContentFixtures.item("t:box")
	var registry: ContentRegistry = _registry("t", [_set_of([a] as Array[ItemDef]), _set_of([b] as Array[ItemDef])] as Array[DefSet])
	_expect_error(registry.validate(), "duplicate id 't:box'")
	assert_same(registry.get_def(&"t:box"), a, "first definition wins")


func test_cross_pack_duplicate() -> void:
	var one := PackManifest.new()
	one.id = &"a"
	one.sets = [_set_of([ContentFixtures.item("a:x")] as Array[ItemDef])] as Array[DefSet]
	var two := PackManifest.new()
	two.id = &"b"
	two.sets = [_set_of([ContentFixtures.item("a:x")] as Array[ItemDef])] as Array[DefSet]
	var index := ContentIndex.new()
	index.packs = [one, two] as Array[PackManifest]
	var registry := ContentRegistry.new()
	registry.load_index(index)
	var errors: PackedStringArray = registry.validate()
	_expect_error(errors, "does not start with its pack id 'b:'")
	assert_same(registry.get_def(&"a:x"), one.sets[0].items[0], "first pack wins")
	var same_id := PackManifest.new()
	same_id.id = &"b"
	same_id.sets = [_set_of([ContentFixtures.item("b:x")] as Array[ItemDef])] as Array[DefSet]
	var index2 := ContentIndex.new()
	index2.packs = [same_id, same_id] as Array[PackManifest]
	var registry2 := ContentRegistry.new()
	registry2.load_index(index2)
	_expect_error(registry2.validate(), "duplicate pack id 'b'")
	_expect_error(registry2.validate(), "duplicate id 'b:x'")


func test_id_prefix_must_equal_pack() -> void:
	var registry: ContentRegistry = _registry("core", [_set_of([ContentFixtures.item("other:x")] as Array[ItemDef])] as Array[DefSet])
	_expect_error(registry.validate(), "does not start with its pack id 'core:'")
	assert_false(registry.has_def(&"other:x"))


func test_invalid_defs_reported_valid_defs_still_served() -> void:
	var good: ItemDef = ContentFixtures.item("t:good")
	var bad: ItemDef = ContentFixtures.item("t:bad")
	bad.texture = null
	var registry: ContentRegistry = _registry("t", [_set_of([bad, good] as Array[ItemDef])] as Array[DefSet])
	_expect_error(registry.validate(), "t:bad")
	assert_true(registry.has_def(&"t:good"))
	assert_false(registry.has_def(&"t:bad"))
	var junk: ItemDef = ContentFixtures.item("Junk")
	var registry2: ContentRegistry = _registry("t", [_set_of([junk] as Array[ItemDef])] as Array[DefSet])
	assert_false(registry2.validate().is_empty())


func test_dangling_references() -> void:
	var room: RoomDef = ContentFixtures.room("t:room")
	room.seeds = [ContentFixtures.make_seed("a", "t:ghost")] as Array[EntitySeed]
	var exit := RoomExit.new()
	exit.to = &"t:nowhere"
	exit.rect = Rect2(0, 0, 10, 10)
	room.exits = [exit] as Array[RoomExit]
	var set := DefSet.new()
	set.rooms = [room] as Array[RoomDef]
	var registry: ContentRegistry = _registry("t", [set] as Array[DefSet])
	var errors: PackedStringArray = registry.validate()
	_expect_error(errors, "unknown def 't:ghost'")
	_expect_error(errors, "unknown room 't:nowhere'")
	assert_not_null(registry.get_room(&"t:room"), "the room is still served")


func test_duplicate_cue_and_null_entries() -> void:
	var set := DefSet.new()
	set.cues = [ContentFixtures.cue("drop"), ContentFixtures.cue("drop"), ContentFixtures.cue("pickup")] as Array[FeedbackCueDef]
	set.items = [null] as Array[ItemDef]
	var registry: ContentRegistry = _registry("t", [set, null] as Array[DefSet])
	var errors: PackedStringArray = registry.validate()
	_expect_error(errors, "duplicate cue")
	_expect_error(errors, "null def")
	_expect_error(errors, "sets[1] is null")
	assert_eq(registry.cues().size(), 2)


func test_null_index_and_reload_resets() -> void:
	var registry := ContentRegistry.new()
	registry.load_index(null)
	assert_false(registry.validate().is_empty())
	registry.load_index(ContentFixtures.index("t", [_set_of([ContentFixtures.item("t:a")] as Array[ItemDef])] as Array[DefSet]))
	assert_eq(registry.validate().size(), 0)
	assert_true(registry.has_def(&"t:a"))
	registry.load_index(ContentFixtures.index("t", [] as Array[DefSet]))
	assert_false(registry.has_def(&"t:a"))


func test_aliases_field_present_but_unused() -> void:
	var pack := PackManifest.new()
	pack.id = &"t"
	var aliases: Dictionary[StringName, StringName] = {&"t:old": &"t:new"}
	pack.aliases = aliases
	pack.sets = [_set_of([ContentFixtures.item("t:new")] as Array[ItemDef])] as Array[DefSet]
	var index := ContentIndex.new()
	index.packs = [pack] as Array[PackManifest]
	var registry := ContentRegistry.new()
	registry.load_index(index)
	assert_eq(registry.validate().size(), 0)
	assert_false(registry.has_def(&"t:old"), "aliases are not resolved before Phase 2")


func _real_registry() -> ContentRegistry:
	var index: ContentIndex = load("res://content/index.tres") as ContentIndex
	assert_not_null(index, "content/index.tres loads as a ContentIndex")
	var registry := ContentRegistry.new()
	registry.load_index(index)
	return registry


func test_real_index_is_valid() -> void:
	var registry: ContentRegistry = _real_registry()
	assert_eq(registry.validate(), PackedStringArray(), "shipped content validates clean")
	var index: ContentIndex = load("res://content/index.tres")
	assert_eq(index.validate(), PackedStringArray())
	assert_eq(index.packs.size(), 1)
	assert_eq(index.packs[0].id, &"core")
	assert_true(registry.room_ids().has(&"core:garden"), "garden is registered by the core manifest")
	assert_true(registry.has_def(&"core:garden_plot"), "gardening is registered by the core manifest")


func test_real_pack_set_files_load_cleanly() -> void:
	for name: String in ["placeholder", "feedback", "characters", "clothing", "bedroom", "garden", "gardening"]:
		var path: String = "res://content/core/sets/%s.tres" % name
		var loaded: Dictionary = LoadLogger.load_capturing(path)
		assert_eq(loaded["errors"], [] as Array[String], path)
		assert_true(loaded["resource"] is DefSet, path)
	assert_true(LoadLogger.load_capturing("res://content/core/pack.tres")["errors"].is_empty())
	assert_true(LoadLogger.load_capturing("res://content/index.tres")["errors"].is_empty())


func test_placeholder_defs_resolve() -> void:
	var registry: ContentRegistry = _real_registry()
	for id: StringName in PLACEHOLDER_ITEMS:
		var def: EntityDef = registry.get_def(id)
		assert_not_null(def, String(id))
		if def != null:
			assert_true(def is ItemDef and (def as ItemDef).texture != null, "%s has a texture" % id)
	assert_not_null(registry.get_def(&"core:kid") as CharacterDef)
	var lamp: EntityDef = registry.get_def(&"core:lamp")
	assert_null(registry.get_cap(lamp, DraggableCap), "the lamp is furniture")
	var state_cap: StatefulCap = registry.get_cap(lamp, StatefulCap) as StatefulCap
	assert_eq(state_cap.states.size(), 2)
	assert_true(state_cap.tap_cycles)
	assert_eq(state_cap.states[0].id, &"off")
	assert_eq((registry.get_cap(registry.get_def(&"core:chest"), ContainerCap) as ContainerCap).capacity, 4)
	assert_null(registry.get_cap(registry.get_def(&"core:chest"), DraggableCap))
	assert_not_null(registry.get_cap(registry.get_def(&"core:table"), SurfaceCap))
	assert_not_null(registry.get_cap(registry.get_def(&"core:box"), DraggableCap))
	assert_not_null(registry.get_cap(registry.get_def(&"core:ball"), DraggableCap))
	assert_true("toy" in registry.get_def(&"core:box").tags)


func test_placeholder_room_resolves() -> void:
	var room: RoomDef = _real_registry().get_room(&"core:placeholder_room")
	assert_not_null(room)
	assert_eq(room.size, Vector2(2560, 1440))
	assert_eq(room.floor_y, 1060.0)
	assert_true(room.seeds.size() >= 3)
	var with_parent: int = 0
	for entry: EntitySeed in room.seeds:
		if entry.parent_seed != &"":
			with_parent += 1
	assert_true(with_parent >= 1, "one seed has a parent_seed")


func test_content_autoload_forwards_to_registry() -> void:
	# The runner never names autoloads, so reach the node through the tree.
	var content: Node = host.get_tree().root.get_node_or_null("Content")
	assert_not_null(content, "Content autoload exists")
	if content == null:
		return
	assert_true(content.call("has_def", &"core:lamp"))
	assert_not_null(content.call("get_def", &"core:box"))
	assert_not_null(content.call("get_room", &"core:placeholder_room"))
	assert_null(content.call("get_def", &"core:nope"))
	assert_eq(content.call("validate"), PackedStringArray())
	var registry: ContentRegistry = content.get("registry")
	assert_not_null(registry.get_cap(registry.get_def(&"core:lamp"), StatefulCap))
	assert_not_null(content.call("get_cap", registry.get_def(&"core:lamp"), StatefulCap))
