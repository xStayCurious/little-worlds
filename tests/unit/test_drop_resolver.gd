extends TestCase

const DEN: StringName = WorldRig.DEN


func test_floor_and_room_owned_segment_keep_clamped_pivot_x() -> void:
	var rig: ViewRig = ViewRig.mount(self, DEN, false)
	var uid: int = rig.world.spawn("t:ball", Vector2(600, 1000))
	var resolver := DropResolver.new()
	var rect: Rect2 = rig.view.camera_visible_rect()
	var outside: Vector2 = Vector2(rect.end.x + 200.0, 700.0)
	var target: DropTarget = resolver.resolve(uid, outside, rig.view, PackedInt64Array())
	_expect(target, DropTarget.Kind.FLOOR, 0, Vector2(rect.end.x, rig.world.den.floor_y))
	rig.world.den.surfaces = PackedVector2Array([Vector2(500, 800), Vector2(700, 800)])
	target = resolver.resolve(uid, Vector2(600, 790), rig.view, PackedInt64Array())
	_expect(target, DropTarget.Kind.FLOOR, 0, Vector2(600, 800))
	target = resolver.resolve(uid, Vector2(600, 1000), rig.view, PackedInt64Array())
	_expect(target, DropTarget.Kind.FLOOR, 0, Vector2(600, rig.world.den.floor_y))


func test_surface_tolerance_ranges_and_flipped_offsets() -> void:
	var rig: ViewRig = ViewRig.mount(self, DEN, false)
	var item: int = rig.world.spawn("t:ball", Vector2(600, 1000))
	var shelf: int = rig.world.spawn("t:shelf", Vector2(900, 980))
	var table: int = rig.world.spawn("t:table", Vector2(1500, 1100))
	var resolver := DropResolver.new()
	var cases: Array[Array] = [
		[Vector2(930, 890), DropTarget.Kind.SURFACE, shelf, Vector2(30, -80)],
		[Vector2(930, 910), DropTarget.Kind.SURFACE, shelf, Vector2(30, -80)],
		[Vector2(930, 948), DropTarget.Kind.SURFACE, shelf, Vector2(30, -80)],
		[Vector2(930, 949), DropTarget.Kind.FLOOR, 0, Vector2(930, rig.world.den.floor_y)],
		[Vector2(960, 600), DropTarget.Kind.SURFACE, shelf, Vector2(60, -80)],
		[Vector2(961, 600), DropTarget.Kind.FLOOR, 0, Vector2(961, rig.world.den.floor_y)],
		[Vector2(1500, 800), DropTarget.Kind.FLOOR, 0, Vector2(1500, rig.world.den.floor_y)],
		[Vector2(1560, 850), DropTarget.Kind.SURFACE, table, Vector2(60, -200)],
	]
	for entry: Array in cases:
		var target: DropTarget = resolver.resolve(item, entry[0], rig.view, PackedInt64Array())
		_expect(target, entry[1], entry[2], entry[3])
	rig.world.commands.set_flip(shelf, true)
	_expect(resolver.resolve(item, Vector2(930, 910), rig.view, PackedInt64Array()), DropTarget.Kind.SURFACE, shelf, Vector2(-30, -80))


func test_visual_order_wins_over_surface_height_and_type_priority() -> void:
	var rig: ViewRig = ViewRig.mount(self, DEN, false)
	var item: int = rig.world.spawn("t:ball", Vector2(600, 1000))
	var high_surface: int = rig.world.spawn("t:shelf", Vector2(900, 900))
	var low_surface: int = rig.world.spawn("t:shelf", Vector2(900, 1030))
	var chest: int = rig.world.spawn("t:chest", Vector2(900, 955))
	var resolver := DropResolver.new()
	var point := Vector2(900, 930)
	assert_eq(resolver.resolve(item, point, rig.view, PackedInt64Array()).parent_uid, chest)
	rig.world.commands.bring_to_front(low_surface)
	assert_eq(resolver.resolve(item, point, rig.view, PackedInt64Array()).parent_uid, low_surface)
	var overlap := Vector2(900, 815)
	assert_eq(resolver.resolve(item, overlap, rig.view, PackedInt64Array()).parent_uid, low_surface)
	rig.world.commands.bring_to_front(high_surface)
	assert_eq(resolver.resolve(item, overlap, rig.view, PackedInt64Array()).parent_uid, high_surface)


