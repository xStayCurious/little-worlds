class_name HairStyles
extends RefCounted
## Hairstyle id -> the two hair part textures (they share the head canvas, so any style fits any head).
## The ids are part of the appearance contract (`props.appearance.style`); add styles at the end.

const IDS: Array[StringName] = [&"puffs", &"swoop", &"bob", &"topknot"]

const _BACK: Dictionary[StringName, Texture2D] = {
	&"puffs": preload("res://assets/core/characters/hair/hair_puffs_back.svg"),
	&"swoop": preload("res://assets/core/characters/hair/hair_swoop_back.svg"),
	&"bob": preload("res://assets/core/characters/hair/hair_bob_back.svg"),
	&"topknot": preload("res://assets/core/characters/hair/hair_topknot_back.svg"),
}
const _FRONT: Dictionary[StringName, Texture2D] = {
	&"puffs": preload("res://assets/core/characters/hair/hair_puffs_front.svg"),
	&"swoop": preload("res://assets/core/characters/hair/hair_swoop_front.svg"),
	&"bob": preload("res://assets/core/characters/hair/hair_bob_front.svg"),
	&"topknot": preload("res://assets/core/characters/hair/hair_topknot_front.svg"),
}


static func has_style(style: Variant) -> bool:
	return (style is String or style is StringName) and StringName(style) in IDS


## Textures for a style id, or an empty array for an unknown one: [back, front].
static func textures(style: Variant) -> Array[Texture2D]:
	if not has_style(style):
		return []
	var id := StringName(style)
	return [_BACK[id], _FRONT[id]]
