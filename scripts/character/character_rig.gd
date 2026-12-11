class_name CharacterRig
extends Node2D
## The shared cutout rig. `setup(def)` builds (once) and then (re)skins one Sprite2D per rig part from a
## CharacterDef: textures, joint offsets and palette colours come from data only, so the same scene serves every
## character and swapping a hairstyle is just another `setup`. One shared ShaderMaterial recolours every part
## through `self_modulate`. Animations come from one shared library (rotation/scale, plus position on `hip`).

const LIBRARY_PATH := "res://animations/character_library.tres"
const SHADER_PATH := "res://shaders/palette_swap.gdshader"
const BLEND: float = 0.15
## Poses that loop and can be the base; everything else is a one-shot that returns to the base.
const BASE_POSES: Array[StringName] = [&"idle", &"held_dangle", &"sit", &"lie", &"walk_in_place"]

static var _material: ShaderMaterial

var parts: Dictionary[StringName, Sprite2D] = {}
var sockets: Dictionary[StringName, Node2D] = {}
var player: AnimationPlayer
var base_pose: StringName = &"idle"

var _def: CharacterDef


## One ShaderMaterial for every part of every character.
static func shared_material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = load(SHADER_PATH) as Shader
	return _material


func _ready() -> void:
	_ensure_player()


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
		var key: StringName = PartLayout.TINT.get(part, &"")
		sprite.self_modulate = def.palette.get(key, Color.WHITE) if key != &"" else Color.WHITE
	_build_sockets()
	set_expression(&"neutral")


func has_part(part: StringName) -> bool:
	return parts.has(part)


## Swaps the eye and mouth textures; an unknown name falls back to `neutral`.
func set_expression(expression: StringName) -> void:
	if _def == null:
		return
	var set: ExpressionSet = _def.expressions.get(expression, _def.expressions.get(&"neutral"))
	if set == null:
		return
	parts[&"eyes"].texture = set.eyes
	parts[&"mouth"].texture = set.mouth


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
