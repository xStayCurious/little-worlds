extends SaveTestCase
## T26: whole Dev 0.0.3 saves (schema 1 JSON fixtures, see tests/fixtures/saves/gen_v003_saves.py) go through the codec,
## the repair pass, the room seeding and the file layer. Nothing may be lost, duplicated or moved twice.

const GARDEN_FIXTURE: String = "res://tests/fixtures/saves/v003_garden_populated.json"
const BEDROOM_FIXTURE: String = "res://tests/fixtures/saves/v003_bedroom_customized.json"
const NOW: int = 1_765_500_000

var _registry: ContentRegistry


func _reg() -> ContentRegistry:
	if _registry == null:
		_registry = ContentRegistry.new()
		_registry.load_index(load("res://content/index.tres") as ContentIndex)
	return _registry


func _text(path: String) -> String:
	return FileAccess.get_file_as_string(path)


func _raw(path: String) -> Dictionary:
	return SaveCodec.parse_text(_text(path)) as Dictionary


func _rows(path: String) -> Dictionary:
	var out: Dictionary = {}
	for row: Dictionary in _raw(path)["entities"]:
		out[int(row["uid"])] = row
	return out


func _load(path: String) -> WorldState:
	var decoded: SaveCodec.Decoded = SaveCodec.decode_full(_raw(path), SaveMigrations.new())
	assert_not_null(decoded.state, "%s decodes: %s" % [path, decoded.error])
	assert_eq(decoded.migrated_from, 1)
	return decoded.state


func _by_seed(state: WorldState, room: StringName, seed_id: StringName) -> EntityState:
	for e: EntityState in state.entities.values():
		if e.seed_room == room and e.seed_id == seed_id:
			return e
	return null


func _same_except_pos(state: WorldState, path: String) -> void:
	var rows: Dictionary = _rows(path)
	assert_eq(state.entities.size(), rows.size(), "no entity lost or added")
	for uid: int in rows:
		var row: Dictionary = rows[uid]
		var e: EntityState = state.get_entity(uid)
		assert_not_null(e, "uid %d kept" % uid)
		if e == null:
			continue
		assert_eq(String(e.def_id), row["def"])
		assert_eq(String(e.seed_id), row["seed"])
		assert_eq(String(e.seed_room), row["seed_room"])
		assert_eq(String(e.room_id), row["room"])
		assert_eq(e.parent_uid, int(row["parent"]))
		assert_eq(String(e.slot), row["slot"])
		assert_eq(e.z, int(row["z"]))
		assert_eq(e.props, SaveCodec.normalize_numbers(row["props"]), "props of uid %d" % uid)
		if e.parent_uid != 0:
			assert_eq(e.pos, Vector2(float((row["pos"] as Array)[0]), float((row["pos"] as Array)[1])), "child uid %d keeps its relative data" % uid)


func test_populated_garden_keeps_everything_and_moves_defaults() -> void:
	var state: WorldState = _load(GARDEN_FIXTURE)
	_same_except_pos(state, GARDEN_FIXTURE)
	var garden: StringName = &"core:garden"
	for plot: StringName in [&"plot_a", &"plot_b", &"plot_c"]:
		assert_eq(_by_seed(state, garden, plot).pos, RoomLayoutTables.NEW[garden][plot], "%s at its new default" % plot)
	assert_eq(_by_seed(state, garden, &"plot_a").props["state"], "carrot_sprout", "growth stage survives")
	assert_eq(_by_seed(state, garden, &"plot_b").props["state"], "tomato_mature")
	assert_eq(_by_seed(state, garden, &"plot_c").props["state"], "sunflower_planted")
	assert_eq(_by_seed(state, garden, &"tomato_packet").pos, RoomLayoutTables.NEW[garden][&"tomato_packet"])
	var moved: EntityState = _by_seed(state, garden, &"carrot_packet")
	assert_eq(moved.pos, RoomLayoutMigration.remap_position(garden, Vector2(900, 1100)), "the dragged packet keeps its relative place")
	assert_ne(moved.pos, RoomLayoutTables.NEW[garden][&"carrot_packet"])
	var table: EntityState = _by_seed(state, garden, &"picnic_table")
	assert_eq(_by_seed(state, garden, &"watering_can").parent_uid, table.uid, "the can still rests on its table")
	assert_eq(RoomGeometry.room_position(state, _by_seed(state, garden, &"watering_can").uid).x, table.pos.x - 100.0, "and travelled with it")
	var bucket: EntityState = _by_seed(state, garden, &"bucket")
	var stored: Array[EntityState] = state.children_of(bucket.uid)
	assert_eq(stored.size(), 1, "the stored harvest is still in the bucket")
	var loose: int = 0
	for e: EntityState in state.entities.values():
		if e.seed_id == &"" and e.parent_uid == 0 and String(e.def_id).begins_with("core:harvest_"):
			loose += 1
			assert_true(e.pos.x >= 60.0 and e.pos.x <= 7620.0, "harvest inside the room")
	assert_eq(loose, 3)


