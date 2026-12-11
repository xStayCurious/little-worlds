class_name CharacterRig
extends Node2D
## The shared cutout rig. `setup(def)` builds (once) and then (re)skins one Sprite2D per rig part from a
## CharacterDef: textures, joint offsets and palette colours come from data only, so the same scene serves every
## character and swapping a hairstyle is just another `setup`. One shared ShaderMaterial recolours every part
## through `self_modulate`. Animations come from one shared library (rotation/scale, plus position on `hip`).

const LIBRARY_PATH := "res://animations/character_library.tres"
const SHADER_PATH := "res://shaders/palette_swap.gdshader"
const BLEND: float = 0.15
## Blinks swap the eye texture for the def's `blink` expression. They never scale the eyes: a cubic scale blink once
## overshot to 4.4x and ballooned the eyes past the head (T24), so no animation may key a face part's scale.
const BLINK_TIME: float = 0.12
const BLINK_GAP := Vector2(2.4, 4.6)
## Poses that loop and can be the base; everything else is a one-shot that returns to the base.
const BASE_POSES: Array[StringName] = [&"idle", &"held_dangle", &"sit", &"lie", &"walk_in_place"]

static var _material: ShaderMaterial

var parts: Dictionary[StringName, Sprite2D] = {}
var sockets: Dictionary[StringName, Node2D] = {}
var player: AnimationPlayer
var base_pose: StringName = &"idle"

var _def: CharacterDef
var _look: Dictionary = {}   # validated appearance: skin/hair/eyes -> Color, style -> StringName; empty = def look
var _expression: StringName = &"neutral"
var _blink_left: float = 0.0
var _next_blink: float = randf_range(BLINK_GAP.x, BLINK_GAP.y)


## One ShaderMaterial for every part of every character.
static func shared_material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = load(SHADER_PATH) as Shader
	return _material


func _ready() -> void:
	_ensure_player()


func _process(delta: float) -> void:
	if _blink_left > 0.0:
		_blink_left -= delta
		if _blink_left <= 0.0:
			_show_eyes()
	elif _expression == &"neutral":
		_next_blink -= delta
		if _next_blink <= 0.0:
			blink()


func _ensure_player() -> void:
	if player != null:
		return
	player = get_node("AnimationPlayer") as AnimationPlayer
	if not player.has_animation_library(&""):
		player.add_animation_library(&"", load(LIBRARY_PATH) as AnimationLibrary)


func def() -> CharacterDef:
	return _def


## Builds the part nodes on first use, then applies the def. Safe to call again (e.g. to swap hair).
func setup(def: CharacterDef) -> void:
	_ensure_player()
	_def = def
	for part: StringName in PartLayout.ORDER:
		var sprite: Sprite2D = parts.get(part)
		if sprite == null:
			sprite = _make_part(part)
		sprite.texture = def.parts.get(part)
		sprite.position = def.joints.get(part, Vector2.ZERO)
		if part == &"eyes":
			# Keep the neutral face artwork aligned while blinking around the eye line.
			sprite.position += PartLayout.PIVOT[&"eyes"] - PartLayout.PIVOT[&"head"]
	_build_sockets()
	_apply_look()
	set_expression(&"neutral")


## Recolours skin, hair and eyes and swaps the hairstyle from `{"skin","hair","eyes": "#RRGGBB", "style": id}`.
## Every key is optional and checked on its own; anything missing or malformed keeps the def's look. Never errors.
## The look survives `setup`, poses, flips and animations; `apply_appearance({})` returns to the def's look.
func apply_appearance(a: Dictionary) -> void:
	_look = {}
	for key: StringName in [&"skin", &"hair", &"eyes"]:
		var color: Variant = _parse_hex(a.get(String(key)))
		if color != null:
			_look[key] = color
	var style: Variant = a.get("style")
	if HairStyles.has_style(style):
		_look[&"style"] = StringName(style)
	_apply_look()


