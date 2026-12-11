extends SaveTestCase
## Write sequence, load order, corruption matrix and failure injection (CONTRACTS C4, D-007).

const NOW: int = 1_765_400_000


func _load(store: SaveStore) -> SaveFiles.LoadOutcome:
	return SaveFiles.load_best(store, SaveMigrations.new(), NOW)


func _rig_with(uid_count: int) -> WorldRig:
	var rig := WorldRig.new()
	for i: int in uid_count:
		rig.spawn("t:ball", Vector2(i, i))
	return rig


func _text(n: int, saved_at: int) -> String:
	return good_text(_rig_with(n), saved_at)


func _count(out: SaveFiles.LoadOutcome) -> int:
	return out.state.entities.size() if out.state != null else -1


func test_write_creates_the_primary_and_rotates_the_previous_into_bak() -> void:
	var store: SaveStore = new_store()
	assert_eq(SaveFiles.write(store, _text(1, 10)), OK)
	assert_eq(files(store), ["world.json"])
	assert_eq(SaveFiles.write(store, _text(2, 20)), OK)
	assert_eq(files(store), ["world.json", "world.json.bak"])
	assert_eq(SaveFiles.write(store, _text(3, 30)), OK)
	var out: SaveFiles.LoadOutcome = _load(store)
	assert_eq(_count(out), 3)
	assert_eq(out.source, "world.json")
	assert_eq(SaveCodec.decode(SaveCodec.parse_text(store.read_text("world.json.bak")) as Dictionary).entities.size(), 2)


func test_first_run_loads_nothing_and_quarantines_nothing() -> void:
	var store: SaveStore = new_store()
	var out: SaveFiles.LoadOutcome = _load(store)
	assert_null(out.state)
	assert_eq(out.quarantined, [])
	assert_eq(files(store), [])


func test_corrupt_primary_falls_back_to_bak_and_is_kept_aside() -> void:
	var store: SaveStore = new_store()
	put(store, "world.json", "{\"schema\": 1, \"next_")
	put(store, "world.json.bak", _text(2, 10))
	var out: SaveFiles.LoadOutcome = _load(store)
	assert_eq(_count(out), 2)
	assert_eq(out.source, "world.json.bak")
	assert_eq(with_prefix(store, "world.json.corrupt-").size(), 1)
	assert_false(store.exists("world.json"))


func test_both_corrupt_falls_back_to_a_valid_tmp() -> void:
	var store: SaveStore = new_store()
	put(store, "world.json", "")
	put(store, "world.json.bak", "not json")
	put(store, "world.json.tmp", _text(4, 10))
	var out: SaveFiles.LoadOutcome = _load(store)
	assert_eq(_count(out), 4)
	assert_eq(out.source, "world.json.tmp")
	assert_true(store.exists("world.json"), "the tmp was promoted to the primary")
	assert_false(store.exists("world.json.tmp"))
	assert_eq(with_prefix(store, "world.json.corrupt-").size(), 1)
	assert_eq(with_prefix(store, "world.json.bak.corrupt-").size(), 1)


func test_newest_valid_wins_even_when_it_is_the_tmp() -> void:
	var store: SaveStore = new_store()
	put(store, "world.json.bak", _text(1, 10))
	put(store, "world.json.tmp", _text(5, 30))
	var out: SaveFiles.LoadOutcome = _load(store)
	assert_eq(_count(out), 5, "an interrupted rotation leaves the newest data in the tmp")
	assert_eq(store.read_text("world.json"), _text(5, 30))


func test_a_valid_tmp_newer_than_a_valid_primary_completes_the_rotation() -> void:
	var store: SaveStore = new_store()
	put(store, "world.json", _text(1, 10))
	put(store, "world.json.tmp", _text(2, 20))
	var out: SaveFiles.LoadOutcome = _load(store)
	assert_eq(_count(out), 2)
	assert_eq(_count(_load(store)), 2)
	assert_eq(SaveCodec.decode(SaveCodec.parse_text(store.read_text("world.json.bak")) as Dictionary).entities.size(), 1)


