class_name FountainWater
extends Node2D
## Bird bath water drawn at the basin surface (C13). The origin is the centre of the water; +y points into the basin.
## Visual only: while running, a small wobbling jet throws drops that land back in the basin and ring it with ripples;
## splash() adds a finite, taller burst. Everything lives in this node, so freeing the view frees the effect.

const GRAVITY: float = 700.0
const SURFACE_Y: float = 5.0
## Drops land and ripples stay within this half-width (the painted water ellipse is 70 x 10).
const BASIN_RX: float = 60.0
const RIPPLE_SQUASH: float = 0.18
const MAX_DROPS: int = 40
const MAX_RIPPLES: int = 10
const MAX_STEP: float = 0.05
const LOOP_INTERVAL: float = 0.12
const LOOP_RIPPLE_INTERVAL: float = 0.55
const SPLASH_DROPS: int = 16
## Splash drops rise at most 400 px/s, so an off fountain is quiet again about 1.9 s after a tap.
const SPLASH_SPEED: Vector2 = Vector2(260.0, 400.0)
const RIPPLE_LIFE: float = 0.7
const JET_HEIGHT: float = 34.0
const WATER: Color = Color("#bfe3f7")
const WATER_EDGE: Color = Color("#5aa9db")
const SHINE: Color = Color("#ffffff")

var _running: bool = false
var _spawn_clock: float = 0.0
var _ripple_clock: float = 0.0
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
	_ripple_clock = 0.0
	_update_processing()
	queue_redraw()


func is_running() -> bool:
	return _running


func active_drop_count() -> int:
	return _drop_pos.size()


## A burst of tall drops fanning out to land across the basin, with rings at once so the tap shows on the first frame.
func splash() -> void:
	for i: int in SPLASH_DROPS:
		var side: float = float(i) / float(SPLASH_DROPS - 1) * 2.0 - 1.0
		var rise: float = _rng.randf_range(SPLASH_SPEED.x, SPLASH_SPEED.y)
		var land_x: float = side * BASIN_RX * _rng.randf_range(0.6, 0.95)
		_add_drop(Vector2(side * 6.0, -4.0), _launch(rise, side * 6.0, land_x), _rng.randf_range(4.5, 7.0))
	_add_ripple(0.0, 44.0)
	_add_ripple(0.0, 26.0)
	_update_processing()
	queue_redraw()


func _process(delta: float) -> void:
	var step: float = minf(delta, MAX_STEP)
	_time += step
	if _running:
		_spawn_clock += step
		while _spawn_clock >= LOOP_INTERVAL:
			_spawn_clock -= LOOP_INTERVAL
			var land_x: float = _rng.randf_range(-0.8, 0.8) * BASIN_RX
			_add_drop(Vector2(0.0, -JET_HEIGHT * 0.8), _launch(_rng.randf_range(120.0, 190.0), 0.0, land_x), _rng.randf_range(3.5, 5.0))
		_ripple_clock += step
		if _ripple_clock >= LOOP_RIPPLE_INTERVAL:
			_ripple_clock -= LOOP_RIPPLE_INTERVAL
			_add_ripple(0.0, 34.0)
	_step_drops(step)
	_step_ripples(step)
	queue_redraw()
	_update_processing()


## Velocity that leaves `from_x` rising at `rise` px/s and comes down on the surface at `land_x`.
func _launch(rise: float, from_x: float, land_x: float) -> Vector2:
	var flight: float = 2.0 * rise / GRAVITY
	return Vector2((land_x - from_x) / flight, -rise)


func _step_drops(step: float) -> void:
	var i: int = _drop_pos.size() - 1
	while i >= 0:
		var velocity: Vector2 = _drop_vel[i] + Vector2(0.0, GRAVITY * step)
		var pos: Vector2 = _drop_pos[i] + velocity * step
		if pos.y >= SURFACE_Y and velocity.y > 0.0:
			_add_ripple(pos.x, 8.0 + _drop_radius[i] * 2.0)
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


