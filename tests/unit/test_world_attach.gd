extends WorldTestCase
## attach and detach: every placement rule, every rejection reason, swaps and subtree carry.


func test_surface_attach_stores_offset_and_emits() -> void:
	var rig := WorldRig.new()
	var table: int = rig.spawn("t:table")
	var ball: int = rig.spawn("t:ball")
	rig.events.clear()
	var r: Result = rig.commands.attach(ball, table, &"surface", Vector2(-60, -200))
	assert_true(r.ok)
	var e: EntityState = rig.get_e(ball)
	assert_eq([e.parent_uid, e.slot, e.pos], [table, &"surface", Vector2(-60, -200)])
	var ev: WorldEvent = rig.last(WorldEvent.Kind.ATTACHED)
	assert_eq(ev.uid, ball)
	assert_eq([ev.data["from_parent"], ev.data["to_parent"], ev.data["slot"]], [0, table, &"surface"])
	assert_healthy(rig)


func test_surface_span_edges_and_gap() -> void:
	var rig := WorldRig.new()
	var table: int = rig.spawn("t:table")
	var ball: int = rig.spawn("t:ball")
	assert_true(rig.commands.attach(ball, table, &"surface", Vector2(-20, -200)).ok, "segment end is inclusive")
	assert_true(rig.commands.attach(ball, table, &"surface", Vector2(120, -200)).ok)
	var before: String = rig.mark()
	assert_rejected(rig, before, rig.commands.attach(ball, table, &"surface", Vector2(0, -200)), &"span", "gap")
	before = rig.mark()
	assert_rejected(rig, before, rig.commands.attach(ball, table, &"surface", Vector2(121, -200)), &"span", "past the end")
	before = rig.mark()
	assert_rejected(rig, before, rig.commands.attach(ball, table, &"surface", Vector2(-500, -200)), &"span", "far left")


func test_surface_on_a_parent_without_surface_is_bad_slot() -> void:
	var rig := WorldRig.new()
	var chest: int = rig.spawn("t:chest")
	var ball: int = rig.spawn("t:ball")
	var before: String = rig.mark()
	assert_rejected(rig, before, rig.commands.attach(ball, chest, &"surface", Vector2.ZERO), &"bad_slot", "no SurfaceCap")


func test_contents_capacity_and_swap_into_same_container() -> void:
	var rig := WorldRig.new()
	var chest: int = rig.spawn("t:chest")
	var a: int = rig.spawn("t:ball")
	var b: int = rig.spawn("t:block")
	var c: int = rig.spawn("t:book")
	assert_true(rig.commands.attach(a, chest, &"contents").ok)
	assert_true(rig.commands.attach(b, chest, &"contents").ok)
	var before: String = rig.mark()
	assert_rejected(rig, before, rig.commands.attach(c, chest, &"contents"), &"capacity", "third item")
	assert_true(rig.commands.attach(a, chest, &"contents").ok, "re-attaching a member does not count against capacity")
	assert_eq([rig.get_e(b).z, rig.get_e(a).z], [0, 1], "re-attach moves it to the end")
	assert_healthy(rig)


func test_contents_tag_rules() -> void:
	var rig := WorldRig.new()
	var bag: int = rig.spawn("t:bag")
	var chest: int = rig.spawn("t:chest")
	var book: int = rig.spawn("t:book")
	var ball: int = rig.spawn("t:ball")
	var shelf: int = rig.spawn("t:shelf")
	var before: String = rig.mark()
	assert_rejected(rig, before, rig.commands.attach(book, bag, &"contents"), &"tag", "bag accepts toys only")
	assert_true(rig.commands.attach(ball, bag, &"contents").ok)
	before = rig.mark()
	assert_rejected(rig, before, rig.commands.attach(shelf, chest, &"contents"), &"tag", "empty accepts_tags refuses furniture")
	assert_true(rig.commands.attach(book, chest, &"contents").ok, "empty accepts_tags takes other items")


func test_contents_on_non_container_is_bad_slot() -> void:
	var rig := WorldRig.new()
	var table: int = rig.spawn("t:table")
	var ball: int = rig.spawn("t:ball")
	var before: String = rig.mark()
	assert_rejected(rig, before, rig.commands.attach(ball, table, &"contents"), &"bad_slot", "no ContainerCap")


