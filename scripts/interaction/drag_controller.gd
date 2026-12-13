class_name DragController
extends Node2D

signal drag_started(uid: int, finger: int)
signal drag_moved(uid: int, finger: int, land_pos: Vector2)
signal drag_ended(uid: int, finger: int, target: DropTarget)
signal drag_cancelled(uid: int, finger: int)
signal tapped(uid: int)

const EDGE_SPEED: float = 640.0
const HIGHLIGHT := Color(1.0, 0.85, 0.45, 0.85)

class Touch:
	var uid: int
	var orchard_target: OrchardView.TapTarget
	var room_start: Vector2
	var screen: Vector2
	var distance: float
	var grab_offset: Vector2
	var holding: bool
	var view: EntityView
	var target: DropTarget

@export var config: TouchConfig = preload("res://content/core/touch_config.tres")
@export var room: RoomView
var clock: Callable = Time.get_ticks_msec
var resolver := DropResolver.new()
var _fingers: Dictionary[int, Touch] = {}
var _pan_finger: int = -1
var _landings: Dictionary[int, Tween] = {}
var _commands: WorldCommands


func _ready() -> void:
	resolver.config = config
	if room != null:
		room.hit_padding = config.hit_padding_px
		_bind_room()


func _exit_tree() -> void:
	cancel_all()
	_disconnect_room()


func _bind_room() -> void:
	if _commands == room.commands:
		return
	_disconnect_room()
	_commands = room.commands
	_commands.event.connect(_on_world_event)


func _disconnect_room() -> void:
	if _commands != null:
		_commands.event.disconnect(_on_world_event)
		_commands = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		cancel_all()


func _unhandled_input(event: InputEvent) -> void:
	handle(event)


func handle(event: InputEvent) -> void:
	if room == null or room.commands == null:
		return
	if not event is InputEventScreenTouch and not event is InputEventScreenDrag:
		return
	_bind_room()
	if _view_was_lost():
		cancel_all()
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event as InputEventScreenTouch
		if touch.canceled:
			cancel_all()
		elif touch.pressed:
			_press(touch.index, touch.position)
		else:
			_release(touch.index, touch.position)
	elif event is InputEventScreenDrag:
		var motion: InputEventScreenDrag = event as InputEventScreenDrag
		_advance(motion.index, motion.position)


func pick(room_pos: Vector2) -> int:
	var order: Array[int] = room.uids_bottom_to_top()
	order.reverse()
	for uid: int in order:
		if room.entity_hitbox(uid).has_point(room_pos):
			return uid
	return 0


func is_dragging(uid: int) -> bool:
	for touch: Touch in _fingers.values():
		if touch.uid == uid and touch.holding:
			return true
	return false


func cancel_all() -> void:
	_stop_landings()
	var canceled: Dictionary[int, Touch] = _fingers.duplicate()
	_fingers.clear()
	_pan_finger = -1
	for finger: int in canceled:
		var touch: Touch = canceled[finger]
		if touch.holding:
			if is_instance_valid(room) and is_instance_valid(touch.view) and room.view_for(touch.uid) == touch.view:
				room.drop_view(touch.uid)
			drag_cancelled.emit(touch.uid, finger)
	queue_redraw()


func _press(finger: int, screen: Vector2) -> void:
	if not WorldRules.finite(screen):
		return
	_stop_landings()
	if _fingers.has(finger):
		cancel_all()
	var touch := Touch.new()
	touch.screen = screen
	touch.room_start = room.screen_to_room(screen)
	touch.uid = pick(touch.room_start)
	if touch.uid == 0:
		touch.orchard_target = room.orchard.target(touch.room_start)
	_fingers[finger] = touch
	if touch.uid == 0 and _pan_finger == -1:
		_pan_finger = finger
		for other: int in _fingers:
			if other != finger and _fingers[other].uid == 0:
				_pan_finger = -1
				break


func _advance(finger: int, screen: Vector2) -> void:
	var touch: Touch = _fingers.get(finger)
	if touch == null or not WorldRules.finite(screen):
		return
	var delta: Vector2 = screen - touch.screen
	touch.distance += delta.length()
	touch.screen = screen
	if touch.holding or touch.distance < _slop():
		return
	if touch.uid == 0:
		if finger == _pan_finger and _fingers.size() <= config.max_pan_touches:
			room.pan_by(delta)
	elif room.entity_hitbox(touch.uid).has_point(touch.room_start) and _can_lift(touch.uid):
		var view: EntityView = room.view_for(touch.uid)
		touch.grab_offset = touch.room_start - view.committed_room_position()
		touch.view = view
		touch.holding = true
		room.lift_view(touch.uid)
		drag_started.emit(touch.uid, finger)


func _release(finger: int, screen: Vector2) -> void:
	if not _fingers.has(finger):
		return
	if not WorldRules.finite(screen):
		cancel_all()
		return
	_advance(finger, screen)
	var touch: Touch = _fingers.get(finger)
	if touch == null:
		return
	var excluded: PackedInt64Array = _excluded()
	_fingers.erase(finger)
	if _pan_finger == finger:
		_pan_finger = -1
	if touch.holding:
		var pivot: Vector2 = room.screen_to_room(screen) - touch.grab_offset
		var target: DropTarget = resolver.resolve(touch.uid, pivot, room, excluded)
		var preview_pos: Vector2 = touch.view.global_position
		var result: Result = resolver.apply(touch.uid, target)
		room.drop_view(touch.uid)
		if result.ok:
			if target.kind == DropTarget.Kind.GARDEN:
				var plot: EntityView = room.view_for(target.parent_uid)
				if plot != null:
					plot.play_squash(0.07)
			elif is_instance_valid(touch.view) and touch.view.is_visible_in_tree():
				_animate_landing(touch.view, preview_pos)
			drag_ended.emit(touch.uid, finger, target)
		else:
			drag_cancelled.emit(touch.uid, finger)
		queue_redraw()
	elif touch.distance < _slop():
		var at: Vector2 = room.screen_to_room(screen)
		if pick(at) != touch.uid:
			return
		if touch.uid != 0:
			room.dispatch_tap(touch.uid)
			tapped.emit(touch.uid)
		elif touch.orchard_target != null:
			var selection: OrchardView.TapTarget = room.orchard.target(at)
			if selection != null and selection.uid == touch.orchard_target.uid and selection.fruit == touch.orchard_target.fruit:
				room.orchard.tap(selection)


