class_name CharacterView
extends EntityView
## The EntityView of a CharacterDef: a CharacterRig plus pose logic. The pose is derived, never stored:
## lifted -> held_dangle; seated on an anchor -> that anchor's pose (sit or lie); otherwise idle.
## A character seated on furniture is drawn (EntityView hides every non-surface child as a stub) at its anchor.
## Register with `CharacterView.register(room_view)` once at boot (T08b); it also installs the tap reaction.

const RIG_SCENE: PackedScene = preload("res://scenes/character/character_rig.tscn")
const REACT_HOLD: float = 1.4
## Hit areas relative to the pivot (unflipped) for the non-standing poses; the standing one is the def's hitbox.
const SIT_BOUNDS := Rect2(-64, -250, 128, 316)
const LIE_BOUNDS := Rect2(-240, -84, 350, 100)

var rig: CharacterRig

var _rigged: CharacterDef
var _looked: Variant = null   # the appearance last given to the rig; null = the def's own look
var _look_stale: bool = true
var _pose: StringName = &"idle"
var _expression_token: int = 0
var _reacts: int = 0


func _init() -> void:
	rig = RIG_SCENE.instantiate() as CharacterRig
	add_child(rig)


## Registers the factory builder and, when a RoomView is given, the tap reaction for characters.
static func register(room: RoomView = null) -> void:
	EntityFactory.register(CharacterDef, func(_e: EntityState) -> EntityView: return CharacterView.new())
	if room != null:
		room.register_tap_handler(CharacterDef, func(uid: int) -> bool:
			var view: CharacterView = room.view_for(uid) as CharacterView
			if view == null:
				return false
			view.react()
			return true)


func pose() -> StringName:
	return _pose


func refresh() -> void:
	super.refresh()
	var e: EntityState = entity()
	var character: CharacterDef = _def as CharacterDef
	if e == null or character == null:
		return
	if character != _rigged:
		rig.setup(character)
		_rigged = character
		_look_stale = true
	# props.appearance (T24 contract) wins over the def's palette and hair; a bad value falls back inside the rig.
	var wanted: Variant = e.props.get("appearance")
	# typeof first: comparing a Dictionary with another Variant type is a script error.
	if _look_stale or typeof(wanted) != typeof(_looked) or wanted != _looked:
		_look_stale = false
		_looked = wanted.duplicate(true) if wanted is Dictionary else null
		rig.apply_appearance(_looked if _looked is Dictionary else {})
	var anchor: AnchorSpec = _anchor_of(e)
	if anchor != null:
		visible = true
		if not is_lifted():
			var parent: EntityState = commands.state.get_entity(e.parent_uid)
			position = Vector2(-anchor.pos.x if parent.flip else anchor.pos.x, anchor.pos.y)
	rig.scale.x = -1.0 if _flip else 1.0
	_apply_pose(anchor.pose if anchor != null else &"")


func set_lifted(lifted: bool) -> void:
	super.set_lifted(lifted)
	if _rigged != null:
		var e: EntityState = entity()
		_apply_pose(_pose_of_anchor(e))


## Landing squash plus a happy face.
func play_squash(amount: float) -> void:
	super.play_squash(amount)
	_show_expression(&"happy")


## Tap reaction: alternates wave and happy hop with a happy face.
func react() -> void:
	if _rigged == null or _pose == &"lie":
		return
	_reacts += 1
	rig.play_once(&"wave" if _reacts % 2 == 1 else &"happy")
	_show_expression(&"happy")


func committed_room_position() -> Vector2:
	var committed: Vector2 = super.committed_room_position()
	var e: EntityState = entity()
	var anchor: AnchorSpec = _anchor_of(e) if e != null else null
	if anchor != null:
		var parent: EntityState = commands.state.get_entity(e.parent_uid)
		committed += Vector2(-anchor.pos.x if parent.flip else anchor.pos.x, anchor.pos.y)
	return committed


func local_bounds() -> Rect2:
	match _pose:
		&"sit":
			return SIT_BOUNDS
		&"lie":
			return LIE_BOUNDS
	return super.local_bounds()


func _anchor_of(e: EntityState) -> AnchorSpec:
	if e.parent_uid == 0 or e.slot == &"" or e.slot == SURFACE:
		return null
	var parent: EntityState = commands.state.get_entity(e.parent_uid)
	var parent_def: EntityDef = commands.content.get_def(parent.def_id) if parent != null else null
	var cap: AnchorCap = commands.content.get_cap(parent_def, AnchorCap) as AnchorCap if parent_def != null else null
	if cap == null:
		return null
	for spec: AnchorSpec in cap.anchors:
		if spec.id == e.slot:
			return spec
	return null


func _pose_of_anchor(e: EntityState) -> StringName:
	var anchor: AnchorSpec = _anchor_of(e) if e != null else null
	return anchor.pose if anchor != null else &""


func _apply_pose(anchor_pose: StringName) -> void:
	var wanted: StringName = &"held_dangle" if is_lifted() else (anchor_pose if anchor_pose != &"" else &"idle")
	# A fresh rig has no animation yet: without the empty check a standing character never started idling
	# until its first emote, which is also when its eyes first misbehaved (T24).
	if wanted != _pose or rig.base_pose != wanted or rig.current_pose() == &"":
		_pose = wanted
		rig.play_pose(wanted)
	if _expression_token == 0:
		rig.set_expression(_resting_expression())


func _resting_expression() -> StringName:
	match _pose:
		&"lie":
			return &"sleepy"
		&"held_dangle":
			return &"surprised"
	return &"neutral"


func _show_expression(expression: StringName) -> void:
	if _rigged == null or not is_inside_tree():
		return
	rig.set_expression(expression)
	_expression_token += 1
	var token: int = _expression_token
	await get_tree().create_timer(REACT_HOLD).timeout
	if token == _expression_token:
		_expression_token = 0
		if is_instance_valid(rig):
			rig.set_expression(_resting_expression())
