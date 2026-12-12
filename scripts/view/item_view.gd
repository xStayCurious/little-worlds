class_name ItemView
extends EntityView
## Draws ItemDef.texture, or the texture of the current StatefulCap state (null = the default texture),
## anchored by the def's pivot and mirrored by `flip`. A def without a texture (a CharacterDef until T10)
## gets a placeholder box in its skin colour, so it is still visible and has a hit area.

const FOUNTAIN: StringName = &"core:bird_bath"
const WHEELBARROW: StringName = &"core:wheelbarrow"
const FALLBACK_COLOR := Color(0.85, 0.55, 0.45, 1.0)

var _texture: Texture2D
var _water: FountainWater


## The texture being drawn right now (null for the placeholder box).
func current_texture() -> Texture2D:
	return _texture


func _refresh_visual(e: EntityState) -> void:
	_texture = texture_for(commands.content, _def as ItemDef, e)
	if e.def_id == FOUNTAIN:
		if _water == null:
			_water = FountainWater.new()
			_water.position = Vector2(0, -198.5)
			add_child(_water)
		_water.set_running(String(e.props.get("state", "off")) == "on")


func splash() -> void:
	if _water != null:
		_water.splash()


static func texture_for(content: ContentRegistry, item: ItemDef, e: EntityState) -> Texture2D:
	if item == null:
		return null
	var stateful: StatefulCap = content.get_cap(item, StatefulCap) as StatefulCap
	if stateful != null:
		var wanted: String = String(e.props.get("state", ""))
		for spec: StateSpec in stateful.states:
			if String(spec.id) == wanted:
				if spec.texture != null:
					return spec.texture
				break
	return item.texture


func _visual_size() -> Vector2:
	if _texture != null:
		return _texture.get_size()
	return Vector2(maxf(_def.pivot.x * 2.0, 48.0), maxf(_def.pivot.y, 48.0))


func _draw_body() -> void:
	if _texture != null:
		draw_texture(_texture, -_def.pivot)
		if _def.id == WHEELBARROW:
			WheelbarrowDisplay.draw(self)
		return
	var color: Color = FALLBACK_COLOR
	var character: CharacterDef = _def as CharacterDef
	if character != null:
		color = character.palette.get(&"skin", FALLBACK_COLOR)
	draw_rect(Rect2(-_def.pivot, _visual_size()), color)