func test_no_character_in_a_container_or_its_subtree() -> void:
	var rig := WorldRig.new()
	var chest: int = rig.spawn("t:chest")
	var bag: int = rig.spawn("t:bag")
	var tent: int = rig.spawn("t:tent")
	var kid: int = rig.spawn("t:kid")
	var before: String = rig.mark()
	assert_rejected(rig, before, rig.commands.attach(kid, chest, &"contents"), &"living", "kid in a chest")
	assert_true(rig.commands.attach(kid, tent, &"seat").ok)
	before = rig.mark()
	assert_rejected(rig, before, rig.commands.attach(tent, bag, &"contents"), &"living", "tent with a kid inside")
	assert_true(rig.commands.detach(kid, Vector2.ZERO).ok)
	assert_true(rig.commands.attach(tent, bag, &"contents").ok, "an empty tent fits")
	before = rig.mark()
	assert_rejected(rig, before, rig.commands.attach(kid, tent, &"seat"), &"living", "kid sits in a tent that is in a bag")
	assert_healthy(rig)


func test_nested_containers_work() -> void:
	var rig := WorldRig.new()
	var chest: int = rig.spawn("t:chest")
	var bag: int = rig.spawn("t:bag")
	var ball: int = rig.spawn("t:ball")
	assert_true(rig.commands.attach(bag, chest, &"contents").ok)
	assert_true(rig.commands.attach(ball, bag, &"contents").ok)
	assert_eq(rig.state.children_of(bag, &"contents").size(), 1)
	assert_healthy(rig)


func test_wear_slot_rules_and_swap_displaces_to_the_floor() -> void:
	var rig := WorldRig.new()
	var kid: int = rig.spawn("t:kid", Vector2(700, 900))
	var hat: int = rig.spawn("t:hat")
	var cap: int = rig.spawn("t:cap")
	var shirt: int = rig.spawn("t:shirt")
	var ball: int = rig.spawn("t:ball")
	assert_true(rig.commands.attach(hat, kid, &"head").ok)
	var before: String = rig.mark()
	assert_rejected(rig, before, rig.commands.attach(shirt, kid, &"head"), &"bad_slot", "shirt is not a head item")
	before = rig.mark()
	assert_rejected(rig, before, rig.commands.attach(hat, ball, &"head"), &"not_character", "ball cannot wear")
	rig.events.clear()
	var r: Result = rig.commands.attach(cap, kid, &"head")
	assert_true(r.ok)
	assert_eq(r.displaced, [hat])
	assert_eq(rig.get_e(hat).parent_uid, 0, "displaced item is on the floor")
	assert_eq(rig.get_e(hat).pos, Vector2(700, 900), "at the wearer's room position")
	assert_eq(rig.state.children_of(kid, &"head").size(), 1)
	assert_eq(rig.kinds(), [WorldEvent.Kind.DETACHED, WorldEvent.Kind.ATTACHED], "displaced leaves first")
	assert_eq(rig.last(WorldEvent.Kind.ATTACHED).data["displaced"], [hat])
	assert_healthy(rig)


func test_wearing_the_same_item_again_does_not_displace_it() -> void:
	var rig := WorldRig.new()
	var kid: int = rig.spawn("t:kid")
	var hat: int = rig.spawn("t:hat")
	rig.commands.attach(hat, kid, &"head")
	var r: Result = rig.commands.attach(hat, kid, &"head")
	assert_true(r.ok)
	assert_eq(r.displaced.size(), 0)


func test_hand_rules_and_swap() -> void:
	var rig := WorldRig.new()
	var kid: int = rig.spawn("t:kid")
	var ball: int = rig.spawn("t:ball")
	var block: int = rig.spawn("t:block")
	var table: int = rig.spawn("t:table")
	assert_true(rig.commands.attach(ball, kid, &"hand").ok)
	var r: Result = rig.commands.attach(block, kid, &"hand")
	assert_true(r.ok)
	assert_eq(r.displaced, [ball])
	assert_eq(rig.get_e(ball).parent_uid, 0)
	var before: String = rig.mark()
	assert_rejected(rig, before, rig.commands.attach(ball, table, &"hand"), &"not_character", "hand of a table")
	assert_healthy(rig)


