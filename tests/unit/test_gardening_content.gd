extends TestCase
## T23 / CONTRACTS C11: the gardening DefSet (plot with nine stages, three seed packets, three harvests), its seeds in the
## garden, the watering tag, and the two bedroom additions. Needs content/core/sets/gardening.tres registered in the pack.

const CROPS: Array[String] = ["carrot", "tomato", "sunflower"]
const STAGES: Array[String] = ["planted", "sprout", "mature"]

var _registry: ContentRegistry


func _reg() -> ContentRegistry:
	if _registry == null:
		_registry = ContentRegistry.new()
		_registry.load_index(load("res://content/index.tres") as ContentIndex)
	return _registry


func _def(id: StringName) -> ItemDef:
	var def: ItemDef = _reg().get_def(id) as ItemDef
	assert_not_null(def, String(id))
	return def


func test_content_validates() -> void:
	assert_eq(_reg().validate(), PackedStringArray(), "whole shipped content validates")


func test_plot_has_empty_first_and_nine_named_stages() -> void:
	var plot: ItemDef = _def(&"core:garden_plot")
	assert_true(plot.tags.has("garden_soil"), "soil is tagged garden_soil")
	var cap: StatefulCap = _reg().get_cap(plot, StatefulCap) as StatefulCap
	assert_not_null(cap)
	assert_false(cap.tap_cycles, "tapping does not cycle the plot")
	assert_eq(cap.states.size(), 10, "empty plus nine crop stages")
	assert_eq(cap.states[0].id, &"empty", "empty is the default state")
	var expected: Array[StringName] = [&"empty"]
	for crop: String in CROPS:
		for stage: String in STAGES:
			expected.append(StringName("%s_%s" % [crop, stage]))
	var actual: Array[StringName] = []
	for spec: StateSpec in cap.states:
		actual.append(spec.id)
		assert_not_null(spec.texture, "state %s has art" % spec.id)
		assert_eq(spec.texture.get_size(), plot.texture.get_size(), "state %s shares the plot canvas so the pivot holds" % spec.id)
	assert_eq(actual, expected)
	assert_true(plot.pivot.y > plot.texture.get_size().y - 12.0, "pivot is at the soil base")


func test_each_packet_links_stages_and_produce() -> void:
	for crop: String in CROPS:
		var packet: ItemDef = _def(StringName("core:%s_seed_packet" % crop))
		assert_not_null(_reg().get_cap(packet, DraggableCap), "%s packet drags" % crop)
		var crop_cap: GardenCropCap = _reg().get_cap(packet, GardenCropCap) as GardenCropCap
		assert_not_null(crop_cap)
		assert_eq(crop_cap.produce_id, StringName("core:harvest_%s" % crop))
		assert_eq(crop_cap.stages, [StringName("%s_planted" % crop), StringName("%s_sprout" % crop), StringName("%s_mature" % crop)] as Array[StringName])
		assert_eq(crop_cap.validate(), PackedStringArray())
		var produce: ItemDef = _def(crop_cap.produce_id)
		assert_not_null(_reg().get_cap(produce, DraggableCap), "%s harvest is an ordinary movable object" % crop)
		var plot: StatefulCap = _reg().get_cap(_def(&"core:garden_plot"), StatefulCap) as StatefulCap
		var ids: Array[StringName] = []
		for spec: StateSpec in plot.states:
			ids.append(spec.id)
		for stage: StringName in crop_cap.stages:
			assert_true(ids.has(stage), "plot has stage %s" % stage)


func test_packets_and_produce_art_are_distinct() -> void:
	var paths: Dictionary = {}
	for id: StringName in [&"core:carrot_seed_packet", &"core:tomato_seed_packet", &"core:sunflower_seed_packet", &"core:harvest_carrot", &"core:harvest_tomato", &"core:harvest_sunflower"]:
		var path: String = _def(id).texture.resource_path
		assert_false(paths.has(path), "%s has its own texture" % id)
		paths[path] = true


func test_watering_can_has_the_water_tag_and_keeps_its_id() -> void:
	var can: ItemDef = _def(&"core:watering_can")
	assert_true(can.tags.has("garden_water"))
	assert_true(can.tags.has("toy"), "old tag is kept")
	assert_not_null(_reg().get_cap(can, DraggableCap))


