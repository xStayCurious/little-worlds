class_name AppearanceOptions
extends RefCounted
## The player-facing look options of a character and the helpers that keep a stored appearance valid.
## An appearance is {"skin": "#RRGGBB", "hair": "#RRGGBB", "eyes": "#RRGGBB", "style": "<hairstyle id>"} stored under
## props["appearance"] (the live look) and props["appearance_origin"] (the look the slot started with, used by Reset).

const KEYS: Array[String] = ["skin", "hair", "eyes", "style"]
const SKIN: Array[String] = ["#F0BE9C", "#E8B08A", "#D69A6B", "#B7794E", "#8A5A3C", "#5E3B28"]
const HAIR: Array[String] = ["#2E2A3A", "#5B3B2E", "#8B5A2B", "#C7683A", "#E8C15A", "#E5598A", "#7A5CC0", "#3F8FD0"]
const EYES: Array[String] = ["#6B4226", "#4A9AAE", "#4F8F5E", "#3F6FB0", "#8A6A3A", "#7A5CC0"]
## Mirrors HairStyles.IDS (T24); a test keeps them equal.
const STYLES: Array[String] = ["puffs", "swoop", "bob", "topknot"]
## The predefined characters keep their authored looks as origin; the shared template gets a neutral look.
const DEFAULT_STYLE_BY_DEF: Dictionary = {"core:juniper": "puffs", "core:theo": "swoop"}
## Hair this close to the skin tone disappears into the head, so random looks avoid it.
const MIN_HAIR_SKIN_DISTANCE: float = 0.2


static func options_for(key: String) -> Array[String]:
	match key:
		"skin":
			return SKIN
		"hair":
			return HAIR
		"eyes":
			return EYES
		"style":
			return STYLES
	return [] as Array[String]


static func is_valid_color(value: Variant) -> bool:
	return value is String and (value as String).length() == 7 and (value as String).begins_with("#") and Color.html_is_valid(value)


static func normalize_color(value: String) -> String:
	return "#" + Color.html(value).to_html(false).to_upper()


static func color_of(hex: String) -> Color:
	return Color.html(hex) if is_valid_color(hex) else Color.WHITE


static func hex_of(color: Color) -> String:
	return "#" + Color(color, 1.0).to_html(false).to_upper()


## `fallback` supplies any key that is missing or invalid, so a broken save never yields a broken look.
static func normalized(value: Variant, fallback: Dictionary) -> Dictionary:
	var source: Dictionary = value if value is Dictionary else {}
	var out: Dictionary = {}
	for key: String in ["skin", "hair", "eyes"]:
		var candidate: Variant = source.get(key)
		out[key] = normalize_color(candidate) if is_valid_color(candidate) else fallback.get(key, SKIN[0] if key == "skin" else (HAIR[0] if key == "hair" else EYES[0]))
	var style: Variant = source.get("style")
	out["style"] = style if style is String and style in STYLES else fallback.get("style", STYLES[0])
	return out


static func is_complete(value: Variant) -> bool:
	if not value is Dictionary:
		return false
	var dict: Dictionary = value
	for key: String in ["skin", "hair", "eyes"]:
		if not is_valid_color(dict.get(key)) or normalize_color(dict[key]) != dict[key]:
			return false
	var style: Variant = dict.get("style")
	return style is String and style in STYLES


## The authored look of a character def (palette keys are base colours), with the hairstyle from DEFAULT_STYLE_BY_DEF.
static func from_def(def: CharacterDef) -> Dictionary:
	var style: String = DEFAULT_STYLE_BY_DEF.get(String(def.id), "bob")
	for id: StringName in HairStyles.IDS:
		if def.parts.get(&"hair_front") == HairStyles.textures(id)[1]:
			style = String(id)
	return {
		"skin": hex_of(def.palette.get(&"skin", Color.html(SKIN[0]))), "hair": hex_of(def.palette.get(&"hair", Color.html(HAIR[0]))),
		"eyes": hex_of(def.palette.get(&"eyes", Color.html(EYES[0]))), "style": style,
	}


static func random(rng: RandomNumberGenerator) -> Dictionary:
	var skin: String = SKIN[rng.randi_range(0, SKIN.size() - 1)]
	var hair: String = HAIR[rng.randi_range(0, HAIR.size() - 1)]
	var tries: int = 0
	while _distance(skin, hair) < MIN_HAIR_SKIN_DISTANCE and tries < 32:
		hair = HAIR[rng.randi_range(0, HAIR.size() - 1)]
		tries += 1
	return {
		"skin": skin, "hair": hair, "eyes": EYES[rng.randi_range(0, EYES.size() - 1)],
		"style": STYLES[rng.randi_range(0, STYLES.size() - 1)],
	}


static func _distance(a: String, b: String) -> float:
	var ca: Color = Color.html(a)
	var cb: Color = Color.html(b)
	return Vector3(ca.r - cb.r, ca.g - cb.g, ca.b - cb.b).length()