func test_anchor_rules() -> void:
	var rig := WorldRig.new()
	var bed: int = rig.spawn("t:bed")
	var kid: int = rig.spawn("t:kid")
	var kid2: int = rig.spawn("t:kid2")
	var ball: int = rig.spawn("t:ball")
	var table: int = rig.spawn("t:table")
	assert_true(rig.commands.attach(kid, bed, &"seat").ok)
	var again: Result = rig.commands.attach(kid, bed, &"seat")
	assert_true(again.ok, "the occupant itself is not 'occupied'")
	var before: String = rig.mark()
	assert_rejected(rig, before, rig.commands.attach(kid2, bed, &"seat"), &"occupied", "second kid on the seat")
	assert_true(rig.commands.attach(kid2, bed, &"pillow").ok, "other anchor is free")
	before = rig.mark()
	assert_rejected(rig, before, rig.commands.attach(ball, bed, &"seat"), &"not_character", "only characters occupy anchors")
	before = rig.mark()
	assert_rejected(rig, before, rig.commands.attach(kid, bed, &"bogus"), &"bad_slot", "unknown anchor id")
	before = rig.mark()
	assert_rejected(rig, before, rig.commands.attach(kid, table, &"seat"), &"bad_slot", "no AnchorCap")
	before = rig.mark()
	assert_rejected(rig, before, rig.commands.attach(kid, bed, &""), &"bad_slot", "empty slot means detach")
	assert_healthy(rig)


func test_not_draggable_blocks_attach_and_detach_but_not_authored_calls() -> void:
	var rig := WorldRig.new()
	var table: int = rig.spawn("t:table")
	var lamp: int = rig.spawn("t:lamp")
	var before: String = rig.mark()
	assert_rejected(rig, before, rig.commands.attach(lamp, table, &"surface", Vector2(60, -200)), &"not_draggable", "attach")
	assert_true(rig.commands.attach_authored(lamp, table, &"surface", Vector2(60, -200)).ok)
	before = rig.mark()
	assert_rejected(rig, before, rig.commands.detach(lamp, Vector2.ZERO), &"not_draggable", "detach")
	assert_eq(rig.get_e(lamp).parent_uid, table)
	assert_true(rig.commands.detach_authored(lamp, Vector2(1, 2)).ok)
	assert_eq(rig.get_e(lamp).parent_uid, 0)
	assert_healthy(rig)


func test_cycles_are_rejected() -> void:
	var rig := WorldRig.new()
	var s1: int = rig.spawn("t:shelf")
	var s2: int = rig.spawn("t:shelf")
	var s3: int = rig.spawn("t:shelf")
	assert_true(rig.commands.attach(s2, s1, &"surface", Vector2(0, -80)).ok)
	assert_true(rig.commands.attach(s3, s2, &"surface", Vector2(0, -80)).ok)
	var before: String = rig.mark()
	assert_rejected(rig, before, rig.commands.attach(s1, s1, &"surface", Vector2(0, -80)), &"cycle", "onto itself")
	before = rig.mark()
	assert_rejected(rig, before, rig.commands.attach(s1, s2, &"surface", Vector2(0, -80)), &"cycle", "onto a child")
	before = rig.mark()
	assert_rejected(rig, before, rig.commands.attach(s1, s3, &"surface", Vector2(0, -80)), &"cycle", "onto a grandchild")


func test_unknown_def_and_unknown_entity() -> void:
	var rig := WorldRig.new()
	var ghost := EntityState.new()
	ghost.uid = rig.state.next_uid
	rig.state.next_uid += 1
	ghost.def_id = &"t:removed_from_content"
	ghost.room_id = WorldRig.DEN
	rig.state.entities[ghost.uid] = ghost
	var chest: int = rig.spawn("t:chest")
	var ball: int = rig.spawn("t:ball")
	var before: String = rig.mark()
	assert_rejected(rig, before, rig.commands.attach(ghost.uid, chest, &"contents"), &"unknown_def", "orphan child")
	before = rig.mark()
	assert_rejected(rig, before, rig.commands.attach(ball, ghost.uid, &"contents"), &"unknown_def", "orphan parent")
	before = rig.mark()
	assert_rejected(rig, before, rig.commands.attach(ball, 999, &"contents"), &"unknown_entity", "no such parent")
	before = rig.mark()
	assert_rejected(rig, before, rig.commands.attach(999, chest, &"contents"), &"unknown_entity", "no such child")
	assert_healthy(rig, "orphans are skipped by the checker")


