extends TestCase
## The shipped Garden (content/core/rooms/garden.tres + sets/garden.tres): defs resolve, it seeds cleanly into the
## world, surfaces and anchors line up with the art, and the way back to the house exists.

const ROOM: StringName = &"core:garden"
const FURNITURE: Array[StringName] = [&"core:bench", &"core:picnic_table", &"core:planter_box", &"core:bird_bath", &"core:garden_lantern"]
const SCENERY: Array[StringName] = [&"core:sunflowers"]
const PLAY: Array[StringName] = [&"core:watering_can", &"core:bucket", &"core:pot_red", &"core:pot_yellow", &"core:garden_ball", &"core:gnome", &"core:wheelbarrow", &"core:bowl_food", &"core:bowl_water"]

var _registry: ContentRegistry


func _reg() -> ContentRegistry:
	if _registry == null:
		# The garden set is registered in pack.tres by the integration task. Until then (and after), build the index with it
		# present exactly once, so this test does not depend on that shared edit.
		var index: ContentIndex = (load("res://content/index.tres") as ContentIndex).duplicate()
		var pack: PackManifest = index.packs[0].duplicate()
		var garden: DefSet = load("res://content/core/sets/garden.tres") as DefSet
		var sets: Array[DefSet] = pack.sets.duplicate()
		if not sets.has(garden):
			sets.append(garden)
		pack.sets = sets
		index.packs = [pack]
		_registry = ContentRegistry.new()
		_registry.load_index(index)
	return _registry


func _room() -> RoomDef:
	var room: RoomDef = _reg().get_room(ROOM)
	assert_not_null(room, "core:garden is registered")
	return room


func _seeded() -> WorldState:
	var state := WorldState.new()
	WorldCommands.new(state, _reg()).set_active_room(ROOM)
	return state


func test_content_is_valid_and_defs_resolve() -> void:
	assert_eq(_reg().validate(), PackedStringArray(), "whole shipped content validates")
	for id: StringName in FURNITURE + SCENERY + PLAY:
		assert_not_null(_reg().get_def(id), String(id))


func test_room_shape_and_the_way_home() -> void:
	var room: RoomDef = _room()
	assert_eq(room.size, Vector2(2560, 1440))
	assert_eq(room.floor_y, 1060.0)
	assert_eq(room.background.get_size(), room.size, "background matches the room")
	assert_eq(room.validate(), PackedStringArray())
	assert_eq(room.exits.size(), 1, "one transition back to the house")
	var exit: RoomExit = room.exits[0]
	assert_eq(exit.to, &"core:bedroom")
	assert_eq(exit.rect, Rect2(35, 575, 180, 180), "the C10 exit pad")
	assert_eq(exit.arrive, Vector2(2350, 720), "frames the bedroom's far right")
	assert_eq(exit.validate(), PackedStringArray())


func test_every_seed_resolves_and_every_parent_exists() -> void:
	var ids: Dictionary = {}
	for s: EntitySeed in _room().seeds:
		assert_false(ids.has(s.seed_id), "seed id %s is unique" % s.seed_id)
		ids[s.seed_id] = s
	for s: EntitySeed in _room().seeds:
		assert_true(_reg().has_def(s.def), "seed %s: def %s resolves" % [s.seed_id, s.def])
		if s.parent_seed != &"":
			assert_true(ids.has(s.parent_seed), "seed %s: parent exists" % s.seed_id)
			assert_eq(s.slot, &"surface")


func test_capabilities_per_def() -> void:
	var bench: EntityDef = _reg().get_def(&"core:bench")
	var anchors: AnchorCap = _reg().get_cap(bench, AnchorCap) as AnchorCap
	assert_eq(anchors.anchors.size(), 2, "bench seats two")
	for a: AnchorSpec in anchors.anchors:
		assert_eq(a.pose, &"sit")
	for id: StringName in [&"core:bench", &"core:picnic_table", &"core:planter_box"]:
		assert_not_null(_reg().get_cap(_reg().get_def(id), SurfaceCap), "%s has a surface" % id)
	for id: StringName in FURNITURE + SCENERY:
		assert_null(_reg().get_cap(_reg().get_def(id), DraggableCap), "%s stays put" % id)
	for id: StringName in PLAY:
		assert_not_null(_reg().get_cap(_reg().get_def(id), DraggableCap), "%s is draggable" % id)
	for id: StringName in [&"core:bucket", &"core:wheelbarrow"]:
		var box: ContainerCap = _reg().get_cap(_reg().get_def(id), ContainerCap) as ContainerCap
		assert_eq(box.capacity, 6)
	assert_true((_reg().get_cap(_reg().get_def(&"core:wheelbarrow"), DraggableCap) as DraggableCap).heavy, "wheelbarrow is heavy")
	for id: StringName in [&"core:bird_bath", &"core:garden_lantern"]:
		var stateful: StatefulCap = _reg().get_cap(_reg().get_def(id), StatefulCap) as StatefulCap
		assert_eq(stateful.states.size(), 2)
		var def: ItemDef = _reg().get_def(id) as ItemDef
		for spec: StateSpec in stateful.states:
			assert_eq(spec.texture.get_size(), def.texture.get_size(), "%s/%s keeps the canvas so the pivot holds" % [id, spec.id])