func test_stale_torn_tmp_next_to_a_good_primary_is_ignored_without_clutter() -> void:
	var store: SaveStore = new_store()
	put(store, "world.json", _text(3, 10))
	put(store, "world.json.tmp", "{\"schema\":1,")
	var out: SaveFiles.LoadOutcome = _load(store)
	assert_eq(_count(out), 3)
	assert_eq(with_prefix(store, "world.json.tmp.corrupt-").size(), 0)


func test_nothing_valid_quarantines_every_file_before_a_fresh_world() -> void:
	var store: SaveStore = new_store()
	put(store, "world.json", "garbage")
	put(store, "world.json.bak", "{")
	put(store, "world.json.tmp", "[1]")
	var out: SaveFiles.LoadOutcome = _load(store)
	assert_null(out.state)
	assert_eq(out.quarantined.size(), 3)
	assert_eq(files(store), [
		"world.json.bak.corrupt-%d" % NOW, "world.json.corrupt-%d" % NOW, "world.json.tmp.corrupt-%d" % NOW,
	])
	assert_eq(store.read_text("world.json.corrupt-%d" % NOW), "garbage", "content preserved")
	assert_false(out.write_blocked)


func test_autosave_after_quarantine_never_touches_the_quarantined_files() -> void:
	var store: SaveStore = new_store()
	put(store, "world.json", "garbage")
	_load(store)
	var kept: String = "world.json.corrupt-%d" % NOW
	for i: int in 4:
		assert_eq(SaveFiles.write(store, _text(i + 1, 10 + i)), OK)
	assert_eq(store.read_text(kept), "garbage")
	var second: SaveFiles.LoadOutcome = _load(store)
	assert_eq(_count(second), 4)
	put(store, "world.json", "again")
	_load(store)
	assert_eq(with_prefix(store, "world.json.corrupt-").size(), 2, "a second quarantine in the same second gets its own name")
	assert_eq(store.read_text(kept), "garbage")


func test_corruption_matrix_each_kind_is_unusable() -> void:
	var bad_dict: Dictionary = SaveCodec.encode(_rig_with(2).state, 5)
	(bad_dict["entities"] as Array)[0]["uid"] = "seven"
	var texts: Dictionary = {
		"truncated": _text(3, 5).substr(0, 40),
		"empty": "",
		"whitespace": "  \n",
		"array": "[]",
		"wrong types": JSON.stringify(bad_dict),
		"schema string": _text(1, 5).replace("\"schema\":%d" % SaveCodec.SCHEMA, "\"schema\":\"%d\"" % SaveCodec.SCHEMA),
		"nan token": _text(1, 5).replace("\"next_uid\":2", "\"next_uid\":NaN"),
		"infinity token": _text(1, 5).replace("\"next_uid\":2", "\"next_uid\":Infinity"),
		"no entities": "{\"schema\":%d,\"next_uid\":1," % SaveCodec.SCHEMA +"\"active_room\":\"\",\"seeded\":[]}",
	}
	for label: String in texts:
		var store: SaveStore = new_store()
		put(store, "world.json", texts[label] as String)
		put(store, "world.json.bak", _text(2, 1))
		var out: SaveFiles.LoadOutcome = _load(store)
		assert_eq(_count(out), 2, "%s: falls back to the bak" % label)
		assert_eq(out.source, "world.json.bak", label)


func test_newer_schema_is_quarantined_never_overwritten() -> void:
	var store: SaveStore = new_store()
	var future: String = _text(3, 50).replace("\"schema\":%d" % SaveCodec.SCHEMA, "\"schema\":%d" % (SaveCodec.SCHEMA + 1))
	put(store, "world.json", future)
	var out: SaveFiles.LoadOutcome = _load(store)
	assert_null(out.state)
	assert_eq(store.read_text("world.json.corrupt-%d" % NOW), future)
	assert_eq(SaveFiles.write(store, _text(1, 60)), OK)
	assert_eq(store.read_text("world.json.corrupt-%d" % NOW), future)


