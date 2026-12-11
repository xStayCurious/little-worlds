class_name CharacterPortrait
extends SubViewport
## Renders one character's head and shoulders into a small texture, using the same rig the room uses, so a portrait
## always matches the look on screen. Rendered once per change; no animation runs.

const SIZE: int = 192
const RIG_SCENE: PackedScene = preload("res://scenes/character/character_rig.tscn")
## Rig-space frame: head top about -316, shoulders about -180 (PartLayout), origin between the feet.
const FRAME_TOP: float = -334.0

var rig: CharacterRig
var shown_look: Dictionary = {}


func _init() -> void:
	size = Vector2i(SIZE, SIZE)
	transparent_bg = true
	disable_3d = true
	render_target_update_mode = SubViewport.UPDATE_DISABLED


## Draws `def` with `look` (empty = the def's own palette and hair).
func show_look(def: CharacterDef, look: Dictionary) -> void:
	if rig == null:
		rig = RIG_SCENE.instantiate() as CharacterRig
		add_child(rig)
		rig.position = Vector2(SIZE * 0.5, 6.0 - FRAME_TOP)
	rig.setup(def)
	if not look.is_empty() and rig.has_method("apply_appearance"):
		rig.call("apply_appearance", look)  # T24 API; dynamic until T24 merges
	rig.player.stop()
	shown_look = look.duplicate()
	render_target_update_mode = SubViewport.UPDATE_ONCE


func picture() -> Texture2D:
	return get_texture()
