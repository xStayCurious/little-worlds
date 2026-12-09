class_name WorldFuzzer
extends RefCounted
## Deterministic random command sequences over a WorldRig, with every invariant checked after every
## step. On the first violation `failure` holds the RNG seed, the step index, the command and the
## violations, so a failing run can be replayed exactly.

const DEFS: Array[String] = [
	"t:bed", "t:table", "t:lamp", "t:chest", "t:shelf", "t:ball", "t:block", "t:book", "t:bag", "t:tent",
	"t:hat", "t:cap", "t:shirt", "t:shoes", "t:kid", "t:kid2", "t:kid", "t:kid2", "t:bed", "t:hat", "t:bag", "t:chest",
]
const ALL_SLOTS: Array[StringName] = [&"surface", &"contents", &"head", &"top", &"bottom", &"feet", &"face", &"hand", &"seat", &"pillow", &"bogus", &""]
const WEARABLE_SLOTS: Array[StringName] = [&"head", &"top", &"feet", &"hand", &"bottom", &"face"]
## Entities that can host children, so a random parent is useful more often.
const HOSTS: Array[String] = ["t:kid", "t:kid2", "t:chest", "t:bag", "t:tent", "t:bed", "t:table", "t:shelf"]
const CLOTHES: Array[String] = ["t:hat", "t:cap", "t:shirt", "t:shoes"]
const ROOMS: Array[StringName] = [WorldRig.DEN, WorldRig.ATTIC]
const MAX_ENTITIES: int = 24
## command -> weight. Attach dominates so anchors, full containers and swaps are hit constantly.
const WEIGHTS: Dictionary = {
	"attach": 46, "spawn": 12, "despawn": 7, "move": 4, "detach": 6, "front": 3, "state": 2, "cycle": 2,
	"prop": 3, "flip": 2, "room": 5, "activate": 2, "reset": 1,
}

var seed_value: int
var rig: WorldRig = WorldRig.new()
var rng := RandomNumberGenerator.new()
var failure: String = ""
## Counters such as "reject:capacity" or "ok:attach:head", used to prove the run reached its targets.
var stats: Dictionary = {}
var steps_run: int = 0
var _result: Result = null
var _total: int = 0
var _into_descendant: bool = false


func _init(seed_number: int) -> void:
	seed_value = seed_number
	rng.seed = seed_number
	for w: int in WEIGHTS.values():
		_total += w


func run(steps: int) -> void:
	for step: int in steps:
		var before: String = rig.mark()
		_result = null
		var desc: String = _step()
		steps_run = step + 1
		var problems: PackedStringArray = _verify(before, desc)
		if not problems.is_empty():
			failure = "seed %d, step %d, command %s: %s" % [seed_value, step, desc, "; ".join(problems)]
			return
		_record(desc)


func _verify(before: String, desc: String) -> PackedStringArray:
	var out: PackedStringArray = WorldInvariants.check(rig.state, rig.registry)
	var rejected: int = rig.count(WorldEvent.Kind.REJECTED)
	var room_command: bool = desc.begins_with("activate") or desc.begins_with("reset")
	# A seed can legitimately fail to seat (a recalled chest already full of visitor items), so room
	# commands may reject; every other command rejects at most once.
	if rejected > 1 and not room_command:
		out.append("%d REJECTED events" % rejected)
	if _result != null and _result.ok == (rejected > 0):
		out.append("Result.ok=%s disagrees with %d REJECTED events" % [_result.ok, rejected])
	if rejected == 1 and not room_command:
		if rig.events.size() != 1:
			out.append("a rejection also emitted %d other events" % (rig.events.size() - 1))
		if rig.state.fingerprint() != before:
			out.append("a rejected command changed the state")
	return out