func test_newer_primary_with_an_older_valid_bak_keeps_the_newer_file_aside() -> void:
	var store: SaveStore = new_store()
	var future: String = _text(3, 50).replace("\"schema\":%d" % SaveCodec.SCHEMA, "\"schema\":9")
	put(store, "world.json", future)
	put(store, "world.json.bak", _text(1, 10))
	var out: SaveFiles.LoadOutcome = _load(store)
	assert_eq(_count(out), 1)
	assert_eq(store.read_text("world.json.corrupt-%d" % NOW), future)


func test_failed_quarantine_blocks_writes() -> void:
	var store: SaveFaultStore = new_fault_store()
	put(store, "world.json", "garbage")
	store.fail_renames["world.json>world.json.corrupt-%d" % NOW] = true
	var out: SaveFiles.LoadOutcome = _load(store)
	assert_true(out.write_blocked)
	assert_eq(store.read_text("world.json"), "garbage")


func _good_pair() -> SaveFaultStore:
	var store: SaveFaultStore = new_fault_store()
	assert_eq(SaveFiles.write(store, _text(1, 10)), OK)
	assert_eq(SaveFiles.write(store, _text(2, 20)), OK)
	return store


func _assert_old_data_intact(store: SaveStore, label: String) -> void:
	var out: SaveFiles.LoadOutcome = _load(store)
	assert_eq(_count(out), 2, "%s: the last good save is what loads" % label)
	assert_eq(with_prefix(store, "world.json.corrupt-").size(), 0, "%s: nothing quarantined" % label)


func test_failed_tmp_write_leaves_existing_files_untouched() -> void:
	var store: SaveFaultStore = _good_pair()
	var primary: String = store.read_text("world.json")
	var bak: String = store.read_text("world.json.bak")
	store.write_mode = "fail"
	assert_ne(SaveFiles.write(store, _text(9, 30)), OK)
	assert_eq(store.read_text("world.json"), primary)
	assert_eq(store.read_text("world.json.bak"), bak)
	_assert_old_data_intact(store, "write fails")


func test_disk_full_leaves_a_partial_tmp_that_is_never_trusted() -> void:
	var store: SaveFaultStore = _good_pair()
	store.write_mode = "disk_full"
	assert_ne(SaveFiles.write(store, _text(9, 30)), OK)
	assert_true(store.exists("world.json.tmp"))
	assert_eq(store.read_text("world.json"), _text(2, 20))
	_assert_old_data_intact(store, "disk full")


func test_short_write_reported_ok_is_caught_by_the_reparse() -> void:
	var store: SaveFaultStore = _good_pair()
	store.write_mode = "short"
	store.renames.clear()
	assert_eq(SaveFiles.write(store, _text(9, 30)), ERR_FILE_CORRUPT)
	assert_eq(store.renames, [], "no rotation after a bad tmp")
	_assert_old_data_intact(store, "short write")


func test_rotation_failure_keeps_the_primary_and_the_verified_tmp_is_newest() -> void:
	var store: SaveFaultStore = _good_pair()
	store.fail_renames["world.json>world.json.bak"] = true
	assert_ne(SaveFiles.write(store, _text(7, 30)), OK)
	assert_eq(store.read_text("world.json"), _text(2, 20))
	var out: SaveFiles.LoadOutcome = _load(store)
	assert_eq(_count(out), 7, "nothing lost: the verified tmp is recovered")


func test_final_rename_failure_puts_the_old_primary_back() -> void:
	var store: SaveFaultStore = _good_pair()
	store.fail_renames["world.json.tmp>world.json"] = true
	assert_ne(SaveFiles.write(store, _text(7, 30)), OK)
	assert_true(store.exists("world.json"), "the primary was restored")
	assert_eq(store.read_text("world.json"), _text(2, 20))
	assert_eq(store.read_text("world.json.bak"), _text(1, 10), "failed installation preserves the previous backup")