func test_eligible_container_behind_ineligible_character_and_capacity_fallback() -> void:
	var rig: ViewRig = ViewRig.mount(self, DEN, false)
	var ball: int = rig.world.spawn("t:ball", Vector2(600, 1000))
	var chest: int = rig.world.spawn("t:chest", Vector2(900, 1000))
	var kid: int = rig.world.spawn("t:kid", Vector2(900, 1000))
	var grab := Vector2(900, 980)
	var resolver := DropResolver.new()
	assert_eq(rig.view.uids_bottom_to_top().back(), kid)
	var target: DropTarget = resolver.resolve(ball, grab, rig.view, PackedInt64Array())
	_expect(target, DropTarget.Kind.CONTAINER, chest, Vector2.ZERO)
	assert_true(resolver.apply(ball, target).ok)
	assert_eq(rig.world.get_e(ball).slot, &"contents")
	var second: int = rig.world.spawn("t:block", Vector2(700, 1000))
	assert_true(rig.world.commands.attach(second, chest, &"contents").ok)
	var third: int = rig.world.spawn("t:book", Vector2(800, 1000))
	_expect(resolver.resolve(third, grab, rig.view, PackedInt64Array()), DropTarget.Kind.FLOOR, 0, Vector2(grab.x, rig.world.den.floor_y))
	_expect(resolver.resolve(ball, grab, rig.view, PackedInt64Array()), DropTarget.Kind.CONTAINER, chest, Vector2.ZERO)
	_expect(resolver.resolve(kid, grab, rig.view, PackedInt64Array()), DropTarget.Kind.FLOOR, 0, Vector2(grab.x, rig.world.den.floor_y))


func test_tag_rules_and_excluded_container_are_skipped() -> void:
	var rig: ViewRig = ViewRig.mount(self, DEN, false)
	var ball: int = rig.world.spawn("t:ball", Vector2(600, 1000))
	var book: int = rig.world.spawn("t:book", Vector2(700, 1000))
	var bag: int = rig.world.spawn("t:bag", Vector2(900, 1000))
	var point := Vector2(900, 985)
	var resolver := DropResolver.new()
	assert_eq(resolver.resolve(ball, point, rig.view, PackedInt64Array()).parent_uid, bag)
	assert_eq(resolver.resolve(book, point, rig.view, PackedInt64Array()).kind, DropTarget.Kind.FLOOR)
	assert_eq(resolver.resolve(ball, point, rig.view, PackedInt64Array([bag])).kind, DropTarget.Kind.FLOOR)


func test_hat_over_a_seated_character_head_vs_feet() -> void:
	var rig: ViewRig = ViewRig.mount(self, DEN, false)
	var hat: int = rig.world.spawn("t:hat", Vector2(700, 1000))
	var bed: int = rig.world.spawn("t:bed", Vector2(900, 1000))
	var kid: int = rig.world.spawn("t:kid", Vector2(650, 1000))
	assert_true(rig.world.commands.attach(kid, bed, &"seat").ok)
	# T10 will supply the rendered character and its socket bounds.
	var seated: EntityView = rig.view.view_for(kid)
	seated.show()
	var resolver := DropResolver.new()
	resolver.socket_region = _character_socket.bind(kid)
	var head: DropTarget = resolver.resolve(hat, Vector2(900, 890), rig.view, PackedInt64Array())
	assert_eq(head.kind, DropTarget.Kind.WEAR)
	assert_eq(head.parent_uid, kid)
	assert_eq(head.slot, &"head")
	assert_true(resolver.apply(hat, head).ok)
	var feet: DropTarget = resolver.resolve(hat, Vector2(900, 965), rig.view, PackedInt64Array())
	_expect(feet, DropTarget.Kind.SURFACE, bed, Vector2(0, -50))