func _record(desc: String) -> void:
	var name: String = desc.get_slice("(", 0)
	if _result != null:
		_bump("reject:%s" % _result.reason if not _result.ok else "ok:%s" % name)
		if _result.ok and name == "attach":
			var attached: WorldEvent = rig.last(WorldEvent.Kind.ATTACHED)
			_bump("ok:attach:%s" % attached.data["slot"])
			var host: EntityState = rig.get_e(int(attached.data["to_parent"]))
			if attached.data["slot"] == &"contents" and host.slot == &"contents":
				_bump("ok:nested_container")
		if not _result.ok and _result.reason == &"cycle" and _into_descendant:
			_bump("reject:cycle_descendant")
		if not _result.displaced.is_empty():
			_bump("displaced")
	if name == "despawn" and rig.count(WorldEvent.Kind.DETACHED) > 0:
		_bump("despawn_with_children")
	var moved: WorldEvent = rig.last(WorldEvent.Kind.ROOM_CHANGED)
	if name == "room" and moved != null and (moved.data["moved"] as Array).size() >= 2:
		_bump("room_subtree")
	if (name == "activate" or name == "reset") and rig.count(WorldEvent.Kind.SPAWNED) > 0:
		_bump("seeded")
	if name == "reset":
		_bump("reset")
	if _max_depth() >= 2:
		_bump("nested_depth_2")


func _bump(key: String) -> void:
	stats[key] = int(stats.get(key, 0)) + 1


func _max_depth() -> int:
	var best: int = 0
	for e: EntityState in rig.state.entities.values():
		var depth: int = 0
		var cur: EntityState = e
		while cur != null and cur.parent_uid != 0 and depth < 50:
			cur = rig.state.get_entity(cur.parent_uid)
			depth += 1
		best = maxi(best, depth)
	return best


func _step() -> String:
	var roll: int = rng.randi_range(1, _total)
	var cmd: String = "attach"
	for key: String in WEIGHTS:
		roll -= int(WEIGHTS[key])
		if roll <= 0:
			cmd = key
			break
	if rig.state.entities.is_empty() or (cmd == "spawn" and rig.state.entities.size() >= MAX_ENTITIES):
		cmd = "spawn" if rig.state.entities.size() < MAX_ENTITIES else "despawn"
	match cmd:
		"spawn":
			return _spawn()
		"despawn":
			var uid: int = _pick()
			_result = rig.commands.despawn(uid)
			return "despawn(%s)" % _name(uid)
		"move":
			var uid: int = _pick()
			var pos: Vector2 = _pos()
			_result = rig.commands.move(uid, pos)
			return "move(%s, %s)" % [_name(uid), pos]
		"detach":
			var uid: int = _pick()
			var pos: Vector2 = _pos()
			_result = rig.commands.detach(uid, pos)
			return "detach(%s, %s)" % [_name(uid), pos]
		"front":
			var uid: int = _pick()
			rig.commands.bring_to_front(uid)
			return "front(%s)" % _name(uid)
		"state":
			var uid: int = _pick_def(["t:lamp"])
			var id: StringName = _choice([&"off", &"on", &"dim", &"bogus"])
			_result = rig.commands.set_state(uid, id)
			return "state(%s, %s)" % [_name(uid), id]
		"cycle":
			var uid: int = _pick_def(["t:lamp"])
			_result = rig.commands.cycle_state(uid)
			return "cycle(%s)" % _name(uid)
		"prop":
			return _prop()
		"flip":
			var uid: int = _pick()
			var flip: bool = rng.randf() < 0.5
			rig.commands.set_flip(uid, flip)
			return "flip(%s, %s)" % [_name(uid), flip]
		"room":
			var uid: int = _pick_top() if rng.randf() < 0.8 else _pick()
			if rng.randf() < 0.5:
				uid = _pick_with_descendants()
			var room: StringName = _choice(ROOMS)
			var pos: Vector2 = _pos()
			_result = rig.commands.move_to_room(uid, room, pos)
			return "room(%s, %s, %s)" % [_name(uid), room, pos]
		"activate":
			var room: StringName = _choice(ROOMS)
			rig.commands.set_active_room(room)
			return "activate(%s)" % room
		"reset":
			var room: StringName = _choice(ROOMS)
			rig.commands.reset_room(room)
			return "reset(%s)" % room
	return _attach()


func _spawn() -> String:
	var def: String = _choice(DEFS)
	var room: StringName = _choice(ROOMS)
	var pos: Vector2 = _pos()
	var uid: int = rig.commands.spawn(StringName(def), room, pos)
	return "spawn(%s, %s) -> %d" % [def, room, uid]


