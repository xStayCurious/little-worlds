extends Node
## Dev scene: shows the first room of the loaded content through RoomView (T08b reuses it).
## Arrow keys / A D and the mouse wheel pan the camera. Pan input lives here only; T08 owns real input.

const PAN_SPEED: float = 900.0
const WHEEL_STEP: float = 160.0

var _view: RoomView


func _ready() -> void:
	_view = $RoomView as RoomView
	var room_id: StringName = &"core:placeholder_room"
	if Content.get_room(room_id) == null:
		push_error("room_preview: %s is not in the loaded content" % room_id)
		return
	_view.build(room_id)
	World.commands.set_active_room(room_id)


func _process(delta: float) -> void:
	var dir: float = 0.0
	if Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D):
		dir += 1.0
	if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A):
		dir -= 1.0
	if dir != 0.0:
		_view.camera.scroll_by(Vector2(dir * PAN_SPEED * delta, 0.0))


func _unhandled_input(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button == null or not button.pressed:
		return
	if button.button_index == MOUSE_BUTTON_WHEEL_UP:
		_view.camera.scroll_by(Vector2(-WHEEL_STEP, 0.0))
	elif button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		_view.camera.scroll_by(Vector2(WHEEL_STEP, 0.0))
