extends WorldTestCase
## move_to_room, seeding (set_active_room) and reset_room.


func _count_seeded(rig: WorldRig, seed_id: StringName, def_id: StringName) -> int:
	var n: int = 0
	for e: EntityState in rig.state.entities.values():
		if e.seed_id == seed_id and e.def_id == def_id:
			n += 1
	return n


func test_move_to_room_carries_the_whole_subtree_with_relative_positions() -> void:
	var rig := WorldRig.new()
	var table: int = rig.spawn("t:table", Vector2(400, 1000))
	var shelf: int = rig.spawn("t:shelf")
	var ball: int = rig.spawn("t:ball")
	rig.commands.attach(shelf, table, &"surface", Vector2(60, -200))
	rig.commands.attach(ball, shelf, &"surface", Vector2(10, -80))
	var other: int = rig.spawn("t:block", Vector2.ZERO, WorldRig.ATTIC)
	rig.events.clear()
	assert_true(rig.commands.move_to_room(table, WorldRig.ATTIC, Vector2(100, 200)).ok)
	for uid: int in [table, shelf, ball]:
		assert_eq(rig.get_e(uid).room_id, WorldRig.ATTIC, "uid %d" % uid)
	assert_eq(rig.get_e(table).pos, Vector2(100, 200))
	assert_eq(rig.get_e(shelf).pos, Vector2(60, -200), "child offsets stay relative")
	assert_eq(rig.get_e(ball).pos, Vector2(10, -80))
	assert_eq(rig.get_e(table).z, rig.get_e(other).z + 1, "on top of the destination room")
	var ev: WorldEvent = rig.last(WorldEvent.Kind.ROOM_CHANGED)
	assert_eq([ev.uid, ev.data["from_room"], ev.data["to_room"]], [table, WorldRig.DEN, WorldRig.ATTIC])
	assert_eq(ev.data["moved"], [shelf, ball])
	assert_eq(RoomGeometry.room_position(rig.state, ball), Vector2(100, 200) + Vector2(60, -200) + Vector2(10, -80))
	assert_healthy(rig)


func test_move_to_room_carries_a_seated_character_and_worn_clothes() -> void:
	var rig := WorldRig.new()
	var bag: int = rig.spawn("t:tent")
	var kid: int = rig.spawn("t:kid")
	var hat: int = rig.spawn("t:hat")
	rig.commands.attach(kid, bag, &"seat")
	rig.commands.attach(hat, kid, &"head")
	rig.commands.move_to_room(bag, WorldRig.ATTIC, Vector2.ZERO)
	assert_eq(rig.get_e(hat).room_id, WorldRig.ATTIC)
	assert_healthy(rig)


func test_move_to_room_same_room_is_a_move_and_rejections() -> void:
	var rig := WorldRig.new()
	var ball: int = rig.spawn("t:ball")
	var chest: int = rig.spawn("t:chest")
	var block: int = rig.spawn("t:block")
	rig.commands.attach(block, chest, &"contents")
	rig.events.clear()
	assert_true(rig.commands.move_to_room(ball, WorldRig.DEN, Vector2(9, 9)).ok)
	assert_eq(rig.kinds(), [WorldEvent.Kind.MOVED])
	var before: String = rig.mark()
	assert_rejected(rig, before, rig.commands.move_to_room(block, WorldRig.ATTIC, Vector2.ZERO), &"bad_slot", "children cannot cross rooms alone")
	before = rig.mark()
	assert_rejected(rig, before, rig.commands.move_to_room(ball, &"", Vector2.ZERO), &"bad_value", "empty room")
	before = rig.mark()
	assert_rejected(rig, before, rig.commands.move_to_room(404, WorldRig.ATTIC, Vector2.ZERO), &"unknown_entity", "unknown uid")