func test_failed_tmp_promotion_does_not_allow_a_retry_to_overwrite_it() -> void:
	var store: SaveFaultStore = new_fault_store()
	put(store, SaveFiles.TMP, _text(2, 20))
	store.fail_renames["world.json.tmp>world.json"] = true
	assert_eq(_count(_load(store)), 2)
	store.write_mode = "disk_full"
	assert_ne(SaveFiles.write(store, _text(3, 30)), OK)
	assert_eq(store.read_text(SaveFiles.TMP), _text(2, 20))
	store.fail_renames.clear()
	assert_eq(_count(_load(store)), 2)
	assert_eq(store.read_text(SaveFiles.PRIMARY), _text(2, 20))


func test_load_recovers_a_rotation_interrupted_after_parking_the_backup() -> void:
	var store: SaveFaultStore = new_fault_store()
	put(store, SaveFiles.PARKED_BAK, _text(1, 10))
	put(store, SaveFiles.BAK, _text(2, 20))
	put(store, SaveFiles.TMP, _text(3, 30))
	store.fail_renames["world.json.tmp>world.json"] = true
	assert_eq(_count(_load(store)), 3)
	assert_eq(store.read_text(SaveFiles.PRIMARY), _text(2, 20))
	assert_eq(store.read_text(SaveFiles.BAK), _text(1, 10))
	assert_eq(store.read_text(SaveFiles.TMP), _text(3, 30))
	store.fail_renames.clear()
	assert_eq(_count(_load(store)), 3)
	assert_eq(store.read_text(SaveFiles.PRIMARY), _text(3, 30))
	assert_eq(store.read_text(SaveFiles.BAK), _text(2, 20))
	assert_false(store.exists(SaveFiles.PARKED_BAK))


func test_a_retry_after_each_failure_succeeds() -> void:
	var store: SaveFaultStore = _good_pair()
	store.write_mode = "short"
	store.writes = 0
	store.write_on = 1
	assert_ne(SaveFiles.write(store, _text(5, 40)), OK)
	assert_eq(SaveFiles.write(store, _text(5, 40)), OK)
	assert_eq(_count(_load(store)), 5)


func test_set_aside_moves_everything_and_replaces_the_previous_generation() -> void:
	var store: SaveStore = new_store()
	SaveFiles.write(store, _text(1, 10))
	SaveFiles.write(store, _text(2, 20))
	assert_eq(SaveFiles.set_aside(store), OK)
	assert_eq(files(store), ["world.reset.json", "world.reset.json.bak"])
	assert_eq(_count(SaveFiles.load_best(store, SaveMigrations.new(), NOW)), -1)
	SaveFiles.write(store, _text(3, 30))
	assert_eq(SaveFiles.set_aside(store), OK)
	var kept: SaveCodec.Decoded = SaveCodec.decode_full(SaveCodec.parse_text(store.read_text("world.reset.json")) as Dictionary)
	assert_eq(kept.state.entities.size(), 3, "the newest reset replaced the older one")


func test_migration_chain_runs_a_fake_schema_zero_file() -> void:
	var old: Dictionary = {
		"schema": 0, "next_uid": 3, "active_room": "t:den", "extra_thing": 1.5,
		"things": [{"id": 1, "def_id": "t:ball", "room": "t:den", "x": 10.5, "y": 20.0}, {"id": 2, "def_id": "t:lamp", "room": "t:den", "x": 1.0, "y": 2.0, "z": 1, "props": {"state": "on"}}],
	}
	assert_null(SaveCodec.decode(old), "the shipped chain has no 0 -> 1 step")
	var result: SaveCodec.Decoded = SaveCodec.decode_full(old, SaveFakeMigrations.new())
	assert_not_null(result.state)
	assert_eq(result.state.entities.size(), 2)
	assert_eq(result.state.get_entity(1).pos, Vector2(10.5, 20.0))
	assert_eq(result.state.get_entity(2).props, {"state": "on"})
	assert_eq(result.state.extra["extra_thing"], 1.5, "unknown keys survive a migration")
	assert_eq(old["schema"], 0, "the input is not mutated")
	assert_eq(SaveCodec.encode(result.state, 1)["schema"], SaveCodec.SCHEMA)