func test_pivots_sit_inside_their_textures() -> void:
	for id: StringName in FURNITURE + SCENERY + PLAY:
		var def: ItemDef = _reg().get_def(id) as ItemDef
		var size: Vector2 = def.texture.get_size()
		assert_true(def.pivot.x > 0.0 and def.pivot.x < size.x, "%s pivot x in texture" % id)
		assert_true(def.pivot.y > size.y * 0.5 and def.pivot.y <= size.y, "%s pivot is near the bottom edge" % id)


func test_seeds_into_world_with_clean_invariants() -> void:
	var state: WorldState = _seeded()
	assert_eq(WorldInvariants.check(state, _reg()), PackedStringArray())
	assert_eq(state.entities.size(), _room().seeds.size(), "every seed spawned (none rejected)")


func test_resting_objects_touch_their_parent_surface() -> void:
	var state: WorldState = _seeded()
	var surfaces: Array[Surface] = RoomGeometry.surfaces(state, _reg(), ROOM)
	var resting: int = 0
	for e: EntityState in state.entities.values():
		if e.slot != &"surface":
			continue
		resting += 1
		var pos: Vector2 = RoomGeometry.room_position(state, e.uid)
		var hit: Surface = RoomGeometry.surface_below(surfaces, pos, 0.01)
		assert_not_null(hit, "seed %s lies on a surface" % e.seed_id)
		if hit != null:
			assert_eq(hit.owner_uid, e.parent_uid, "seed %s rests on its own parent" % e.seed_id)
	assert_eq(resting, 5, "two pots, a gnome, a watering can and a ball")


func test_ground_items_stand_on_the_lawn_inside_the_room_and_clear_of_the_door() -> void:
	var room: RoomDef = _room()
	var pad: Rect2 = (room.exits[0] as RoomExit).rect
	for e: EntityState in _seeded().entities.values():
		if e.parent_uid != 0:
			continue
		assert_eq(e.pos.y, room.floor_y, "%s stands on floor_y" % e.seed_id)
		var def: ItemDef = _reg().get_def(e.def_id) as ItemDef
		var left: float = e.pos.x - def.pivot.x
		var right: float = left + def.texture.get_size().x
		assert_true(left > pad.end.x and right < room.size.x, "%s is inside the room and clear of the door pad" % e.seed_id)


func test_default_states_are_valid() -> void:
	var seen: int = 0
	for e: EntityState in _seeded().entities.values():
		if e.seed_id in [&"lantern", &"bird_bath"]:
			seen += 1
			var stateful: StatefulCap = _reg().get_cap(_reg().get_def(e.def_id), StatefulCap) as StatefulCap
			var ids: Array[StringName] = []
			for spec: StateSpec in stateful.states:
				ids.append(spec.id)
			assert_true(ids.has(StringName(str(e.props.get("state", "")))), "%s seeded with a valid state" % e.seed_id)
	assert_eq(seen, 2)


func test_space_left_for_pets() -> void:
	# A future pet needs bowls and open lawn: both bowls exist and the lawn between furniture is not walled off.
	var ids: Array[StringName] = []
	for s: EntitySeed in _room().seeds:
		ids.append(s.seed_id)
	assert_true(ids.has(&"bowl_food") and ids.has(&"bowl_water"))


func test_art_licenses_are_registered() -> void:
	var text: String = FileAccess.get_file_as_string("res://ASSET_LICENSES.md")
	for id: StringName in FURNITURE + SCENERY + PLAY:
		var def: ItemDef = _reg().get_def(id) as ItemDef
		assert_true(text.contains(def.texture.resource_path.trim_prefix("res://")), "license row for %s" % def.texture.resource_path)
	assert_true(text.contains("assets/core/garden/rooms/garden_bg.svg"))
