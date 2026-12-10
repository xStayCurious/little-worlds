extends Node
## Dev scene: the bedroom (or the placeholder room) with both characters. Keys: A/D or arrows pan,
## 1 stand both, 2 Juniper sits on the bed, 3 Theo lies on the bed, 4 tap reaction on both.

const ROOMS: Array[StringName] = [&"core:bedroom", &"core:placeholder_room"]
const PAN_SPEED: float = 900.0

var _view: RoomView
var _room: StringName = &""
var _kids: Array[int] = []


func _ready() -> void:
	_view = $RoomView as RoomView
	CharacterView.register(_view)
	for id: StringName in ROOMS:
		if Content.get_room(id) != null:
			_room = id
			break
	_view.build(_room)
	World.commands.set_active_room(_room)
	var x: float = 1000.0
	for def_id: StringName in [&"core:juniper", &"core:theo"]:
		_kids.append(World.commands.spawn(def_id, _room, Vector2(x, Content.get_room(_room).floor_y)))
		x += 220.0


func _process(delta: float) -> void:
	var dir: float = float(Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A))
	if dir != 0.0:
		_view.camera.scroll_by(Vector2(dir * PAN_SPEED * delta, 0.0))


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_1:
			for uid: int in _kids:
				World.commands.detach(uid, Vector2(1000.0 + 220.0 * _kids.find(uid), Content.get_room(_room).floor_y))
		KEY_2:
			World.commands.attach(_kids[0], _bed(), &"sit")
		KEY_3:
			World.commands.attach(_kids[1], _bed(), &"lie")
		KEY_4:
			for uid: int in _kids:
				(_view.view_for(uid) as CharacterView).react()


func _bed() -> int:
	for e: EntityState in World.state.entities.values():
		if e.seed_id == &"bed":
			return e.uid
	return 0
