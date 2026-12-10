class_name PartLayout
extends RefCounted
## The shared cutout rig's fixed structure (one body shape). Texture pivots are per part and fixed here; the
## per-character differences (head size, limb length) are the CharacterDef's `joints`.
## Rest pose, standing, rig origin = the point between the feet on the ground (y up is negative):
## hip centre at y -96, shoulders about -180, chin about -206, head top about -316.

const PARENT: Dictionary[StringName, StringName] = {
	&"hip": &"",
	&"leg_upper_l": &"hip", &"leg_lower_l": &"leg_upper_l", &"foot_l": &"leg_lower_l",
	&"leg_upper_r": &"hip", &"leg_lower_r": &"leg_upper_r", &"foot_r": &"leg_lower_r",
	&"torso": &"hip", &"neck": &"torso", &"head": &"neck",
	&"hair_back": &"head", &"eyes": &"head", &"mouth": &"head", &"hair_front": &"head",
	&"arm_upper_l": &"torso", &"arm_lower_l": &"arm_upper_l", &"hand_l": &"arm_lower_l",
	&"arm_upper_r": &"torso", &"arm_lower_r": &"arm_upper_r", &"hand_r": &"arm_lower_r",
}

## Creation order = draw order among siblings (a parent draws first, children after).
const ORDER: Array[StringName] = [
	&"hip", &"leg_upper_l", &"leg_lower_l", &"foot_l", &"leg_upper_r", &"leg_lower_r", &"foot_r",
	&"torso", &"neck", &"head", &"hair_back", &"eyes", &"mouth", &"hair_front",
	&"arm_upper_l", &"arm_lower_l", &"hand_l", &"arm_upper_r", &"arm_lower_r", &"hand_r",
]

## Drawn behind their parent.
const BEHIND: Array[StringName] = [&"neck", &"hair_back"]

## Texture-pixel pivot of each part (where `joints` puts it and where it rotates).
const PIVOT: Dictionary[StringName, Vector2] = {
	&"hip": Vector2(48, 28), &"torso": Vector2(46, 92), &"neck": Vector2(17, 28),
	&"head": Vector2(80, 132), &"hair_back": Vector2(80, 132), &"hair_front": Vector2(80, 132),
	&"eyes": Vector2(80, 132), &"mouth": Vector2(80, 132),
	&"arm_upper_l": Vector2(15, 8), &"arm_lower_l": Vector2(13, 8), &"hand_l": Vector2(15, 6),
	&"arm_upper_r": Vector2(15, 8), &"arm_lower_r": Vector2(13, 8), &"hand_r": Vector2(15, 6),
	&"leg_upper_l": Vector2(15, 8), &"leg_lower_l": Vector2(13, 6), &"foot_l": Vector2(24, 4),
	&"leg_upper_r": Vector2(15, 8), &"leg_lower_r": Vector2(13, 6), &"foot_r": Vector2(24, 4),
}

## Palette key that tints each part (self_modulate); missing = untinted.
const TINT: Dictionary[StringName, StringName] = {
	&"hip": &"skin", &"torso": &"skin", &"neck": &"skin", &"head": &"skin",
	&"arm_upper_l": &"skin", &"arm_lower_l": &"skin", &"hand_l": &"skin",
	&"arm_upper_r": &"skin", &"arm_lower_r": &"skin", &"hand_r": &"skin",
	&"leg_upper_l": &"skin", &"leg_lower_l": &"skin", &"foot_l": &"skin",
	&"leg_upper_r": &"skin", &"leg_lower_r": &"skin", &"foot_r": &"skin",
	&"hair_back": &"hair", &"hair_front": &"hair", &"eyes": &"eyes",
}

## Where a wear slot or `hand` attaches: slot -> [part, offset in that part's local space]. T11 uses these.
const SOCKETS: Dictionary[StringName, Array] = {
	&"head": [&"head", Vector2(0, -112)], &"face": [&"head", Vector2(0, -52)],
	&"top": [&"torso", Vector2(0, -44)], &"bottom": [&"hip", Vector2(0, 0)],
	&"feet": [&"foot_l", Vector2(0, 10)], &"hand": [&"hand_r", Vector2(0, 16)],
}


## Node path of a part below the rig root, e.g. "hip/torso/neck/head".
static func path_of(part: StringName) -> String:
	var names: PackedStringArray = []
	var cur: StringName = part
	while cur != &"":
		names.insert(0, String(cur))
		cur = PARENT[cur]
	return "/".join(names)