func test_set_active_room_spawns_all_seeds_parents_first() -> void:
	var rig := WorldRig.new()
	rig.den.seeds.reverse()
	rig.commands.set_active_room(WorldRig.DEN)
	assert_eq(rig.state.active_room, WorldRig.DEN)
	assert_eq(rig.state.entities.size(), 8)
	assert_eq(rig.state.seeded.size(), 8)
	assert_true(rig.state.seeded.has(&"t:den/ball_on_table"), "keys are room/seed")
	var table: int = rig.seeded_uid(&"table")
	var ball: EntityState = rig.get_e(rig.seeded_uid(&"ball_on_table"))
	assert_eq([ball.parent_uid, ball.slot, ball.pos], [table, &"surface", Vector2(-60, -200)])
	var block: EntityState = rig.get_e(rig.seeded_uid(&"block_in_chest"))
	assert_eq([block.parent_uid, block.slot], [rig.seeded_uid(&"chest"), &"contents"])
	var lamp: EntityState = rig.get_e(rig.seeded_uid(&"lamp_on_table"))
	assert_eq(lamp.parent_uid, table, "authored placement may seat a non-draggable lamp")
	assert_eq(rig.get_e(rig.seeded_uid(&"lamp")).props["state"], "on", "seed props are applied")
	assert_eq(rig.get_e(table).seed_id, &"table")
	assert_eq(rig.count(WorldEvent.Kind.REJECTED), 0)
	assert_eq(rig.last(WorldEvent.Kind.ROOM_CHANGED).data["to_room"], WorldRig.DEN)
	assert_eq(rig.events[rig.events.size() - 1].kind, WorldEvent.Kind.ROOM_CHANGED, "emitted after the spawns")
	assert_healthy(rig)


func test_set_active_room_twice_spawns_nothing_new() -> void:
	var rig := WorldRig.new()
	rig.commands.set_active_room(WorldRig.DEN)
	var before: String = rig.mark()
	rig.commands.set_active_room(WorldRig.DEN)
	assert_eq(rig.count(WorldEvent.Kind.SPAWNED), 0)
	assert_eq(rig.state.fingerprint(), before)
	assert_eq(rig.kinds(), [WorldEvent.Kind.ROOM_CHANGED])


func test_a_deleted_seeded_entity_is_not_respawned_but_a_new_seed_appears() -> void:
	var rig := WorldRig.new()
	rig.commands.set_active_room(WorldRig.DEN)
	rig.commands.despawn(rig.seeded_uid(&"bed"))
	var extra: EntitySeed = EntitySeed.new()
	extra.seed_id = &"rug"
	extra.def = &"t:book"
	extra.pos = Vector2(5, 6)
	rig.den.seeds.append(extra)
	var added: EntitySeed = ContentFixtures.make_seed("book_on_table", "t:book", "table")
	added.pos = Vector2(100, -200)
	rig.den.seeds.append(added)
	rig.events.clear()
	rig.commands.set_active_room(WorldRig.DEN)
	assert_eq(rig.seeded_uid(&"bed"), 0, "player deleted it; keys prevent a respawn")
	assert_eq(rig.count(WorldEvent.Kind.SPAWNED), 2, "only the two new seeds")
	assert_eq(rig.get_e(rig.seeded_uid(&"rug")).pos, Vector2(5, 6))
	assert_eq(rig.get_e(rig.seeded_uid(&"book_on_table")).parent_uid, rig.seeded_uid(&"table"), "attached to the existing seeded parent")
	assert_true(rig.state.seeded.has(&"t:den/rug"))
	assert_healthy(rig)


func test_seeds_do_not_collide_across_rooms() -> void:
	var rig := WorldRig.new()
	rig.commands.set_active_room(WorldRig.DEN)
	rig.commands.set_active_room(WorldRig.ATTIC)
	assert_eq(_count_seeded(rig, &"table", &"t:table"), 2, "same seed id in two rooms, one entity each")
	assert_eq(rig.get_e(rig.seeded_uid(&"table", WorldRig.ATTIC)).pos, Vector2(300, 900))
	assert_eq(rig.state.active_room, WorldRig.ATTIC)


func test_set_active_room_rejects_unknown_rooms() -> void:
	var rig := WorldRig.new()
	var before: String = rig.mark()
	rig.commands.set_active_room(&"t:nowhere")
	assert_rejection_event(rig, before, &"unknown_room", "set_active_room")
	before = rig.mark()
	rig.commands.reset_room(&"t:nowhere")
	assert_rejection_event(rig, before, &"unknown_room", "reset_room")


func test_a_seed_with_an_unknown_def_is_rejected_and_retried_later() -> void:
	var rig := WorldRig.new()
	var bad: EntitySeed = EntitySeed.new()
	bad.seed_id = &"ghost"
	bad.def = &"t:not_there_yet"
	rig.attic.seeds.append(bad)
	rig.commands.set_active_room(WorldRig.ATTIC)
	assert_eq(rig.count(WorldEvent.Kind.REJECTED), 1)
	assert_false(rig.state.seeded.has(&"t:attic/ghost"), "not recorded, so a content update can still spawn it")
	assert_eq(rig.state.seeded.size(), 2)


