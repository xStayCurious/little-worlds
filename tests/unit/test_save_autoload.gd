extends SaveTestCase
## The Save node: load/save, debounce, event wiring, notifications, retry and reset (CONTRACTS C4).


func _spawn(h: Harness) -> int:
	return h.commands().spawn(&"t:ball", WorldRig.DEN, Vector2(10, 20))


func _loaded(rig: WorldRig = null, store: SaveStore = null) -> Harness:
	var h: Harness = harness(rig if rig != null else WorldRig.new(), store if store != null else new_store())
	h.save.call("load_into_world")
	if rig != null:
		h.world.call("replace_state", rig.state)
	return h


func _saved(h: Harness) -> int:
	return h.save.get("saves_done")


func _store(h: Harness) -> SaveStore:
	return h.save.get("store")


func test_load_world_without_a_save_gives_a_fresh_world_and_never_null() -> void:
	var h: Harness = harness(WorldRig.new(), new_store())
	var state: WorldState = h.save.call("load_world")
	assert_not_null(state)
	assert_eq(state.entities.size(), 0)
	assert_eq(state.next_uid, 1)
	assert_eq(files(_store(h)), [])


func test_saving_before_load_world_is_refused() -> void:
	var h: Harness = harness(WorldRig.new(), new_store())
	_spawn(h)
	assert_eq(h.save.call("save_now"), ERR_UNAVAILABLE)
	assert_eq(files(_store(h)), [], "an empty boot-time world must not replace a real save")


func test_save_now_then_load_in_a_new_node_restores_the_world() -> void:
	var rig: WorldRig = rich_rig()
	var store: SaveStore = new_store()
	var h: Harness = _loaded(rig, store)
	assert_eq(h.save.call("save_now"), OK)
	var other: Harness = harness(WorldRig.new(), store)
	var back: WorldState = other.save.call("load_world")
	assert_eq(SaveCompare.diff(rig.state, back), "")
	assert_eq(other.save.get("last_notes"), [])


func test_one_save_for_a_burst_of_events_and_the_window_is_not_extended() -> void:
	var h: Harness = _loaded()
	for i: int in 5:
		_spawn(h)
	h.save.call("tick")
	assert_eq(_saved(h), 0, "nothing at once")
	h.clock.t += 1.5
	_spawn(h)
	h.clock.t += 0.4
	h.save.call("tick")
	assert_eq(_saved(h), 0, "1.9 s after the first event")
	h.clock.t += 0.2
	h.save.call("tick")
	assert_eq(_saved(h), 1, "one save for six events, 2 s after the first")
	h.save.call("tick")
	assert_eq(_saved(h), 1)
	_spawn(h)
	h.clock.t += 2.1
	h.save.call("tick")
	assert_eq(_saved(h), 2, "a later event opens a new window")


func test_the_debounce_interval_is_injectable() -> void:
	var h: Harness = _loaded()
	h.save.set("debounce_sec", 0.5)
	_spawn(h)
	h.clock.t += 0.6
	h.save.call("tick")
	assert_eq(_saved(h), 1)


func test_rejected_and_reset_events_do_not_request_a_save_but_room_changes_do() -> void:
	var h: Harness = _loaded()
	h.commands().move(9999, Vector2.ZERO)
	h.world.call("replace_state", WorldState.new())
	h.clock.t += 5.0
	h.save.call("tick")
	assert_eq(_saved(h), 0)
	h.commands().set_active_room(WorldRig.ATTIC)
	h.clock.t += 5.0
	h.save.call("tick")
	assert_eq(_saved(h), 1)
	var other: Harness = harness(WorldRig.new(), _store(h))
	var back: WorldState = other.save.call("load_world")
	assert_eq(back.active_room, WorldRig.ATTIC)


