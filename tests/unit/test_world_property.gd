extends WorldTestCase
## Seeded random command sequences with every invariant checked after every step (CONTRACTS C3, T04).
## A failure message names the RNG seed, the step index and the command, so it can be replayed.

const STEPS: int = 1000
## Everything a run must have exercised, or the sequence is not testing what it claims to.
const REQUIRED: Array[String] = [
	"reject:capacity", "reject:tag", "reject:occupied", "reject:cycle", "reject:cycle_descendant", "reject:not_draggable", "reject:living",
	"reject:span", "reject:bad_slot", "reject:not_character", "reject:bad_value", "reject:unknown_entity",
	"ok:attach:contents", "ok:attach:surface", "ok:attach:head", "ok:attach:hand", "ok:attach:seat",
	"displaced", "despawn_with_children", "room_subtree", "seeded", "reset", "nested_depth_2", "ok:nested_container",
	"ok:despawn", "ok:detach", "ok:move", "ok:room", "ok:cycle", "ok:state", "ok:prop",
]


func _run_seed(seed_number: int) -> void:
	var started: int = Time.get_ticks_msec()
	var fuzzer := WorldFuzzer.new(seed_number)
	fuzzer.run(STEPS)
	var elapsed: int = Time.get_ticks_msec() - started
	print("      property seed %d: %d steps in %d ms, entities %d" % [seed_number, fuzzer.steps_run, elapsed, fuzzer.rig.state.entities.size()])
	assert_eq(fuzzer.failure, "", "invariant violated")
	assert_eq(fuzzer.steps_run, STEPS)
	var missing: Array[String] = []
	for key: String in REQUIRED:
		if not fuzzer.stats.has(key):
			missing.append(key)
	assert_eq(missing, [], "seed %d never reached these cases (weights too low?)" % seed_number)


func test_random_commands_seed_1() -> void:
	_run_seed(1)


func test_random_commands_seed_2() -> void:
	_run_seed(20260101)


func test_random_commands_seed_3() -> void:
	_run_seed(987654321)


func test_the_fuzzer_reports_seed_step_and_command_when_an_invariant_breaks() -> void:
	var fuzzer := WorldFuzzer.new(5)
	fuzzer.run(30)
	assert_eq(fuzzer.failure, "")
	var ball: int = fuzzer.rig.spawn("t:ball")
	fuzzer.rig.get_e(ball).parent_uid = ball
	fuzzer.run(1)
	assert_true(fuzzer.failure.begins_with("seed 5, step 0, command "), fuzzer.failure)
	assert_true(fuzzer.failure.contains("cycle"), "the corruption is named: " + fuzzer.failure)