func test_reset_room_respawns_seeds_and_leaves_visitors_alone() -> void:
	var rig := WorldRig.new()
	rig.commands.set_active_room(WorldRig.DEN)
	rig.commands.set_active_room(WorldRig.ATTIC)
	var old_table: int = rig.seeded_uid(&"table")
	rig.commands.move(old_table, Vector2(1, 1))
	rig.commands.despawn(rig.seeded_uid(&"ball_on_table"))
	var visitor: int = rig.spawn("t:book", Vector2(7, 7), WorldRig.DEN)
	var on_table: int = rig.spawn("t:ball", Vector2.ZERO, WorldRig.DEN)
	rig.commands.attach(on_table, old_table, &"surface", Vector2(60, -200))
	var attic_visitor: int = rig.spawn("t:book", Vector2(3, 3), WorldRig.ATTIC)
	var attic_table: int = rig.seeded_uid(&"table", WorldRig.ATTIC)
	rig.events.clear()
	rig.commands.reset_room(WorldRig.DEN)
	assert_null(rig.get_e(old_table), "seeded entities are replaced")
	var table: EntityState = rig.get_e(rig.seeded_uid(&"table"))
	assert_eq(table.pos, Vector2(400, 1000))
	assert_not_null(rig.get_e(rig.seeded_uid(&"ball_on_table")), "the deleted seed is back")
	assert_eq(rig.get_e(visitor).pos, Vector2(7, 7), "visitor untouched")
	assert_eq(rig.get_e(on_table).parent_uid, 0, "a visitor that rested on a seeded table falls to the floor")
	assert_eq(rig.get_e(on_table).pos, Vector2(1, 1) + Vector2(60, -200))
	assert_not_null(rig.get_e(attic_table), "other rooms untouched")
	assert_eq(rig.get_e(attic_visitor).pos, Vector2(3, 3))
	assert_eq(rig.state.entities.size(), 13, "8 den seeds, 2 attic seeds, 3 visitors")
	assert_healthy(rig)


func test_reset_room_moves_a_seeded_entity_back_instead_of_duplicating() -> void:
	var rig := WorldRig.new()
	rig.commands.set_active_room(WorldRig.DEN)
	var lamp: int = rig.seeded_uid(&"lamp")
	rig.commands.move_to_room(lamp, WorldRig.ATTIC, Vector2(50, 50))
	rig.commands.set_state(lamp, &"off")
	rig.commands.set_flip(lamp, true)
	rig.commands.reset_room(WorldRig.DEN)
	var e: EntityState = rig.get_e(lamp)
	assert_not_null(e, "same entity, same uid")
	assert_eq([e.room_id, e.pos, e.flip], [WorldRig.DEN, Vector2(800, 1000), false])
	assert_eq(e.props["state"], "on", "props are restored from the seed")
	assert_eq(_count_seeded(rig, &"lamp", &"t:lamp"), 1)
	assert_healthy(rig)


func test_reset_room_never_duplicates_a_character() -> void:
	var rig := WorldRig.new()
	rig.commands.set_active_room(WorldRig.DEN)
	var kid: int = rig.seeded_uid(&"kid")
	var hat: int = rig.spawn("t:hat")
	rig.commands.attach(hat, kid, &"head")
	rig.commands.attach(kid, rig.seeded_uid(&"bed"), &"seat")
	rig.commands.reset_room(WorldRig.DEN)
	rig.commands.reset_room(WorldRig.DEN)
	var kids: int = 0
	for e: EntityState in rig.state.entities.values():
		if e.def_id == &"t:kid":
			kids += 1
	assert_eq(kids, 1)
	assert_eq(rig.get_e(kid).parent_uid, 0, "back at its seed position, not on the new bed")
	assert_eq(rig.get_e(kid).pos, Vector2(1500, 1000))
	assert_eq(rig.get_e(hat).parent_uid, kid, "the kid keeps the hat it wears")
	assert_healthy(rig)


