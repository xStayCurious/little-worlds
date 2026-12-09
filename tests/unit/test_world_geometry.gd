extends WorldTestCase
## RoomGeometry: transforms, flip, nesting, filtering, and the surface lookup the drop resolver uses.


func _find(list: Array[Surface], owner: int) -> Array[Surface]:
	var out: Array[Surface] = []
	for s: Surface in list:
		if s.owner_uid == owner:
			out.append(s)
	return out


func test_room_level_surfaces_have_owner_zero() -> void:
	var rig := WorldRig.new()
	rig.den.surfaces = PackedVector2Array([Vector2(100, 700), Vector2(500, 700)])
	var list: Array[Surface] = RoomGeometry.surfaces(rig.state, rig.registry, WorldRig.DEN)
	assert_eq(list.size(), 1)
	assert_eq([list[0].owner_uid, list[0].a, list[0].b], [0, Vector2(100, 700), Vector2(500, 700)])
	assert_eq(RoomGeometry.surfaces(rig.state, rig.registry, &"t:unknown_room").size(), 0)


func test_entity_segments_are_moved_into_room_space() -> void:
	var rig := WorldRig.new()
	var table: int = rig.spawn("t:table", Vector2(400, 1000))
	var list: Array[Surface] = _find(RoomGeometry.surfaces(rig.state, rig.registry, WorldRig.DEN), table)
	assert_eq(list.size(), 2)
	assert_eq([list[0].a, list[0].b], [Vector2(280, 800), Vector2(380, 800)])
	assert_eq([list[1].a, list[1].b], [Vector2(420, 800), Vector2(520, 800)])
	rig.commands.move(table, Vector2(0, 0))
	list = _find(RoomGeometry.surfaces(rig.state, rig.registry, WorldRig.DEN), table)
	assert_eq(list[0].a, Vector2(-120, -200), "moving the entity moves its surfaces")


func test_flip_mirrors_segments_and_keeps_a_before_b() -> void:
	var rig := WorldRig.new()
	var table: int = rig.spawn("t:table", Vector2(400, 1000))
	rig.commands.set_flip(table, true)
	var list: Array[Surface] = _find(RoomGeometry.surfaces(rig.state, rig.registry, WorldRig.DEN), table)
	assert_eq([list[0].a, list[0].b], [Vector2(420, 800), Vector2(520, 800)], "segment order follows the def, each mirrored")
	assert_eq([list[1].a, list[1].b], [Vector2(280, 800), Vector2(380, 800)])
	var shelf: int = rig.spawn("t:shelf", Vector2(1000, 500))
	rig.commands.attach(rig.spawn("t:ball"), shelf, &"surface", Vector2(0, -80))
	rig.commands.set_flip(shelf, true)
	var s: Surface = _find(RoomGeometry.surfaces(rig.state, rig.registry, WorldRig.DEN), shelf)[0]
	assert_true(s.a.x <= s.b.x)
	assert_eq([s.a, s.b], [Vector2(940, 420), Vector2(1060, 420)])


func test_asymmetric_flip_mirrors_about_the_pivot() -> void:
	var rig := WorldRig.new()
	var bed: int = rig.spawn("t:bed", Vector2(1000, 800))
	var cap: SurfaceCap = rig.registry.get_cap(rig.registry.get_def(&"t:bed"), SurfaceCap) as SurfaceCap
	cap.segments = PackedVector2Array([Vector2(-100, -50), Vector2(40, -50)])
	rig.commands.set_flip(bed, true)
	var s: Surface = _find(RoomGeometry.surfaces(rig.state, rig.registry, WorldRig.DEN), bed)[0]
	assert_eq([s.a, s.b], [Vector2(960, 750), Vector2(1100, 750)])


func test_nested_surfaces_follow_their_ancestors() -> void:
	var rig := WorldRig.new()
	var table: int = rig.spawn("t:table", Vector2(400, 1000))
	var shelf: int = rig.spawn("t:shelf")
	var ball: int = rig.spawn("t:ball")
	assert_true(rig.commands.attach(shelf, table, &"surface", Vector2(60, -200)).ok)
	assert_true(rig.commands.attach(ball, shelf, &"surface", Vector2(0, -80)).ok)
	var list: Array[Surface] = RoomGeometry.surfaces(rig.state, rig.registry, WorldRig.DEN)
	var on_shelf: Surface = _find(list, shelf)[0]
	assert_eq([on_shelf.a, on_shelf.b], [Vector2(400, 720), Vector2(520, 720)], "table (400,1000) + (60,-200) + (-60,-80)")
	rig.commands.move(table, Vector2(500, 900))
	on_shelf = _find(RoomGeometry.surfaces(rig.state, rig.registry, WorldRig.DEN), shelf)[0]
	assert_eq(on_shelf.a, Vector2(500, 620), "the shelf's surface travelled with the table")
	assert_eq(RoomGeometry.room_position(rig.state, ball), Vector2(560, 620), "so did the ball")
	rig.commands.set_flip(table, true)
	assert_eq(RoomGeometry.room_position(rig.state, shelf), Vector2(440, 700), "a flipped parent mirrors its child's offset")
	assert_eq(RoomGeometry.room_position(rig.state, ball), Vector2(440, 620))


