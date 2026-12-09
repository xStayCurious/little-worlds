class_name ViewRig
extends RefCounted
## A RoomView mounted in a fixed 1920x1080 SubViewport (C9 rule 7) on top of a WorldRig (fixture content).
## Not a Node, so a test's `cleanup()` frees the viewport and everything under it.

const ROOM_SCENE: PackedScene = preload("res://scenes/rooms/room_view.tscn")

var world: WorldRig
var viewport: SubViewport
var view: RoomView


## `activate` seeds and activates `room` before the view is built; otherwise the view is built on an
## empty world and every entity must arrive as an event.
static func mount(tc: TestCase, room: StringName = WorldRig.DEN, activate: bool = true) -> ViewRig:
	var rig := ViewRig.new()
	rig.world = WorldRig.new()
	if activate:
		rig.world.commands.set_active_room(room)
	rig._attach(tc, rig.world.commands)
	rig.view.build(room)
	rig.world.mark()
	return rig


## Mounts a view on arbitrary commands (shipped content, custom registries).
static func mount_commands(tc: TestCase, commands: WorldCommands, room: StringName) -> ViewRig:
	var rig := ViewRig.new()
	rig._attach(tc, commands)
	rig.view.build(room)
	return rig


func _attach(tc: TestCase, commands: WorldCommands) -> void:
	viewport = tc.make_viewport()
	view = ROOM_SCENE.instantiate() as RoomView
	view.commands = commands
	viewport.add_child(view)


## Resizes the viewport and waits one frame for `size_changed` handlers.
func resize(size: Vector2i) -> void:
	viewport.size = size
	await viewport.get_tree().process_frame


func uid(seed_id: StringName, room: StringName = WorldRig.DEN) -> int:
	return world.seeded_uid(seed_id, room)


func top_level_uids() -> Array[int]:
	var out: Array[int] = []
	for child: Node in view.get_node("Entities").get_children():
		out.append((child as EntityView).uid)
	return out


## Gives a fixture def a texture of a known size so hitboxes are predictable.
func size_texture(def_id: StringName, size: Vector2, pivot: Vector2) -> void:
	var def: ItemDef = world.registry.get_def(def_id) as ItemDef
	var tex := PlaceholderTexture2D.new()
	tex.size = size
	def.texture = tex
	def.pivot = pivot


class Probe:
	extends RefCounted
	## Records calls: a tap handler (returns `result`) and a `rejected` listener.
	var result: bool = false
	var uids: Array[int] = []
	var reasons: Array[StringName] = []
	var id: int = 0
	## Shared between probes to record the global call order.
	var shared: Array[int] = []

	func on_tap(uid: int) -> bool:
		uids.append(uid)
		shared.append(id)
		return result

	func on_rejected(uid: int, reason: StringName) -> void:
		uids.append(uid)
		reasons.append(reason)
