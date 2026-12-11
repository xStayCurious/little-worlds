extends TestCase

const FIRST: StringName = WorldRig.DEN
const SECOND: StringName = WorldRig.ATTIC


class TravelFixture:
	var rig: ViewRig
	var drag: DragController
	var nav: WorldNavigator
	var atlas: WorldAtlas


func test_map_and_direct_exits_travel_in_both_directions() -> void:
	var f: TravelFixture = _mount()
	var world: WorldRig = f.rig.world
	var toggle: Vector2 = f.nav.overlay.map_button_rect().get_center()
	_tap(f, 0, toggle)
	assert_true(f.nav.overlay.map_open)
	_tap(f, 0, f.nav.overlay.destination_rect(f.atlas.destination(SECOND)).get_center())
	assert_eq(world.state.active_room, SECOND)
	assert_eq(f.rig.view.room_id, SECOND)
	assert_false(f.nav.overlay.map_open)

	var back: RoomExit = world.attic.exits[0]
	f.rig.view.camera.position = f.rig.view.camera.clamp_center(back.rect.get_center())
	_tap(f, 0, f.nav.overlay.exit_rect(back).get_center())
	assert_eq(world.state.active_room, FIRST)
	assert_eq(f.rig.view.camera.position, f.rig.view.camera.clamp_center(back.arrive))
	_tap(f, 0, toggle)
	_tap(f, 0, toggle)
	assert_false(f.nav.overlay.map_open)
	assert_eq(world.state.active_room, FIRST)


func test_repeated_travel_and_reload_keep_room_state_and_character_identity() -> void:
	var f: TravelFixture = _mount()
	var world: WorldRig = f.rig.world
	var photo: int = world.spawn("t:block", Vector2(900, 990))
	var den_lamp: int = world.seeded_uid(&"lamp")
	var kid: int = world.seeded_uid(&"kid")
	assert_true(world.commands.set_prop(kid, "favourite", "leaf").ok)
	assert_true(world.commands.cycle_state(den_lamp).ok)
	var state: Variant = world.get_e(den_lamp).props.get("state")
	assert_true(f.nav.travel(SECOND))
	var attic_toy: int = world.spawn("t:ball", Vector2(1100, 1000), SECOND)
	var attic_trunk: int = world.seeded_uid(&"trunk", SECOND)
	assert_true(world.commands.attach(attic_toy, attic_trunk, &"contents").ok)
	assert_true(world.commands.move_to_room(kid, SECOND, Vector2(1300, 1060)).ok)
	var count: int = world.state.entities.size()

	for _iteration: int in 6:
		assert_true(f.nav.travel(FIRST))
		assert_true(f.nav.travel(SECOND))
	assert_eq(world.state.entities.size(), count)
	var reloaded: WorldState = SaveCodec.decode(SaveCodec.parse_text(SaveCodec.to_text(world.state)) as Dictionary)
	assert_true(SaveRepair.run(reloaded, world.registry).is_empty())
	world.commands.rebind(reloaded)
	f.rig.view.build(reloaded.active_room)
	assert_true(f.nav.travel(FIRST))
	assert_true(f.nav.travel(SECOND))
	assert_eq(reloaded.entities.size(), count)
	assert_eq(reloaded.get_entity(photo).pos, Vector2(900, 990))
	assert_eq(reloaded.get_entity(den_lamp).props.get("state"), state)
	assert_eq(reloaded.get_entity(attic_toy).parent_uid, attic_trunk)
	assert_eq(reloaded.get_entity(kid).room_id, SECOND)
	assert_eq(reloaded.get_entity(kid).props.get("favourite"), "leaf")


func test_map_cancels_active_drag_and_consumes_held_touches() -> void:
	var f: TravelFixture = _mount()
	var world: WorldRig = f.rig.world
	var toy: int = world.spawn("t:ball", Vector2(920, 990))
	var before: String = world.state.fingerprint()
	var at: Vector2 = f.rig.view.room_to_screen(Vector2(920, 990))
	_touch(f, 1, at, true)
	_motion(f, 1, at + Vector2(92, -36))
	assert_true(f.drag.is_dragging(toy))
	_tap(f, 5, f.nav.overlay.map_button_rect().get_center())
	assert_true(f.nav.overlay.map_open)
	assert_false(f.drag.is_dragging(toy))
	assert_eq(world.state.fingerprint(), before)
	var garden: Vector2 = f.nav.overlay.destination_rect(f.atlas.destination(SECOND)).get_center()
	_touch(f, 1, garden, false)
	assert_eq(world.state.active_room, FIRST)

	_touch(f, 2, garden, true)
	_touch(f, 3, garden, true)
	_touch(f, 2, garden, false)
	assert_eq(world.state.active_room, SECOND)
	_touch(f, 3, garden, false)
	assert_eq(world.state.active_room, SECOND)
	assert_eq(world.get_e(toy).pos, Vector2(920, 990))


