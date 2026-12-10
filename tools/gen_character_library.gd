extends SceneTree
## Writes animations/character_library.tres. Run: godot --headless --path . --script res://tools/gen_character_library.gd
## Tracks key ROTATION and SCALE only, plus position on `hip` (ART/ARCH 4.4, validator rule 8). Every animation keys
## every part at t=0 so switching poses never leaves a part stuck. Degrees: positive rotates clockwise, so an arm
## on the character's LEFT (x < 0) swings outward with +, the one on the right with -.

const REST_HIP := Vector2(0, -96)
const PARTS_WITH_ROTATION: Array[StringName] = [
	&"torso", &"neck", &"head", &"arm_upper_l", &"arm_lower_l", &"hand_l", &"arm_upper_r", &"arm_lower_r", &"hand_r",
	&"leg_upper_l", &"leg_lower_l", &"foot_l", &"leg_upper_r", &"leg_lower_r", &"foot_r",
]


func _init() -> void:
	var lib := AnimationLibrary.new()
	lib.add_animation(&"idle", _idle())
	lib.add_animation(&"held_dangle", _held())
	lib.add_animation(&"sit", _sit())
	lib.add_animation(&"lie", _lie())
	lib.add_animation(&"wave", _wave())
	lib.add_animation(&"happy", _happy())
	lib.add_animation(&"walk_in_place", _walk())
	var err: Error = ResourceSaver.save(lib, "res://animations/character_library.tres")
	print("saved character_library: ", error_string(err))
	quit(0 if err == OK else 1)


## spec: {rot: {part: [[t, deg], ...]}, scl: {part: [[t, Vector2], ...]}, hip: [[t, Vector2], ...], rotate_hip: deg-keys}
func _make(length: float, loop: bool, rot: Dictionary, scl: Dictionary, hip: Array, hip_rot: Array = []) -> Animation:
	var a := Animation.new()
	a.length = length
	a.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	_track(a, "hip:position", hip if not hip.is_empty() else [[0.0, REST_HIP], [length, REST_HIP]], false)
	_track(a, "hip:rotation", _deg(hip_rot if not hip_rot.is_empty() else [[0.0, 0.0], [length, 0.0]]), false)
	for part: StringName in PARTS_WITH_ROTATION:
		_track(a, "%s:rotation" % PartLayout.path_of(part), _deg(rot.get(part, [[0.0, 0.0], [length, 0.0]])), false)
		_track(a, "%s:scale" % PartLayout.path_of(part), scl.get(part, [[0.0, Vector2.ONE], [length, Vector2.ONE]]), false)
	_track(a, "%s:scale" % PartLayout.path_of(&"eyes"), scl.get(&"eyes", [[0.0, Vector2.ONE], [length, Vector2.ONE]]), false)
	return a


func _deg(keys: Array) -> Array:
	var out: Array = []
	for k: Array in keys:
		out.append([k[0], deg_to_rad(float(k[1]))])
	return out


func _track(a: Animation, path: String, keys: Array, _unused: bool) -> void:
	var idx: int = a.add_track(Animation.TYPE_VALUE)
	a.track_set_path(idx, NodePath(path))
	a.track_set_interpolation_type(idx, Animation.INTERPOLATION_CUBIC if a.loop_mode == Animation.LOOP_LINEAR else Animation.INTERPOLATION_LINEAR)
	a.value_track_set_update_mode(idx, Animation.UPDATE_CONTINUOUS)
	for k: Array in keys:
		a.track_insert_key(idx, float(k[0]), k[1])


func _loop_rot(vals: Array, length: float) -> Array:   # evenly spaced keys, last = first
	var out: Array = []
	for i: int in vals.size():
		out.append([length * i / (vals.size() - 1.0 if vals.size() > 1 else 1.0), vals[i]])
	return out


func _idle() -> Animation:
	var L: float = 3.6
	return _make(L, true, {
		&"head": [[0.0, 0.0], [0.9, -2.0], [2.7, 2.0], [L, 0.0]],
		&"arm_upper_l": [[0.0, 3.0], [1.8, 5.0], [L, 3.0]], &"arm_upper_r": [[0.0, -3.0], [1.8, -5.0], [L, -3.0]],
		&"arm_lower_l": [[0.0, -4.0], [1.8, -7.0], [L, -4.0]], &"arm_lower_r": [[0.0, 4.0], [1.8, 7.0], [L, 4.0]],
	}, {
		&"torso": [[0.0, Vector2.ONE], [1.8, Vector2(0.99, 1.03)], [L, Vector2.ONE]],
		&"eyes": [[0.0, Vector2.ONE], [3.1, Vector2.ONE], [3.22, Vector2(1, 0.08)], [3.36, Vector2.ONE], [L, Vector2.ONE]],
	}, [[0.0, REST_HIP], [1.8, REST_HIP + Vector2(0, 1.5)], [L, REST_HIP]])


func _held() -> Animation:
	var L: float = 0.8
	return _make(L, true, {
		&"torso": [[0.0, 3.0], [0.4, -3.0], [L, 3.0]], &"head": [[0.0, 5.0], [0.4, -5.0], [L, 5.0]],
		&"arm_upper_l": [[0.0, 150.0], [0.4, 135.0], [L, 150.0]], &"arm_upper_r": [[0.0, -135.0], [0.4, -150.0], [L, -135.0]],
		&"arm_lower_l": [[0.0, 8.0], [0.4, -8.0], [L, 8.0]], &"arm_lower_r": [[0.0, 8.0], [0.4, -8.0], [L, 8.0]],
		&"leg_upper_l": [[0.0, 12.0], [0.4, -8.0], [L, 12.0]], &"leg_upper_r": [[0.0, 8.0], [0.4, -12.0], [L, 8.0]],
		&"leg_lower_l": [[0.0, -10.0], [0.4, 14.0], [L, -10.0]], &"leg_lower_r": [[0.0, 14.0], [0.4, -10.0], [L, 14.0]],
	}, {}, [[0.0, REST_HIP + Vector2(0, -4)], [0.4, REST_HIP + Vector2(0, 4)], [L, REST_HIP + Vector2(0, -4)]])


