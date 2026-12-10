extends TestCase

const DEN: StringName = WorldRig.DEN


class Signals:
	var starts: Array[Vector2i] = []
	var ends: Array[Vector2i] = []
	var cancellations: Array[Vector2i] = []
	var taps: Array[int] = []

	func started(uid: int, finger: int) -> void:
		starts.append(Vector2i(uid, finger))

	func ended(uid: int, finger: int, _target: DropTarget) -> void:
		ends.append(Vector2i(uid, finger))

	func canceled(uid: int, finger: int) -> void:
		cancellations.append(Vector2i(uid, finger))

	func tapped(uid: int) -> void:
		taps.append(uid)


func test_tap_and_long_tap_use_registered_handler_and_ignore_mouse() -> void:
	var rig: ViewRig = ViewRig.mount(self, DEN, false)
	var lamp: int = rig.world.spawn("t:lamp", Vector2(850, 850))
	var drag: DragController = _mount(rig)
	var signals: Signals = _observe(drag)
	rig.view.register_tap_handler(StatefulCap, _toggle.bind(rig.world.commands))
	var pos: Vector2 = rig.view.room_to_screen(Vector2(850, 850))
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.pressed = true
	mouse.position = pos
	drag.handle(mouse)
	mouse.pressed = false
	drag.handle(mouse)
	assert_true(signals.taps.is_empty())
	_send(drag, 0, pos, true)
	_send(drag, 0, pos, false)
	assert_eq(signals.taps, [lamp] as Array[int])
	assert_eq(rig.world.get_e(lamp).props["state"], "on")
	_send(drag, 0, pos, true)
	await host.get_tree().create_timer(0.55).timeout
	assert_eq(signals.taps.size(), 1)
	_send(drag, 0, pos, false)
	assert_eq(signals.taps.size(), 2)
	assert_eq(rig.world.get_e(lamp).props["state"], "dim")


func test_drag_follows_pivot_and_does_not_change_model_until_drop() -> void:
	var rig: ViewRig = ViewRig.mount(self, DEN, false)
	var table: int = rig.world.spawn("t:shelf", Vector2(900, 980))
	var ball: int = rig.world.spawn("t:ball", Vector2(700, 1000))
	var drag: DragController = _mount(rig)
	var signals: Signals = _observe(drag)
	var before: String = rig.world.mark()
	var start: Vector2 = rig.view.room_to_screen(Vector2(725, 980))
	var end: Vector2 = rig.view.room_to_screen(Vector2(975, 880))
	_send(drag, 3, start, true)
	_move(drag, 3, start + Vector2(10, 0))
	assert_false(drag.is_dragging(ball))
	_move(drag, 3, end)
	assert_true(drag.is_dragging(ball))
	assert_eq(rig.view.view_for(ball).get_parent(), rig.view.drag_layer)
	drag._process(0.33)
	assert_almost_eq(rig.view.view_for(ball).position.x, 950.0, 1.0)
	assert_eq(rig.world.state.fingerprint(), before)
	assert_true(rig.world.events.is_empty())
	_send(drag, 3, end, false)
	assert_false(drag.is_dragging(ball))
	assert_eq(rig.world.get_e(ball).parent_uid, table)
	assert_eq(rig.world.get_e(ball).pos, Vector2(50, -80))
	assert_eq(rig.world.count(WorldEvent.Kind.ATTACHED), 1)
	assert_eq(rig.world.events.size(), 1)
	assert_eq(signals.starts, [Vector2i(ball, 3)] as Array[Vector2i])
	assert_eq(signals.ends, signals.starts)


func test_two_fingers_drop_independently_and_exclude_a_held_surface() -> void:
	var rig: ViewRig = ViewRig.mount(self, DEN, false)
	var shelf: int = rig.world.spawn("t:shelf", Vector2(850, 980))
	var ball: int = rig.world.spawn("t:ball", Vector2(650, 1000))
	var drag: DragController = _mount(rig)
	var camera_pos: Vector2 = rig.view.camera.position
	var shelf_start: Vector2 = rig.view.room_to_screen(Vector2(850, 980))
	var ball_start: Vector2 = rig.view.room_to_screen(Vector2(650, 1000))
	var shelf_to: Vector2 = rig.view.room_to_screen(Vector2(1300, 980))
	var ball_to: Vector2 = rig.view.room_to_screen(Vector2(850, 900))
	_send(drag, 8, shelf_start, true)
	_send(drag, 2, ball_start, true)
	_move(drag, 8, shelf_to)
	_move(drag, 2, ball_to)
	assert_true(drag.is_dragging(shelf))
	assert_true(drag.is_dragging(ball))
	assert_eq(rig.view.camera.position, camera_pos)
	_send(drag, 2, ball_to, false)
	assert_eq(rig.world.get_e(ball).parent_uid, 0)
	assert_eq(rig.world.get_e(ball).pos.x, 850.0)
	assert_true(drag.is_dragging(shelf))
	_send(drag, 8, shelf_to, false)
	assert_eq(rig.world.get_e(shelf).pos.x, 1300.0)


