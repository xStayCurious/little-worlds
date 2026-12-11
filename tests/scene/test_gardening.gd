extends TestCase

const GARDEN: StringName = &"t:garden"
const BEDROOM: StringName = &"t:bedroom"
const SOIL: StringName = &"t:soil"
const PACKET: StringName = &"t:packet"
const WATER: StringName = &"t:water"
const PRODUCE: StringName = &"t:produce"
const PLOT_AT := Vector2(1220, 950)
const PACKET_AT := Vector2(900, 930)


func test_drag_uses_committed_garden_target_and_reuses_the_packet() -> void:
	var commands: WorldCommands = _world()
	var plot: int = _uid(commands.state, SOIL)
	var packet: int = _uid(commands.state, PACKET)
	var rig: ViewRig = ViewRig.mount_commands(self, commands, GARDEN)
	var drag := DragController.new()
	drag.room = rig.view
	rig.view.add_child(drag)
	var before: String = commands.state.fingerprint()
	var touch: Vector2 = rig.view.room_to_screen(PACKET_AT)
	var release: Vector2 = rig.view.room_to_screen(PLOT_AT - Vector2(0, 25))
	_touch(rig.viewport, touch, true)
	var motion := InputEventScreenDrag.new()
	motion.position = release
	rig.viewport.push_input(motion, true)
	assert_true(drag.is_dragging(packet))
	assert_eq(commands.state.fingerprint(), before, "preview leaves the saved world untouched")
	_touch(rig.viewport, release, false)
	assert_eq(_state(commands, plot), "planted")
	assert_eq(commands.state.get_entity(packet).pos, PACKET_AT)
	assert_false(drag.is_dragging(packet))
	assert_true(GardenActivity.use_tool(commands, _uid(commands.state, WATER), plot).ok)
	assert_true(GardenActivity.use_tool(commands, _uid(commands.state, WATER), plot).ok)
	assert_true(GardenActivity.harvest(commands, plot, Vector2(1390, 1060)) > 0)
	assert_true(GardenActivity.use_tool(commands, packet, plot).ok)
	assert_eq(_state(commands, plot), "planted")


func test_invalid_uses_leave_state_and_entities_unchanged() -> void:
	var commands: WorldCommands = _world()
	var plot: int = _uid(commands.state, SOIL)
	var packet: int = _uid(commands.state, PACKET)
	var water: int = _uid(commands.state, WATER)
	var before: String = commands.state.fingerprint()
	assert_false(GardenActivity.use_tool(commands, water, plot).ok)
	assert_false(GardenActivity.use_tool(commands, packet, water).ok)
	assert_false(GardenActivity.use_tool(commands, 0, plot).ok)
	assert_eq(GardenActivity.harvest(commands, plot, PLOT_AT), 0)
	assert_eq(commands.state.fingerprint(), before)
	assert_true(GardenActivity.use_tool(commands, packet, plot).ok)
	before = commands.state.fingerprint()
	assert_false(GardenActivity.use_tool(commands, packet, plot).ok)
	assert_eq(GardenActivity.harvest(commands, plot, PLOT_AT), 0)
	assert_eq(commands.state.fingerprint(), before)
	assert_true(commands.move_to_room(water, BEDROOM, PLOT_AT).ok)
	before = commands.state.fingerprint()
	assert_false(GardenActivity.use_tool(commands, water, plot).ok)
	assert_eq(commands.state.fingerprint(), before)


func test_growth_and_harvest_survive_travel_and_save_round_trip() -> void:
	var commands: WorldCommands = _world()
	var plot: int = _uid(commands.state, SOIL)
	var packet: int = _uid(commands.state, PACKET)
	var water: int = _uid(commands.state, WATER)
	assert_true(GardenActivity.use_tool(commands, packet, plot).ok)
	assert_true(GardenActivity.use_tool(commands, water, plot).ok)
	commands.set_active_room(BEDROOM)
	var saved: Dictionary = SaveCodec.parse_text(SaveCodec.to_text(commands.state)) as Dictionary
	var restored: WorldState = SaveCodec.decode(saved)
	assert_true(SaveRepair.run(restored, commands.content).is_empty())
	commands.rebind(restored)
	commands.set_active_room(GARDEN)
	assert_eq(_state(commands, plot), "sprout")
	assert_true(GardenActivity.use_tool(commands, water, plot).ok)
	assert_eq(_state(commands, plot), "mature")
	assert_false(GardenActivity.use_tool(commands, water, plot).ok)
	var uid: int = GardenActivity.harvest(commands, plot, Vector2(1390, 1060))
	assert_true(uid > 0)
	assert_eq(_state(commands, plot), "empty")
	assert_eq(GardenActivity.harvest(commands, plot, PLOT_AT), 0)
	var produce: EntityState = commands.state.get_entity(uid)
	assert_not_null(produce)
	assert_eq(produce.def_id, PRODUCE)
	assert_true(commands.move(uid, Vector2(1430, 1060)).ok)
	var harvested: WorldState = SaveCodec.decode(SaveCodec.encode(commands.state))
	assert_eq(harvested.get_entity(uid).pos, Vector2(1430, 1060))
	assert_eq(harvested.get_entity(packet).pos, PACKET_AT)


func _world() -> WorldCommands:
	var crop := GardenCropCap.new()
	crop.produce_id = PRODUCE
	crop.stages = [&"planted", &"sprout", &"mature"]
	var stateful := StatefulCap.new()
	stateful.tap_cycles = false
	for id: String in ["empty", "planted", "sprout", "mature"]:
		stateful.states.append(ContentFixtures.state(id))
	var soil: ItemDef = ContentFixtures.item(String(SOIL), [stateful])
	soil.tags = PackedStringArray(["garden_soil"])
	soil.hitbox = Rect2(-55, -70, 110, 74)
	var packet: ItemDef = ContentFixtures.item(String(PACKET), [DraggableCap.new(), crop])
	var water: ItemDef = ContentFixtures.item(String(WATER), [DraggableCap.new()])
	water.tags = PackedStringArray(["garden_water"])
	var produce: ItemDef = ContentFixtures.item(String(PRODUCE), [DraggableCap.new()])
	var pack := DefSet.new()
	pack.items = [soil, packet, water, produce]
	pack.rooms = [ContentFixtures.room(String(GARDEN)), ContentFixtures.room(String(BEDROOM))]
	var registry := ContentRegistry.new()
	registry.load_index(ContentFixtures.index("t", [pack]))
	var commands := WorldCommands.new(WorldState.new(), registry)
	commands.set_active_room(GARDEN)
	commands.spawn(SOIL, GARDEN, PLOT_AT)
	commands.spawn(PACKET, GARDEN, PACKET_AT)
	commands.spawn(WATER, GARDEN, Vector2(1020, 930))
	return commands


func _uid(state: WorldState, id: StringName) -> int:
	for e: EntityState in state.entities.values():
		if e.def_id == id:
			return e.uid
	return 0


func _state(commands: WorldCommands, uid: int) -> String:
	return String(commands.state.get_entity(uid).props.get("state", "empty"))


func _touch(viewport: SubViewport, at: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.position = at
	event.pressed = pressed
	viewport.push_input(event, true)
