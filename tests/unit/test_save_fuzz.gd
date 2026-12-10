extends SaveTestCase
## Round trips under the T04 command fuzzer, and the 500-entity timing (CONTRACTS C4, T05).

const STEPS: int = 1000
const EVERY: int = 100


func _run_seed(seed_number: int) -> void:
	var started: int = Time.get_ticks_msec()
	var fuzzer := WorldFuzzer.new(seed_number)
	var checks: int = 0
	for chunk: int in STEPS / EVERY:
		fuzzer.run(EVERY)
		assert_eq(fuzzer.failure, "", "world invariant (T04)")
		if fuzzer.failure != "":
			return
		var state: WorldState = fuzzer.rig.state
		var back: WorldState = round_trip(state)
		var where: String = "seed %d after %d steps" % [seed_number, (chunk + 1) * EVERY]
		assert_eq(SaveCompare.diff(state, back), "", where)
		var problems: PackedStringArray = WorldInvariants.check(back, fuzzer.rig.registry)
		assert_eq(problems.size(), 0, "%s: %s" % [where, "; ".join(problems)])
		assert_eq(SaveCodec.repair(back, fuzzer.rig.registry).size(), 0, "%s: repair finds nothing in a valid world" % where)
		checks += 1
	assert_eq(checks, STEPS / EVERY)
	print("      save fuzz seed %d: %d steps, %d round trips, %d entities, %d ms" % [seed_number, STEPS, checks, fuzzer.rig.state.entities.size(), Time.get_ticks_msec() - started])


func test_round_trip_every_100_steps_seed_1() -> void:
	_run_seed(1)


func test_round_trip_every_100_steps_seed_2() -> void:
	_run_seed(20260101)


func test_round_trip_every_100_steps_seed_3() -> void:
	_run_seed(987654321)


func test_a_500_entity_world_saves_and_loads_quickly() -> void:
	var rig := WorldRig.new()
	var bags: Array[int] = []
	for i: int in 500:
		var uid: int = rig.spawn("t:bag" if i % 5 == 0 else "t:ball", Vector2(i * 1.37, i * 0.71), WorldRig.DEN if i % 2 == 0 else WorldRig.ATTIC, {"n": i, "tag": "x%d" % i})
		if i % 5 == 0:
			bags.append(uid)
	var next_bag: int = 0
	for e: EntityState in rig.state.entities.values():
		if e.def_id == &"t:ball" and next_bag < bags.size() * 3 and rig.get_e(bags[next_bag / 3]).room_id == e.room_id:
			if rig.commands.attach(e.uid, bags[next_bag / 3], &"contents").ok:
				next_bag += 1
	assert_eq(rig.state.entities.size(), 500)
	var store: SaveStore = new_store()
	var t0: int = Time.get_ticks_usec()
	var text: String = SaveCodec.to_text(rig.state, 1)
	var t1: int = Time.get_ticks_usec()
	assert_eq(SaveFiles.write(store, text), OK)
	var t2: int = Time.get_ticks_usec()
	var out: SaveFiles.LoadOutcome = SaveFiles.load_best(store, SaveMigrations.new(), 5)
	var t3: int = Time.get_ticks_usec()
	var repairs: PackedStringArray = SaveCodec.repair(out.state, rig.registry)
	var t4: int = Time.get_ticks_usec()
	print("      500 entities: %d bytes, encode+stringify %.1f ms, write(with verify) %.1f ms, load %.1f ms, repair %.1f ms" % [text.length(), (t1 - t0) / 1000.0, (t2 - t1) / 1000.0, (t3 - t2) / 1000.0, (t4 - t3) / 1000.0])
	assert_eq(SaveCompare.diff(rig.state, out.state), "")
	assert_eq(repairs.size(), 0)
	assert_true((t2 - t0) < 500_000, "save under 500 ms (budget is 50 ms on the target device)")
	assert_true((t4 - t2) < 500_000, "load under 500 ms")