func _sit() -> Animation:
	var L: float = 3.6
	var seat := Vector2(0, -22)
	return _make(L, true, {
		&"head": [[0.0, -1.5], [1.8, 2.0], [L, -1.5]],
		&"arm_upper_l": [[0.0, 10.0], [L, 10.0]], &"arm_upper_r": [[0.0, -10.0], [L, -10.0]],
		&"arm_lower_l": [[0.0, -28.0], [L, -28.0]], &"arm_lower_r": [[0.0, 28.0], [L, 28.0]],
		&"leg_upper_l": [[0.0, 4.0], [1.8, 8.0], [L, 4.0]], &"leg_upper_r": [[0.0, -4.0], [1.8, -8.0], [L, -4.0]],
	}, {
		&"torso": [[0.0, Vector2.ONE], [1.8, Vector2(0.99, 1.03)], [L, Vector2.ONE]],
		&"leg_upper_l": [[0.0, Vector2(1, 0.5)], [L, Vector2(1, 0.5)]], &"leg_upper_r": [[0.0, Vector2(1, 0.5)], [L, Vector2(1, 0.5)]],
		&"leg_lower_l": [[0.0, Vector2(1, 2)], [L, Vector2(1, 2)]], &"leg_lower_r": [[0.0, Vector2(1, 2)], [L, Vector2(1, 2)]],
	}, [[0.0, seat], [L, seat]])


func _lie() -> Animation:
	var L: float = 4.0
	var rest := Vector2(0, -26)
	return _make(L, true, {
		&"head": [[0.0, 0.0], [2.0, 3.0], [L, 0.0]],
		&"arm_upper_l": [[0.0, 6.0], [L, 6.0]], &"arm_upper_r": [[0.0, -6.0], [L, -6.0]],
		&"leg_upper_l": [[0.0, 3.0], [L, 3.0]], &"leg_upper_r": [[0.0, -3.0], [L, -3.0]],
	}, {
		&"torso": [[0.0, Vector2.ONE], [2.0, Vector2(1.0, 1.04)], [L, Vector2.ONE]],
	}, [[0.0, rest], [L, rest]], [[0.0, -90.0], [L, -90.0]])


func _wave() -> Animation:
	return _make(1.3, false, {
		&"arm_upper_r": [[0.0, -3.0], [0.18, -140.0], [0.4, -168.0], [0.62, -136.0], [0.84, -168.0], [1.06, -136.0], [1.3, -3.0]],
		&"arm_lower_r": [[0.0, 4.0], [0.18, 0.0], [0.4, -24.0], [0.62, 18.0], [0.84, -24.0], [1.06, 18.0], [1.3, 4.0]],
		&"head": [[0.0, 0.0], [0.3, -7.0], [1.0, -7.0], [1.3, 0.0]],
		&"arm_upper_l": [[0.0, 3.0], [1.3, 3.0]],
	}, {}, [])


func _happy() -> Animation:
	var up := REST_HIP + Vector2(0, -26)
	return _make(1.0, false, {
		&"arm_upper_l": [[0.0, 3.0], [0.15, 150.0], [0.8, 150.0], [1.0, 3.0]], &"arm_upper_r": [[0.0, -3.0], [0.15, -150.0], [0.8, -150.0], [1.0, -3.0]],
		&"head": [[0.0, 0.0], [0.25, 6.0], [0.5, -6.0], [0.75, 4.0], [1.0, 0.0]],
		&"leg_upper_l": [[0.0, 0.0], [0.25, 10.0], [0.45, 0.0], [1.0, 0.0]], &"leg_upper_r": [[0.0, 0.0], [0.25, -10.0], [0.45, 0.0], [1.0, 0.0]],
	}, {
		&"torso": [[0.0, Vector2.ONE], [0.1, Vector2(1.08, 0.92)], [0.25, Vector2(0.96, 1.06)], [0.5, Vector2.ONE], [0.62, Vector2(1.06, 0.94)], [1.0, Vector2.ONE]],
	}, [[0.0, REST_HIP], [0.1, REST_HIP + Vector2(0, 6)], [0.3, up], [0.5, REST_HIP], [0.62, REST_HIP + Vector2(0, 4)], [0.78, up + Vector2(0, 8)], [1.0, REST_HIP]])


func _walk() -> Animation:
	var L: float = 0.8
	return _make(L, true, {
		&"leg_upper_l": [[0.0, 24.0], [0.4, -24.0], [L, 24.0]], &"leg_upper_r": [[0.0, -24.0], [0.4, 24.0], [L, -24.0]],
		&"leg_lower_l": [[0.0, 0.0], [0.2, 18.0], [0.4, 0.0], [L, 0.0]], &"leg_lower_r": [[0.0, 0.0], [0.4, 0.0], [0.6, 18.0], [L, 0.0]],
		&"arm_upper_l": [[0.0, -20.0], [0.4, 20.0], [L, -20.0]], &"arm_upper_r": [[0.0, 20.0], [0.4, -20.0], [L, 20.0]],
		&"torso": [[0.0, 2.0], [0.4, -2.0], [L, 2.0]], &"head": [[0.0, -2.0], [0.4, 2.0], [L, -2.0]],
	}, {}, [[0.0, REST_HIP], [0.2, REST_HIP + Vector2(0, -5)], [0.4, REST_HIP], [0.6, REST_HIP + Vector2(0, -5)], [L, REST_HIP]])