func test_garden_seeds_three_plots_three_packets_and_keeps_old_ids() -> void:
	var room: RoomDef = _reg().get_room(&"core:garden")
	var counts: Dictionary = {}
	var ids: Dictionary = {}
	for s: EntitySeed in room.seeds:
		counts[s.def] = counts.get(s.def, 0) + 1
		ids[s.seed_id] = s
	assert_eq(counts.get(&"core:garden_plot", 0), 3)
	for crop: String in CROPS:
		assert_eq(counts.get(StringName("core:%s_seed_packet" % crop), 0), 1, "one %s packet" % crop)
	for old: StringName in [&"sunflowers", &"bird_bath", &"bench", &"lantern", &"planter", &"picnic_table", &"pot_red", &"pot_yellow", &"gnome", &"watering_can", &"garden_ball", &"bucket", &"wheelbarrow", &"bowl_food", &"bowl_water"]:
		assert_true(ids.has(old), "old seed id %s is kept" % old)
	# Generous spacing: the touchable plots and packets never overlap one another.
	var rects: Array[Rect2] = []
	for s: EntitySeed in room.seeds:
		if s.def == &"core:garden_plot" or String(s.def).ends_with("_seed_packet"):
			var def: ItemDef = _def(s.def)
			var r := Rect2(s.pos - def.pivot, def.texture.get_size())
			for other: Rect2 in rects:
				assert_false(r.grow(24.0).intersects(other), "%s stays clear of its neighbours" % s.seed_id)
			rects.append(r.grow(24.0))
			assert_true(r.end.y <= 1260.0 and r.position.x > 320.0 and r.end.x < room.size.x - 320.0, "%s sits in the centre safe band" % s.seed_id)
	assert_eq(rects.size(), 6)


func test_garden_exit_pad_is_still_clear() -> void:
	var room: RoomDef = _reg().get_room(&"core:garden")
	var pad: Rect2 = (room.exits[0] as RoomExit).rect
	assert_eq(pad, Rect2(35, 575, 180, 180))
	for s: EntitySeed in room.seeds:
		if s.parent_seed != &"":
			continue
		var def: ItemDef = _def(s.def)
		assert_false(Rect2(s.pos - def.pivot, def.texture.get_size()).intersects(pad), "%s clears the door pad" % s.seed_id)


func test_garden_with_crops_seeds_cleanly() -> void:
	var state := WorldState.new()
	WorldCommands.new(state, _reg()).set_active_room(&"core:garden")
	assert_eq(WorldInvariants.check(state, _reg()), PackedStringArray())
	assert_eq(state.entities.size(), _reg().get_room(&"core:garden").seeds.size(), "no seed was rejected")


func test_bedroom_gets_two_silent_tactile_toys() -> void:
	var room: RoomDef = _reg().get_room(&"core:bedroom")
	var added: Array[StringName] = []
	for s: EntitySeed in room.seeds:
		if s.seed_id in [&"train", &"rings"]:
			added.append(s.def)
			assert_eq(s.pos.y, room.floor_y, "%s stands on the floor" % s.seed_id)
	assert_eq(added, [&"core:toy_train", &"core:stacking_rings"] as Array[StringName])
	for id: StringName in added:
		var def: ItemDef = _def(id)
		assert_not_null(_reg().get_cap(def, DraggableCap))
		assert_true(def.tags.has("toy"))
		assert_null(_reg().get_cap(def, StatefulCap), "no hidden interface")
	var state := WorldState.new()
	WorldCommands.new(state, _reg()).set_active_room(&"core:bedroom")
	assert_eq(WorldInvariants.check(state, _reg()), PackedStringArray())


func test_new_art_is_licensed() -> void:
	var text: String = FileAccess.get_file_as_string("res://ASSET_LICENSES.md")
	for id: StringName in [&"core:garden_plot", &"core:carrot_seed_packet", &"core:tomato_seed_packet", &"core:sunflower_seed_packet", &"core:harvest_carrot", &"core:harvest_tomato", &"core:harvest_sunflower", &"core:toy_train", &"core:stacking_rings"]:
		assert_true(text.contains(_def(id).texture.resource_path.trim_prefix("res://")), "license row for %s" % id)
	var plot: StatefulCap = _reg().get_cap(_def(&"core:garden_plot"), StatefulCap) as StatefulCap
	for spec: StateSpec in plot.states:
		assert_true(text.contains(spec.texture.resource_path.trim_prefix("res://")), "license row for %s" % spec.texture.resource_path)