func test_invalid_canceled_and_swept_targets_do_not_travel() -> void:
	var f: TravelFixture = _mount()
	var before: String = f.rig.world.state.fingerprint()
	f.nav.set_map_open(true)
	assert_false(f.nav.travel(&"t:missing"))
	assert_eq(f.rig.world.state.fingerprint(), before)
	assert_true(f.nav.overlay.map_open)
	var point: Vector2 = f.nav.overlay.destination_rect(f.atlas.destination(SECOND)).get_center()
	_touch(f, 1, point, true)
	_motion(f, 1, point + Vector2(55, 0))
	_touch(f, 1, point, false)
	assert_eq(f.rig.world.state.fingerprint(), before)
	_touch(f, 1, point, true)
	_touch(f, 1, point, false, true)
	_touch(f, 1, point, true)
	_touch(f, 1, Vector2(740, 85), true)
	_touch(f, 1, point, false)
	assert_eq(f.rig.world.state.fingerprint(), before)
	assert_true(f.nav.overlay.map_open)


func test_shipped_atlas_and_bidirectional_exits_resolve() -> void:
	var registry := ContentRegistry.new()
	registry.load_index(load("res://content/index.tres") as ContentIndex)
	var atlas: WorldAtlas = load("res://content/core/navigation/world_atlas.tres") as WorldAtlas
	assert_true(atlas.validate(registry).is_empty())
	for ids: Array in [[&"core:bedroom", &"core:garden"], [&"core:garden", &"core:bedroom"]]:
		var room: RoomDef = registry.get_room(ids[0])
		var destination: RoomDef = registry.get_room(ids[1])
		assert_not_null(atlas.destination(room.id))
		assert_eq(room.exits.size(), 1)
		var exit: RoomExit = room.exits.front()
		assert_eq(exit.to, destination.id)
		assert_true(Rect2(Vector2.ZERO, room.size).encloses(exit.rect))
		assert_true(Rect2(Vector2.ZERO, destination.size).has_point(exit.arrive))


func test_atlas_checks_missing_rooms_and_duplicate_destinations() -> void:
	var f: TravelFixture = _mount()
	var registry: ContentRegistry = f.rig.world.registry
	assert_true(f.atlas.validate(registry).is_empty())
	var region: MapRegion = f.atlas.regions[0]
	region.destinations.append(region.destinations[0])
	assert_false(f.atlas.validate(registry).is_empty())
	region.destinations.pop_back()
	region.destinations[0].room_id = &"t:missing"
	assert_false(f.atlas.validate(registry).is_empty())


func _mount() -> TravelFixture:
	var f := TravelFixture.new()
	f.rig = ViewRig.mount(self)
	f.rig.world.den.exits = [_exit(SECOND, Rect2(2360, 530, 180, 180), Vector2(230, 710))]
	f.rig.world.attic.exits = [_exit(FIRST, Rect2(35, 530, 180, 180), Vector2(2350, 710))]
	f.drag = DragController.new()
	f.drag.room = f.rig.view
	f.drag.config = TouchConfig.new()
	f.drag.config.slop_mm = 0.0
	f.rig.view.add_child(f.drag)
	f.atlas = WorldAtlas.new()
	var art := PlaceholderTexture2D.new()
	art.size = Vector2(1920, 1080)
	f.atlas.background = art
	f.atlas.map_icon = art
	var region := MapRegion.new()
	region.id = &"t:region"
	for id: StringName in [FIRST, SECOND]:
		var entry := MapDestination.new()
		entry.room_id = id
		entry.icon = art
		entry.map_position = Vector2(0.3 if id == FIRST else 0.7, 0.57)
		region.destinations.append(entry)
	f.atlas.regions = [region]
	f.nav = WorldNavigator.new()
	f.nav.room = f.rig.view
	f.nav.drag = f.drag
	f.nav.atlas = f.atlas
	f.rig.viewport.add_child(f.nav)
	return f


func _exit(room_id: StringName, area: Rect2, arrival: Vector2) -> RoomExit:
	var exit := RoomExit.new()
	exit.to = room_id
	exit.rect = area
	exit.arrive = arrival
	return exit


func _tap(f: TravelFixture, index: int, at: Vector2) -> void:
	_touch(f, index, at, true)
	_touch(f, index, at, false)


func _touch(f: TravelFixture, index: int, at: Vector2, pressed: bool, canceled: bool = false) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = at
	event.pressed = pressed
	event.canceled = canceled
	f.rig.viewport.push_input(event, true)


func _motion(f: TravelFixture, index: int, at: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = at
	f.rig.viewport.push_input(event, true)
