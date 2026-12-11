extends TestCase
## The tray over a real RoomView: button, slots, summon by drag, cancelled drops, input ownership (T25).

const DEN: StringName = WorldRig.DEN


func _mount() -> Array:
	var rig: ViewRig = ViewRig.mount(self, DEN, true)
	var drag := DragController.new()
	drag.room = rig.view
	drag.config = TouchConfig.new()
	rig.view.add_child(drag)
	var tray := CharacterTray.new()
	tray.room = rig.view
	tray.drag = drag
	rig.viewport.add_child(tray)
	tray.rng.seed = 5
	tray.template = &"t:kid2"
	return [rig, tray, drag]


func _touch(tray: CharacterTray, index: int, pos: Vector2, pressed: bool) -> bool:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = pos
	e.pressed = pressed
	return tray.handle(e)


func _drag(tray: CharacterTray, index: int, pos: Vector2) -> bool:
	var e := InputEventScreenDrag.new()
	e.index = index
	e.position = pos
	return tray.handle(e)


func _tap(tray: CharacterTray, pos: Vector2) -> void:
	_touch(tray, 0, pos, true)
	_touch(tray, 0, pos, false)


func _characters(rig: ViewRig) -> Array[EntityState]:
	return CharacterSlots.characters(rig.world.state, rig.world.registry)


func test_button_opens_and_closes_and_owns_its_input() -> void:
	var m: Array = _mount()
	var tray: CharacterTray = m[1]
	var centre: Vector2 = tray.button_rect().get_center()
	assert_true(tray.is_blocking(centre))
	assert_false(tray.is_blocking(Vector2(600, 600)), "the room stays interactive")
	assert_true(_touch(tray, 0, centre, true), "the press is consumed, so the camera never pans")
	assert_true(_touch(tray, 0, centre, false))
	assert_true(tray.tray_open)
	assert_false(_touch(tray, 0, Vector2(600, 600), true), "world input passes through")
	_touch(tray, 0, Vector2(600, 600), false)
	_tap(tray, centre)
	assert_false(tray.tray_open)


func test_tapping_an_empty_slot_creates_one_persistent_character() -> void:
	var m: Array = _mount()
	var rig: ViewRig = m[0]
	var tray: CharacterTray = m[1]
	tray.set_open(true)
	var before: int = _characters(rig).size()
	_tap(tray, tray.slot_rect(4).get_center())
	var made: Array[EntityState] = _characters(rig)
	assert_eq(made.size(), before + 1)
	var e: EntityState = CharacterSlots.in_slot(rig.world.state, rig.world.registry, 4)
	assert_not_null(e)
	var look: Dictionary = e.props["appearance"].duplicate()
	tray.set_open(false)
	tray.set_open(true)
	_tap(tray, tray.slot_rect(4).get_center())
	assert_eq(_characters(rig).size(), before + 1, "tapping an occupied slot never makes another")
	assert_true(tray.menu.is_open())
	assert_eq(CharacterSlots.in_slot(rig.world.state, rig.world.registry, 4).props["appearance"], look, "never regenerated")


func test_dragging_a_portrait_into_the_room_summons_that_character_and_closes() -> void:
	var m: Array = _mount()
	var rig: ViewRig = m[0]
	var tray: CharacterTray = m[1]
	var uid: int = rig.world.spawn("t:kid", Vector2(100, 900), WorldRig.ATTIC)
	CharacterSlots.ensure(rig.world.commands)
	tray.set_open(true)
	var total: int = rig.world.state.entities.size()
	var from: Vector2 = tray.slot_rect(CharacterSlots.slot_of(rig.world.get_e(uid))).get_center()
	_touch(tray, 1, from, true)
	_drag(tray, 1, from + Vector2(0, 300))
	_drag(tray, 1, Vector2(900, 700))
	_touch(tray, 1, Vector2(900, 700), false)
	var e: EntityState = rig.world.get_e(uid)
	assert_eq(e.room_id, DEN)
	assert_eq(rig.world.state.entities.size(), total, "moved, not copied")
	assert_false(tray.tray_open, "a successful drop closes the tray")
	assert_eq(e.parent_uid, 0)


func test_cancelled_and_rejected_drops_change_nothing_and_keep_the_tray_open() -> void:
	var m: Array = _mount()
	var rig: ViewRig = m[0]
	var tray: CharacterTray = m[1]
	var uid: int = rig.world.spawn("t:kid", Vector2(100, 900), WorldRig.ATTIC)
	CharacterSlots.ensure(rig.world.commands)
	tray.set_open(true)
	var snapshot: String = rig.world.state.fingerprint()
	var from: Vector2 = tray.slot_rect(CharacterSlots.slot_of(rig.world.get_e(uid))).get_center()
	# Dropped back on the tray itself.
	_touch(tray, 1, from, true)
	_drag(tray, 1, from + Vector2(80, 0))
	_touch(tray, 1, tray.slot_rect(3).get_center(), false)
	assert_true(tray.tray_open)
	# Dropped on the map button.
	_touch(tray, 1, from, true)
	_drag(tray, 1, from + Vector2(80, 0))
	_touch(tray, 1, tray.button_rect().get_center(), false)
	# Dropped off screen.
	_touch(tray, 1, from, true)
	_drag(tray, 1, from + Vector2(80, 0))
	_touch(tray, 1, Vector2(-50, -50), false)
	# OS-cancelled touch.
	_touch(tray, 1, from, true)
	_drag(tray, 1, from + Vector2(80, 0))
	var cancel := InputEventScreenTouch.new()
	cancel.index = 1
	cancel.canceled = true
	tray.handle(cancel)
	assert_true(tray.tray_open, "kept open after every cancelled or rejected drop")
	assert_eq(rig.world.state.fingerprint(), snapshot, "the world is untouched")


