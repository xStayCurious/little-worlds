class_name FountainWater
extends Node2D
## Bird bath water drawn at the basin surface (C13). The origin is the centre of the water; +y points into the basin.
## Visual only: a quiet droplet loop while running and a finite splash burst on tap. Everything lives in this node.

const GRAVITY: float = 620.0
const SURFACE_Y: float = 5.0
const BASIN_RX: float = 62.0
const MAX_DROPS: int = 40
const MAX_RIPPLES: int = 10
const MAX_STEP: float = 0.05
const LOOP_INTERVAL: float = 0.11
const LOOP_ARCS: Array[Vector2] = [Vector2(-46.0, -255.0), Vector2(0.0, -300.0), Vector2(46.0, -255.0)]
const SPLASH_DROPS: int = 14
const RIPPLE_LIFE: float = 0.7
const RIPPLE_SQUASH: float = 0.22
const WATER: Color = Color("#bfe3f7")
const WATER_EDGE: Color = Color("#7cc3f0")
const SHINE: Color = Color("#ffffff")

var _running: bool = false
var _spawn_clock: float = 0.0
var _arc_index: int = 0
var _time: float = 0.0
var _drop_pos: PackedVector2Array = PackedVector2Array()
var _drop_vel: PackedVector2Array = PackedVector2Array()
var _drop_radius: PackedFloat32Array = PackedFloat32Array()
var _ripple_x: PackedFloat32Array = PackedFloat32Array()
var _ripple_age: PackedFloat32Array = PackedFloat32Array()
var _ripple_radius: PackedFloat32Array = PackedFloat32Array()
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 7013
	_update_processing()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_inside_tree():
		_update_processing()


func set_running(running: bool) -> void:
	if running == _running:
		return
	_running = running
	_spawn_clock = 0.0
	_update_processing()
	queue_redraw()


func is_running() -> bool:
	return _running


func active_drop_count() -> int:
	return _drop_pos.size()


func splash() -> void:
	for i: int in SPLASH_DROPS:
		var side: float = float(i) / float(SPLASH_DROPS - 1) * 2.0 - 1.0
		var velocity: Vector2 = Vector2(side * 60.0 + _rng.randf_range(-10.0, 10.0), _rng.randf_range(-340.0, -210.0))
		_add_drop(Vector2(side * 10.0, 0.0), velocity, _rng.randf_range(4.0, 6.5))
	_add_ripple(0.0, 46.0)
	_add_ripple(0.0, 30.0)
	_update_processing()
	queue_redraw()


func _process(delta: float) -> void:
	var step: float = minf(delta, MAX_STEP)
	_time += step
	if _running:
		_spawn_clock += step
		while _spawn_clock >= LOOP_INTERVAL:
			_spawn_clock -= LOOP_INTERVAL
			var arc: Vector2 = LOOP_ARCS[_arc_index]
			_arc_index = (_arc_index + 1) % LOOP_ARCS.size()
			var jitter: Vector2 = Vector2(_rng.randf_range(-6.0, 6.0), _rng.randf_range(-12.0, 12.0))
			_add_drop(Vector2(0.0, -4.0), arc + jitter, 4.0)
	_step_drops(step)
	_step_ripples(step)
	queue_redraw()
	_update_processing()


func _step_drops(step: float) -> void:
	var i: int = _drop_pos.size() - 1
	while i >= 0:
		var velocity: Vector2 = _drop_vel[i] + Vector2(0.0, GRAVITY * step)
		var pos: Vector2 = _drop_pos[i] + velocity * step
		if pos.y >= SURFACE_Y and velocity.y > 0.0:
			_add_ripple(clampf(pos.x, -BASIN_RX, BASIN_RX), 10.0 + _drop_radius[i] * 2.0)
			_remove_drop(i)
		else:
			_drop_pos[i] = pos
			_drop_vel[i] = velocity
		i -= 1


func _step_ripples(step: float) -> void:
	var i: int = _ripple_age.size() - 1
	while i >= 0:
		_ripple_age[i] += step
		if _ripple_age[i] >= RIPPLE_LIFE:
			_remove_ripple(i)
		i -= 1


func _add_drop(pos: Vector2, velocity: Vector2, radius: float) -> void:
	if _drop_pos.size() >= MAX_DROPS:
		_remove_drop(0)
	_drop_pos.append(pos)
	_drop_vel.append(velocity)
	_drop_radius.append(radius)


func _remove_drop(i: int) -> void:
	_drop_pos.remove_at(i)
	_drop_vel.remove_at(i)
	_drop_radius.remove_at(i)


func _add_ripple(x: float, max_radius: float) -> void:
	if _ripple_x.size() >= MAX_RIPPLES:
		_remove_ripple(0)
	_ripple_x.append(x)
	_ripple_age.append(0.0)
	_ripple_radius.append(max_radius)


func _remove_ripple(i: int) -> void:
	_ripple_x.remove_at(i)
	_ripple_age.remove_at(i)
	_ripple_radius.remove_at(i)


func _update_processing() -> void:
	var busy: bool = _running or not _drop_pos.is_empty() or not _ripple_x.is_empty()
	set_process(busy and is_visible_in_tree())


func _draw() -> void:
	for i: int in _ripple_x.size():
		var t: float = _ripple_age[i] / RIPPLE_LIFE
		var radius: float = lerpf(4.0, _ripple_radius[i], t)
		_draw_ripple(Vector2(_ripple_x[i], SURFACE_Y), radius, Color(SHINE, 0.8 * (1.0 - t)))
	if _running:
		var swell: float = 1.0 + 0.12 * sin(_time * 9.0)
		_draw_dome(Vector2(0.0, SURFACE_Y - 2.0), Vector2(11.0 * swell, 6.0 / swell))
	for i: int in _drop_pos.size():
		var pos: Vector2 = _drop_pos[i]
		var radius: float = _drop_radius[i]
		draw_circle(pos, radius + 1.5, WATER_EDGE)
		draw_circle(pos, radius, WATER)
		draw_circle(pos - Vector2(radius, radius) * 0.35, radius * 0.35, Color(SHINE, 0.85))


func _draw_dome(centre: Vector2, radii: Vector2) -> void:
	draw_set_transform(centre, 0.0, Vector2(1.0, radii.y / radii.x))
	draw_circle(Vector2.ZERO, radii.x + 1.5, WATER_EDGE)
	draw_circle(Vector2.ZERO, radii.x, WATER)
	draw_circle(Vector2(-radii.x * 0.35, -radii.x * 0.3), radii.x * 0.3, Color(SHINE, 0.8))
	draw_set_transform(Vector2.ZERO)


func _draw_ripple(centre: Vector2, radius: float, color: Color) -> void:
	draw_set_transform(centre, 0.0, Vector2(1.0, RIPPLE_SQUASH))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, color, 3.0, true)
	draw_set_transform(Vector2.ZERO)