func test_every_mutating_command_requests_a_save() -> void:
	var h: Harness = _loaded()
	var uid: int = _spawn(h)
	_spawn(h)
	var steps: Array[Callable] = [
		func() -> void: h.commands().move(uid, Vector2(5, 5)),
		func() -> void: h.commands().set_flip(uid, true),
		func() -> void: h.commands().set_prop(uid, "a", 1),
		func() -> void: h.commands().bring_to_front(uid),
		func() -> void: h.commands().despawn(uid),
	]
	h.clock.t += 3.0
	h.save.call("tick")
	var count: int = _saved(h)
	for step: Callable in steps:
		step.call()
		h.clock.t += 3.0
		h.save.call("tick")
		count += 1
		assert_eq(_saved(h), count)


func test_lifecycle_notifications_save_synchronously() -> void:
	var notifications: Array[int] = [
		Node.NOTIFICATION_APPLICATION_PAUSED, Node.NOTIFICATION_APPLICATION_FOCUS_OUT,
		Node.NOTIFICATION_WM_GO_BACK_REQUEST, Node.NOTIFICATION_WM_CLOSE_REQUEST,
	]
	for what: int in notifications:
		var h: Harness = _loaded()
		_spawn(h)
		h.save.call("_notification", what)
		assert_eq(_saved(h), 1, "notification %d" % what)
		assert_true(_store(h).exists("world.json"), "notification %d wrote the file" % what)
		h.save.call("_notification", what)
		assert_eq(_saved(h), 1, "nothing changed since, so no second write (keeps the .bak useful)")


func test_failed_save_retries_with_backoff_and_then_succeeds() -> void:
	var store: SaveFaultStore = new_fault_store()
	var h: Harness = _loaded(null, store)
	_spawn(h)
	store.write_mode = "disk_full"
	h.clock.t += 2.1
	h.save.call("tick")
	assert_eq(_saved(h), 0)
	assert_false(store.exists("world.json"))
	store.write_mode = ""
	h.clock.t += 1.0
	h.save.call("tick")
	assert_eq(_saved(h), 0, "retry is not immediate")
	h.clock.t += 5.0
	h.save.call("tick")
	assert_eq(_saved(h), 1)
	assert_true(store.exists("world.json"))
	assert_eq(h.save.call("save_now"), OK)


func test_a_state_that_cannot_be_encoded_is_refused_not_written() -> void:
	var store: SaveStore = new_store()
	var h: Harness = _loaded(null, store)
	var uid: int = _spawn(h)
	h.save.call("save_now")
	h.state().get_entity(uid).pos = Vector2(NAN, 0)
	assert_eq(h.save.call("save_now"), ERR_INVALID_DATA)
	assert_eq(files(store), ["world.json"])


func test_load_world_waits_for_adoption_before_saving_repair() -> void:
	var rig := WorldRig.new()
	var s := WorldState.new()
	var chest: EntityState = add_orphan(s, WorldRig.DEN, 0, &"t:chest")
	for i: int in 3:
		var ball: EntityState = add_orphan(s, WorldRig.DEN, chest.uid, &"t:ball")
		ball.z = i
	s.entities[chest.uid].pos = Vector2(40, 50)
	var store: SaveStore = new_store()
	var original: String = SaveCodec.to_text(s, 10)
	put(store, SaveFiles.PRIMARY, original)
	var h: Harness = harness(rig, store)
	var state: WorldState = h.save.call("load_world")
	assert_eq(WorldInvariants.check(state, rig.registry, false).size(), 0)
	var notes: Array[String] = h.save.get("last_notes")
	assert_eq(notes.size(), 1)
	assert_true(notes[0].begins_with("repair: "), notes[0])
	_spawn(h)
	h.clock.t += 3.0
	h.save.call("tick")
	h.save.call("_notification", Node.NOTIFICATION_APPLICATION_PAUSED)
	assert_eq(h.save.call("save_now"), ERR_UNAVAILABLE)
	assert_eq(_saved(h), 0, "loading alone does not enable persistence of the boot world")
	assert_eq(store.read_text(SaveFiles.PRIMARY), original)
	h.world.call("replace_state", WorldState.new())
	assert_eq(h.save.call("save_now"), ERR_UNAVAILABLE, "only the loaded state enables saving")
	h.world.call("replace_state", state)
	h.clock.t += 3.0
	h.save.call("tick")
	assert_eq(_saved(h), 1, "persist the repaired state after World adopts it")
	var persisted: Variant = SaveCodec.parse_text(store.read_text(SaveFiles.PRIMARY))
	assert_eq(SaveCompare.diff(state, SaveCodec.decode(persisted as Dictionary)), "")
	assert_eq(store.read_text(SaveFiles.BAK), original)


