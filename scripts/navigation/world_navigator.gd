class_name WorldNavigator
extends Node

signal previews_cancelled

const TAP_SLOP: float = 32.0

class Press:
	var start: Vector2
	var toggle_map: bool
	var room_id: StringName
	var exit: RoomExit
	var canceled: bool

var room: RoomView
var drag: DragController
var atlas: WorldAtlas
var overlay: NavigationOverlay
var _presses: Dictionary[int, Press] = {}


func _ready() -> void:
	var canvas := CanvasLayer.new()
	canvas.layer = 10
	add_child(canvas)
	overlay = NavigationOverlay.new()
	overlay.room = room
	overlay.atlas = atlas
	canvas.add_child(overlay)


func set_map_open(opened: bool) -> void:
	if opened == overlay.map_open:
		return
	_cancel_previews()
	overlay.show_map(opened)


func travel(room_id: StringName, arrival: Vector2 = Vector2.INF) -> bool:
	if atlas.destination(room_id) == null or room.commands.content.get_room(room_id) == null:
		return false
	_cancel_previews()
	overlay.show_map(false)
	if room_id == room.commands.state.active_room:
		return true
	room.commands.set_active_room(room_id)
	if arrival.is_finite():
		room.camera.position = room.camera.clamp_center(arrival)
	overlay.flash()
	return true


func handle(event: InputEvent) -> bool:
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event as InputEventScreenTouch
		return _handle_touch(touch)
	if event is InputEventScreenDrag:
		var motion: InputEventScreenDrag = event as InputEventScreenDrag
		var press: Press = _presses.get(motion.index)
		if press != null:
			press.canceled = press.canceled or motion.position.distance_to(press.start) >= TAP_SLOP
		return press != null or overlay.map_open
	return false


func _input(event: InputEvent) -> void:
	if handle(event):
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if overlay == null:
		return
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_cancel_previews()
		_presses.clear()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST and overlay.map_open:
		set_map_open(false)


func _handle_touch(touch: InputEventScreenTouch) -> bool:
	var press: Press = _presses.get(touch.index)
	if touch.canceled:
		_cancel_previews()
		_presses.erase(touch.index)
		return overlay.map_open or press != null
	if touch.pressed:
		if press != null:
			_cancel_previews()
			_presses.erase(touch.index)
		var action: Press = _action_at(touch.position)
		if action == null and not overlay.map_open:
			return false
		if action == null:
			action = Press.new()
			action.canceled = true
		action.start = touch.position
		_presses[touch.index] = action
		return true
	_presses.erase(touch.index)
	if press == null:
		return overlay.map_open
	if press.canceled or press.start.distance_to(touch.position) >= TAP_SLOP:
		return true
	var release: Press = _action_at(touch.position)
	if release == null or release.toggle_map != press.toggle_map or release.room_id != press.room_id or release.exit != press.exit:
		return true
	if press.toggle_map:
		set_map_open(not overlay.map_open)
	else:
		travel(press.room_id, press.exit.arrive if press.exit != null else Vector2.INF)
	return true


func _action_at(screen: Vector2) -> Press:
	var action := Press.new()
	if overlay.map_button_rect().has_point(screen):
		action.toggle_map = true
		return action
	if overlay.map_open:
		for region: MapRegion in atlas.regions:
			for entry: MapDestination in region.destinations:
				if overlay.destination_rect(entry).has_point(screen):
					action.room_id = entry.room_id
					return action
	else:
		for exit: RoomExit in overlay.exits():
			if atlas.destination(exit.to) != null and overlay.exit_rect(exit).has_point(screen):
				action.room_id = exit.to
				action.exit = exit
				return action
	return null


func _cancel_previews() -> void:
	drag.cancel_all()
	previews_cancelled.emit()
	for press: Press in _presses.values():
		press.canceled = true
