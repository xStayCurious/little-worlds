extends SaveTestCase

const MAIN: PackedScene = preload("res://scenes/main.tscn")
const GARDEN: StringName = &"core:garden"
const BEDROOM: StringName = &"core:bedroom"

var _save: Node
var _world: Node
var _previous_store: SaveStore
var _previous_state: WorldState
var _viewport: SubViewport
var _scene: Node
var _room: RoomView
var _nav: WorldNavigator


func test_runtime_apple_touches_and_wheelbarrow_survive_travel_and_relaunch() -> void:
	_mount(GARDEN)
	_center_at(2090)
	var tree: EntityState = _seed(&"apple_tree_small")
	var p: Vector2 = tree.pos + AppleOrchard.points(tree)[0]
	var initial_count: int = _room.commands.state.entities.size()
	var screen: Vector2 = _room.room_to_screen(p)
	_touch(screen, 0, true)
	_touch(screen, 1, true)
	_touch(screen, 0, false)
	_touch(screen, 1, false)
	assert_eq(AppleOrchard.picked(tree), 1)
	assert_eq(_room.commands.state.entities.size(), initial_count + 1, "two fingers harvest one apple")
	assert_null(_room.orchard.target(p), "only the picked fruit disappears")

	var apple: EntityState = _room.commands.state.get_entity(_room.commands.state.next_uid - 1)
	var barrow: EntityState = _seed(&"wheelbarrow")
	assert_eq(apple.def_id, AppleOrchard.APPLE)
	_drag(apple.pos - Vector2(0, 30), barrow.pos - Vector2(0, 65))
	assert_eq(apple.parent_uid, barrow.uid, "the picked apple enters the wheelbarrow by touch")
	assert_eq(apple.slot, WorldCommands.CONTENTS)
	assert_false(_room.view_for(apple.uid).is_visible_in_tree(), "stored entities are excluded from hit testing")
	assert_eq(_drag_controller().pick(barrow.pos - Vector2(76, 107)), barrow.uid)

	var orchard_points: Array[Vector2] = AppleOrchard.points(tree)
	var original_camera: Vector2 = _room.camera.position
	_drag(tree.pos + orchard_points[1], tree.pos + orchard_points[1] + Vector2(180, 0))
	assert_ne(_room.camera.position, original_camera, "a swipe starting on an apple pans")
	assert_eq(AppleOrchard.picked(tree), 1)
	_center_at(2090)
	for index: int in [1, 2]:
		_tap(tree.pos + orchard_points[index])
	assert_eq(AppleOrchard.picked(tree), AppleOrchard.FULL_MASK)
	var before_replenish: int = _room.commands.state.entities.size()
	_tap(tree.pos + Vector2(0, 200))
	assert_eq(AppleOrchard.picked(tree), 0, "tapping a depleted tree replenishes it")
	assert_eq(_room.commands.state.entities.size(), before_replenish)
	_tap(tree.pos + orchard_points[1])
	assert_eq(AppleOrchard.picked(tree), 2)

	for item_seed: StringName in [&"garden_ball", &"pot_yellow", &"gnome"]:
		assert_true(_room.commands.attach(_seed(item_seed).uid, barrow.uid, WorldCommands.CONTENTS).ok)
	var contents_before: Array[EntityState] = _room.commands.state.children_of(barrow.uid, WorldCommands.CONTENTS)
	var latest_uid: int = contents_before.back().uid
	_drag(barrow.pos - Vector2(0, 85), Vector2(2580, 950))
	assert_true(barrow.pos.x > 2500.0, "the loaded wheelbarrow still drags normally")
	assert_eq(_room.commands.state.children_of(barrow.uid, WorldCommands.CONTENTS).size(), 4)

	assert_true(_nav.travel(BEDROOM))
	assert_true(_nav.travel(GARDEN))
	_center_at(2090)
	assert_eq(AppleOrchard.picked(_seed(&"apple_tree_small")), 2)
	var tree_count: int = 0
	for entity: EntityState in _room.commands.state.in_room(GARDEN):
		if entity.def_id == AppleOrchard.TREE:
			tree_count += 1
	assert_eq(tree_count, 3, "travel seeds each orchard marker exactly once")
	var before_reopen: String = _room.commands.state.fingerprint()
	_reopen()
	assert_eq(_room.commands.state.fingerprint(), before_reopen)
	assert_eq(AppleOrchard.picked(_seed(&"apple_tree_small")), 2)
	_center_at(2090)
	var reopened_barrow: EntityState = _seed(&"wheelbarrow")
	_tap(reopened_barrow.pos - Vector2(0, 90))
	assert_eq(_room.commands.state.get_entity(latest_uid).parent_uid, 0, "tap returns the last stored item")
	assert_eq(_room.commands.state.get_entity(apple.uid).parent_uid, barrow.uid)
	assert_eq(WorldInvariants.check(_room.commands.state, _room.commands.content), PackedStringArray())


