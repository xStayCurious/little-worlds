extends Node2D

const BEDROOM: StringName = &"core:bedroom"
const PLACEHOLDER: StringName = &"core:placeholder_room"
const ATLAS: WorldAtlas = preload("res://content/core/navigation/world_atlas.tres")

@onready var _room: RoomView = $RoomView


func _ready() -> void:
	if OS.has_feature("pc"):
		Input.emulate_touch_from_mouse = true
	if Save.has_method("load_into_world"):
		Save.call("load_into_world")

	var room_id: StringName = World.state.active_room
	if Content.registry.get_room(room_id) == null:
		room_id = BEDROOM if Content.registry.get_room(BEDROOM) != null else PLACEHOLDER
	World.commands.set_active_room(room_id)
	CharacterView.register(_room)
	_room.build(room_id)

	_room.register_tap_handler(StatefulCap, _tap_state)
	_room.register_tap_handler(ContainerCap, _return_toy)
	_room.register_tap_handler(DraggableCap, _tap_duck)

	var drag := DragController.new()
	drag.name = "DragController"
	drag.room = _room
	_room.add_child(drag)

	var navigator := WorldNavigator.new()
	navigator.name = "WorldNavigator"
	navigator.room = _room
	navigator.drag = drag
	navigator.atlas = ATLAS
	add_child(navigator)

	var tray_layer := CanvasLayer.new()
	tray_layer.layer = 11
	add_child(tray_layer)
	var tray := CharacterTray.new()
	tray.name = "CharacterTray"
	tray.room = _room
	tray.drag = drag
	tray.navigator = navigator
	tray_layer.add_child(tray)

	if Feedback.has_method("bind"):
		Feedback.call("bind", World, drag)


func _tap_state(uid: int) -> bool:
	var entity: EntityState = World.state.get_entity(uid)
	if entity == null:
		return false
	if GardenActivity.is_soil(Content.registry, entity):
		if GardenActivity.harvest(World.commands, uid, _placement_beside(uid)) != 0:
			var view: EntityView = _room.view_for(uid)
			if view != null:
				view.play_squash(0.07)
		return true
	var cap: StatefulCap = WorldRules.cap_of(Content.registry, entity.def_id, StatefulCap) as StatefulCap
	if cap == null or not cap.tap_cycles or not World.commands.cycle_state(uid).ok:
		return false
	if entity.def_id == ItemView.FOUNTAIN:
		var fountain: ItemView = _room.view_for(uid) as ItemView
		if fountain != null:
			fountain.splash()
	return true


func _tap_duck(uid: int) -> bool:
	var view: EntityView = _room.view_for(uid)
	if view == null or view.def().id != &"core:rubber_duck":
		return false
	view.play_rubber_squeeze()
	return true


func _return_toy(uid: int) -> bool:
	# Keep storage reversible until T12 adds container peek.
	var contents: Array[EntityState] = World.state.children_of(uid, &"contents")
	if contents.is_empty():
		return false
	var toy: EntityState = contents.back()
	return World.commands.detach(toy.uid, _placement_beside(uid)).ok


func _placement_beside(uid: int) -> Vector2:
	var def: RoomDef = Content.registry.get_room(_room.room_id)
	var visible: Rect2 = _room.camera_visible_rect().intersection(Rect2(Vector2.ZERO, def.size))
	var box: Rect2 = _room.entity_hitbox(uid)
	var margin: float = minf(48.0, visible.size.x * 0.5)
	var x: float = box.end.x + margin
	if x > visible.end.x - margin:
		x = box.position.x - margin
	return Vector2(clampf(x, visible.position.x + margin, visible.end.x - margin), def.floor_y)
