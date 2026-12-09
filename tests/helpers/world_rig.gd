class_name WorldRig
extends RefCounted
## A WorldState, WorldCommands and a registry built entirely in code, plus an event recorder.
## Types (ids all in pack "t"): characters kid, kid2; furniture bed (anchors seat/pillow, surface),
## table (two surface segments with a gap at x 0), lamp (3 states), chest (container 2, any non-furniture),
## shelf (draggable surface); toys ball, block (holdable); book (not holdable); bag (container 3, toys only); tent (draggable, holdable toy with anchors seat/pillow); clothing hat, cap
## (head), shirt (top), shoes (feet).

const DEN: StringName = &"t:den"
const ATTIC: StringName = &"t:attic"

var registry: ContentRegistry = ContentRegistry.new()
var state: WorldState = WorldState.new()
var commands: WorldCommands
var events: Array[WorldEvent] = []
var _log: EventLog
var den: RoomDef
var attic: RoomDef


func _init() -> void:
	var set := DefSet.new()
	var items: Array[ItemDef] = []
	items.append(_item("t:bed", ["furniture"], [_anchors(), _surface([-100.0, -50.0, 100.0, -50.0])]))
	items.append(_item("t:table", ["furniture"], [_surface([-120.0, -200.0, -20.0, -200.0, 20.0, -200.0, 120.0, -200.0])]))
	items.append(_item("t:lamp", ["furniture"], [_stateful(["off", "on", "dim"])]))
	items.append(_item("t:chest", ["furniture"], [ContentFixtures.container(2)]))
	items.append(_item("t:shelf", ["furniture"], [DraggableCap.new(), _surface([-60.0, -80.0, 60.0, -80.0])]))
	items.append(_item("t:ball", ["toy"], [DraggableCap.new(), HoldableCap.new()]))
	items.append(_item("t:block", ["toy"], [DraggableCap.new(), HoldableCap.new()]))
	items.append(_item("t:tent", ["toy"], [DraggableCap.new(), HoldableCap.new(), _anchors()]))
	items.append(_item("t:book", ["paper"], [DraggableCap.new()]))
	var bag_cap: ContainerCap = ContentFixtures.container(3)
	bag_cap.accepts_tags = PackedStringArray(["toy"])
	items.append(_item("t:bag", ["container"], [DraggableCap.new(), bag_cap]))
	for entry: Array in [["t:hat", "head"], ["t:cap", "head"], ["t:shirt", "top"], ["t:shoes", "feet"]]:
		items.append(_item(String(entry[0]), ["clothing"], [DraggableCap.new(), ContentFixtures.wearable(String(entry[1]))]))
	set.items = items
	var kids: Array[CharacterDef] = []
	for id: String in ["t:kid", "t:kid2"]:
		var kid: CharacterDef = ContentFixtures.character(id)
		kid.capabilities = [DraggableCap.new()] as Array[Capability]
		kids.append(kid)
	set.characters = kids
	den = ContentFixtures.room(String(DEN))
	den.seeds = [
		_seed("table", "t:table", Vector2(400, 1000)),
		_seed("ball_on_table", "t:ball", Vector2(-60, -200), "table", &"surface"),
		_seed("lamp", "t:lamp", Vector2(800, 1000), "", &"", {"state": "on"}),
		_seed("lamp_on_table", "t:lamp", Vector2(80, -200), "table", &"surface"),
		_seed("chest", "t:chest", Vector2(1200, 1000)),
		_seed("block_in_chest", "t:block", Vector2.ZERO, "chest", &"contents"),
		_seed("bed", "t:bed", Vector2(1600, 1000)),
		_seed("kid", "t:kid", Vector2(1500, 1000)),
	] as Array[EntitySeed]
	attic = ContentFixtures.room(String(ATTIC))
	attic.seeds = [_seed("table", "t:table", Vector2(300, 900)), _seed("trunk", "t:bag", Vector2(900, 900))] as Array[EntitySeed]
	set.rooms = [den, attic] as Array[RoomDef]
	registry.load_index(ContentFixtures.index("t", [set] as Array[DefSet]))
	commands = WorldCommands.new(state, registry)
	_log = EventLog.new(events)
	commands.event.connect(_log.record)


func spawn(def_id: String, pos: Vector2 = Vector2.ZERO, room: StringName = DEN, props: Dictionary = {}) -> int:
	return commands.spawn(StringName(def_id), room, pos, props)


func get_e(uid: int) -> EntityState:
	return state.get_entity(uid)


## Clears the recorded events and returns the state fingerprint, to compare after a rejected command.
func mark() -> String:
	events.clear()
	return state.fingerprint()


func count(kind: WorldEvent.Kind) -> int:
	var n: int = 0
	for e: WorldEvent in events:
		if e.kind == kind:
			n += 1
	return n


func last(kind: WorldEvent.Kind) -> WorldEvent:
	for i: int in range(events.size() - 1, -1, -1):
		if events[i].kind == kind:
			return events[i]
	return null


func kinds() -> Array[int]:
	var out: Array[int] = []
	for e: WorldEvent in events:
		out.append(e.kind)
	return out


## Uid of the entity seeded as `seed_id` in `room` (first match), or 0.
func seeded_uid(seed_id: StringName, room: StringName = DEN) -> int:
	for e: EntityState in state.entities.values():
		if e.seed_id == seed_id and e.room_id == room:
			return e.uid
	return 0


static func _item(id: String, tags: Array[String], caps: Array[Capability]) -> ItemDef:
	var def: ItemDef = ContentFixtures.item(id, caps)
	def.tags = PackedStringArray(tags)
	return def


static func _surface(points: Array[float]) -> SurfaceCap:
	var cap := SurfaceCap.new()
	var pts := PackedVector2Array()
	for i: int in range(0, points.size(), 2):
		pts.append(Vector2(points[i], points[i + 1]))
	cap.segments = pts
	return cap


static func _stateful(ids: Array[String]) -> StatefulCap:
	var cap := StatefulCap.new()
	var specs: Array[StateSpec] = []
	for id: String in ids:
		specs.append(ContentFixtures.state(id))
	cap.states = specs
	return cap


static func _anchors() -> AnchorCap:
	return ContentFixtures.anchors()


static func _seed(seed_id: String, def_id: String, pos: Vector2, parent: String = "", slot: StringName = &"", props: Dictionary = {}) -> EntitySeed:
	var s: EntitySeed = ContentFixtures.make_seed(seed_id, def_id, parent)
	s.pos = pos
	if slot != &"":
		s.slot = slot
	s.props = props
	return s


## Appends to the rig's array. A separate object, because a lambda capturing the rig would form a
## reference cycle (rig -> commands -> signal -> rig) and leak at exit.
class EventLog:
	extends RefCounted
	var _sink: Array[WorldEvent]

	func _init(sink: Array[WorldEvent]) -> void:
		_sink = sink

	func record(e: WorldEvent) -> void:
		_sink.append(e)
