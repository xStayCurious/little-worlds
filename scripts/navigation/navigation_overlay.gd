class_name NavigationOverlay
extends Node2D

const EDGE_INSET: float = 26.0
const BUTTON_SIZE: float = 112.0
const INK := Color("#513d46")
const CREAM := Color("#fff1ce")
const RIM := Color("#b37563")

var room: RoomView
var atlas: WorldAtlas
var map_open: bool = false
var _previous_size: Vector2
var _previous_camera: Vector2
var _fade: float:
	set(value):
		_fade = value
		queue_redraw()
var _transition: Tween


func map_button_rect() -> Rect2:
	var side: float = minf(BUTTON_SIZE, get_viewport_rect().size.y * 0.17)
	return Rect2(Vector2(EDGE_INSET, EDGE_INSET), Vector2.ONE * side)


func destination_rect(entry: MapDestination) -> Rect2:
	var art: Rect2 = _art_rect()
	var side: float = minf(244.0, art.size.y * 0.24)
	var center: Vector2 = art.position + art.size * entry.map_position
	return Rect2(center - Vector2.ONE * side * 0.5, Vector2.ONE * side)


func exit_rect(exit: RoomExit) -> Rect2:
	return Rect2(room.room_to_screen(exit.rect.position), exit.rect.size)


func exits() -> Array[RoomExit]:
	var def: RoomDef = room.commands.content.get_room(room.room_id)
	return def.exits if def != null else [] as Array[RoomExit]


func show_map(opened: bool) -> void:
	map_open = opened
	queue_redraw()


func flash() -> void:
	if _transition != null:
		_transition.kill()
	_fade = 0.8
	_transition = create_tween()
	_transition.tween_property(self, "_fade", 0.0, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _process(_delta: float) -> void:
	var size: Vector2 = get_viewport_rect().size
	var camera_pos: Vector2 = room.camera.position
	if size != _previous_size or camera_pos != _previous_camera:
		_previous_size = size
		_previous_camera = camera_pos
		queue_redraw()


func _draw() -> void:
	var toggle: Rect2 = map_button_rect()
	if map_open:
		draw_rect(get_viewport_rect(), INK)
		draw_texture_rect(atlas.background, _art_rect(), false)
		for region: MapRegion in atlas.regions:
			for entry: MapDestination in region.destinations:
				_draw_badge(destination_rect(entry), entry.icon, entry.room_id == room.room_id)
		_draw_badge(toggle, null, false)
		var center: Vector2 = toggle.get_center()
		var stroke: Vector2 = Vector2.ONE * toggle.size.x * 0.16
		var mirrored := Vector2(stroke.x, -stroke.y)
		draw_line(center - stroke, center + stroke, INK, 7.0, true)
		draw_line(center - mirrored, center + mirrored, INK, 7.0, true)
	else:
		for exit: RoomExit in exits():
			var entry: MapDestination = atlas.destination(exit.to)
			if entry != null:
				var bounds: Rect2 = exit_rect(exit)
				if bounds.intersects(get_viewport_rect()):
					_draw_badge(bounds, entry.icon, false)
		_draw_badge(toggle, atlas.map_icon, false)
	if _fade > 0.0:
		draw_rect(get_viewport_rect(), Color(CREAM, _fade))


func _art_rect() -> Rect2:
	var window: Rect2 = get_viewport_rect()
	var natural: Vector2 = atlas.background.get_size()
	var scale_factor: float = minf(window.size.x / natural.x, window.size.y / natural.y)
	var size: Vector2 = natural * scale_factor
	return Rect2(window.get_center() - size * 0.5, size)


func _draw_badge(rect: Rect2, icon: Texture2D, selected: bool) -> void:
	var radius: float = minf(rect.size.x, rect.size.y) * 0.50
	var center: Vector2 = rect.get_center()
	draw_circle(center + Vector2(0, 6), radius, Color(0.22, 0.14, 0.13, 0.28), true, -1.0, true)
	draw_circle(center, radius, CREAM, true, -1.0, true)
	draw_circle(center, radius - 3.0, RIM if selected else INK, false, 8.0 if selected else 3.0, true)
	if icon != null:
		var half: Vector2 = Vector2.ONE * radius * 0.76
		draw_texture_rect(icon, Rect2(center - half, half * 2.0), false)
