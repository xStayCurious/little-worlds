class_name CharacterScene
extends RefCounted
## A mounted RoomView over the shipped characters plus a fixture bed with sit and lie anchors (T24 tests).
## Not a Node: the test's `cleanup()` frees the viewport. Call `EntityFactory.clear()` in the test's cleanup.

const ROOM: StringName = &"t:room"

var rig: ViewRig
var commands: WorldCommands
var bed: int = 0


static func create(tc: TestCase) -> CharacterScene:
	var s := CharacterScene.new()
	EntityFactory.clear()
	s.commands = WorldCommands.new(WorldState.new(), _registry())
	s.rig = ViewRig.mount_commands(tc, s.commands, ROOM)
	CharacterView.register(s.rig.view)
	s.commands.set_active_room(ROOM)
	s.bed = s.commands.spawn(&"t:bed", ROOM, Vector2(560, 1060))
	return s


func spawn(def_id: StringName, x: float = 1200.0) -> int:
	return commands.spawn(def_id, ROOM, Vector2(x, 1060))


func view(uid: int) -> CharacterView:
	return rig.view.view_for(uid) as CharacterView


static func _registry() -> ContentRegistry:
	var bed: ItemDef = ContentFixtures.item("t:bed", [ContentFixtures.surface()] as Array[Capability])
	var cap := AnchorCap.new()
	var sit: AnchorSpec = ContentFixtures.anchor("sit", &"sit")
	sit.pos = Vector2(170, -237)
	var lie: AnchorSpec = ContentFixtures.anchor("lie", &"lie")
	lie.pos = Vector2(-20, -237)
	cap.anchors = [sit, lie] as Array[AnchorSpec]
	bed.capabilities.append(cap)
	var set := DefSet.new()
	set.items = [bed] as Array[ItemDef]
	set.rooms = [ContentFixtures.room(String(ROOM))] as Array[RoomDef]
	var index := ContentIndex.new()
	var core: ContentIndex = load("res://content/index.tres") as ContentIndex
	index.packs = [core.packs[0], ContentFixtures.index("t", [set] as Array[DefSet]).packs[0]] as Array[PackManifest]
	var registry := ContentRegistry.new()
	registry.load_index(index)
	return registry