func test_loader_uses_the_migration_chain_it_is_given() -> void:
	var store: SaveStore = new_store()
	put(store, "world.json", JSON.stringify({"schema": 0, "next_uid": 2, "active_room": "", "saved_at": 9, "things": [{"id": 1, "def_id": "t:ball", "room": "t:den", "x": 1.0, "y": 2.0}]}))
	assert_eq(_count(SaveFiles.load_best(store, SaveFakeMigrations.new(), NOW)), 1)



func test_recovery_keeps_valid_backup_beside_a_corrupt_primary() -> void:
	var store: SaveStore = new_store()
	put(store, SaveFiles.PRIMARY, "corrupt primary")
	put(store, SaveFiles.BAK, _text(2, 20))
	put(store, SaveFiles.TMP, _text(3, 30))
	assert_eq(_count(_load(store)), 3)
	assert_eq(store.read_text(SaveFiles.PRIMARY), _text(3, 30))
	assert_eq(store.read_text(SaveFiles.BAK), _text(2, 20))
	assert_eq(store.read_text("world.json.corrupt-%d" % NOW), "corrupt primary")


func test_next_write_keeps_the_backup_when_it_was_the_newest_valid_save() -> void:
	for prior_primary: String in ["", "corrupt primary", _text(1, 10)]:
		var store: SaveStore = new_store()
		if not prior_primary.is_empty():
			put(store, SaveFiles.PRIMARY, prior_primary)
		put(store, SaveFiles.BAK, _text(2, 20))
		assert_eq(_load(store).source, SaveFiles.BAK)
		assert_eq(SaveFiles.write(store, _text(3, 30)), OK)
		assert_eq(store.read_text(SaveFiles.BAK), _text(2, 20), "keeps the backup selected on load")
		assert_eq(store.read_text(SaveFiles.PRIMARY), _text(3, 30))


func test_rotation_recovery_can_restore_the_only_valid_parked_backup() -> void:
	var store: SaveStore = new_store()
	put(store, SaveFiles.PRIMARY, "corrupt primary")
	put(store, SaveFiles.BAK, "corrupt backup")
	put(store, SaveFiles.PARKED_BAK, _text(2, 20))
	assert_eq(_count(_load(store)), 2)
	assert_eq(store.read_text(SaveFiles.BAK), _text(2, 20))
	assert_eq(store.read_text("world.json.bak.corrupt-%d" % NOW), "corrupt backup")


func test_out_of_range_uid_quarantines_the_whole_candidate_without_dropping_its_row() -> void:
	var store: SaveStore = new_store()
	var invalid: String = _text(2, 30).replace('"uid":2', '"uid":9007199254740993')
	put(store, SaveFiles.PRIMARY, invalid)
	put(store, SaveFiles.BAK, _text(1, 20))
	var out: SaveFiles.LoadOutcome = _load(store)
	assert_eq(out.source, SaveFiles.BAK)
	assert_eq(_count(out), 1)
	assert_eq(store.read_text("world.json.corrupt-%d" % NOW), invalid)



func test_equal_timestamps_keep_primary_then_backup_precedence() -> void:
	var store: SaveStore = new_store()
	put(store, SaveFiles.PRIMARY, _text(1, 10))
	put(store, SaveFiles.BAK, _text(2, 10))
	put(store, SaveFiles.TMP, _text(3, 10))
	assert_eq(_count(_load(store)), 1)
	store.remove(SaveFiles.PRIMARY)
	assert_eq(_count(_load(store)), 2)
