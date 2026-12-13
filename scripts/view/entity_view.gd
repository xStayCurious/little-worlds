class_name EntityView
extends Node2D
## Node mirror of one EntityState (C6). Everything is drawn in `_draw` (no sprite child nodes), so the
## node's own drawing always precedes its child views: children draw above their parent without any
## ordering bookkeeping, and sibling order is plain child order.
##
## Layout from the model (`refresh`): top-level = room position; `surface` child = offset from the parent's
## pivot (x mirrored when the parent is flipped). Every other slot (contents, wear slots, hand, anchors) is
## a hidden STUB until T10/T11/T12 render it, with position zero, so lookups by uid still work.

const SURFACE: StringName = &"surface"
const SQUASH_TIME: float = 0.2
const RUBBER_SQUEEZE_TIME: float = 0.06
const RUBBER_REBOUND_TIME: float = 0.35
const LIFT_SCALE: float = 1.06
const SHADOW_COLOR := Color(0.0, 0.0, 0.0, 0.25)

var uid: int = 0
## Set by RoomView before the view enters the tree.
var commands: WorldCommands

var _def: EntityDef
var _flip: bool = false
var _lifted: bool = false
var _tween: Tween


func _exit_tree() -> void:
	_kill_tween()
	scale = _base_scale()


func entity() -> EntityState:
	return commands.state.get_entity(uid) if commands != null else null


func def() -> EntityDef:
	return _def


func committed_room_position() -> Vector2:
	return RoomGeometry.room_position(commands.state, uid)


func is_lifted() -> bool:
	return _lifted


func is_squashing() -> bool:
	return _tween != null and _tween.is_valid() and _tween.is_running()


## Re-reads the model and the def. Idempotent. A lifted view keeps the position the finger gave it.
func refresh() -> void:
	var e: EntityState = entity()
	if e == null:
		visible = false
		return
	_def = commands.content.get_def(e.def_id)
	_flip = e.flip
	visible = _def != null and (e.slot == &"" or e.slot == SURFACE)
	if not _lifted:
		position = _layout_position(e)
	_refresh_visual(e)
	queue_redraw()


## Shadow and a slight scale-up while a finger holds it.
func set_lifted(lifted: bool) -> void:
	if lifted == _lifted:
		return
	_lifted = lifted
	_kill_tween()
	scale = _base_scale()
	queue_redraw()


## Squashes to (1 + amount, 1 - amount / 2) at once, then tweens back within SQUASH_TIME.
func play_squash(amount: float) -> void:
	if not is_inside_tree():
		return
	_kill_tween()
	var base: Vector2 = _base_scale()
	scale = Vector2(base.x * (1.0 + amount), base.y * (1.0 - amount * 0.5))
	_tween = create_tween()
	_tween.tween_property(self, "scale", base, SQUASH_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func play_rubber_squeeze() -> void:
	if not is_inside_tree() or _lifted:
		return
	_kill_tween()
	var base: Vector2 = _base_scale()
	var squeezed: Vector2 = base * Vector2(1.24, 0.88)
	_tween = create_tween()
	_tween.tween_property(self, "scale", squeezed, RUBBER_SQUEEZE_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "scale", base, RUBBER_REBOUND_TIME).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## Hit area relative to the pivot, unflipped: the def's hitbox, else the visual's rect.
func local_bounds() -> Rect2:
	if _def == null:
		return Rect2()
	if _def.hitbox.has_area():
		return _def.hitbox
	return Rect2(-_def.pivot, _visual_size())


func is_flipped() -> bool:
	return _flip


func _draw() -> void:
	if _def == null:
		return
	if _lifted:
		var width: float = maxf(local_bounds().size.x, 1.0)
		draw_set_transform(Vector2(0.0, 6.0), 0.0, Vector2(1.0, 0.25))
		draw_circle(Vector2.ZERO, width * 0.5, SHADOW_COLOR)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1.0 if _flip else 1.0, 1.0))
	_draw_body()


func _layout_position(e: EntityState) -> Vector2:
	if e.parent_uid == 0:
		return e.pos
	if e.slot != SURFACE:
		return Vector2.ZERO
	var parent: EntityState = commands.state.get_entity(e.parent_uid)
	var mirror: bool = parent != null and parent.flip
	return Vector2(-e.pos.x if mirror else e.pos.x, e.pos.y)


func _base_scale() -> Vector2:
	return Vector2.ONE * LIFT_SCALE if _lifted else Vector2.ONE


func _kill_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null


## Subclass hooks.
func _refresh_visual(_e: EntityState) -> void:
	pass


func _visual_size() -> Vector2:
	return Vector2(96.0, 96.0)


func _draw_body() -> void:
	pass