func test_customized_bedroom_keeps_characters_stored_items_and_toggles() -> void:
	var state: WorldState = _load(BEDROOM_FIXTURE)
	_same_except_pos(state, BEDROOM_FIXTURE)
	var bed_room: StringName = &"core:bedroom"
	var juniper: EntityState = _by_seed(state, bed_room, &"juniper")
	var bed: EntityState = _by_seed(state, bed_room, &"bed")
	assert_eq(juniper.parent_uid, bed.uid, "still seated on the bed")
	assert_eq(juniper.slot, &"sit")
	assert_eq(bed.pos, RoomLayoutTables.NEW[bed_room][&"bed"])
	var theo: EntityState = _by_seed(state, bed_room, &"theo")
	assert_eq(theo.pos, RoomLayoutTables.NEW[bed_room][&"theo"])
	assert_eq(_by_seed(state, bed_room, &"teddy").parent_uid, theo.uid, "still held by Theo")
	var box: EntityState = _by_seed(state, bed_room, &"toy_box")
	assert_eq(state.children_of(box.uid, &"contents").size(), 2, "toy box contents kept")
	assert_eq(_by_seed(state, bed_room, &"lamp").props["state"], "on")
	assert_eq(_by_seed(state, bed_room, &"curtains").props["state"], "closed")
	var rings: EntityState = _by_seed(state, bed_room, &"rings")
	assert_eq(RoomLayoutMigration._blocking(bed_room, rings.pos.x, rings.pos.y), -1, "a customized item is never left inside the toy box")
	assert_ne(rings.pos, RoomLayoutTables.NEW[bed_room][&"rings"])
	assert_eq(_by_seed(state, bed_room, &"car").pos, RoomLayoutMigration.remap_position(bed_room, Vector2(700, 1120)))
	var away: EntityState = null
	for e: EntityState in state.entities.values():
		if e.room_id == &"core:garden" and e.def_id == &"core:toy_car":
			away = e
	assert_eq(away.pos, RoomLayoutMigration.remap_position(&"core:garden", Vector2(2200, 1150)), "a toy carried to the garden is remapped by the garden's rule")


func test_migrated_worlds_pass_repair_and_the_invariants() -> void:
	for path: String in [GARDEN_FIXTURE, BEDROOM_FIXTURE]:
		var state: WorldState = _load(path)
		assert_eq(SaveRepair.run(state, _reg()), PackedStringArray(), "%s needs no repair" % path)
		assert_eq(WorldInvariants.check(state, _reg(), false), PackedStringArray())


func test_new_furniture_appears_once_and_nothing_is_duplicated_or_moved_by_seeding() -> void:
	for path: String in [GARDEN_FIXTURE, BEDROOM_FIXTURE]:
		var state: WorldState = _load(path)
		var before: Dictionary = {}
		for e: EntityState in state.entities.values():
			before[e.uid] = e.pos
		var commands := WorldCommands.new(state, _reg())
		for room: StringName in [&"core:bedroom", &"core:garden"]:
			commands.set_active_room(room)
		commands.set_active_room(&"core:bedroom")
		var seen: Dictionary = {}
		for e: EntityState in state.entities.values():
			if e.seed_id != &"":
				var key: String = "%s/%s" % [e.seed_room, e.seed_id]
				assert_false(seen.has(key), "%s exists once" % key)
				seen[key] = true
		for uid: int in before:
			assert_eq(state.get_entity(uid).pos, before[uid], "seeding does not move uid %d" % uid)
		assert_eq(state.entities.size(), before.size() + 4, "only the craft table and three orchard markers were added")
		assert_not_null(_by_seed(state, &"core:bedroom", &"craft_table"))
		for id: StringName in [&"apple_tree_small", &"apple_tree_big", &"apple_tree_far"]:
			var tree: EntityState = _by_seed(state, &"core:garden", id)
			assert_not_null(tree)
			if tree != null:
				assert_eq(tree.def_id, AppleOrchard.TREE)
				assert_eq(AppleOrchard.picked(tree), 0)