func test_runtime_fountain_and_toys_keep_bounded_effects_and_saved_states() -> void:
	_mount(GARDEN)
	_center_at(960)
	var fountain: EntityState = _seed(&"bird_bath")
	var fountain_view: ItemView = _room.view_for(fountain.uid) as ItemView
	var water: FountainWater = fountain_view.get_child(0) as FountainWater
	assert_not_null(water)
	if water == null:
		return
	var water_children: int = water.get_child_count()
	assert_true(water.is_running())
	await host.get_tree().create_timer(0.3).timeout
	assert_true(water.active_drop_count() > 0, "running water emits droplets without a tap")
	var fountain_touch: Vector2 = fountain.pos - Vector2(0, 138)
	for _index: int in 9:
		_tap(fountain_touch)
	assert_eq(fountain.props["state"], "off")
	assert_eq(fountain_view.get_child_count(), 1)
	assert_eq(water.get_child_count(), water_children)
	assert_true(water.active_drop_count() > 0, "tap gives immediate splash feedback")
	assert_true(water.active_drop_count() <= FountainWater.MAX_DROPS)
	assert_true((water.get("_ripple_age") as PackedFloat32Array).size() <= FountainWater.MAX_RIPPLES)
	await host.get_tree().create_timer(2.0).timeout
	assert_false(water.is_processing(), "an off fountain stops processing after its splash")
	assert_true(_nav.travel(BEDROOM))
	await host.get_tree().process_frame
	assert_false(is_instance_valid(water), "room travel frees the effect")
	_center_at(2070)
	var duck: EntityState = _seed(&"duck")
	var duck_view: EntityView = _room.view_for(duck.uid)
	var duck_location: Vector2 = duck_view.committed_room_position() - Vector2(0, 30)
	var before_duck: String = _room.commands.state.fingerprint()
	for _index: int in 12:
		_tap(duck_location)
	assert_true(duck_view.is_squashing())
	assert_eq(duck_view.scale, Vector2.ONE, "the squeeze starts from the settled pose")
	var squeeze: Tween = duck_view.get("_tween") as Tween
	squeeze.custom_step(0.03)
	assert_true(duck_view.scale.x > 1.1 and duck_view.scale.x < 1.24, "the duck compresses over time")
	var mid_squeeze: Vector2 = duck_view.scale
	_tap(duck_location)
	assert_false(squeeze.is_valid(), "a tap replaces the previous reaction")
	assert_eq(duck_view.scale, mid_squeeze, "a repeated tap continues from the current pose")
	squeeze = duck_view.get("_tween") as Tween
	squeeze.custom_step(0.06)
	assert_true(duck_view.scale.is_equal_approx(Vector2(1.24, 0.88)), "the squeeze peaks around 60 ms")
	squeeze.custom_step(0.05)
	assert_true(duck_view.scale.x < 1.0, "the elastic rebound overshoots the baseline")
	squeeze.custom_step(0.31)
	assert_eq(duck_view.scale, Vector2.ONE, "the rebound finishes at baseline")
	assert_eq(_room.commands.state.fingerprint(), before_duck)
	_tap(duck_location)
	(duck_view.get("_tween") as Tween).custom_step(0.04)
	_drag(duck_location, Vector2(1830, 1010))
	await host.get_tree().create_timer(0.5).timeout
	assert_eq(duck_view.scale, Vector2.ONE, "lifting and landing restore the original proportions")
	assert_eq(duck.parent_uid, 0)

	_center_at(960)
	var car: EntityState = _seed(&"car")
	var car_view: ItemView = _room.view_for(car.uid) as ItemView
	var car_location: Vector2 = car_view.committed_room_position() - Vector2(0, 35)
	_tap(car_location)
	assert_eq(car.props["state"], "on")
	assert_true(car_view.current_texture().resource_path.ends_with("toy_car_on.svg"))
	_drag(car_location, Vector2(1240, 1015))
	assert_eq(car.parent_uid, 0)
	assert_eq(car.props["state"], "on")
	_reopen()
	_center_at(960)
	car = _seed(&"car")
	assert_eq(car.props["state"], "on")
	car_view = _room.view_for(car.uid) as ItemView
	assert_true(car_view.current_texture().resource_path.ends_with("toy_car_on.svg"))
	_tap(car.pos - Vector2(0, 35))
	assert_eq(car.props["state"], "off")
	assert_true(_nav.travel(GARDEN))
	assert_eq(_seed(&"bird_bath").props["state"], "off")
	var butterflies: Array[ButterflyPanel] = []
	for panel: Node in _room.get_node("Panels").get_children():
		if panel is ButterflyPanel:
			butterflies.append(panel as ButterflyPanel)
	assert_eq(butterflies.size(), 3)
	var butterfly: ButterflyPanel = butterflies.front()
	var resting: Transform2D = butterfly.transform
	await host.get_tree().create_timer(0.2).timeout
	assert_ne(butterfly.transform, resting, "the decorative butterfly flutters")
	assert_true(_nav.travel(BEDROOM))
	await host.get_tree().process_frame
	assert_false(is_instance_valid(butterfly))