func test_corrupt_save_is_quarantined_and_later_autosaves_leave_it_alone() -> void:
	var store: SaveStore = new_store()
	put(store, "world.json", "{ torn")
	var h: Harness = harness(WorldRig.new(), store)
	var state: WorldState = h.save.call("load_into_world")
	assert_eq(state.entities.size(), 0)
	var kept: String = "world.json.corrupt-%d" % h.clock.unix
	assert_eq(store.read_text(kept), "{ torn")
	for i: int in 3:
		_spawn(h)
		h.clock.t += 3.0
		h.save.call("tick")
	assert_eq(_saved(h), 3)
	assert_eq(store.read_text(kept), "{ torn")
	assert_eq(with_prefix(store, "world.json.corrupt-").size(), 1)


func test_save_follows_the_commands_object_after_world_setup() -> void:
	var rig := WorldRig.new()
	var h: Harness = _loaded(rig)
	h.world.call("setup", rig.registry)
	h.save.call("bind_world")
	_spawn(h)
	h.clock.t += 3.0
	h.save.call("tick")
	assert_eq(_saved(h), 1)


func test_load_into_world_hydrates_the_world_and_emits_reset() -> void:
	var rig: WorldRig = rich_rig()
	var store: SaveStore = new_store()
	var first: Harness = _loaded(rig, store)
	first.save.call("save_now")
	var h: Harness = harness(WorldRig.new(), store)
	var events: Array[WorldEvent] = []
	var log := WorldRig.EventLog.new(events)
	h.commands().event.connect(log.record)
	var state: WorldState = h.save.call("load_into_world")
	assert_true(h.state() == state)
	assert_eq(events.size(), 1)
	assert_eq(events[0].kind, WorldEvent.Kind.RESET)
	assert_eq(SaveCompare.diff(rig.state, h.state()), "")


func test_reset_world_moves_the_save_aside_and_starts_fresh() -> void:
	var rig: WorldRig = rich_rig()
	var store: SaveStore = new_store()
	var h: Harness = _loaded(rig, store)
	h.save.call("save_now")
	_spawn(h)
	h.save.call("save_now")
	var before: String = store.read_text("world.json")
	var events: Array[WorldEvent] = []
	var log := WorldRig.EventLog.new(events)
	h.commands().event.connect(log.record)
	assert_eq(h.save.call("reset_world"), OK)
	assert_eq(files(store), ["world.reset.json", "world.reset.json.bak"])
	assert_eq(store.read_text("world.reset.json"), before, "nothing was deleted")
	assert_eq(h.state().entities.size(), 0)
	assert_eq(events.size(), 1)
	assert_eq(events[0].kind, WorldEvent.Kind.RESET)
	h.save.call("_notification", Node.NOTIFICATION_APPLICATION_PAUSED)
	assert_eq(files(store), [SaveFiles.RESET, SaveFiles.RESET + ".bak"])
	_spawn(h)
	h.clock.t += 3.0
	h.save.call("tick")
	assert_eq(_saved(h), 3, "autosave works after a reset")
	assert_eq(store.read_text("world.reset.json"), before, "and does not touch the undo copy")
	var other: Harness = harness(WorldRig.new(), store)
	assert_eq((other.save.call("load_world") as WorldState).entities.size(), 1)


