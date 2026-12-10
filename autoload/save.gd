extends Node
## Persistence service (CONTRACTS C4). The logic lives in scripts/save/*; this node owns the timing:
## the 2 s debounce, the synchronous saves on pause/focus-out/back/close, and the World wiring.
## Tests build their own instance, set `store`, `registry`, `world` and the clocks before add_child.

const SCHEMA: int = SaveCodec.SCHEMA
const DEBOUNCE_SEC: float = 2.0
const MAX_RETRY_SEC: float = 30.0

var save_dir: String = "user://saves"
var store: SaveStore = null
var registry: ContentRegistry = null
var world: Node = null
var migrations: SaveMigrations = null
var debounce_sec: float = DEBOUNCE_SEC
## Monotonic seconds; replaced in tests.
var clock: Callable = _monotonic
## Unix seconds, for saved_at and quarantine names; replaced in tests.
var unix_clock: Callable = _unix_now
## False in tests, so injected failures do not reach the engine log (the runner fails on warnings).
var report_problems: bool = true
var last_notes: Array[String] = []
var saves_done: int = 0
var write_blocked: bool = false

var _loaded: bool = false
var _awaiting_adoption: WorldState = null
var _repair_pending: bool = false
var _dirty: bool = false
var _deadline: float = -1.0
var _failures: int = 0
var _last_saved_at: int = 0
var _bound: WorldCommands = null


func _ready() -> void:
	if registry == null:
		registry = Content.registry
	if world == null:
		world = World
	bind_world()
	set_process(false)


func _exit_tree() -> void:
	if _bound != null and _bound.event.is_connected(_on_event):
		_bound.event.disconnect(_on_event)
	_bound = null


func _process(_delta: float) -> void:
	tick()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT \
			or what == NOTIFICATION_WM_GO_BACK_REQUEST or what == NOTIFICATION_WM_CLOSE_REQUEST:
		flush()


## Newest valid world, repaired; never null. A missing save gives an empty world (the game seeds the
## active room on boot). Does not touch World: the caller hydrates it (see load_into_world).
func load_world() -> WorldState:
	_setup_defaults()
	var out: SaveFiles.LoadOutcome = SaveFiles.load_best(store, migrations, int(unix_clock.call()))
	var state: WorldState = out.state if out.state != null else WorldState.new()
	var fixes := PackedStringArray()
	if out.state == null:
		_say("no usable save (%s); starting a fresh world" % ("first run" if out.notes.is_empty() else "; ".join(out.notes)))
	elif registry == null or registry.def_ids().is_empty():
		_warn("content registry is empty; skipped repair of the loaded world")
	else:
		fixes = SaveCodec.repair(state, registry)
	last_notes = out.notes.duplicate()
	for fix: String in fixes:
		last_notes.append("repair: " + fix)
	if not out.quarantined.is_empty():
		_warn("kept unusable save files as %s" % ", ".join(out.quarantined))
	if out.source != "":
		_say("loaded world from %s (%d entities, %d repairs)" % [out.source, state.entities.size(), fixes.size()])
	for fix: String in fixes:
		_say("repair: " + fix)
	write_blocked = out.write_blocked
	_last_saved_at = out.saved_at
	_loaded = false
	_awaiting_adoption = state
	_repair_pending = not fixes.is_empty()
	_dirty = false
	_deadline = -1.0
	_failures = 0
	set_process(false)
	bind_world()
	return state


func load_into_world() -> WorldState:
	var state: WorldState = load_world()
	world.call("replace_state", state)
	return state


## Synchronous. Waits until World adopts the loaded state and until unusable files are moved aside.
func save_now() -> Error:
	if not _loaded:
		return ERR_UNAVAILABLE
	if write_blocked:
		return ERR_LOCKED
	var state: WorldState = world.get("state")
	var saved_at: int = maxi(int(unix_clock.call()), _last_saved_at + 1)
	var text: String = SaveCodec.to_text(state, saved_at)
	if text == "":
		return _failed(ERR_INVALID_DATA, "the world holds a value that cannot be saved")
	_last_saved_at = saved_at
	var err: Error = SaveFiles.write(store, text, migrations)
	if err != OK:
		return _failed(err, "write failed")
	_dirty = false
	_deadline = -1.0
	_failures = 0
	saves_done += 1
	set_process(false)
	return OK


## First request starts a window of `debounce_sec`; requests inside it join the same save, so a
## continuous stream of events still saves every window instead of never.
func request_save() -> void:
	if not _loaded:
		return
	bind_world()
	_dirty = true
	if not write_blocked and _deadline < 0.0:
		_deadline = float(clock.call()) + debounce_sec
		set_process(true)


## Saves now if anything changed since the last save (the notification path).
func flush() -> Error:
	return save_now() if _dirty else OK


func tick() -> void:
	if _deadline >= 0.0 and float(clock.call()) >= _deadline:
		_deadline = -1.0
		set_process(false)
		save_now()


## Moves the save aside as world.reset.json (one generation of undo) and starts an empty world.
## The game re-seeds the active room afterwards, as on first boot.
func reset_world() -> Error:
	_setup_defaults()
	var err: Error = flush() if _loaded else OK
	if err == OK:
		err = SaveFiles.set_aside(store, migrations)
	if err != OK:
		_warn("reset: could not move the save aside (%s); world left as it is" % error_string(err))
		return err
	_loaded = true
	_awaiting_adoption = null
	_repair_pending = false
	_dirty = false
	_deadline = -1.0
	write_blocked = false
	_last_saved_at = 0
	set_process(false)
	world.call("replace_state", WorldState.new())
	return OK


## Connects to World.commands.event; safe to call again after World.setup swapped the commands.
func bind_world() -> void:
	if world == null:
		return
	var commands: WorldCommands = world.get("commands")
	if commands == _bound:
		return
	if _bound != null and _bound.event.is_connected(_on_event):
		_bound.event.disconnect(_on_event)
	_bound = commands
	if commands != null:
		commands.event.connect(_on_event)


func _on_event(e: WorldEvent) -> void:
	if e.kind == WorldEvent.Kind.RESET:
		if _awaiting_adoption != null and world.get("state") == _awaiting_adoption:
			_awaiting_adoption = null
			_loaded = true
			if _repair_pending:
				_repair_pending = false
				request_save()
	elif e.kind != WorldEvent.Kind.REJECTED:
		request_save()


func _setup_defaults() -> void:
	if store == null:
		store = SaveStore.new(save_dir)
	if migrations == null:
		migrations = SaveMigrations.new()


func _failed(err: Error, what: String) -> Error:
	_failures += 1
	_deadline = float(clock.call()) + minf(debounce_sec * (_failures + 1), MAX_RETRY_SEC)
	set_process(true)
	if _failures == 1:
		_warn("%s (%s); will retry" % [what, error_string(err)])
	return err


func _say(message: String) -> void:
	print("[save] ", message)


func _warn(message: String) -> void:
	if report_problems:
		push_warning("[save] " + message)
	else:
		print("[save] ", message)


func _monotonic() -> float:
	return Time.get_ticks_msec() / 1000.0


func _unix_now() -> int:
	return int(Time.get_unix_time_from_system())
