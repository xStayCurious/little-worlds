extends TestCase

const BEDROOM: StringName = &"core:bedroom"
const JUNIPER: StringName = &"core:juniper"
const THEO: StringName = &"core:theo"


func test_existing_bedroom_save_adopts_new_character_seeds_once() -> void:
	var shipped: ContentIndex = load("res://content/index.tres") as ContentIndex
	var legacy_pack: PackManifest = shipped.packs[0].duplicate() as PackManifest
	legacy_pack.sets = legacy_pack.sets.duplicate()
	var bedroom_set: DefSet = load("res://content/core/sets/bedroom.tres") as DefSet
	var legacy_set: DefSet = bedroom_set.duplicate() as DefSet
	var legacy_room: RoomDef = bedroom_set.rooms[0].duplicate() as RoomDef
	var seeds: Array[EntitySeed] = []
	for entry: EntitySeed in legacy_room.seeds:
		if entry.def not in [JUNIPER, THEO, &"core:toy_train", &"core:stacking_rings", &"core:craft_table"]:
			seeds.append(entry)
	legacy_room.seeds = seeds
	legacy_set.rooms = [legacy_room]
	legacy_pack.sets[legacy_pack.sets.find(bedroom_set)] = legacy_set
	var legacy_index := ContentIndex.new()
	legacy_index.packs = [legacy_pack]
	var registry := ContentRegistry.new()
	registry.load_index(legacy_index)
	var before := WorldState.new()
	var commands := WorldCommands.new(before, registry)
	commands.set_active_room(BEDROOM)
	assert_eq(before.entities.size(), 12)
	var expected: int = bedroom_set.rooms[0].seeds.size()
	var lamp: EntityState = _find(before, &"core:bedside_lamp")
	var box: EntityState = _find(before, &"core:toy_box")
	var ball: EntityState = _find(before, &"core:beach_ball")
	assert_true(commands.cycle_state(lamp.uid).ok)
	assert_true(commands.attach(ball.uid, box.uid, &"contents").ok)
	var raw: Dictionary = SaveCodec.parse_text(SaveCodec.to_text(before)) as Dictionary
	var upgraded: WorldState = SaveCodec.decode(raw)
	registry.load_index(shipped)
	assert_true(SaveRepair.run(upgraded, registry).is_empty())

	commands = WorldCommands.new(upgraded, registry)
	commands.set_active_room(BEDROOM)
	assert_eq(upgraded.entities.size(), expected)
	assert_eq(upgraded.get_entity(lamp.uid).props, lamp.props)
	assert_eq(upgraded.get_entity(box.uid).pos, box.pos)
	assert_eq(upgraded.get_entity(ball.uid).parent_uid, box.uid)
	for id: StringName in [JUNIPER, THEO]:
		assert_not_null(_find(upgraded, id))
	var juniper: EntityState = _find(upgraded, JUNIPER)
	assert_true(commands.move_to_room(juniper.uid, &"core:placeholder_room", Vector2(800, 1060)).ok)
	upgraded = SaveCodec.decode(SaveCodec.parse_text(SaveCodec.to_text(upgraded)) as Dictionary)
	commands = WorldCommands.new(upgraded, registry)
	commands.set_active_room(BEDROOM)
	commands.set_active_room(BEDROOM)
	assert_eq(upgraded.entities.size(), expected)
	assert_eq(_find(upgraded, JUNIPER).uid, juniper.uid)
	assert_eq(_find(upgraded, JUNIPER).room_id, &"core:placeholder_room")


func _find(state: WorldState, definition: StringName) -> EntityState:
	for e: EntityState in state.entities.values():
		if e.def_id == definition:
			return e
	return null