func _mount(room_id: StringName) -> void:
	var root: Window = host.get_tree().root
	_save = root.get_node("Save")
	_world = root.get_node("World")
	_previous_store = _save.get("store") as SaveStore
	_previous_state = _world.get("state") as WorldState
	var store: SaveStore = new_store()
	var registry: ContentRegistry = root.get_node("Content").get("registry") as ContentRegistry
	var commands := WorldCommands.new(WorldState.new(), registry)
	commands.set_active_room(room_id)
	assert_eq(store.write_text(SaveFiles.PRIMARY, SaveCodec.to_text(commands.state, 1)), OK)
	_save.set("store", store)
	_viewport = make_viewport()
	_open()


func _open() -> void:
	_scene = MAIN.instantiate()
	_viewport.add_child(_scene)
	_room = _scene.get_node("RoomView") as RoomView
	_nav = _scene.get_node("WorldNavigator") as WorldNavigator


func _reopen() -> void:
	assert_eq(_save.call("save_now"), OK)
	_scene.free()
	_open()


func cleanup() -> void:
	if is_instance_valid(_scene):
		_scene.free()
	if _save != null:
		_save.set_process(false)
		_save.set("store", _previous_store)
		_world.call("replace_state", _previous_state)
	super.cleanup()


func _center_at(x: float) -> void:
	_room.camera.position = _room.camera.clamp_center(Vector2(x, 720))


func _seed(key: StringName) -> EntityState:
	for entity: EntityState in _room.commands.state.entities.values():
		if entity.seed_id == key and entity.seed_room == _room.room_id:
			return entity
	return null


func _drag_controller() -> DragController:
	return _room.get_node("DragController") as DragController


func _tap(at: Vector2) -> void:
	var screen: Vector2 = _room.room_to_screen(at)
	_touch(screen, 0, true)
	_touch(screen, 0, false)


func _touch(at: Vector2, finger: int, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.position = at
	event.index = finger
	event.pressed = down
	_viewport.push_input(event, true)


func _drag(from: Vector2, to: Vector2) -> void:
	var start: Vector2 = _room.room_to_screen(from)
	var end: Vector2 = _room.room_to_screen(to)
	_touch(start, 0, true)
	var event := InputEventScreenDrag.new()
	event.position = end
	_viewport.push_input(event, true)
	_touch(end, 0, false)
