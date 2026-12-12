class_name ButterflyPanel
extends Sprite2D
## A backdrop butterfly that flutters in place around its artwork centre (C13). Visual only: no input, no state.

const FLAP_HZ: float = 2.4
const FLAP_MIN: float = 0.3
const DRIFT_X: float = 14.0
const DRIFT_Y: float = 8.0
const DRIFT_PERIOD: float = 6.5
const TILT: float = 0.08
const MAX_STEP: float = 0.05

var _base_position: Vector2 = Vector2.ZERO
var _base_scale: Vector2 = Vector2.ONE
var _base_rotation: float = 0.0
var _phase: float = 0.0
var _time: float = 0.0


func _ready() -> void:
	_pivot_on_centre()
	_base_position = position
	_base_scale = scale
	_base_rotation = rotation
	# Panels sit at different places in the room, so their position gives each one its own rhythm.
	_phase = fposmod(_base_position.x * 0.0137 + _base_position.y * 0.0071, TAU)
	set_process(is_visible_in_tree())


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_inside_tree():
		set_process(is_visible_in_tree())


func _process(delta: float) -> void:
	_time += minf(delta, MAX_STEP)
	var flap: float = lerpf(FLAP_MIN, 1.0, absf(cos(PI * FLAP_HZ * _time + _phase)))
	var wander: float = TAU * _time / DRIFT_PERIOD + _phase
	var drift: Vector2 = Vector2(sin(wander) * DRIFT_X, sin(2.0 * wander) * DRIFT_Y) * _base_scale.abs()
	scale = Vector2(_base_scale.x * flap, _base_scale.y)
	position = _base_position + drift.rotated(_base_rotation)
	rotation = _base_rotation + sin(wander) * TILT


## RoomView places the panel by its top-left corner; moving the pivot to the artwork centre keeps the resting image
## identical while letting the wings fold around the body instead of the panel edge.
func _pivot_on_centre() -> void:
	if texture == null:
		return
	var centre: Vector2 = offset + (Vector2.ZERO if centered else texture.get_size() * 0.5)
	offset -= centre
	position += (centre * scale).rotated(rotation)