## The ring is shifted inwards so it never spills over the basin rim.
func _add_ripple(x: float, max_radius: float) -> void:
	if _ripple_x.size() >= MAX_RIPPLES:
		_remove_ripple(0)
	var radius: float = minf(max_radius, BASIN_RX)
	var reach: float = maxf(BASIN_RX - radius, 0.0)
	_ripple_x.append(clampf(x, -reach, reach))
	_ripple_age.append(0.0)
	_ripple_radius.append(radius)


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
		var radius: float = lerpf(4.0, _ripple_radius[i], 1.0 - (1.0 - t) * (1.0 - t))
		_draw_ripple(Vector2(_ripple_x[i], SURFACE_Y), radius, 1.0 - t)
	if _running:
		_draw_jet()
	for i: int in _drop_pos.size():
		_draw_drop(_drop_pos[i], _drop_vel[i], _drop_radius[i])


## A short tapered column that sways and breathes, so the fountain reads as flowing between drops.
func _draw_jet() -> void:
	var height: float = JET_HEIGHT * (1.0 + 0.12 * sin(_time * 7.0))
	var sway: float = 2.5 * sin(_time * 4.3)
	var tip := Vector2(sway, SURFACE_Y - height)
	var outline := PackedVector2Array([Vector2(-7.5, SURFACE_Y), Vector2(-3.5 + sway, tip.y + 4.0), tip, Vector2(3.5 + sway, tip.y + 4.0), Vector2(7.5, SURFACE_Y)])
	var inner := PackedVector2Array([Vector2(-5.5, SURFACE_Y), Vector2(-2.0 + sway, tip.y + 5.5), Vector2(sway, tip.y + 2.0), Vector2(2.0 + sway, tip.y + 5.5), Vector2(5.5, SURFACE_Y)])
	draw_colored_polygon(outline, WATER_EDGE)
	draw_colored_polygon(inner, WATER)
	draw_line(Vector2(-2.0, SURFACE_Y - 3.0), Vector2(-1.0 + sway * 0.7, tip.y + 8.0), Color(SHINE, 0.85), 1.5, true)
	draw_circle(tip, 4.5, WATER_EDGE, true, -1.0, true)
	draw_circle(tip, 3.0, WATER, true, -1.0, true)


## A rounded drop drawn as a teardrop trailing its motion, outlined in a deeper blue so it reads against cream and grass.
func _draw_drop(pos: Vector2, velocity: Vector2, radius: float) -> void:
	var speed: float = velocity.length()
	var trail: float = radius * (1.0 + clampf(speed / 300.0, 0.0, 1.0) * 1.2)
	var back: Vector2 = -velocity / speed if speed > 1.0 else Vector2.UP
	draw_colored_polygon(_teardrop(pos, back, radius + 1.5, trail + 2.0), WATER_EDGE)
	draw_colored_polygon(_teardrop(pos, back, radius, trail), WATER)
	draw_circle(pos - Vector2(radius, radius) * 0.35, radius * 0.32, Color(SHINE, 0.9), true, -1.0, true)


func _teardrop(centre: Vector2, back: Vector2, radius: float, trail: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	var base: float = back.angle()
	for i: int in 13:
		var a: float = base + deg_to_rad(40.0) + deg_to_rad(280.0) * float(i) / 12.0
		points.append(centre + Vector2.from_angle(a) * radius)
	points.append(centre + back * trail)
	return points


func _draw_ripple(centre: Vector2, radius: float, strength: float) -> void:
	var ring := PackedVector2Array()
	for i: int in 41:
		var a: float = TAU * float(i) / 40.0
		ring.append(centre + Vector2(cos(a) * radius, sin(a) * radius * RIPPLE_SQUASH))
	draw_polyline(ring, Color(WATER_EDGE, 0.6 * strength), 3.5, true)
	draw_polyline(ring, Color(SHINE, 0.95 * strength), 2.0, true)