func test_attach_into_another_room_carries_the_subtree() -> void:
	var rig := WorldRig.new()
	var bag: int = rig.spawn("t:bag")
	var ball: int = rig.spawn("t:ball")
	rig.commands.attach(ball, bag, &"contents")
	var chest: int = rig.spawn("t:chest", Vector2.ZERO, WorldRig.ATTIC)
	assert_true(rig.commands.attach(bag, chest, &"contents").ok)
	assert_eq(rig.get_e(bag).room_id, WorldRig.ATTIC)
	assert_eq(rig.get_e(ball).room_id, WorldRig.ATTIC, "descendants follow")
	assert_healthy(rig)


func test_leaving_a_parent_compacts_its_remaining_children() -> void:
	var rig := WorldRig.new()
	var chest: int = rig.spawn("t:chest")
	var bag: int = rig.spawn("t:bag")
	var a: int = rig.spawn("t:ball")
	var b: int = rig.spawn("t:block")
	rig.commands.attach(a, chest, &"contents")
	rig.commands.attach(b, chest, &"contents")
	assert_true(rig.commands.attach(a, bag, &"contents").ok)
	assert_eq(rig.get_e(b).z, 0)
	assert_eq(rig.get_e(a).z, 0)
	assert_eq(rig.last(WorldEvent.Kind.ATTACHED).data["from_parent"], chest)
	assert_healthy(rig)


func test_detached_child_resumes_top_level_z_ordering() -> void:
	var rig := WorldRig.new()
	var table: int = rig.spawn("t:table")
	var ball: int = rig.spawn("t:ball")
	var block: int = rig.spawn("t:block")
	rig.commands.attach(ball, table, &"surface", Vector2(-60, -200))
	assert_true(rig.commands.detach(ball, Vector2(5, 5)).ok)
	assert_eq(rig.get_e(ball).z, rig.get_e(block).z + 1)
	assert_healthy(rig)


func test_hand_needs_a_holdable_item_and_never_a_character() -> void:
	var rig := WorldRig.new()
	var kid: int = rig.spawn("t:kid")
	var kid2: int = rig.spawn("t:kid2")
	var book: int = rig.spawn("t:book")
	var tent: int = rig.spawn("t:tent")
	var before: String = rig.mark()
	assert_rejected(rig, before, rig.commands.attach(book, kid, &"hand"), &"bad_slot", "a book has no HoldableCap")
	assert_true(rig.commands.attach_authored(book, kid, &"hand").ok, "authored placement may skip HoldableCap")
	before = rig.mark()
	assert_rejected(rig, before, rig.commands.attach(kid2, kid, &"hand"), &"living", "holding a character")
	before = rig.mark()
	assert_rejected(rig, before, rig.commands.attach_authored(kid2, kid, &"hand"), &"living", "never skipped when authored")
	assert_true(rig.commands.attach(kid2, tent, &"seat").ok)
	before = rig.mark()
	assert_rejected(rig, before, rig.commands.attach(tent, kid, &"hand"), &"living", "holding a tent with a kid inside")
	assert_true(rig.commands.detach(kid2, Vector2.ZERO).ok)
	assert_true(rig.commands.attach(tent, kid, &"hand").ok, "an empty tent can be held")
	before = rig.mark()
	assert_rejected(rig, before, rig.commands.attach(kid2, tent, &"seat"), &"living", "sitting in a held tent")
	assert_healthy(rig)


func test_attach_across_rooms_announces_the_rewritten_subtree() -> void:
	var rig := WorldRig.new()
	var bag: int = rig.spawn("t:bag")
	var ball: int = rig.spawn("t:ball")
	rig.commands.attach(ball, bag, &"contents")
	var chest: int = rig.spawn("t:chest", Vector2.ZERO, WorldRig.ATTIC)
	rig.events.clear()
	assert_true(rig.commands.attach(bag, chest, &"contents").ok)
	assert_eq(rig.kinds(), [WorldEvent.Kind.ROOM_CHANGED, WorldEvent.Kind.ATTACHED])
	var ev: WorldEvent = rig.last(WorldEvent.Kind.ROOM_CHANGED)
	assert_eq([ev.uid, ev.data["from_room"], ev.data["to_room"], ev.data["moved"]], [bag, WorldRig.DEN, WorldRig.ATTIC, [ball]])
