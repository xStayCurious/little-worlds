extends TestCase
## T13: the shipped Bedroom (content/core/rooms/bedroom.tres + sets/bedroom.tres) resolves, seeds cleanly into the
## world, and its geometry is consistent with its art.

const ROOM: StringName = &"core:bedroom"
const TOYS: Array[StringName] = [&"core:teddy", &"core:book", &"core:blocks", &"core:beach_ball", &"core:toy_car", &"core:rubber_duck"]
const FURNITURE: Array[StringName] = [&"core:bed", &"core:wardrobe", &"core:toy_box", &"core:shelf", &"core:bedside_lamp", &"core:curtains", &"core:craft_table"]

var _registry: ContentRegistry


func _reg() -> ContentRegistry:
	if _registry == null:
		var index: ContentIndex = load("res://content/index.tres") as ContentIndex
		_registry = ContentRegistry.new()
		_registry.load_index(index)
	return _registry


func _room() -> RoomDef:
	var room: RoomDef = _reg().get_room(ROOM)
	assert_not_null(room, "core:bedroom is registered")
	return room


func _seeded() -> Array:
	var state := WorldState.new()
	var commands := WorldCommands.new(state, _reg())
	commands.set_active_room(ROOM)
	return [state, commands]


func test_registry_is_valid_and_defs_resolve() -> void:
	assert_eq(_reg().validate(), PackedStringArray(), "whole shipped content validates")
	for id: StringName in TOYS + FURNITURE:
		assert_not_null(_reg().get_def(id), String(id))


func test_room_shape() -> void:
	var room: RoomDef = _room()
	assert_eq(room.size, Vector2(7680, 1440), "T26: three times the old width, same height")
	assert_eq(room.floor_y, 1060.0)
	assert_null(room.background, "the backdrop is segmented, not one texture")
	assert_true(room.background_panels.size() >= 3)
	assert_eq(room.validate(), PackedStringArray())
	assert_eq(room.exits.size(), 1)
	var exit: RoomExit = room.exits[0]
	assert_eq(exit.to, &"core:garden")
	assert_eq(exit.rect, Rect2(7446, 530, 180, 180), "the garden door at the far right")
	assert_eq(exit.arrive, Vector2(210, 720))


func test_every_seed_resolves_and_every_parent_exists() -> void:
	var room: RoomDef = _room()
	var ids: Dictionary = {}
	for s: EntitySeed in room.seeds:
		assert_false(ids.has(s.seed_id), "seed id %s is unique" % s.seed_id)
		ids[s.seed_id] = s
	for s: EntitySeed in room.seeds:
		assert_true(_reg().has_def(s.def), "seed %s: def %s resolves" % [s.seed_id, s.def])
		if s.parent_seed != &"":
			assert_true(ids.has(s.parent_seed), "seed %s: parent %s exists" % [s.seed_id, s.parent_seed])
			assert_eq(s.slot, &"surface", "seed %s rests on a surface" % s.seed_id)


func test_inventory_matches_the_slice() -> void:
	var counts: Dictionary = {}
	for s: EntitySeed in _room().seeds:
		counts[s.def] = counts.get(s.def, 0) + 1
	for id: StringName in TOYS + FURNITURE:
		assert_eq(counts.get(id, 0), 1, "exactly one %s" % id)
	var toys: int = 0
	for id: StringName in TOYS:
		toys += counts.get(id, 0)
	assert_eq(toys, 6, "six loose toys")


func test_capabilities_per_def() -> void:
	var bed: EntityDef = _reg().get_def(&"core:bed")
	var anchors: AnchorCap = _reg().get_cap(bed, AnchorCap) as AnchorCap
	assert_not_null(anchors)
	var poses: Array[StringName] = []
	for a: AnchorSpec in anchors.anchors:
		poses.append(a.pose)
	poses.sort()
	assert_eq(poses, [&"lie", &"sit"] as Array[StringName], "bed has one sit and one lie anchor")
	assert_not_null(_reg().get_cap(bed, SurfaceCap), "bed has a surface for toys")
	assert_null(_reg().get_cap(bed, DraggableCap), "furniture stays put")
	var box: ContainerCap = _reg().get_cap(_reg().get_def(&"core:toy_box"), ContainerCap) as ContainerCap
	assert_eq(box.capacity, 8, "toy box capacity 8")
	assert_true(box.accepts_tags.has("toy"))
	var wardrobe: ContainerCap = _reg().get_cap(_reg().get_def(&"core:wardrobe"), ContainerCap) as ContainerCap
	assert_not_null(wardrobe)
	assert_true(wardrobe.accepts_tags.has("clothing"))
	for id: StringName in [&"core:bedside_lamp", &"core:curtains"]:
		var stateful: StatefulCap = _reg().get_cap(_reg().get_def(id), StatefulCap) as StatefulCap
		assert_eq(stateful.states.size(), 2, "%s has two states" % id)
		for spec: StateSpec in stateful.states:
			assert_not_null(spec.texture, "%s state %s has a texture" % [id, spec.id])
	for id: StringName in TOYS:
		assert_not_null(_reg().get_cap(_reg().get_def(id), DraggableCap), "%s is draggable" % id)
		assert_true((_reg().get_def(id) as EntityDef).tags.has("toy"), "%s is tagged toy" % id)
	assert_null(_reg().get_cap(_reg().get_def(&"core:shelf"), DraggableCap))
	assert_not_null(_reg().get_cap(_reg().get_def(&"core:shelf"), SurfaceCap))