func test_summoning_a_seated_character_keeps_held_items() -> void:
	var m: Array = _mount()
	var rig: ViewRig = m[0]
	var tray: CharacterTray = m[1]
	var count: int = _characters(rig).size() + 1
	var bed: int = rig.world.spawn("t:bed", Vector2(300, 1000), DEN)
	var uid: int = rig.world.spawn("t:kid", Vector2(100, 900), DEN)
	var ball: int = rig.world.spawn("t:ball", Vector2.ZERO, DEN)
	rig.world.commands.attach(ball, uid, &"hand")
	rig.world.commands.attach(uid, bed, &"seat")
	CharacterSlots.ensure(rig.world.commands)
	tray.set_open(true)
	var from: Vector2 = tray.slot_rect(CharacterSlots.slot_of(rig.world.get_e(uid))).get_center()
	_touch(tray, 1, from, true)
	_drag(tray, 1, from + Vector2(0, 400))
	_touch(tray, 1, rig.view.room_to_screen(Vector2(1500, 800)), false)
	var e: EntityState = rig.world.get_e(uid)
	assert_eq(e.room_id, DEN)
	assert_true(e.parent_uid == 0 or rig.world.get_e(e.parent_uid).def_id == &"t:bed", "free, or seated by the normal drop rules")
	assert_eq(rig.world.get_e(ball).parent_uid, uid, "the held item follows")
	assert_eq(CharacterSlots.characters(rig.world.state, rig.world.registry).size(), count)


func test_open_menu_blocks_the_room_and_changes_the_look_live() -> void:
	var m: Array = _mount()
	var rig: ViewRig = m[0]
	var tray: CharacterTray = m[1]
	var uid: int = rig.world.spawn("t:kid", Vector2(100, 900), DEN)
	CharacterSlots.ensure(rig.world.commands)
	tray.set_open(true)
	_tap(tray, tray.slot_rect(CharacterSlots.slot_of(rig.world.get_e(uid))).get_center())
	assert_true(tray.menu.is_open())
	assert_true(tray.is_blocking(Vector2(10, 10)))
	assert_true(_touch(tray, 0, Vector2(10, 10), true), "everything is consumed while open")
	_touch(tray, 0, Vector2(10, 10), false)
	assert_false(tray.menu.is_open(), "tapping outside closes it")
	_tap(tray, tray.slot_rect(CharacterSlots.slot_of(rig.world.get_e(uid))).get_center())
	var before: Dictionary = rig.world.get_e(uid).props["appearance"].duplicate()
	var wanted: String = AppearanceOptions.HAIR[0] if before["hair"] != AppearanceOptions.HAIR[0] else AppearanceOptions.HAIR[1]
	var idx: int = AppearanceOptions.HAIR.find(wanted)
	_tap(tray, tray.menu.choice_rect(1, idx).get_center())
	assert_eq(rig.world.get_e(uid).props["appearance"]["hair"], wanted)
	assert_eq(rig.world.get_e(uid).props["appearance"]["skin"], before["skin"])
	_tap(tray, tray.menu.reset_rect().get_center())
	assert_true(tray.menu.confirming, "reset asks first")
	assert_eq(rig.world.get_e(uid).props["appearance"]["hair"], wanted, "nothing changed yet")
	_tap(tray, tray.menu.no_rect().get_center())
	assert_eq(rig.world.get_e(uid).props["appearance"]["hair"], wanted)
	_tap(tray, tray.menu.reset_rect().get_center())
	_tap(tray, tray.menu.yes_rect().get_center())
	assert_eq(rig.world.get_e(uid).props["appearance"], before, "reset restores the origin")
	assert_eq(rig.world.get_e(uid).room_id, DEN)


func test_a_new_character_stands_clear_of_the_others() -> void:
	var m: Array = _mount()
	var rig: ViewRig = m[0]
	var tray: CharacterTray = m[1]
	var view: Rect2 = rig.view.camera_visible_rect()
	rig.world.spawn("t:kid", Vector2(view.get_center().x, 1000), DEN)
	CharacterSlots.ensure(rig.world.commands)
	tray.set_open(true)
	for slot: int in [4, 5]:
		_tap(tray, tray.slot_rect(slot).get_center())
	var xs: Array[float] = []
	for e: EntityState in _characters(rig):
		if e.room_id == DEN and e.parent_uid == 0:
			xs.append(e.pos.x)
	for i: int in xs.size():
		for j: int in range(i + 1, xs.size()):
			assert_true(absf(xs[i] - xs[j]) >= CharacterTray.CLEAR_SPACING - 0.5, "%s vs %s" % [xs[i], xs[j]])