func test_reset_room_recalls_a_kid_who_wandered_into_another_room() -> void:
	var rig := WorldRig.new()
	rig.commands.set_active_room(WorldRig.DEN)
	var kid: int = rig.seeded_uid(&"kid")
	rig.commands.move_to_room(kid, WorldRig.ATTIC, Vector2(10, 10))
	rig.commands.reset_room(WorldRig.DEN)
	assert_eq(rig.get_e(kid).room_id, WorldRig.DEN)
	assert_eq(_count_seeded(rig, &"kid", &"t:kid"), 1)


func test_set_active_room_on_the_shipped_placeholder_room() -> void:
	var registry := ContentRegistry.new()
	registry.load_index(load("res://content/index.tres") as ContentIndex)
	var state := WorldState.new()
	var commands := WorldCommands.new(state, registry)
	var events: Array[WorldEvent] = []
	var log := WorldRig.EventLog.new(events)
	commands.event.connect(log.record)
	commands.set_active_room(&"core:placeholder_room")
	var room: RoomDef = registry.get_room(&"core:placeholder_room")
	assert_eq(state.entities.size(), room.seeds.size())
	assert_eq(state.seeded.size(), room.seeds.size())
	var rejected: int = 0
	for e: WorldEvent in events:
		if e.kind == WorldEvent.Kind.REJECTED:
			rejected += 1
	assert_eq(rejected, 0, "every shipped seed places cleanly")
	var ball_parent: int = 0
	for e: EntityState in state.entities.values():
		if e.seed_id == &"ball_on_table":
			ball_parent = e.parent_uid
	assert_eq(state.get_entity(ball_parent).def_id, &"core:table")
	var problems: PackedStringArray = WorldInvariants.check(state, registry)
	assert_eq(problems.size(), 0, "; ".join(problems))


func test_reset_room_reports_a_seed_that_cannot_be_seated_and_rolls_it_back() -> void:
	var rig := WorldRig.new()
	rig.commands.set_active_room(WorldRig.DEN)
	var chest: int = rig.seeded_uid(&"chest")
	rig.commands.despawn(rig.seeded_uid(&"block_in_chest"))
	rig.commands.attach(rig.spawn("t:book"), chest, &"contents")
	rig.commands.attach(rig.spawn("t:ball"), chest, &"contents")
	rig.commands.move_to_room(chest, WorldRig.ATTIC, Vector2.ZERO)
	rig.events.clear()
	rig.commands.reset_room(WorldRig.DEN)
	assert_eq(rig.get_e(chest).room_id, WorldRig.DEN, "the chest is recalled with its visitors")
	assert_eq(rig.state.children_of(chest, &"contents").size(), 2, "visitors are never evicted")
	assert_eq(rig.seeded_uid(&"block_in_chest"), 0, "the seed that does not fit is rolled back")
	assert_eq(rig.last(WorldEvent.Kind.REJECTED).data["reason"], &"capacity")
	assert_healthy(rig)


func test_reset_room_never_touches_another_rooms_seeds_that_were_carried_in() -> void:
	var rig := WorldRig.new()
	rig.commands.set_active_room(WorldRig.DEN)
	rig.commands.set_active_room(WorldRig.ATTIC)
	var den_table: int = rig.seeded_uid(&"table", WorldRig.DEN)
	var attic_table: int = rig.seeded_uid(&"table", WorldRig.ATTIC)
	assert_eq(rig.get_e(attic_table).seed_room, WorldRig.ATTIC)
	assert_true(rig.commands.move_to_room(attic_table, WorldRig.DEN, Vector2(77, 88)).ok)
	rig.commands.reset_room(WorldRig.DEN)
	assert_null(rig.get_e(den_table), "the den's own table was replaced")
	assert_eq(rig.get_e(attic_table).pos, Vector2(77, 88), "the carried attic table is a visitor in the den")
	assert_eq(rig.get_e(attic_table).room_id, WorldRig.DEN)
	assert_eq(_count_seeded(rig, &"table", &"t:table"), 2)
	rig.commands.reset_room(WorldRig.ATTIC)
	assert_eq(rig.get_e(attic_table).room_id, WorldRig.ATTIC, "recalled, same uid")
	assert_eq(rig.get_e(attic_table).pos, Vector2(300, 900))
	assert_not_null(rig.get_e(rig.seeded_uid(&"table", WorldRig.DEN)), "the den's table survives the attic reset")
	assert_eq(_count_seeded(rig, &"table", &"t:table"), 2, "nothing duplicated, nothing destroyed")
	assert_healthy(rig)