func test_five_drags_limit_and_no_duplicate_item_claim() -> void:
	var rig: ViewRig = ViewRig.mount(self, DEN, false)
	var drag: DragController = _mount(rig)
	var signals: Signals = _observe(drag)
	var items: Array[int] = []
	for i: int in 6:
		var pos := Vector2(650 + i * 150, 950)
		items.append(rig.world.spawn("t:ball", pos))
		_send(drag, i, rig.view.room_to_screen(pos), true)
	var duplicate: Vector2 = rig.view.room_to_screen(Vector2(650, 950))
	_send(drag, 8, duplicate, true)
	for i: int in 6:
		_move(drag, i, rig.view.room_to_screen(Vector2(710 + i * 150, 950)))
	_move(drag, 8, duplicate + Vector2(0, -90))
	assert_eq(signals.starts.size(), 5)
	assert_false(drag.is_dragging(items.back()))
	_send(drag, 1, rig.view.room_to_screen(Vector2(860, 950)), false)
	_move(drag, 8, duplicate + Vector2(0, -140))
	assert_eq(signals.starts.size(), 5)
	_move(drag, 5, rig.view.room_to_screen(Vector2(1460, 850)))
	assert_eq(signals.starts.size(), 6)


func test_reserves_related_subtrees_in_both_directions() -> void:
	for parent_first: bool in [false, true]:
		var rig: ViewRig = ViewRig.mount(self, DEN, false)
		var parent: int = rig.world.spawn("t:shelf", Vector2(850, 980))
		var child: int = rig.world.spawn("t:ball", Vector2(650, 1000))
		assert_true(rig.world.commands.attach(child, parent, &"surface", Vector2(0, -80)).ok)
		var drag: DragController = _mount(rig)
		var parent_pos: Vector2 = rig.view.room_to_screen(Vector2(850, 980))
		var child_pos: Vector2 = rig.view.room_to_screen(Vector2(850, 900))
		_send(drag, 1, parent_pos, true)
		_send(drag, 2, child_pos, true)
		if parent_first:
			_move(drag, 1, parent_pos + Vector2(70, 0))
			_move(drag, 2, child_pos + Vector2(70, 0))
		else:
			_move(drag, 2, child_pos + Vector2(70, 0))
			_move(drag, 1, parent_pos + Vector2(70, 0))
		assert_eq(drag.is_dragging(parent), parent_first)
		assert_ne(drag.is_dragging(child), parent_first)


func test_pan_uses_first_background_touch_and_suppresses_extra_fingers() -> void:
	var rig: ViewRig = ViewRig.mount(self, DEN, false)
	var drag: DragController = _mount(rig)
	var x: float = rig.view.camera.position.x
	_send(drag, 4, Vector2(500, 300), true)
	_send(drag, 5, Vector2(500, 450), true)
	_move(drag, 5, Vector2(400, 450))
	assert_eq(rig.view.camera.position.x, x)
	_move(drag, 4, Vector2(400, 300))
	assert_eq(rig.view.camera.position.x, x + 100.0)
	_send(drag, 6, Vector2(500, 600), true)
	_move(drag, 4, Vector2(300, 300))
	assert_eq(rig.view.camera.position.x, x + 100.0)
	_send(drag, 6, Vector2(500, 600), false)
	_move(drag, 4, Vector2(250, 300))
	assert_eq(rig.view.camera.position.x, x + 150.0)
	_send(drag, 4, Vector2(250, 300), false)
	_send(drag, 6, Vector2(500, 600), true)
	_move(drag, 6, Vector2(440, 600))
	assert_eq(rig.view.camera.position.x, x + 150.0)


