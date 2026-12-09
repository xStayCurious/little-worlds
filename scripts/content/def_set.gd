class_name DefSet
extends Resource
## One file per owning task: no two tasks edit one file.

@export var items: Array[ItemDef]
@export var characters: Array[CharacterDef]
@export var rooms: Array[RoomDef]
@export var cues: Array[FeedbackCueDef]


func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	for i: int in items.size():
		errors.append_array(_check(items[i], "items", i))
	for i: int in characters.size():
		errors.append_array(_check(characters[i], "characters", i))
	for i: int in rooms.size():
		errors.append_array(_check(rooms[i], "rooms", i))
	for i: int in cues.size():
		errors.append_array(_check(cues[i], "cues", i))
	return errors


func _check(entry: Resource, kind: String, index: int) -> PackedStringArray:
	if entry == null:
		return PackedStringArray(["%s[%d] is null" % [kind, index]])
	var label: String = "%s[%d]" % [kind, index]
	if "id" in entry:
		label = "%s '%s'" % [kind.trim_suffix("s"), entry.get("id")]
	var result: PackedStringArray = entry.call("validate")
	return ContentUtil.prefixed(result, label)
