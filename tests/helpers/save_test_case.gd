class_name SaveTestCase
extends WorldTestCase
## Shared setup for the save tests: temp directories under user:// (sandboxed, never user://saves),
## a rich world to round-trip, and a Save + World node pair wired to a store and a fake clock.

const ROOT_DIR: String = "user://t05_tests"
const SAVE_SCRIPT: String = "res://autoload/save.gd"
const WORLD_SCRIPT: String = "res://autoload/world.gd"

static var _counter: int = 0
var _dirs: Array[String] = []
var _harnesses: Array[Harness] = []


class FakeClock:
	extends RefCounted
	var t: float = 100.0
	var unix: int = 1_765_300_000

	func now() -> float:
		return t

	func unix_now() -> int:
		return unix


func temp_dir() -> String:
	_counter += 1
	var path: String = "%s/%d_%d" % [ROOT_DIR, Time.get_ticks_usec(), _counter]
	DirAccess.make_dir_recursive_absolute(path)
	_dirs.append(path)
	return path


func new_store() -> SaveStore:
	return SaveStore.new(temp_dir())


func new_fault_store() -> SaveFaultStore:
	return SaveFaultStore.new(temp_dir())


func put(store: SaveStore, name: String, text: String) -> void:
	var f: FileAccess = FileAccess.open(store.path(name), FileAccess.WRITE)
	f.store_string(text)
	f.close()


func files(store: SaveStore) -> Array[String]:
	var out: Array[String] = []
	for f: String in DirAccess.get_files_at(store.dir):
		out.append(f)
	out.sort()
	return out


func with_prefix(store: SaveStore, prefix: String) -> Array[String]:
	var out: Array[String] = []
	for f: String in files(store):
		if f.begins_with(prefix):
			out.append(f)
	return out


func good_text(rig: WorldRig, saved_at: int = 1000) -> String:
	return SaveCodec.to_text(rig.state, saved_at)


## The slice room seeded, plus floats, props of every JSON type, flips, a second room, unknown
## top-level keys and an orphan (an entity whose def no longer exists, with a child of its own).
func rich_rig() -> WorldRig:
	var rig := WorldRig.new()
	rig.commands.set_active_room(WorldRig.DEN)
	var ball: int = rig.spawn("t:ball", Vector2(123.456, 789.123))
	rig.commands.set_prop(ball, "n", 3)
	rig.commands.set_prop(ball, "f", 2.5)
	rig.commands.set_prop(ball, "s", "x")
	rig.commands.set_prop(ball, "l", [1, "a", [2.25]])
	rig.commands.set_prop(ball, "d", {"k": true, "z": null})
	rig.commands.set_flip(ball, true)
	rig.commands.bring_to_front(rig.seeded_uid(&"table"))
	rig.spawn("t:book", Vector2(0.1, -0.7), WorldRig.ATTIC)
	rig.state.extra = {"future_feature": {"a": [1.5, "x", true]}, "note": "keep me"}
	var orphan: EntityState = add_orphan(rig.state, WorldRig.DEN, 0)
	add_orphan(rig.state, WorldRig.DEN, orphan.uid)
	return rig


func add_orphan(state: WorldState, room: StringName, parent_uid: int, def: StringName = &"gone:thing") -> EntityState:
	var e := EntityState.new()
	e.uid = state.next_uid
	state.next_uid += 1
	e.def_id = def
	e.room_id = room
	e.parent_uid = parent_uid
	e.slot = &"contents" if parent_uid != 0 else &""
	e.pos = Vector2(5.5, 6.5)
	e.z = state.top_z(room, parent_uid) + 1
	e.props = {"keep": [1, 2]}
	state.entities[e.uid] = e
	return e


func round_trip(state: WorldState) -> WorldState:
	var text: String = SaveCodec.to_text(state, 1000)
	var parsed: Variant = SaveCodec.parse_text(text)
	assert_not_null(parsed, "encoded text parses")
	return SaveCodec.decode(parsed as Dictionary) if parsed != null else null


class Harness:
	extends RefCounted
	var save: Node
	var world: Node
	var clock := FakeClock.new()

	func commands() -> WorldCommands:
		return world.get("commands")

	func state() -> WorldState:
		return world.get("state")


## A World and a Save node in the tree. The World runs on `rig`'s registry and state; the Save uses
## `store`, a fake clock (debounce deterministic) and quiet logging.
func harness(rig: WorldRig, store: SaveStore) -> Harness:
	var h := Harness.new()
	h.world = (load(WORLD_SCRIPT) as GDScript).new() as Node
	host.add_child(h.world)
	_owned.append(h.world)
	h.world.call("setup", rig.registry, rig.state)
	h.save = (load(SAVE_SCRIPT) as GDScript).new() as Node
	h.save.set("store", store)
	h.save.set("registry", rig.registry)
	h.save.set("world", h.world)
	h.save.set("clock", Callable(h.clock, "now"))
	h.save.set("unix_clock", Callable(h.clock, "unix_now"))
	h.save.set("report_problems", false)
	host.add_child(h.save)
	_owned.append(h.save)
	_harnesses.append(h)
	return h


func cleanup() -> void:
	for h: Harness in _harnesses:
		h.save.set_process(false)
	super.cleanup()
	_harnesses.clear()
	for d: String in _dirs:
		_remove_tree(d)
	_dirs.clear()


static func _remove_tree(path: String) -> void:
	for f: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	for sub: String in DirAccess.get_directories_at(path):
		_remove_tree(path.path_join(sub))
	DirAccess.remove_absolute(path)
