class_name RoomCamera
extends Camera2D
## Camera whose centre is always clamped so the visible rect stays inside the room (C6, ARCH 7).
## Zoom is fixed at 1, so screen (viewport) coordinates and room coordinates differ by a translation.
## Rooms pan horizontally; the vertical axis stays centred (so the 1080 safe band is what shows, and
## taller viewports reveal the bleed) unless `allow_vertical_pan` is set.

const DEFAULT_ROOM_SIZE := Vector2(1920.0, 1440.0)

var room_size: Vector2 = DEFAULT_ROOM_SIZE
var allow_vertical_pan: bool = false


func set_room_size(size: Vector2) -> void:
	room_size = size
	limit_left = 0
	limit_top = 0
	limit_right = int(size.x)
	limit_bottom = int(size.y)
	reclamp()


## Centre of the room.
func recenter() -> void:
	position = clamp_center(room_size * 0.5)


## Size of the visible area in room units (the viewport's visible rect, which `expand` stretching grows).
func view_size() -> Vector2:
	return get_viewport_rect().size if is_inside_tree() else Vector2(1920.0, 1080.0)


func visible_rect() -> Rect2:
	var size: Vector2 = view_size()
	return Rect2(position - size * 0.5, size)


func clamp_center(center: Vector2) -> Vector2:
	var half: Vector2 = view_size() * 0.5
	var y: float = center.y if allow_vertical_pan else room_size.y * 0.5
	return Vector2(_axis(center.x, half.x, room_size.x), _axis(y, half.y, room_size.y))


func reclamp() -> void:
	position = clamp_center(position)


## Content follows the finger: a drag of +x moves the camera -x.
func pan_by(delta_screen: Vector2) -> void:
	position = clamp_center(position - delta_screen)


## Moves the camera itself by a room-space amount (edge auto-pan).
func scroll_by(delta_room: Vector2) -> void:
	position = clamp_center(position + delta_room)


func screen_to_room(p: Vector2) -> Vector2:
	return visible_rect().position + p


func room_to_screen(p: Vector2) -> Vector2:
	return p - visible_rect().position


## A viewport larger than the room on an axis is centred.
static func _axis(value: float, half: float, extent: float) -> float:
	if half * 2.0 >= extent:
		return extent * 0.5
	return clampf(value, half, extent - half)
