extends TestCase

const FIXTURE: String = "res://tests/fixtures/dev004_integration/populated_v003.json"
const TRAY: String = "res://scripts/ui/character_tray.gd"
const BEDROOM: StringName = &"core:bedroom"
const GARDEN: StringName = &"core:garden"
const JUNIPER: int = 13


class TrayFixture:
	var world: WorldCommands
	var rig: ViewRig
	var nav: WorldNavigator
	var tray: Node2D


func test_cancelled_and_invalid_portrait_drags_preserve_the_save() -> void:
	var f: TrayFixture = _mount()
	if f == null:
		return
	for opened: bool in [true, false, true, false, true]:
		_tap(f, 0, (f.tray.call("button_rect") as Rect2).get_center())
		assert_eq(f.tray.get("tray_open"), opened)
	var before: String = f.world.state.fingerprint().sha256_text()
	var portrait: Vector2 = _portrait(f)
	_touch(f, 1, portrait, true)
	_motion(f, 1, Vector2(960, 580))
	_touch(f, 1, Vector2(960, 580), false, true)
	assert_eq(f.world.state.fingerprint().sha256_text(), before, "cancelled drag")
	assert_true(bool(f.tray.get("tray_open")))
	_touch(f, 2, portrait, true)
	_motion(f, 2, Vector2(960, 580))
	_motion(f, 2, portrait)
	_touch(f, 2, portrait, false)
	assert_eq(f.world.state.fingerprint().sha256_text(), before, "rejected drop over tray")
	assert_true(bool(f.tray.get("tray_open")))

	var size: Vector2 = f.world.content.get_room(GARDEN).size
	f.rig.view.camera.position = f.rig.view.camera.clamp_center(Vector2(size.x, size.y * 0.5))
	var count: int = f.world.state.entities.size()
	_touch(f, 3, portrait, true)
	_motion(f, 3, Vector2(1610, 670))
	_touch(f, 3, Vector2(1610, 670), false)
	var juniper: EntityState = f.world.state.get_entity(JUNIPER)
	assert_eq(juniper.room_id, GARDEN)
	assert_eq(juniper.parent_uid, 0)
	assert_true(juniper.pos.x > size.x - 1000.0, "summon uses the panned camera")
	assert_eq(f.world.state.entities.size(), count)
	assert_false(bool(f.tray.get("tray_open")))


func test_map_travel_interrupts_a_portrait_drag_without_a_delayed_drop() -> void:
	var f: TrayFixture = _mount()
	if f == null:
		return
	_tap(f, 0, (f.tray.call("button_rect") as Rect2).get_center())
	_touch(f, 1, _portrait(f), true)
	_motion(f, 1, Vector2(1520, 690))
	_tap(f, 2, f.nav.overlay.map_button_rect().get_center())
	assert_true(f.nav.overlay.map_open, "map opens while the tray is open")
	_tap(f, 2, f.nav.overlay.destination_rect(f.nav.atlas.destination(BEDROOM)).get_center())
	assert_eq(f.world.state.active_room, BEDROOM)
	assert_false(f.nav.overlay.map_open)
	var after_travel: String = f.world.state.fingerprint().sha256_text()
	_touch(f, 1, Vector2(1520, 690), false)
	assert_eq(f.world.state.fingerprint().sha256_text(), after_travel, "old portrait release must not move a character after travel")
	assert_eq(f.world.state.get_entity(JUNIPER).parent_uid, 4, "Juniper stays seated")


func _mount() -> TrayFixture:
	if not ResourceLoader.exists(TRAY):
		assert_false("--require-dev004" in OS.get_cmdline_user_args(), "missing T25 character tray")
		print("Dev 0.0.4 candidate assertions not run: T25 tray")
		return null
	var registry := ContentRegistry.new()
	registry.load_index(load("res://content/index.tres") as ContentIndex)
	var data: Dictionary = SaveCodec.parse_text(FileAccess.get_file_as_string(FIXTURE)) as Dictionary
	var state: WorldState = SaveCodec.decode(data)
	assert_not_null(state)
	if state == null:
		return null
	var f := TrayFixture.new()
	f.world = WorldCommands.new(state, registry)
	f.rig = ViewRig.mount_commands(self, f.world, GARDEN)
	var drag := DragController.new()
	drag.room = f.rig.view
	drag.config = TouchConfig.new()
	f.rig.view.add_child(drag)
	f.nav = WorldNavigator.new()
	f.nav.room = f.rig.view
	f.nav.drag = drag
	f.nav.atlas = load("res://content/core/navigation/world_atlas.tres") as WorldAtlas
	f.rig.viewport.add_child(f.nav)
	f.tray = (load(TRAY) as GDScript).new() as Node2D
	f.tray.set("room", f.rig.view)
	f.tray.set("drag", drag)
	f.tray.set("navigator", f.nav)
	f.rig.viewport.add_child(f.tray)
	return f


func _portrait(f: TrayFixture) -> Vector2:
	return (f.tray.call("slot_rect", 1) as Rect2).get_center()


func _tap(f: TrayFixture, index: int, at: Vector2) -> void:
	_touch(f, index, at, true)
	_touch(f, index, at, false)


func _touch(f: TrayFixture, index: int, at: Vector2, pressed: bool, canceled: bool = false) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = at
	event.pressed = pressed
	event.canceled = canceled
	f.rig.viewport.push_input(event, true)


func _motion(f: TrayFixture, index: int, at: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = at
	f.rig.viewport.push_input(event, true)
