class_name ContentUtil
extends RefCounted
## Shared validation helpers for content classes.

# \z (absolute end) rather than $, which would also accept a trailing newline.
const ID_PATTERN := "^[a-z][a-z0-9_]*:[a-z][a-z0-9_]*\\z"
const PACK_ID_PATTERN := "^[a-z][a-z0-9_]*\\z"
## Slot names with a fixed meaning (CONTRACTS C1); anchor ids must not reuse them.
const RESERVED_SLOTS: Array[StringName] = [&"surface", &"contents", &"hand", &"head", &"top", &"bottom", &"feet", &"face"]
const MATERIALS: Array[StringName] = [&"wood", &"cloth", &"plastic", &"metal", &"soft", &"paper"]
const WEAR_SLOTS: Array[StringName] = [&"head", &"top", &"bottom", &"feet", &"face"]
const POSES: Array[StringName] = [&"sit", &"lie"]
const FEEDBACK_EVENTS: Array[StringName] = [
	&"pickup", &"drop", &"land_surface", &"land_floor", &"put_in", &"take_out", &"open", &"close",
	&"equip", &"unequip", &"hold", &"sit", &"lie", &"toggle", &"tap_react", &"rejected", &"navigate", &"spawn",
]
const RIG_PARTS: Array[StringName] = [
	&"hip", &"torso", &"neck", &"head", &"hair_back", &"hair_front", &"eyes", &"mouth",
	&"arm_upper_l", &"arm_lower_l", &"hand_l", &"arm_upper_r", &"arm_lower_r", &"hand_r",
	&"leg_upper_l", &"leg_lower_l", &"foot_l", &"leg_upper_r", &"leg_lower_r", &"foot_r",
]
const PALETTE_KEYS: Array[StringName] = [&"skin", &"hair", &"eyes"]
const MIN_ROOM_SIZE := Vector2(1920, 1440)

static var _id_regex: RegEx = null
static var _pack_regex: RegEx = null


static func is_valid_id(id: StringName) -> bool:
	if _id_regex == null:
		_id_regex = RegEx.create_from_string(ID_PATTERN)
	return _id_regex.search(String(id)) != null


static func is_valid_pack_id(id: StringName) -> bool:
	if _pack_regex == null:
		_pack_regex = RegEx.create_from_string(PACK_ID_PATTERN)
	return _pack_regex.search(String(id)) != null


static func pack_of(id: StringName) -> StringName:
	var parts: PackedStringArray = String(id).split(":")
	return StringName(parts[0]) if parts.size() == 2 else &""


## JSON-native: bool, int, float, String, StringName, and Arrays/Dictionaries of those.
static func is_json_native(value: Variant) -> bool:
	match typeof(value):
		TYPE_BOOL, TYPE_INT, TYPE_STRING, TYPE_STRING_NAME:
			return true
		TYPE_FLOAT:
			# NaN and infinity cannot survive a JSON save.
			return is_finite(value as float)
		TYPE_ARRAY:
			for element: Variant in (value as Array):
				if not is_json_native(element):
					return false
			return true
		TYPE_DICTIONARY:
			var dict: Dictionary = value
			for key: Variant in dict:
				var key_type: int = typeof(key)
				if key_type != TYPE_STRING and key_type != TYPE_STRING_NAME:
					return false
				if not is_json_native(dict[key]):
					return false
			return true
	return false


## Even point count, so [a0, b0, a1, b1...] pairs line up. Segments must be horizontal.
static func segment_errors(segments: PackedVector2Array, label: String) -> PackedStringArray:
	var errors := PackedStringArray()
	if segments.size() % 2 != 0:
		errors.append("%s has an odd point count (%d); segments are point pairs" % [label, segments.size()])
		return errors
	for i: int in range(0, segments.size(), 2):
		if not is_equal_approx(segments[i].y, segments[i + 1].y):
			errors.append("%s segment %d is not horizontal" % [label, i / 2])
		if is_equal_approx(segments[i].x, segments[i + 1].x):
			errors.append("%s segment %d has zero length" % [label, i / 2])
	return errors


static func prefixed(errors: PackedStringArray, prefix: String) -> PackedStringArray:
	var out := PackedStringArray()
	for message: String in errors:
		out.append("%s: %s" % [prefix, message])
	return out
