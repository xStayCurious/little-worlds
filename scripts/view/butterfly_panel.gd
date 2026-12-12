class_name ButterflyPanel
extends Sprite2D
## A backdrop butterfly (C13). Visual only: no input, no state. RoomView places it like any panel; it then flies a
## slow bounded loop around that spot, folding each wing half towards the body, with occasional open-winged glides.
## Each butterfly derives its own rhythm and path from its placement.

const FLAP_HZ: float = 4.2
const GLIDE_HZ: float = 0.9
const FOLD: float = 0.18
const BODY_HALF: float = 9.0
const ROAM: Vector2 = Vector2(110.0, 38.0)
const ROAM_PERIOD: float = 13.0
const BOB: float = 4.0
const TILT: float = 0.16
const MAX_STEP: float = 0.05

var _base_position: Vector2 = Vector2.ZERO
var _base_scale: Vector2 = Vector2.ONE
var _seed: float = 0.0
var _speed: float = 1.0
var _time: float = 0.0
var _flap_phase: float = 0.0
var _open: float = 1.0


func _ready() -> void:
	_pivot_on_centre()
	_base_position = position
	_base_scale = scale
	_seed = fposmod(_base_position.x * 0.0137 + _base_position.y * 0.0071, TAU)
	_speed = 0.85 + 0.3 * fposmod(_seed * 3.7, 1.0)
	_time = _seed * 5.0
	if texture != null:
		# The halves are drawn in _draw; an empty region keeps Sprite2D from also drawing the whole texture.
		region_enabled = true
		region_rect = Rect2()
	set_process(is_visible_in_tree())


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_inside_tree():
		set_process(is_visible_in_tree())


## Wing opening: 1 is spread flat, FOLD is folded up.
func wing_open() -> float:
	return _open


## The artwork centre RoomView placed; the flight stays within ROAM (plus BOB) of it.
func home() -> Vector2:
	return _base_position


func _process(delta: float) -> void:
	var step: float = minf(delta, MAX_STEP)
	_time += step
	var glide: float = smoothstep(0.75, 0.95, sin(_time * 0.55 * _speed + _seed))
	_flap_phase += TAU * lerpf(FLAP_HZ * _speed, GLIDE_HZ, glide) * step
	var beat: float = 0.5 + 0.5 * cos(_flap_phase)
	_open = lerpf(lerpf(FOLD, 1.0, beat), 0.92, glide)
	var t: float = TAU * _time / (ROAM_PERIOD / _speed)
	var roam: Vector2 = Vector2((sin(t + _seed) + 0.35 * sin(2.3 * t + _seed * 1.7)) / 1.35, sin(1.6 * t + _seed * 0.6))
	var lift: float = BOB * sin(_flap_phase) * (1.0 - glide)
	position = _base_position + (roam * ROAM + Vector2(0.0, lift)) * _base_scale.abs()
	var heading: float = cos(t + _seed) + 0.8 * cos(2.3 * t + _seed * 1.7)
	rotation = clampf(heading, -1.0, 1.0) * TILT
	queue_redraw()


func _draw() -> void:
	if texture == null:
		return
	var size: Vector2 = texture.get_size()
	var mid: float = size.x * 0.5
	var top: float = -size.y * 0.5
	var w: float = mid * _open
	draw_texture_rect_region(texture, Rect2(-w, top, w, size.y), Rect2(0.0, 0.0, mid, size.y))
	draw_texture_rect_region(texture, Rect2(0.0, top, w, size.y), Rect2(mid, 0.0, mid, size.y))
	draw_texture_rect_region(texture, Rect2(-BODY_HALF, top, BODY_HALF * 2.0, size.y), Rect2(mid - BODY_HALF, 0.0, BODY_HALF * 2.0, size.y))


## RoomView places the panel by its top-left corner; moving the pivot to the artwork centre keeps the resting image
## in place while the wings fold around the body instead of the panel edge.
func _pivot_on_centre() -> void:
	if texture == null:
		return
	var centre: Vector2 = offset + (Vector2.ZERO if centered else texture.get_size() * 0.5)
	offset -= centre
	position += (centre * scale).rotated(rotation)
