extends WorldTestCase
## spawn, despawn, move, bring_to_front, set_flip and the WorldState queries.


func test_spawn_assigns_uid_room_pos_z_and_emits() -> void:
	var rig := WorldRig.new()
	var a: int = rig.spawn("t:ball", Vector2(10, 20))
	var b: int = rig.spawn("t:block", Vector2(30, 40))
	var c: int = rig.spawn("t:block", Vector2(5, 5), WorldRig.ATTIC)
	assert_eq([a, b, c], [1, 2, 3], "uids are sequential")
	assert_eq(rig.state.next_uid, 4)
	assert_eq(rig.get_e(a).pos, Vector2(10, 20))
	assert_eq([rig.get_e(a).z, rig.get_e(b).z, rig.get_e(c).z], [0, 1, 0], "z is per room")
	assert_eq(rig.get_e(c).room_id, WorldRig.ATTIC)
	assert_eq(rig.count(WorldEvent.Kind.SPAWNED), 3)
	var ev: WorldEvent = rig.last(WorldEvent.Kind.SPAWNED)
	assert_eq(ev.uid, c)
	assert_eq(ev.data["room_id"], WorldRig.ATTIC)
	assert_eq(ev.data["def_id"], &"t:block")
	assert_healthy(rig)


func test_spawn_copies_props_deeply_and_normalises_strings() -> void:
	var rig := WorldRig.new()
	var source: Dictionary = {"tags": ["a"], &"name": &"box"}
	var uid: int = rig.spawn("t:ball", Vector2.ZERO, WorldRig.DEN, source)
	(source["tags"] as Array).append("b")
	var props: Dictionary = rig.get_e(uid).props
	assert_eq(props["tags"], ["a"], "stored props do not alias the caller's")
	assert_eq(props["name"], "box", "keys and values are plain Strings")
	assert_eq(typeof(props["name"]), TYPE_STRING)


func test_spawn_rejections_leave_everything_unchanged() -> void:
	var rig := WorldRig.new()
	rig.spawn("t:ball")
	var before: String = rig.mark()
	assert_eq(rig.commands.spawn(&"t:nope", WorldRig.DEN, Vector2.ZERO), 0)
	assert_rejection_event(rig, before, &"unknown_def", "unknown def")
	before = rig.mark()
	assert_eq(rig.commands.spawn(&"t:ball", &"", Vector2.ZERO), 0)
	assert_rejection_event(rig, before, &"bad_value", "empty room")
	before = rig.mark()
	assert_eq(rig.commands.spawn(&"t:ball", WorldRig.DEN, Vector2.ZERO, {"v": Vector2.ONE}), 0)
	assert_rejection_event(rig, before, &"bad_value", "non-JSON prop")
	before = rig.mark()
	assert_eq(rig.commands.spawn(&"t:lamp", WorldRig.DEN, Vector2.ZERO, {"state": "broken"}), 0)
	assert_rejection_event(rig, before, &"bad_value", "invalid state id")
	before = rig.mark()
	assert_eq(rig.commands.spawn(&"t:ball", WorldRig.DEN, Vector2.ZERO, {"state": "on"}), 0)
	assert_rejection_event(rig, before, &"bad_value", "state on a non-stateful def")
	assert_eq(rig.state.next_uid, 2, "rejected spawns never consume a uid")


func test_despawn_removes_and_compacts_container_siblings() -> void:
	var rig := WorldRig.new()
	var chest: int = rig.spawn("t:chest")
	var a: int = rig.spawn("t:ball")
	var b: int = rig.spawn("t:block")
	rig.commands.attach(a, chest, &"contents")
	rig.commands.attach(b, chest, &"contents")
	assert_eq([rig.get_e(a).z, rig.get_e(b).z], [0, 1])
	rig.events.clear()
	assert_true(rig.commands.despawn(a).ok)
	assert_null(rig.get_e(a))
	assert_eq(rig.get_e(b).z, 0, "contents z stays compact when a child leaves")
	assert_eq(rig.kinds(), [WorldEvent.Kind.DESPAWNED])
	assert_eq(rig.last(WorldEvent.Kind.DESPAWNED).data["from_parent"], chest)
	assert_healthy(rig)