func test_hold_socket_swaps_to_a_surface_and_respects_other_fingers() -> void:
	var rig: ViewRig = ViewRig.mount(self, DEN, false)
	var first: int = rig.world.spawn("t:ball", Vector2(700, 1000))
	var second: int = rig.world.spawn("t:block", Vector2(740, 1000))
	var kid: int = rig.world.spawn("t:kid", Vector2(900, 1000))
	rig.world.spawn("t:shelf", Vector2(900, 1080))
	assert_true(rig.world.commands.attach(first, kid, &"hand").ok)
	rig.world.commands.bring_to_front(kid)
	var point := Vector2(925, 940)
	var resolver := DropResolver.new()
	resolver.socket_region = _character_socket.bind(kid)
	assert_ne(resolver.resolve(second, point, rig.view, PackedInt64Array([first])).kind, DropTarget.Kind.HOLD)
	var target: DropTarget = resolver.resolve(second, point, rig.view, PackedInt64Array())
	assert_eq(target.kind, DropTarget.Kind.HOLD)
	var result: Result = resolver.apply(second, target)
	assert_true(result.ok)
	assert_eq(result.displaced, [first] as Array[int])
	assert_eq(rig.world.get_e(first).slot, &"surface")
	assert_eq(rig.world.get_e(second).slot, &"hand")


func test_anchor_uses_nearest_eligible_point() -> void:
	var rig: ViewRig = ViewRig.mount(self, DEN, false)
	var kid: int = rig.world.spawn("t:kid", Vector2(700, 1000))
	var other: int = rig.world.spawn("t:kid2", Vector2(740, 1000))
	var bed: int = rig.world.spawn("t:bed", Vector2(900, 1000))
	var resolver := DropResolver.new()
	var plan: DropTarget = resolver.resolve(kid, Vector2(920, 960), rig.view, PackedInt64Array())
	assert_eq(plan.kind, DropTarget.Kind.ANCHOR)
	assert_eq(plan.parent_uid, bed)
	assert_true(resolver.apply(kid, plan).ok)
	var next: DropTarget = resolver.resolve(other, Vector2(920, 960), rig.view, PackedInt64Array())
	assert_true(next.kind != DropTarget.Kind.ANCHOR or next.slot != plan.slot)


func test_drop_surface_child_back_on_parent_and_ignore_own_subtree() -> void:
	var rig: ViewRig = ViewRig.mount(self, DEN, false)
	var shelf: int = rig.world.spawn("t:shelf", Vector2(900, 980))
	var child: int = rig.world.spawn("t:shelf", Vector2(700, 1000))
	assert_true(rig.world.commands.attach(child, shelf, &"surface", Vector2(5, -80)).ok)
	var resolver := DropResolver.new()
	var plan: DropTarget = resolver.resolve(child, Vector2(920, 865), rig.view, PackedInt64Array([child]))
	_expect(plan, DropTarget.Kind.SURFACE, shelf, Vector2(20, -80))
	assert_true(resolver.apply(child, plan).ok)
	assert_eq(rig.world.get_e(child).parent_uid, shelf)
	plan = resolver.resolve(shelf, Vector2(920, 800), rig.view, PackedInt64Array())
	assert_eq(plan.kind, DropTarget.Kind.FLOOR)


func test_invalidated_target_keeps_original_slot_and_position() -> void:
	var rig: ViewRig = ViewRig.mount(self, DEN, false)
	var ball: int = rig.world.spawn("t:ball", Vector2(700, 1000))
	var chest: int = rig.world.spawn("t:chest", Vector2(900, 1000))
	var resolver := DropResolver.new()
	var plan: DropTarget = resolver.resolve(ball, Vector2(900, 980), rig.view, PackedInt64Array())
	assert_eq(plan.kind, DropTarget.Kind.CONTAINER)
	rig.world.commands.despawn(chest)
	var before: String = rig.world.mark()
	var result: Result = resolver.apply(ball, plan)
	assert_false(result.ok)
	assert_eq(result.reason, &"unknown_entity")
	assert_eq(rig.world.state.fingerprint(), before)
	assert_null(resolver.resolve(ball, Vector2(NAN, 0), rig.view, PackedInt64Array()))


func _character_socket(uid: int, slot: StringName, character: int) -> Rect2:
	if uid != character:
		return Rect2()
	match slot:
		&"head":
			return Rect2(875, 870, 50, 45)
		&"hand":
			return Rect2(910, 920, 40, 40)
	return Rect2()


func _expect(target: DropTarget, kind: DropTarget.Kind, parent_uid: int, pos: Vector2) -> void:
	assert_not_null(target)
	if target != null:
		assert_eq(target.kind, kind, str(pos))
		assert_eq(target.parent_uid, parent_uid, str(pos))
		assert_eq(target.land_pos, pos)
