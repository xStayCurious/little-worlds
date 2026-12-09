extends Node
## Holds one ContentRegistry loaded from res://content/index.tres. Invalid content is logged and the
## valid defs stay available; this never crashes the game.

const INDEX_PATH := "res://content/index.tres"

var registry: ContentRegistry = ContentRegistry.new()


func _init() -> void:
	var index: ContentIndex = null
	if ResourceLoader.exists(INDEX_PATH):
		index = load(INDEX_PATH) as ContentIndex
	if index == null:
		push_error("Content: could not load %s as a ContentIndex" % INDEX_PATH)
		return
	registry.load_index(index)
	for message: String in registry.validate():
		push_error("Content: " + message)


func get_def(id: StringName) -> EntityDef:
	return registry.get_def(id)


func get_room(id: StringName) -> RoomDef:
	return registry.get_room(id)


func get_cap(def: EntityDef, cap_type: Script) -> Capability:
	return registry.get_cap(def, cap_type)


func has_def(id: StringName) -> bool:
	return registry.has_def(id)


func validate() -> PackedStringArray:
	return registry.validate()