## The skin, hair or eyes colour in use (appearance first, then the def palette).
func tint(key: StringName) -> Color:
	var color: Variant = _look.get(key)
	if color is Color:
		return color
	return _def.palette.get(key, Color.WHITE) if _def != null else Color.WHITE


func has_part(part: StringName) -> bool:
	return parts.has(part)


## Swaps the eye and mouth textures; an unknown name falls back to `neutral`.
func set_expression(expression: StringName) -> void:
	if _def == null:
		return
	var set: ExpressionSet = _def.expressions.get(expression, _def.expressions.get(&"neutral"))
	if set == null:
		return
	_expression = expression if _def.expressions.has(expression) else &"neutral"
	_blink_left = 0.0
	_show_eyes()
	parts[&"mouth"].texture = set.mouth


## A quick blink on the neutral face (texture swap only); other expressions already have their own eyes.
func blink() -> void:
	_next_blink = randf_range(BLINK_GAP.x, BLINK_GAP.y)
	var closed: ExpressionSet = _def.expressions.get(&"blink") if _def != null else null
	if closed == null or _expression != &"neutral":
		return
	parts[&"eyes"].texture = closed.eyes
	_blink_left = BLINK_TIME


func is_blinking() -> bool:
	return _blink_left > 0.0


## Starts (or keeps) a looping base pose.
func play_pose(pose: StringName) -> void:
	_ensure_player()
	base_pose = pose
	if player.current_animation != String(pose) or not player.is_playing():
		player.play(pose, BLEND)


## Plays a one-shot (`wave`, `happy`), then returns to the base pose.
func play_once(pose: StringName) -> void:
	_ensure_player()
	player.play(pose, BLEND)
	player.queue(base_pose)


func current_pose() -> StringName:
	return StringName(player.current_animation) if player != null else &""


## Where a wear slot or `hand` item attaches (T11), or null.
func socket(slot: StringName) -> Node2D:
	return sockets.get(slot)


func _show_eyes() -> void:
	var set: ExpressionSet = _def.expressions.get(_expression, _def.expressions.get(&"neutral")) if _def != null else null
	if set != null:
		parts[&"eyes"].texture = set.eyes


func _apply_look() -> void:
	if _def == null:
		return
	for part: StringName in PartLayout.TINT:
		parts[part].self_modulate = tint(PartLayout.TINT[part])
	var hair: Array[Texture2D] = HairStyles.textures(_look.get(&"style"))
	parts[&"hair_back"].texture = hair[0] if not hair.is_empty() else _def.parts.get(&"hair_back")
	parts[&"hair_front"].texture = hair[1] if not hair.is_empty() else _def.parts.get(&"hair_front")


## "#RRGGBB" (or "RRGGBB") -> opaque Color; anything else -> null.
static func _parse_hex(value: Variant) -> Variant:
	if not value is String:
		return null
	var text: String = (value as String).strip_edges().trim_prefix("#")
	if text.length() != 6:
		return null
	for c: String in text.to_upper():
		if not "0123456789ABCDEF".contains(c):
			return null
	return Color.html("#" + text)


func _make_part(part: StringName) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.name = String(part)
	sprite.centered = false
	sprite.offset = -PartLayout.PIVOT[part]
	sprite.material = shared_material()
	sprite.show_behind_parent = part in PartLayout.BEHIND
	var parent_part: StringName = PartLayout.PARENT[part]
	(self if parent_part == &"" else parts[parent_part]).add_child(sprite)
	parts[part] = sprite
	return sprite


func _build_sockets() -> void:
	for slot: StringName in PartLayout.SOCKETS:
		if sockets.has(slot):
			continue
		var entry: Array = PartLayout.SOCKETS[slot]
		var node := Node2D.new()
		node.name = "socket_%s" % slot
		node.position = entry[1]
		parts[entry[0]].add_child(node)
		sockets[slot] = node
