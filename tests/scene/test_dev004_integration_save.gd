extends SaveTestCase

const FIXTURE: String = "res://tests/fixtures/dev004_integration/populated_v003.json"
const BEDROOM: StringName = &"core:bedroom"
const GARDEN: StringName = &"core:garden"
const EXPANDED_SIZE: Vector2 = Vector2(7680, 1440)
const JUNIPER: int = 13
const THEO: int = 14
const CHARACTER_SLOTS: String = "res://scripts/world/character_slots.gd"


func test_fixture_has_played_room_state() -> void:
	var legacy: Dictionary = _fixture()
	assert_eq(int(legacy["schema"]), 1)
	assert_eq(legacy["game_version"], "0.0.3")
	assert_eq((legacy["entities"] as Array).size(), 39)
	var rows: Dictionary = _rows(legacy)
	for spec: Array in [
		[JUNIPER, String(BEDROOM), 4, "sit"],
		[THEO, String(GARDEN), 0, ""],
		[12, String(BEDROOM), 6, "contents"],
		[15, String(BEDROOM), 6, "contents"],
		[9, String(BEDROOM), 2, "surface"],
	]:
		var row: Dictionary = rows[spec[0]]
		assert_eq([row["room"], int(row["parent"]), row["slot"]], spec.slice(1))
	for spec: Array in [
		[1, "closed"], [5, "on"], [18, "on"], [20, "on"],
		[32, "carrot_planted"], [33, "tomato_sprout"], [34, "sunflower_mature"],
	]:
		var row: Dictionary = rows[spec[0]]
		assert_eq(row["props"]["state"], spec[1])
	assert_eq(rows[38]["def"], "core:harvest_carrot")
	assert_eq(rows[39]["def"], "core:harvest_tomato")
	assert_eq(_position(rows[9]), Vector2(37, -53))
	assert_eq(_position(rows[11]), Vector2(2538, 1060))
	assert_eq(_position(rows[28]), Vector2(26, 1060))


func test_upgrade_preserves_both_rooms_and_backup_through_repeated_autosave() -> void:
	var rig: WorldRig = _shipped_rig()
	if SaveCodec.SCHEMA == 1 and rig.registry.get_room(BEDROOM).size.x == 2560.0:
		_require_candidate("T26 schema migration and room expansion")
		var original: WorldState = SaveCodec.decode(_fixture())
		assert_not_null(original)
		if original != null:
			assert_eq(SaveCodec.repair(original, rig.registry), PackedStringArray())
			assert_eq(WorldInvariants.check(original, rig.registry), PackedStringArray())
		return
	for room_id: StringName in [BEDROOM, GARDEN]:
		assert_eq(rig.registry.get_room(room_id).size, EXPANDED_SIZE, String(room_id))
	var text: String = FileAccess.get_file_as_string(FIXTURE)
	var store: SaveStore = new_store()
	assert_eq(store.write_text(SaveFiles.PRIMARY, text), OK)
	var h: Harness = harness(rig, store)
	var migrated: WorldState = h.save.call("load_into_world")
	if not _assert_migrated(migrated, rig.registry):
		return
	assert_eq(migrated.get_entity(4).pos, Vector2(620, 1060), "bed defaults to its new position")
	assert_eq(migrated.get_entity(32).pos, Vector2(3300, 1200), "plot keeps its planted state at its new default")
	assert_eq(migrated.get_entity(9).pos, Vector2(37, -53), "moved book keeps its shelf-relative position")
	assert_almost_eq(migrated.get_entity(28).pos.x, 850.0 * 26.0 / 350.0, 0.1,
			"moved garden bucket remaps at the left edge")
	assert_eq(h.save.call("save_now"), OK)
	for room_id: StringName in [BEDROOM, GARDEN, BEDROOM, GARDEN]:
		h.commands().set_active_room(room_id)
		assert_eq(h.save.call("save_now"), OK)
	var reopened: WorldState = harness(rig, store).save.call("load_into_world")
	if not _assert_migrated(reopened, rig.registry):
		return
	assert_eq(SaveCompare.diff(migrated, reopened), "", "reopen must not remap again")
	assert_eq(store.read_text(SaveFiles.PRE_MIGRATION_FORMAT % 1), text,
			"original Dev 0.0.3 bytes survive in the pre-migration backup")