func test_edge_autopan_and_off_camera_release_clamp() -> void:
	var rig: ViewRig = ViewRig.mount(self, DEN, false)
	var uid: int = rig.world.spawn("t:ball", Vector2(1000, 960))
	var drag: DragController = _mount(rig)
	var start: Vector2 = rig.view.room_to_screen(Vector2(1000, 960))
	var edge := Vector2(1915, start.y)
	_send(drag, 0, start, true)
	_move(drag, 0, edge)
	var before: float = rig.view.camera.position.x
	drag._process(0.25)
	assert_true(rig.view.camera.position.x > before)
	_send(drag, 0, edge + Vector2(400, 0), false)
	assert_eq(rig.world.get_e(uid).pos.x, rig.view.camera_visible_rect().end.x)
	assert_eq(rig.world.get_e(uid).pos.y, rig.world.den.floor_y)


func test_cancel_focus_out_pause_and_lost_index_restore_every_drag() -> void:
	for reason: int in [0, Node.NOTIFICATION_APPLICATION_FOCUS_OUT, Node.NOTIFICATION_APPLICATION_PAUSED, 1]:
		var rig: ViewRig = ViewRig.mount(self, DEN, false)
		var a: int = rig.world.spawn("t:ball", Vector2(850, 950))
		var b: int = rig.world.spawn("t:block", Vector2(1250, 950))
		var drag: DragController = _mount(rig)
		var signals: Signals = _observe(drag)
		var before: String = rig.world.mark()
		for finger: int in 2:
			var pos: Vector2 = rig.view.room_to_screen(Vector2(850 + finger * 400, 950))
			_send(drag, finger, pos, true)
			_move(drag, finger, pos + Vector2(0, -100))
		drag._process(0.3)
		if reason == 0:
			_send(drag, 0, Vector2.ZERO, false, true)
		elif reason == 1:
			_send(drag, 1, Vector2(510, 200), true)
		else:
			drag.notification(reason)
		assert_eq(signals.cancellations.size(), 2)
		assert_false(drag.is_dragging(a))
		assert_false(drag.is_dragging(b))
		assert_eq(rig.view.view_for(a).position, Vector2(850, 950))
		assert_eq(rig.view.view_for(b).position, Vector2(1250, 950))
		assert_eq(rig.world.state.fingerprint(), before)
		assert_true(rig.world.events.is_empty())


func test_failed_drop_restores_lifted_view() -> void:
	var rig: ViewRig = ViewRig.mount(self, DEN, false)
	var ball: int = rig.world.spawn("t:ball", Vector2(850, 950))
	var drag: DragController = _mount(rig)
	var signals: Signals = _observe(drag)
	var start: Vector2 = rig.view.room_to_screen(Vector2(850, 950))
	var end: Vector2 = start + Vector2(160, -100)
	var before: String = rig.world.mark()
	_send(drag, 0, start, true)
	_move(drag, 0, end)
	rig.world.registry.get_def(&"t:ball").capabilities.clear()
	_send(drag, 0, end, false)
	assert_eq(signals.cancellations, [Vector2i(ball, 0)] as Array[Vector2i])
	assert_true(signals.ends.is_empty())
	assert_eq(rig.view.view_for(ball).position, Vector2(850, 950))
	assert_eq(rig.world.state.fingerprint(), before)


func test_landing_tween_cannot_override_a_new_committed_move() -> void:
	var rig: ViewRig = ViewRig.mount(self, DEN, false)
	var ball: int = rig.world.spawn("t:ball", Vector2(850, 950))
	var drag: DragController = _mount(rig)
	var from: Vector2 = rig.view.room_to_screen(Vector2(850, 950))
	var to: Vector2 = from + Vector2(160, -180)
	_send(drag, 0, from, true)
	_move(drag, 0, to)
	drag._process(0.4)
	_send(drag, 0, to, false)
	assert_eq(rig.world.get_e(ball).pos, Vector2(1010, rig.world.den.floor_y))
	assert_ne(rig.view.view_for(ball).position, rig.world.get_e(ball).pos)
	assert_true(rig.world.commands.move(ball, Vector2(1150, 990)).ok)
	await host.get_tree().create_timer(0.2).timeout
	assert_eq(rig.view.view_for(ball).position, Vector2(1150, 990))


func test_rebuilt_room_releases_landing_tween_after_old_view_frees() -> void:
	var rig: ViewRig = ViewRig.mount(self, DEN, false)
	var ball: int = rig.world.spawn("t:ball", Vector2(850, 950))
	var drag: DragController = _mount(rig)
	var pos: Vector2 = rig.view.room_to_screen(Vector2(850, 950))
	var end: Vector2 = pos + Vector2(160, -140)
	_send(drag, 0, pos, true)
	_move(drag, 0, end)
	_send(drag, 0, end, false)
	var old: EntityView = rig.view.view_for(ball)
	rig.view.build(DEN)
	await host.get_tree().process_frame
	await host.get_tree().process_frame
	assert_false(is_instance_valid(old))
	_send(drag, 0, rig.view.room_to_screen(rig.world.get_e(ball).pos), true)
	assert_eq(rig.view.view_for(ball).position, rig.world.get_e(ball).pos)