func test_pivots_sit_inside_their_textures() -> void:
	for id: StringName in TOYS + FURNITURE:
		var def: ItemDef = _reg().get_def(id) as ItemDef
		var size: Vector2 = def.texture.get_size()
		assert_true(def.pivot.x > 0.0 and def.pivot.x < size.x, "%s pivot x in texture" % id)
		assert_true(def.pivot.y > size.y * 0.5 and def.pivot.y <= size.y, "%s pivot is near the bottom edge" % id)
		if id != &"core:curtains":
			assert_almost_eq(def.pivot.x, size.x * 0.5, size.x * 0.12, "%s pivot is bottom-centre (x)" % id)


func test_states_share_the_default_texture_size() -> void:
	for id: StringName in [&"core:bedside_lamp", &"core:curtains"]:
		var def: ItemDef = _reg().get_def(id) as ItemDef
		var stateful: StatefulCap = _reg().get_cap(def, StatefulCap) as StatefulCap
		for spec: StateSpec in stateful.states:
			assert_eq(spec.texture.get_size(), def.texture.get_size(), "%s/%s keeps the same canvas so the pivot holds" % [id, spec.id])


func test_seed_into_world_is_invariant_clean() -> void:
	var made: Array = _seeded()
	var state: WorldState = made[0]
	assert_eq(WorldInvariants.check(state, _reg()), PackedStringArray())
	assert_eq(state.entities.size(), _room().seeds.size(), "every seed spawned (none rejected)")
	for e: EntityState in state.entities.values():
		assert_ne(e.seed_id, &"", "entity %d came from a seed" % e.uid)
		assert_eq(e.seed_room, ROOM)


func test_toys_rest_exactly_on_their_parent_surface() -> void:
	var state: WorldState = _seeded()[0]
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
			assert_almost_eq(hit.a.y, pos.y, 0.01)
	assert_eq(resting, 4, "teddy and car on the bed, book and duck on the shelf")


func test_floor_items_stand_on_the_floor_line() -> void:
	var state: WorldState = _seeded()[0]
	var room: RoomDef = _room()
	for e: EntityState in state.in_room(ROOM):
		if e.parent_uid == 0 and e.seed_id not in [&"curtains", &"shelf"]:
			assert_eq(e.pos.y, room.floor_y, "%s stands on floor_y" % e.seed_id)
		if e.parent_uid == 0:
			assert_true(e.pos.x > 100.0 and e.pos.x < room.size.x - 100.0, "%s is inside the room" % e.seed_id)


func test_default_states_are_valid() -> void:
	var state: WorldState = _seeded()[0]
	var seen: int = 0
	for e: EntityState in state.entities.values():
		if e.seed_id in [&"lamp", &"curtains"]:
			seen += 1
			var stateful: StatefulCap = _reg().get_cap(_reg().get_def(e.def_id), StatefulCap) as StatefulCap
			var ids: Array[StringName] = []
			for spec: StateSpec in stateful.states:
				ids.append(spec.id)
			assert_true(ids.has(StringName(str(e.props.get("state", "")))), "%s seeded with a valid state" % e.seed_id)
	assert_eq(seen, 2)


func test_art_licenses_are_registered() -> void:
	var text: String = FileAccess.get_file_as_string("res://ASSET_LICENSES.md")
	for id: StringName in TOYS + FURNITURE:
		var def: ItemDef = _reg().get_def(id) as ItemDef
		assert_true(text.contains(def.texture.resource_path.trim_prefix("res://")), "license row for %s" % def.texture.resource_path)
	for panel: RoomPanel in _room().background_panels:
		assert_true(text.contains(panel.texture.resource_path.trim_prefix("res://")), "license row for %s" % panel.texture.resource_path)