func test_upgraded_characters_keep_uid_and_looks_while_the_garden_is_inactive() -> void:
	if not ResourceLoader.exists(CHARACTER_SLOTS):
		_require_candidate("T25 character slots and summon")
		return
	var slots: GDScript = load(CHARACTER_SLOTS) as GDScript
	var rig: WorldRig = _shipped_rig()
	var store: SaveStore = new_store()
	assert_eq(store.write_text(SaveFiles.PRIMARY, FileAccess.get_file_as_string(FIXTURE)), OK)
	var h: Harness = harness(rig, store)
	var state: WorldState = h.save.call("load_into_world")
	if not _assert_migrated(state, rig.registry):
		return
	var garden_inactive: Array = _garden_crops(state)
	slots.call("ensure", h.commands())
	assert_eq((state.get_entity(JUNIPER).props.get("slot") as int), 1)
	assert_eq((state.get_entity(THEO).props.get("slot") as int), 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2364
	var identities: Array[int] = [JUNIPER, THEO]
	for slot: int in range(3, 6):
		var uid: int = slots.call("create_in_slot", h.commands(), slot, BEDROOM, Vector2(1450, 1060), rng)
		assert_true(uid > 0, "empty slot %d creates a character" % slot)
		if uid <= 0:
			return
		assert_eq(state.get_entity(uid).def_id, &"core:kid")
		identities.append(uid)
	var looks: Dictionary = _looks(state, identities)
	var before_rejection: String = SaveCodec.to_text(state, 0)
	var rejected: Result = h.commands().call("summon_character", JUNIPER, &"core:missing_room", Vector2.ZERO)
	assert_false(rejected.ok)
	assert_eq(SaveCodec.to_text(state, 0), before_rejection, "invalid summon leaves the whole world unchanged")
	var far_end := Vector2(rig.registry.get_room(GARDEN).size.x - 160.0, 1060)
	var count_before_summon: int = state.entities.size()
	var summoned: Result = h.commands().call("summon_character", JUNIPER, GARDEN, far_end)
	assert_true(summoned.ok)
	assert_eq(state.entities.size(), count_before_summon)
	var juniper: EntityState = state.get_entity(JUNIPER)
	assert_eq(juniper.parent_uid, 0)
	assert_eq(juniper.room_id, GARDEN)
	assert_eq(juniper.pos, far_end)
	h.commands().set_active_room(BEDROOM)
	var selected: int = identities[3]
	var edit: Dictionary = (looks[selected] as Dictionary).duplicate()
	edit["style"] = "bob" if edit["style"] != "bob" else "puffs"
	var edited: Result = slots.call("set_appearance", h.commands(), selected, edit)
	assert_true(edited.ok)
	var edited_looks: Dictionary = looks.duplicate()
	edited_looks[selected] = edit
	assert_eq(_looks(state, identities), edited_looks)
	assert_eq(_garden_crops(state), garden_inactive)
	assert_eq(h.save.call("save_now"), OK)

	h = harness(rig, store)
	state = h.save.call("load_into_world")
	if not _assert_five_slots(slots, state, rig.registry, identities):
		return
	assert_eq(int(slots.call("ensure", h.commands())), 0, "reopen must not regenerate appearances")
	assert_eq(_looks(state, identities), edited_looks)
	var edited_entity: EntityState = state.get_entity(selected)
	var room_before_reset: StringName = edited_entity.room_id
	var pos_before_reset: Vector2 = edited_entity.pos
	var reset: Result = slots.call("reset_appearance", h.commands(), selected)
	assert_true(reset.ok)
	assert_eq(_looks(state, identities), looks)
	assert_eq(edited_entity.room_id, room_before_reset)
	assert_eq(edited_entity.pos, pos_before_reset)
	for room_id: StringName in [GARDEN, BEDROOM, GARDEN]:
		h.commands().set_active_room(room_id)
		assert_eq(h.save.call("save_now"), OK)
	var reopened: WorldState = harness(rig, store).save.call("load_into_world")
	assert_eq(SaveCompare.diff(state, reopened), "")
	_assert_five_slots(slots, reopened, rig.registry, identities)
	assert_eq(_looks(reopened, identities), looks)
	assert_eq(_garden_crops(reopened), garden_inactive)


func _require_candidate(feature: String) -> void:
	assert_false("--require-dev004" in OS.get_cmdline_user_args(), "missing candidate: " + feature)
	print("Dev 0.0.4 candidate assertions not run: " + feature)


func _shipped_rig() -> WorldRig:
	var rig := WorldRig.new()
	rig.registry.load_index(load("res://content/index.tres") as ContentIndex)
	return rig


func _fixture() -> Dictionary:
	return SaveCodec.parse_text(FileAccess.get_file_as_string(FIXTURE)) as Dictionary


func _rows(save: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for row: Dictionary in save["entities"]:
		out[int(row["uid"])] = row
	return out


func _position(row: Dictionary) -> Vector2:
	return Vector2(float(row["pos"][0]), float(row["pos"][1]))


func _assert_migrated(state: WorldState, registry: ContentRegistry) -> bool:
	assert_not_null(state)
	if state == null:
		return false
	var previous: Dictionary = _rows(_fixture())
	for uid: int in previous:
		var row: Dictionary = previous[uid]
		var entity: EntityState = state.get_entity(uid)
		assert_not_null(entity, "original uid %d (%s) survives" % [uid, row["def"]])
		if entity == null:
			continue
		assert_eq(String(entity.def_id), row["def"], "uid %d def" % uid)
		assert_eq(String(entity.room_id), row["room"], "uid %d current room" % uid)
		assert_eq(String(entity.seed_room), row["seed_room"], "uid %d seed room" % uid)
		assert_eq(String(entity.seed_id), row["seed"], "uid %d seed key" % uid)
		assert_eq(entity.parent_uid, int(row["parent"]), "uid %d parent" % uid)
		assert_eq(String(entity.slot), row["slot"], "uid %d attachment slot" % uid)
		assert_eq(entity.flip, row["flip"], "uid %d flip" % uid)
		if entity.parent_uid == 0:
			var room: RoomDef = registry.get_room(entity.room_id)
			assert_not_null(room, "room for uid %d is registered" % uid)
			if room == null:
				continue
			var in_bounds: bool = entity.pos.x >= 0 and entity.pos.x <= room.size.x \
				and entity.pos.y >= 0 and entity.pos.y <= room.size.y
			assert_true(in_bounds, "uid %d in room bounds: %s" % [uid, entity.pos])
		for key: String in row["props"]:
			assert_eq(entity.props.get(key), row["props"][key], "uid %d prop %s" % [uid, key])
	var seen_seeds: Dictionary = {}
	for entity: EntityState in state.entities.values():
		if entity.seed_id != &"":
			var seed_key: String = "%s/%s" % [entity.seed_room, entity.seed_id]
			assert_false(seen_seeds.has(seed_key), "duplicate seed " + seed_key)
			seen_seeds[seed_key] = true
		elif not previous.has(entity.uid):
			assert_true(false, "migration generated an unseeded entity %d" % entity.uid)
		if entity.def_id in [&"core:juniper", &"core:theo"]:
			assert_true(entity.uid in [JUNIPER, THEO], "original character was duplicated")
	assert_eq(WorldInvariants.check(state, registry, false), PackedStringArray())
	return state.get_entity(JUNIPER) != null and state.get_entity(THEO) != null


func _looks(state: WorldState, identities: Array[int]) -> Dictionary:
	var out: Dictionary = {}
	for uid: int in identities:
		var character: EntityState = state.get_entity(uid)
		assert_not_null(character, "look owner %d survives" % uid)
		if character != null:
			var look: Dictionary = character.props.get("appearance", {})
			assert_eq(look.size(), 4, "saved appearance for uid %d" % uid)
			out[uid] = look.duplicate()
	return out


func _garden_crops(state: WorldState) -> Array:
	var rows: Array = []
	for uid: int in [32, 33, 34, 38]:
		var entity: EntityState = state.get_entity(uid)
		assert_not_null(entity, "garden entity %d survives" % uid)
		if entity != null:
			rows.append([entity.uid, entity.room_id, entity.pos, entity.props.duplicate(true)])
	return rows


func _assert_five_slots(slots: GDScript, state: WorldState, registry: ContentRegistry, expected: Array[int]) -> bool:
	var actual: Array[int] = []
	for slot: int in range(1, 6):
		var character: EntityState = slots.call("in_slot", state, registry, slot)
		if character != null:
			actual.append(character.uid)
	assert_eq(actual, expected, "each slot resolves the original occupant after restart")
	var characters: Array = slots.call("characters", state, registry)
	assert_eq(characters.size(), 5)
	return actual == expected
