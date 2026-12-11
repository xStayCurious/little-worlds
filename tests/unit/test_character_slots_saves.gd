extends WorldTestCase
## Dev 0.0.3 saves (T26 fixtures) gain slots and looks on upgrade without losing or duplicating anyone (T25).

const FIXTURES: Array[String] = ["res://tests/fixtures/saves/v003_bedroom_customized.json", "res://tests/fixtures/saves/v003_garden_populated.json"]


func _commands(path: String) -> WorldCommands:
	var registry := ContentRegistry.new()
	registry.load_index(load("res://content/index.tres") as ContentIndex)
	var raw: Dictionary = SaveCodec.parse_text(FileAccess.get_file_as_string(path)) as Dictionary
	var state: WorldState = SaveCodec.decode(raw, SaveMigrations.new())
	return WorldCommands.new(state, registry)


func test_old_saves_get_juniper_and_theo_in_their_slots_with_their_own_looks() -> void:
	for path: String in FIXTURES:
		var commands: WorldCommands = _commands(path)
		var before: Array[EntityState] = CharacterSlots.characters(commands.state, commands.content)
		var fingerprints: Dictionary = {}
		for e: EntityState in before:
			fingerprints[e.uid] = [e.room_id, e.parent_uid, e.pos, e.def_id]
		CharacterSlots.ensure(commands)
		var after: Array[EntityState] = CharacterSlots.characters(commands.state, commands.content)
		assert_eq(after.size(), before.size(), "%s: nobody added or lost" % path)
		var juniper: EntityState = CharacterSlots.in_slot(commands.state, commands.content, 1)
		var theo: EntityState = CharacterSlots.in_slot(commands.state, commands.content, 2)
		assert_eq(juniper.def_id if juniper != null else &"", &"core:juniper", path)
		assert_eq(theo.def_id if theo != null else &"", &"core:theo", path)
		assert_eq(juniper.props["appearance"], AppearanceOptions.from_def(commands.content.get_def(&"core:juniper") as CharacterDef), "authored look kept")
		assert_eq(juniper.props["appearance_origin"], juniper.props["appearance"])
		for e: EntityState in after:
			assert_eq([e.room_id, e.parent_uid, e.pos, e.def_id], fingerprints[e.uid], "%s: uid %d untouched apart from props" % [path, e.uid])
		assert_eq(CharacterSlots.ensure(commands), 0, "%s: idempotent" % path)
		assert_eq(WorldInvariants.check(commands.state, commands.content).size(), 0, path)