func test_despawn_children_fall_to_the_floor_at_room_positions() -> void:
	var rig := WorldRig.new()
	var table: int = rig.spawn("t:table", Vector2(400, 1000))
	var ball: int = rig.spawn("t:ball")
	assert_true(rig.commands.attach(ball, table, &"surface", Vector2(-60, -200)).ok)
	rig.events.clear()
	assert_true(rig.commands.despawn(table).ok)
	var fallen: EntityState = rig.get_e(ball)
	assert_eq(fallen.parent_uid, 0)
	assert_eq(fallen.pos, Vector2(340, 800), "table pivot plus the child's offset")
	assert_eq(rig.kinds(), [WorldEvent.Kind.DETACHED, WorldEvent.Kind.DESPAWNED], "children leave first")
	assert_eq(rig.events[0].data["from_parent"], table)
	assert_healthy(rig)


func test_despawn_flipped_parent_mirrors_surface_offsets() -> void:
	var rig := WorldRig.new()
	var table: int = rig.spawn("t:table", Vector2(400, 1000))
	var ball: int = rig.spawn("t:ball")
	rig.commands.attach(ball, table, &"surface", Vector2(-60, -200))
	rig.commands.set_flip(table, true)
	rig.commands.despawn(table)
	assert_eq(rig.get_e(ball).pos, Vector2(460, 800))


func test_despawn_contents_land_at_the_container_and_keep_their_own_children() -> void:
	var rig := WorldRig.new()
	var table: int = rig.spawn("t:table", Vector2(400, 1000))
	var shelf: int = rig.spawn("t:shelf")
	var ball: int = rig.spawn("t:ball")
	var chest: int = rig.spawn("t:chest", Vector2(900, 1000))
	var book: int = rig.spawn("t:book")
	rig.commands.attach(shelf, table, &"surface", Vector2(60, -200))
	rig.commands.attach(ball, shelf, &"surface", Vector2(10, -80))
	rig.commands.attach(book, chest, &"contents")
	rig.commands.despawn(table)
	assert_eq(rig.get_e(shelf).pos, Vector2(460, 800))
	assert_eq(rig.get_e(ball).parent_uid, shelf, "a fallen child keeps its own subtree")
	rig.commands.despawn(chest)
	assert_eq(rig.get_e(book).pos, Vector2(900, 1000))
	assert_healthy(rig)


func test_despawn_unknown_entity_is_rejected() -> void:
	var rig := WorldRig.new()
	var before: String = rig.mark()
	assert_rejected(rig, before, rig.commands.despawn(99), &"unknown_entity", "despawn")


func test_move_top_level_sets_position_and_allows_non_draggable_furniture() -> void:
	var rig := WorldRig.new()
	var table: int = rig.spawn("t:table", Vector2(1, 1))
	rig.events.clear()
	assert_true(rig.commands.move(table, Vector2(50, 60)).ok, "furniture placement is not drag-gated")
	assert_eq(rig.get_e(table).pos, Vector2(50, 60))
	var ev: WorldEvent = rig.last(WorldEvent.Kind.MOVED)
	assert_eq(ev.data["from_pos"], Vector2(1, 1))
	assert_eq(ev.data["to_pos"], Vector2(50, 60))
	rig.events.clear()
	assert_true(rig.commands.move(table, Vector2(50, 60)).ok)
	assert_eq(rig.count(WorldEvent.Kind.MOVED), 1, "a no-op move still emits so a view can settle")


func test_move_surface_child_slides_within_span_only() -> void:
	var rig := WorldRig.new()
	var table: int = rig.spawn("t:table")
	var ball: int = rig.spawn("t:ball")
	rig.commands.attach(ball, table, &"surface", Vector2(-60, -200))
	assert_true(rig.commands.move(ball, Vector2(100, -200)).ok)
	assert_eq(rig.get_e(ball).pos, Vector2(100, -200))
	var before: String = rig.mark()
	assert_rejected(rig, before, rig.commands.move(ball, Vector2(0, -200)), &"span", "gap between segments")


func test_move_of_non_surface_child_and_unknown_is_rejected() -> void:
	var rig := WorldRig.new()
	var chest: int = rig.spawn("t:chest")
	var ball: int = rig.spawn("t:ball")
	rig.commands.attach(ball, chest, &"contents")
	var before: String = rig.mark()
	assert_rejected(rig, before, rig.commands.move(ball, Vector2(5, 5)), &"bad_slot", "move a contained entity")
	before = rig.mark()
	assert_rejected(rig, before, rig.commands.move(77, Vector2.ZERO), &"unknown_entity", "move unknown")