func test_only_top_level_and_surface_chains_contribute() -> void:
	var rig := WorldRig.new()
	var chest: int = rig.spawn("t:chest")
	var bag: int = rig.spawn("t:bag")
	rig.commands.attach(bag, chest, &"contents")
	var elsewhere: int = rig.spawn("t:table", Vector2.ZERO, WorldRig.ATTIC)
	var ghost := EntityState.new()
	ghost.uid = rig.state.next_uid
	rig.state.next_uid += 1
	ghost.def_id = &"t:gone"
	ghost.room_id = WorldRig.DEN
	rig.state.entities[ghost.uid] = ghost
	var list: Array[Surface] = RoomGeometry.surfaces(rig.state, rig.registry, WorldRig.DEN)
	assert_eq(list.size(), 0, "no surfaces: chest has none, bag is in contents, other room and orphan are skipped")
	assert_eq(_find(RoomGeometry.surfaces(rig.state, rig.registry, WorldRig.ATTIC), elsewhere).size(), 2)


func test_surface_below_picks_the_nearest_within_tolerance() -> void:
	var list: Array[Surface] = [Surface.make(1, Vector2(0, 500), Vector2(200, 500)), Surface.make(2, Vector2(0, 800), Vector2(200, 800)), Surface.make(0, Vector2(300, 600), Vector2(400, 600))]
	assert_eq(RoomGeometry.surface_below(list, Vector2(100, 400), 48.0).owner_uid, 1, "falls onto the first surface below")
	assert_eq(RoomGeometry.surface_below(list, Vector2(100, 520), 48.0).owner_uid, 1, "20 px under the top still lands on it")
	assert_eq(RoomGeometry.surface_below(list, Vector2(100, 548), 48.0).owner_uid, 1, "exactly at the tolerance")
	assert_eq(RoomGeometry.surface_below(list, Vector2(100, 549), 48.0).owner_uid, 2, "past the tolerance it goes on to the next one")
	assert_null(RoomGeometry.surface_below(list, Vector2(100, 900), 48.0), "nothing below")
	assert_null(RoomGeometry.surface_below(list, Vector2(250, 100), 48.0), "outside every span")
	assert_eq(RoomGeometry.surface_below(list, Vector2(0, 400), 0.0).owner_uid, 1, "span ends are inclusive")


func test_surface_below_ignores_excluded_owners_but_not_the_room() -> void:
	var list: Array[Surface] = [Surface.make(1, Vector2(0, 500), Vector2(200, 500)), Surface.make(0, Vector2(0, 900), Vector2(200, 900))]
	var skipped: Surface = RoomGeometry.surface_below(list, Vector2(100, 400), 48.0, PackedInt64Array([1]))
	assert_eq(skipped.owner_uid, 0)
	assert_eq(skipped.a.y, 900.0)


func test_surface_below_pins_the_documented_choice() -> void:
	var list: Array[Surface] = [Surface.make(1, Vector2(0, 500), Vector2(200, 500)), Surface.make(2, Vector2(0, 530), Vector2(200, 530)), Surface.make(3, Vector2(0, 800), Vector2(200, 800))]
	assert_eq(RoomGeometry.surface_below(list, Vector2(100, 540), 48.0).owner_uid, 1, "two surfaces within tolerance: the topmost wins")
	assert_eq(RoomGeometry.surface_below(list, Vector2(100, 548), 48.0).owner_uid, 1, "48 px under the top still hits")
	assert_eq(RoomGeometry.surface_below(list, Vector2(100, 549), 48.0).owner_uid, 2, "49 px under misses it and takes the next")
	assert_eq(RoomGeometry.surface_below(list, Vector2(100, 579), 48.0).owner_uid, 3, "past both")
	var carried: Array[Surface] = [Surface.make(7, Vector2(0, 500), Vector2(200, 500)), Surface.make(8, Vector2(0, 700), Vector2(200, 700))]
	assert_eq(RoomGeometry.surface_below(carried, Vector2(100, 400), 48.0, PackedInt64Array([7])).owner_uid, 8, "excluded must list every uid of the dragged subtree")
	assert_eq(RoomGeometry.surface_below(carried, Vector2(100, 400), 48.0).owner_uid, 7, "a subtree member left out would be hit")