func test_second_encode_decode_never_repositions_anything() -> void:
	var state: WorldState = _load(GARDEN_FIXTURE)
	var text: String = SaveCodec.to_text(state, 5)
	var again: SaveCodec.Decoded = SaveCodec.decode_full(SaveCodec.parse_text(text) as Dictionary, SaveMigrations.new())
	assert_eq(again.migrated_from, 0, "schema 2 files are not migrated")
	assert_eq(int(again.state.extra.get("room_layout", 0)), 2, "the marker is saved")
	var settled: String = SaveCodec.to_text(again.state, 5)
	var third: SaveCodec.Decoded = SaveCodec.decode_full(SaveCodec.parse_text(settled) as Dictionary, SaveMigrations.new())
	assert_eq(SaveCodec.to_text(third.state, 5), settled, "stable from the second save on")
	for e: EntityState in again.state.entities.values():
		assert_eq(third.state.get_entity(e.uid).pos, e.pos, "uid %d did not move" % e.uid)
		assert_eq(e.pos, state.get_entity(e.uid).pos)


func test_pre_migration_copy_is_written_first_and_never_overwritten() -> void:
	var store: SaveStore = new_store()
	var original: String = _text(GARDEN_FIXTURE)
	put(store, "world.json", original)
	var out: SaveFiles.LoadOutcome = SaveFiles.load_best(store, SaveMigrations.new(), NOW)
	assert_eq(out.migrated_from, 1)
	assert_eq(out.pre_migration_backup, "world.pre-migration-s1.json")
	assert_eq(store.read_text("world.pre-migration-s1.json"), original, "the copy is the file as it was")
	assert_eq(store.read_text("world.json"), original, "loading alone does not touch the primary")
	assert_false(out.write_blocked)
	assert_eq(SaveFiles.write(store, SaveCodec.to_text(out.state, 2_000_000_000)), OK)
	assert_eq(store.read_text("world.pre-migration-s1.json"), original, "still intact after the first migrated write")
	var second: SaveFiles.LoadOutcome = SaveFiles.load_best(store, SaveMigrations.new(), NOW)
	assert_eq(second.migrated_from, 0, "the migrated file is not migrated again")
	for i: int in 3:
		SaveFiles.write(store, SaveCodec.to_text(second.state, 2_000_000_001 + i))
	assert_eq(store.read_text("world.pre-migration-s1.json"), original, "later saves and rotations never touch it")
	var third: SaveFiles.LoadOutcome = SaveFiles.load_best(store, SaveMigrations.new(), NOW)
	assert_eq(_by_seed(third.state, &"core:garden", &"plot_a").pos, RoomLayoutTables.NEW[&"core:garden"][&"plot_a"], "nothing moved again")


func test_a_relaunch_before_the_first_save_migrates_the_same_way() -> void:
	var store: SaveStore = new_store()
	put(store, "world.json", _text(BEDROOM_FIXTURE))
	var first: SaveFiles.LoadOutcome = SaveFiles.load_best(store, SaveMigrations.new(), NOW)
	var second: SaveFiles.LoadOutcome = SaveFiles.load_best(store, SaveMigrations.new(), NOW)
	assert_eq(SaveCodec.to_text(first.state, 7), SaveCodec.to_text(second.state, 7))
	assert_eq(with_prefix(store, "world.pre-migration"), ["world.pre-migration-s1.json"])


func test_a_failed_pre_migration_copy_blocks_writes_and_keeps_the_original() -> void:
	var store: SaveFaultStore = new_fault_store()
	var original: String = _text(GARDEN_FIXTURE)
	put(store, "world.json", original)
	store.fail_renames["world.pre-migration-s1.json.part>world.pre-migration-s1.json"] = true
	var out: SaveFiles.LoadOutcome = SaveFiles.load_best(store, SaveMigrations.new(), NOW)
	assert_not_null(out.state, "the player still gets their world")
	assert_true(out.write_blocked)
	assert_eq(out.pre_migration_backup, "")
	assert_eq(store.read_text("world.json"), original)


func test_corrupt_saves_are_still_quarantined_not_migrated() -> void:
	var store: SaveStore = new_store()
	var broken: String = _text(GARDEN_FIXTURE).replace("\"next_uid\": 61", "\"next_uid\": \"x\"").replace("\"entities\": [", "\"entities\": [7, ")
	put(store, "world.json", broken)
	var out: SaveFiles.LoadOutcome = SaveFiles.load_best(store, SaveMigrations.new(), NOW)
	assert_null(out.state)
	assert_eq(out.quarantined.size(), 1)
	assert_eq(store.read_text(out.quarantined[0]), broken)
	assert_eq(with_prefix(store, "world.pre-migration"), [])