func test_reset_twice_replaces_the_previous_undo_generation() -> void:
	var store: SaveStore = new_store()
	var h: Harness = _loaded(null, store)
	_spawn(h)
	h.save.call("save_now")
	h.save.call("reset_world")
	_spawn(h)
	_spawn(h)
	h.save.call("save_now")
	h.save.call("reset_world")
	var kept: SaveCodec.Decoded = SaveCodec.decode_full(SaveCodec.parse_text(store.read_text("world.reset.json")) as Dictionary)
	assert_eq(kept.state.entities.size(), 2)


func test_reset_world_without_a_save_still_gives_a_fresh_world() -> void:
	var h: Harness = _loaded()
	assert_eq(h.save.call("reset_world"), OK)
	assert_eq(h.state().entities.size(), 0)
	assert_eq(files(_store(h)), [])


func test_reset_archives_changes_still_waiting_for_the_debounce() -> void:
	var store: SaveFaultStore = new_fault_store()
	var h: Harness = _loaded(null, store)
	_spawn(h)
	assert_eq(h.save.call("save_now"), OK)
	_spawn(h)
	store.write_mode = "fail"
	assert_ne(h.save.call("reset_world"), OK, "a failed flush leaves the current world alone")
	assert_eq(h.state().entities.size(), 2)
	assert_false(store.exists(SaveFiles.RESET))
	store.write_mode = ""
	assert_eq(h.save.call("reset_world"), OK)
	assert_eq(h.state().entities.size(), 0)
	var archive: Variant = SaveCodec.parse_text(store.read_text(SaveFiles.RESET))
	assert_eq(SaveCodec.decode(archive as Dictionary).entities.size(), 2)


func test_interrupted_second_save_loads_the_latest_after_the_clock_moves_back() -> void:
	var store: SaveFaultStore = new_fault_store()
	var h: Harness = _loaded(null, store)
	_spawn(h)
	assert_eq(h.save.call("save_now"), OK)
	_spawn(h)
	h.clock.unix -= 10
	store.fail_renames["world.json.tmp>world.json"] = true
	assert_ne(h.save.call("save_now"), OK)
	var outcome: SaveFiles.LoadOutcome = SaveFiles.load_best(store, SaveMigrations.new(), h.clock.unix)
	assert_eq(outcome.source, SaveFiles.TMP)
	assert_eq(outcome.state.entities.size(), 2)


func test_clock_rollback_across_launches_preserves_newest_save() -> void:
	var store: SaveStore = new_store()
	var first: Harness = _loaded(null, store)
	_spawn(first)
	assert_eq(first.save.call("save_now"), OK)
	var next: Harness = harness(WorldRig.new(), store)
	next.clock.unix = first.clock.unix - 300
	next.save.call("load_into_world")
	_spawn(next)
	assert_eq(next.save.call("save_now"), OK)
	var latest: SaveFiles.LoadOutcome = SaveFiles.load_best(store, null, next.clock.unix)
	assert_eq(latest.source, SaveFiles.PRIMARY)
	assert_eq(latest.state.entities.size(), 2)


func test_quarantine_failure_blocks_autosave_without_touching_original() -> void:
	var store: SaveFaultStore = new_fault_store()
	var h: Harness = harness(WorldRig.new(), store)
	put(store, SaveFiles.PRIMARY, "{torn")
	var kept: String = "world.json.corrupt-%d" % h.clock.unix
	store.fail_renames["world.json>" + kept] = true
	h.save.call("load_into_world")
	_spawn(h)
	h.clock.t += 3.0
	h.save.call("tick")
	assert_eq(h.save.call("flush"), ERR_LOCKED)
	assert_false(h.save.is_processing())
	assert_eq(files(store), [SaveFiles.PRIMARY])
	assert_eq(store.read_text(SaveFiles.PRIMARY), "{torn")
