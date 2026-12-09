extends WorldTestCase
## The World autoload only wires pure classes together; check the wiring through the scene tree
## (the runner never names an autoload).


func _world() -> Node:
	return host.get_tree().root.get_node("World")


func test_world_autoload_exposes_state_and_commands_from_the_content_registry() -> void:
	var world: Node = _world()
	var state: WorldState = world.get("state")
	var commands: WorldCommands = world.get("commands")
	assert_not_null(state)
	assert_not_null(commands)
	assert_true(commands.state == state, "commands mutate the exposed state")
	var content: Node = host.get_tree().root.get_node("Content")
	assert_true(commands.content == content.get("registry"), "built from Content.registry")


func test_setup_with_a_fixture_registry_and_replace_state_emits_reset() -> void:
	var world: Node = _world()
	var original_state: WorldState = world.get("state")
	var original_commands: WorldCommands = world.get("commands")
	var content: Node = host.get_tree().root.get_node("Content")
	var rig := WorldRig.new()
	world.call("setup", rig.registry)
	var commands: WorldCommands = world.get("commands")
	assert_true(commands != original_commands, "setup builds new commands")
	assert_eq(commands.spawn(&"t:ball", WorldRig.DEN, Vector2.ZERO), 1, "fixture content is in use")
	var events: Array[WorldEvent] = []
	var log := WorldRig.EventLog.new(events)
	commands.event.connect(log.record)
	var replacement := WorldState.new()
	replacement.next_uid = 40
	world.call("replace_state", replacement)
	assert_true((world.get("state") as WorldState) == replacement)
	assert_true((world.get("commands") as WorldCommands) == commands, "subscribers keep working")
	assert_true(commands.state == replacement)
	assert_eq(events.size(), 1)
	assert_eq(events[0].kind, WorldEvent.Kind.RESET)
	assert_eq(commands.spawn(&"t:ball", WorldRig.DEN, Vector2.ZERO), 40)
	world.call("setup", content.get("registry"), original_state)
	assert_true((world.get("state") as WorldState) == original_state, "restored for other tests")