func test_bring_to_front_reorders_and_noops_when_already_on_top() -> void:
	var rig := WorldRig.new()
	var a: int = rig.spawn("t:ball")
	var b: int = rig.spawn("t:block")
	var c: int = rig.spawn("t:book")
	rig.events.clear()
	rig.commands.bring_to_front(a)
	assert_eq(rig.get_e(a).z, 3)
	var order: Array[int] = []
	for e: EntityState in rig.state.in_room(WorldRig.DEN):
		order.append(e.uid)
	assert_eq(order, [b, c, a])
	assert_eq(rig.last(WorldEvent.Kind.MOVED).data["z"], 3)
	rig.events.clear()
	rig.commands.bring_to_front(a)
	assert_eq(rig.events.size(), 0, "already on top: nothing to do")
	assert_healthy(rig)


func test_bring_to_front_in_a_container_keeps_contents_compact() -> void:
	var rig := WorldRig.new()
	var chest: int = rig.spawn("t:chest")
	var a: int = rig.spawn("t:ball")
	var b: int = rig.spawn("t:block")
	rig.commands.attach(a, chest, &"contents")
	rig.commands.attach(b, chest, &"contents")
	rig.commands.bring_to_front(a)
	assert_eq([rig.get_e(b).z, rig.get_e(a).z], [0, 1])
	assert_healthy(rig)


func test_bring_to_front_and_set_flip_reject_unknown_uid() -> void:
	var rig := WorldRig.new()
	var before: String = rig.mark()
	rig.commands.bring_to_front(5)
	assert_rejection_event(rig, before, &"unknown_entity", "bring_to_front")
	before = rig.mark()
	rig.commands.set_flip(5, true)
	assert_rejection_event(rig, before, &"unknown_entity", "set_flip")


func test_set_flip_changes_once_and_emits_moved() -> void:
	var rig := WorldRig.new()
	var a: int = rig.spawn("t:ball")
	rig.events.clear()
	rig.commands.set_flip(a, true)
	assert_true(rig.get_e(a).flip)
	assert_eq(rig.last(WorldEvent.Kind.MOVED).data["flip"], true)
	rig.events.clear()
	rig.commands.set_flip(a, true)
	assert_eq(rig.events.size(), 0)


func test_detach_top_level_is_a_move_and_unknown_is_rejected() -> void:
	var rig := WorldRig.new()
	var a: int = rig.spawn("t:ball")
	assert_true(rig.commands.detach(a, Vector2(7, 8)).ok)
	assert_eq(rig.get_e(a).pos, Vector2(7, 8))
	var before: String = rig.mark()
	assert_rejected(rig, before, rig.commands.detach(88, Vector2.ZERO), &"unknown_entity", "detach unknown")


func test_detach_places_top_level_above_everything_in_the_parents_room() -> void:
	var rig := WorldRig.new()
	var chest: int = rig.spawn("t:chest", Vector2.ZERO, WorldRig.ATTIC)
	var ball: int = rig.spawn("t:ball", Vector2.ZERO, WorldRig.ATTIC)
	rig.commands.attach(ball, chest, &"contents")
	rig.events.clear()
	assert_true(rig.commands.detach(ball, Vector2(300, 400)).ok)
	var e: EntityState = rig.get_e(ball)
	assert_eq([e.parent_uid, e.slot, e.pos, e.room_id], [0, &"", Vector2(300, 400), WorldRig.ATTIC])
	assert_eq(e.z, rig.get_e(chest).z + 1)
	var ev: WorldEvent = rig.last(WorldEvent.Kind.DETACHED)
	assert_eq(ev.data["from_parent"], chest)
	assert_eq(ev.data["slot"], &"contents")
	assert_healthy(rig)


func test_world_state_queries() -> void:
	var rig := WorldRig.new()
	var chest: int = rig.spawn("t:chest")
	var a: int = rig.spawn("t:ball")
	var b: int = rig.spawn("t:block")
	rig.commands.attach(b, chest, &"contents")
	rig.commands.attach(a, chest, &"contents")
	var order: Array[int] = []
	for e: EntityState in rig.state.children_of(chest):
		order.append(e.uid)
	assert_eq(order, [b, a], "children in z order")
	assert_eq(rig.state.children_of(chest, &"surface").size(), 0, "slot filter")
	assert_eq(rig.state.children_of(chest, &"contents").size(), 2)
	assert_eq(rig.state.in_room(WorldRig.DEN).size(), 1, "in_room lists top-level only")
	assert_eq(rig.state.top_z(WorldRig.DEN), 0)
	assert_eq(rig.state.top_z(WorldRig.ATTIC), -1, "empty room")
	assert_eq(rig.state.top_z(WorldRig.DEN, chest), 1)
	assert_null(rig.state.get_entity(999))