func test_controller_binds_when_room_gets_commands_after_ready() -> void:
	var rig: ViewRig = ViewRig.mount(self, DEN, false)
	var commands: WorldCommands = rig.view.commands
	rig.view.commands = null
	var drag: DragController = _mount(rig)
	rig.view.commands = commands
	var ball: int = rig.world.spawn("t:ball", Vector2(850, 950))
	var start: Vector2 = rig.view.room_to_screen(Vector2(850, 950))
	var end: Vector2 = start + Vector2(160, -180)
	_send(drag, 0, start, true)
	_move(drag, 0, end)
	_send(drag, 0, end, false)
	assert_true(commands.move(ball, Vector2(1150, 990)).ok)
	await host.get_tree().create_timer(0.2).timeout
	assert_eq(rig.view.view_for(ball).position, Vector2(1150, 990))


func test_room_rebuild_cancels_lost_gesture_instead_of_moving_replacement() -> void:
	var rig: ViewRig = ViewRig.mount(self, DEN, false)
	var uid: int = rig.world.spawn("t:ball", Vector2(850, 950))
	var drag: DragController = _mount(rig)
	var signals: Signals = _observe(drag)
	var pos: Vector2 = rig.view.room_to_screen(Vector2(850, 950))
	_send(drag, 7, pos, true)
	_move(drag, 7, pos + Vector2(100, -50))
	assert_true(drag.is_dragging(uid))
	rig.view.build(DEN)
	_send(drag, 7, pos + Vector2(100, -50), false)
	assert_eq(signals.cancellations, [Vector2i(uid, 7)] as Array[Vector2i])
	assert_true(signals.ends.is_empty())
	assert_eq(rig.world.get_e(uid).pos, Vector2(850, 950))


func test_pick_prefers_visible_child_and_push_input_reaches_controller() -> void:
	var rig: ViewRig = ViewRig.mount(self, DEN, false)
	var parent: int = rig.world.spawn("t:shelf", Vector2(850, 980))
	rig.world.registry.get_def(&"t:shelf").hitbox = Rect2(-100, -200, 200, 200)
	var child: int = rig.world.spawn("t:ball", Vector2(650, 1000))
	assert_true(rig.world.commands.attach(child, parent, &"surface", Vector2(0, -80)).ok)
	var drag: DragController = _mount(rig)
	var pos: Vector2 = rig.view.room_to_screen(Vector2(850, 900))
	assert_eq(drag.pick(Vector2(850, 900)), child)
	rig.viewport.push_input(_touch(4, pos, true), true)
	var motion := InputEventScreenDrag.new()
	motion.index = 4
	motion.position = pos + Vector2(200, -30)
	rig.viewport.push_input(motion, true)
	assert_true(drag.is_dragging(child))
	rig.viewport.push_input(_touch(4, motion.position, false), true)
	assert_eq(rig.world.get_e(child).parent_uid, 0)
	assert_eq(rig.world.get_e(child).pos.x, 1050.0)


func _mount(rig: ViewRig) -> DragController:
	var controller := DragController.new()
	controller.room = rig.view
	controller.config = TouchConfig.new()
	controller.config.slop_mm = 0.0
	rig.view.add_child(controller)
	return controller


func _observe(drag: DragController) -> Signals:
	var listener := Signals.new()
	drag.drag_started.connect(listener.started)
	drag.drag_ended.connect(listener.ended)
	drag.drag_cancelled.connect(listener.canceled)
	drag.tapped.connect(listener.tapped)
	return listener


func _toggle(uid: int, commands: WorldCommands) -> bool:
	return commands.cycle_state(uid).ok


func _touch(index: int, p: Vector2, pressed: bool, canceled: bool = false) -> InputEventScreenTouch:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = p
	event.pressed = pressed
	event.canceled = canceled
	return event


func _send(drag: DragController, index: int, p: Vector2, pressed: bool, canceled: bool = false) -> void:
	drag.handle(_touch(index, p, pressed, canceled))


func _move(drag: DragController, index: int, p: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = p
	drag.handle(event)
