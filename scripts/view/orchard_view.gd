class_name OrchardView
extends Node2D

signal picked(uid: int)

class TapTarget:
	var uid: int
	var fruit: int

	func _init(tree_uid: int, fruit_index: int) -> void:
		uid = tree_uid
		fruit = fruit_index

const FRUIT_SIZE := Vector2(56, 56)

var commands: WorldCommands
var room_id: StringName
var _trees: Array[EntityState] = []
var _apple: Texture2D


func rebuild(next_room: StringName) -> void:
	room_id = next_room
	var def: ItemDef = commands.content.get_def(AppleOrchard.APPLE) as ItemDef
	_apple = def.texture if def != null else null
	_trees.clear()
	for tree: EntityState in commands.state.in_room(room_id):
		if tree.def_id == AppleOrchard.TREE:
			_trees.append(tree)
	queue_redraw()


func target(at: Vector2) -> TapTarget:
	for tree: EntityState in _trees:
		var hit: int = AppleOrchard.hit(tree, at)
		if hit >= 0:
			return TapTarget.new(tree.uid, hit)
	return null


func tap(selection: TapTarget) -> void:
	var tree: EntityState = commands.state.get_entity(selection.uid)
	if tree == null or tree.room_id != room_id:
		return
	if selection.fruit == AppleOrchard.REPLENISH:
		if AppleOrchard.picked(tree) == AppleOrchard.FULL_MASK:
			commands.set_prop(tree.uid, AppleOrchard.PICKED, 0)
		return
	var at: Vector2 = tree.pos + AppleOrchard.points(tree)[selection.fruit]
	var floor_y: float = commands.content.get_room(room_id).floor_y
	var uid: int = commands.pick_apple(tree.uid, selection.fruit, Vector2(at.x, floor_y))
	if uid != 0:
		picked.emit(uid)


func _draw() -> void:
	if _apple == null:
		return
	for tree: EntityState in _trees:
		var mask: int = AppleOrchard.picked(tree)
		var fruit: Array[Vector2] = AppleOrchard.points(tree)
		for index: int in fruit.size():
			if (mask & (1 << index)) == 0:
				draw_texture_rect(_apple, Rect2(tree.pos + fruit[index] - FRUIT_SIZE * 0.5, FRUIT_SIZE), false)