func _attach() -> String:
	var child: int = _pick_top() if rng.randf() < 0.55 else _pick()
	var parent: int = _pick_def(HOSTS) if rng.randf() < 0.6 else _pick()
	if rng.randf() < 0.2:
		var subtree: Array[int] = WorldRules.subtree(rig.state, child)
		parent = subtree[rng.randi_range(0, subtree.size() - 1)]
	if rng.randf() < 0.02:
		parent = 9999
	var slot: StringName = _slot_for(parent)
	var host: EntityState = rig.get_e(parent)
	if host != null and rng.randf() < 0.75:
		match String(host.def_id):
			"t:kid", "t:kid2":
				child = _pick_def(CLOTHES + ["t:ball", "t:block"])
				var worn: EntityState = rig.get_e(child)
				slot = &"hand" if worn == null or not String(worn.def_id) in CLOTHES else _wear_slot(String(worn.def_id))
			"t:bed", "t:tent":
				child = _pick_def(["t:kid", "t:kid2"])
			"t:chest":
				child = _pick_def(["t:bag", "t:tent", "t:book"])
			"t:bag":
				child = _pick_def(["t:ball", "t:block", "t:tent", "t:book"])
	var pos: Vector2 = _pos()
	_result = rig.commands.attach(child, parent, slot, pos)
	_into_descendant = parent != child and WorldRules.is_descendant(rig.state, parent, child)
	return "attach(%s -> %s, %s, %s)" % [_name(child), _name(parent), slot, pos]


func _prop() -> String:
	var uid: int = _pick()
	var key: String = _choice(["a", "b", "state", ""])
	var value: Variant = _choice([1, "x", [1, 2], {"k": 1}, "on", 2.5, Vector2.ONE, NAN, {"bad": Vector2.ZERO}])
	_result = rig.commands.set_prop(uid, key, value)
	return "prop(%s, '%s', %s)" % [_name(uid), key, str(value)]


func _slot_for(parent: int) -> StringName:
	var e: EntityState = rig.get_e(parent)
	if e == null or rng.randf() < 0.2:
		return _choice(ALL_SLOTS)
	match String(e.def_id):
		"t:kid", "t:kid2":
			return _choice(WEARABLE_SLOTS)
		"t:bed":
			return _choice([&"seat", &"pillow", &"surface"] as Array[StringName])
		"t:tent":
			return _choice([&"seat", &"pillow", &"contents"] as Array[StringName])
		"t:chest", "t:bag":
			return &"contents"
		"t:table", "t:shelf":
			return &"surface"
	return _choice(ALL_SLOTS)


func _wear_slot(def_id: String) -> StringName:
	match def_id:
		"t:shirt":
			return &"top"
		"t:shoes":
			return &"feet"
	return &"head"


func _pos() -> Vector2:
	return Vector2(rng.randi_range(-150, 150), rng.randi_range(-220, -20))


func _choice(options: Array) -> Variant:
	return options[rng.randi_range(0, options.size() - 1)]


func _pick() -> int:
	var uids: Array = rig.state.entities.keys()
	if uids.is_empty() or rng.randf() < 0.01:
		return 7777
	return int(uids[rng.randi_range(0, uids.size() - 1)])


func _pick_top() -> int:
	var tops: Array[int] = []
	for e: EntityState in rig.state.entities.values():
		if e.parent_uid == 0:
			tops.append(e.uid)
	return tops[rng.randi_range(0, tops.size() - 1)] if not tops.is_empty() else _pick()


func _pick_with_descendants() -> int:
	var best: int = _pick_top()
	var best_size: int = WorldRules.subtree(rig.state, best).size()
	for e: EntityState in rig.state.entities.values():
		if e.parent_uid == 0 and rng.randf() < 0.5:
			var size: int = WorldRules.subtree(rig.state, e.uid).size()
			if size > best_size:
				best = e.uid
				best_size = size
	return best


func _pick_def(defs: Array) -> int:
	var matches: Array[int] = []
	for e: EntityState in rig.state.entities.values():
		if String(e.def_id) in defs:
			matches.append(e.uid)
	return matches[rng.randi_range(0, matches.size() - 1)] if not matches.is_empty() else _pick()


func _name(uid: int) -> String:
	var e: EntityState = rig.get_e(uid)
	return "%d:%s" % [uid, e.def_id if e != null else "none"]