func _animate_landing(view: EntityView, preview_pos: Vector2) -> void:
	var rest: Vector2 = view.position
	var parent: Node2D = view.get_parent() as Node2D
	var offset: Vector2 = parent.to_local(preview_pos) - rest
	view.position = rest + offset.limit_length(96.0)
	var tween: Tween = view.create_tween()
	_landings[view.get_instance_id()] = tween
	tween.tween_property(view, "position", rest, 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_callback(_finish_landing.bind(view))


func _finish_landing(view: EntityView) -> void:
	_landings.erase(view.get_instance_id())
	view.play_squash(0.08)


func _on_world_event(event: WorldEvent) -> void:
	if event.kind == WorldEvent.Kind.RESET or (event.kind == WorldEvent.Kind.ROOM_CHANGED and event.uid == 0):
		cancel_all()
	else:
		_stop_landings()


func _stop_landings() -> void:
	for tween: Tween in _landings.values():
		tween.kill()
	for instance_id: int in _landings:
		var view: EntityView = instance_from_id(instance_id) as EntityView
		if view != null and view.is_inside_tree():
			view.refresh()
	_landings.clear()


func _can_lift(uid: int) -> bool:
	var state: WorldState = room.commands.state
	var item: EntityState = state.get_entity(uid)
	var view: EntityView = room.view_for(uid)
	if item == null or view == null or not view.is_visible_in_tree():
		return false
	if WorldRules.cap_of(room.commands.content, item.def_id, DraggableCap) == null:
		return false
	var active: int = 0
	for touch: Touch in _fingers.values():
		if not touch.holding:
			continue
		active += 1
		if touch.uid == uid or WorldRules.is_descendant(state, touch.uid, uid) or WorldRules.is_descendant(state, uid, touch.uid):
			return false
	return active < config.max_drags


func _excluded() -> PackedInt64Array:
	var excluded := PackedInt64Array()
	for touch: Touch in _fingers.values():
		if touch.holding:
			excluded.append_array(PackedInt64Array(WorldRules.subtree(room.commands.state, touch.uid)))
	return excluded


func _view_was_lost() -> bool:
	for touch: Touch in _fingers.values():
		if touch.holding:
			if not is_instance_valid(touch.view) or room.view_for(touch.uid) != touch.view:
				return true
	return false


func _process(delta: float) -> void:
	if room == null or _fingers.is_empty():
		return
	if _view_was_lost():
		cancel_all()
		return
	var excluded: PackedInt64Array = _excluded()
	if excluded.is_empty():
		return
	var edge_motion := Vector2.ZERO
	var width: float = room.camera.view_size().x
	for touch: Touch in _fingers.values():
		if touch.holding:
			edge_motion.x += _edge_pressure(touch.screen.x, width)
	room.camera.scroll_by(edge_motion.limit_length() * EDGE_SPEED * delta)
	var weight: float = 1.0 - exp(-config.follow_rate * delta)
	for finger: int in _fingers.keys():
		var touch: Touch = _fingers.get(finger)
		if touch == null or not touch.holding:
			continue
		var pivot: Vector2 = room.screen_to_room(touch.screen) - touch.grab_offset
		touch.view.global_position = touch.view.global_position.lerp(room.to_global(pivot), weight)
		touch.target = resolver.resolve(touch.uid, pivot, room, excluded)
		drag_moved.emit(touch.uid, finger, pivot)
	queue_redraw()


func _edge_pressure(x: float, width: float) -> float:
	var edge: float = minf(config.edge_autopan_px, width * 0.5)
	if edge <= 0.0:
		return 0.0
	return clampf((x - (width - edge)) / edge, 0.0, 1.0) - clampf((edge - x) / edge, 0.0, 1.0)


func _slop() -> float:
	var dpi: float = DisplayServer.screen_get_dpi()
	var scale_x: float = get_viewport().get_final_transform().get_scale().x
	return maxf(config.slop_min_px, config.slop_mm * dpi / (25.4 * maxf(scale_x, 0.001)))


func _draw() -> void:
	for touch: Touch in _fingers.values():
		var target: DropTarget = touch.target
		if target == null:
			continue
		var point: Vector2 = target.land_pos
		if target.kind == DropTarget.Kind.SURFACE:
			var parent: EntityState = room.commands.state.get_entity(target.parent_uid)
			if parent == null:
				continue
			if parent.flip:
				point.x = -point.x
			point += RoomGeometry.room_position(room.commands.state, parent.uid)
		elif target.kind != DropTarget.Kind.FLOOR:
			var bounds: Rect2 = room.entity_hitbox(target.parent_uid)
			if bounds.has_area():
				draw_rect(Rect2(to_local(room.to_global(bounds.position)), bounds.size), HIGHLIGHT, false, 4.0)
			continue
		draw_circle(to_local(room.to_global(point)), 14.0, HIGHLIGHT, false, 4.0, true)
