extends TestCase
## T26: the schema 1 -> 2 position rules (RoomLayoutMigration, RoomLayoutTables) on raw dictionaries, and the
## tables' agreement with the shipped rooms.

const ROOMS: Array[StringName] = [&"core:bedroom", &"core:garden"]

var _registry: ContentRegistry


func _reg() -> ContentRegistry:
	if _registry == null:
		_registry = ContentRegistry.new()
		_registry.load_index(load("res://content/index.tres") as ContentIndex)
	return _registry


func _row(room: StringName, pos: Vector2, seed_id: StringName = &"", parent: int = 0) -> Dictionary:
	return {"uid": 1, "def": "core:ball", "seed": String(seed_id), "seed_room": String(room) if seed_id != &"" else "", "room": String(room),
			"parent": parent, "slot": "surface" if parent != 0 else "", "pos": [pos.x, pos.y], "z": 0, "flip": false, "props": {}}


func _migrated(row: Dictionary) -> Vector2:
	var d: Dictionary = RoomLayoutMigration.apply({"entities": [row]})
	var p: Array = (d["entities"] as Array)[0]["pos"]
	return Vector2(float(p[0]), float(p[1]))


func test_new_table_matches_the_shipped_seeds() -> void:
	for room: StringName in ROOMS:
		var by_id: Dictionary = {}
		for s: EntitySeed in _reg().get_room(room).seeds:
			if s.parent_seed == &"":
				by_id[s.seed_id] = s.pos
		assert_eq((RoomLayoutTables.NEW[room] as Dictionary).size(), by_id.size(), "%s: same top-level seeds" % room)
		for seed_id: StringName in RoomLayoutTables.NEW[room]:
			assert_eq(by_id.get(seed_id), RoomLayoutTables.NEW[room][seed_id], "%s/%s default position" % [room, seed_id])


func test_every_old_seed_still_exists_in_the_new_room() -> void:
	for room: StringName in ROOMS:
		for seed_id: StringName in RoomLayoutTables.OLD[room]:
			assert_true((RoomLayoutTables.NEW[room] as Dictionary).has(seed_id), "%s/%s keeps its seed id" % [room, seed_id])


func test_old_defaults_move_to_the_new_defaults() -> void:
	for room: StringName in ROOMS:
		for seed_id: StringName in RoomLayoutTables.OLD[room]:
			var got: Vector2 = _migrated(_row(room, RoomLayoutTables.OLD[room][seed_id], seed_id))
			assert_eq(got, RoomLayoutTables.NEW[room][seed_id], "%s/%s" % [room, seed_id])


func test_a_nudged_seed_is_a_player_placement_not_a_default() -> void:
	var old: Vector2 = RoomLayoutTables.OLD[&"core:bedroom"][&"bed"]
	var got: Vector2 = _migrated(_row(&"core:bedroom", old + Vector2(30, 0), &"bed"))
	assert_ne(got, RoomLayoutTables.NEW[&"core:bedroom"][&"bed"], "moved, so remapped rather than reset")
	assert_true(got.x > old.x, "and still inside the new, larger room")


func test_default_position_in_another_room_is_remapped() -> void:
	var row: Dictionary = _row(&"core:garden", RoomLayoutTables.OLD[&"core:bedroom"][&"ball"], &"ball")
	row["seed_room"] = "core:bedroom"
	var got: Vector2 = _migrated(row)
	assert_eq(got, RoomLayoutMigration.remap_position(&"core:garden", RoomLayoutTables.OLD[&"core:bedroom"][&"ball"]))


func test_children_are_not_touched() -> void:
	var row: Dictionary = _row(&"core:bedroom", Vector2(130, -237), &"car", 4)
	assert_eq(_migrated(row), Vector2(130, -237), "relative data of a child stays")


func test_anchors_are_strictly_increasing() -> void:
	for room: StringName in ROOMS:
		var list: Array = RoomLayoutTables.ANCHORS[room]
		for i: int in range(1, list.size()):
			assert_true((list[i] as Vector2).x > (list[i - 1] as Vector2).x and (list[i] as Vector2).y > (list[i - 1] as Vector2).y, "%s anchor %d" % [room, i])
		assert_eq((list[0] as Vector2), Vector2.ZERO)


func test_remap_is_in_bounds_and_clear_of_furniture_for_every_old_x() -> void:
	for room: StringName in ROOMS:
		for y: float in [940.0, 1060.0, 1100.0, 1200.0, 1250.0, 1400.0]:
			var x: float = -200.0
			while x <= 2800.0:
				var got: Vector2 = RoomLayoutMigration.remap_position(room, Vector2(x, y))
				assert_eq(got.y, y, "y is kept")
				assert_true(got.x >= RoomLayoutTables.EDGE_MARGIN and got.x <= RoomLayoutTables.NEW_WIDTH - RoomLayoutTables.EDGE_MARGIN, "%s x=%s inside the room" % [room, x])
				assert_eq(RoomLayoutMigration._blocking(room, got.x, got.y), -1, "%s (%s, %s) is not inside furniture" % [room, x, y])
				x += 20.0


func test_remap_keeps_relative_order_where_nothing_blocks() -> void:
	var a: Vector2 = RoomLayoutMigration.remap_position(&"core:bedroom", Vector2(300, 1300))
	var b: Vector2 = RoomLayoutMigration.remap_position(&"core:bedroom", Vector2(1500, 1300))
	var c: Vector2 = RoomLayoutMigration.remap_position(&"core:bedroom", Vector2(2300, 1300))
	assert_true(a.x < b.x and b.x < c.x)


func test_malformed_rows_are_left_alone_and_nothing_throws() -> void:
	var junk: Array = ["text", 5, null, {"pos": "x"}, {"pos": [1]}, {"pos": ["a", 2], "room": "core:garden"}, {"room": "core:garden"},
			{"room": "core:garden", "pos": [1.0e400, 2.0], "parent": 0}, {"room": "core:garden", "pos": [10, 10], "parent": "z"}, {"room": 7, "pos": [1, 2]}]
	var d: Dictionary = RoomLayoutMigration.apply({"entities": junk.duplicate(true)})
	for i: int in 8:
		assert_eq(str((d["entities"] as Array)[i]), str(junk[i]), "row %d untouched" % i)
	assert_eq(RoomLayoutMigration.apply({"entities": "nope"})["room_layout"], 2)
	assert_eq(RoomLayoutMigration.apply({})["room_layout"], 2)


func test_the_marker_makes_a_second_run_a_no_op() -> void:
	var d: Dictionary = {"entities": [_row(&"core:garden", Vector2(1240, 1250), &"plot_a")]}
	RoomLayoutMigration.apply(d)
	var once: String = JSON.stringify(d)
	RoomLayoutMigration.apply(d)
	assert_eq(JSON.stringify(d), once)