func test_rebind_swaps_the_state_and_emits_reset() -> void:
	var rig := WorldRig.new()
	rig.spawn("t:ball")
	rig.events.clear()
	var fresh := WorldState.new()
	fresh.next_uid = 10
	rig.commands.rebind(fresh)
	assert_eq(rig.kinds(), [WorldEvent.Kind.RESET])
	assert_eq(rig.events[0].uid, 0)
	assert_eq(rig.commands.spawn(&"t:ball", WorldRig.DEN, Vector2.ZERO), 10, "commands now work on the new state")
	assert_eq(fresh.entities.size(), 1)


func test_events_carry_no_transient_or_drag_state() -> void:
	var names: Array[String] = []
	for info: Dictionary in WorldEvent.new().get_property_list():
		names.append(info["name"])
	assert_false("transient" in names, "D-021: drags never touch the model")
	for info: Dictionary in EntityState.new().get_property_list():
		assert_ne(info["name"], "transient")
		assert_ne(info["name"], "dragging")


func test_non_finite_positions_are_rejected_by_every_command_that_takes_one() -> void:
	var rig := WorldRig.new()
	var table: int = rig.spawn("t:table")
	var ball: int = rig.spawn("t:ball")
	var chest: int = rig.spawn("t:chest")
	rig.commands.attach(rig.spawn("t:block"), chest, &"contents")
	var bad: Array[Vector2] = [Vector2(NAN, 0), Vector2(0, INF), Vector2(-INF, NAN)]
	for pos: Vector2 in bad:
		var before: String = rig.mark()
		assert_eq(rig.commands.spawn(&"t:ball", WorldRig.DEN, pos), 0)
		assert_rejection_event(rig, before, &"bad_value", "spawn %s" % pos)
		before = rig.mark()
		assert_eq(rig.commands.spawn_seeded(&"t:ball", WorldRig.DEN, pos, {}, &"x"), 0)
		assert_rejection_event(rig, before, &"bad_value", "spawn_seeded %s" % pos)
		before = rig.mark()
		assert_rejected(rig, before, rig.commands.move(ball, pos), &"bad_value", "move %s" % pos)
		before = rig.mark()
		assert_rejected(rig, before, rig.commands.attach(ball, table, &"surface", pos), &"bad_value", "attach %s" % pos)
		before = rig.mark()
		assert_rejected(rig, before, rig.commands.move_to_room(ball, WorldRig.ATTIC, pos), &"bad_value", "move_to_room %s" % pos)
		before = rig.mark()
		assert_rejected(rig, before, rig.commands.detach(rig.state.children_of(chest)[0].uid, pos), &"bad_value", "detach %s" % pos)
		before = rig.mark()
		assert_rejected(rig, before, rig.commands.detach_authored(ball, pos), &"bad_value", "detach_authored %s" % pos)
	assert_healthy(rig)


func test_unknown_rooms_are_rejected_by_spawn_and_move_to_room() -> void:
	var rig := WorldRig.new()
	var ball: int = rig.spawn("t:ball")
	var before: String = rig.mark()
	assert_eq(rig.commands.spawn(&"t:ball", &"t:nowhere", Vector2.ZERO), 0)
	assert_rejection_event(rig, before, &"unknown_room", "spawn")
	before = rig.mark()
	assert_eq(rig.commands.spawn_seeded(&"t:ball", &"t:nowhere", Vector2.ZERO, {}, &"s"), 0)
	assert_rejection_event(rig, before, &"unknown_room", "spawn_seeded")
	before = rig.mark()
	assert_rejected(rig, before, rig.commands.move_to_room(ball, &"t:nowhere", Vector2.ZERO), &"unknown_room", "move_to_room")


func test_the_checker_tolerates_an_entity_in_a_room_that_content_no_longer_has() -> void:
	var rig := WorldRig.new()
	var ball: int = rig.spawn("t:ball")
	rig.get_e(ball).room_id = &"t:removed_room"
	assert_healthy(rig, "orphan rooms from old saves stay tolerated")
