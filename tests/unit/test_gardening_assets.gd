extends TestCase
## Gardening art (assets only; gameplay definitions wait for the integration contract). `plants.json` is written by
## art-src/gardening/gen_art.py from the same data as the SVGs, so these checks keep art and any gameplay data that
## consumes the manifest from drifting: every listed file exists, loads, is licensed, and stages share one canvas and pivot.

const MANIFEST := "res://art-src/gardening/plants.json"
const GEOMETRY := "res://art-src/gardening/geometry.json"
const BASE := "res://assets/core/gardening/"
const FOLDERS := {"seed": "seeds", "packet": "packets", "harvest": "harvest"}
const CONTAINERS: Array[String] = ["plant_pot", "plant_pot_wet", "garden_bed", "garden_bed_wet", "soil_patch", "soil_patch_wet", "harvest_basket"]


func _json(path: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(path)) as Dictionary


func _tex(folder: String, name: String) -> Texture2D:
	return load("%s%s/%s.svg" % [BASE, folder, name]) as Texture2D


func test_collection_has_five_plants_with_three_stages() -> void:
	var plants: Dictionary = _json(MANIFEST)["plants"]
	assert_eq(plants.size(), 5)
	for plant: String in plants:
		var entry: Dictionary = plants[plant]
		assert_eq((entry["stages"] as Array).size(), 3, "%s: sprout, growing, mature" % plant)
		for key: String in FOLDERS:
			assert_true(entry.has(key), "%s has a %s" % [plant, key])


func test_every_manifest_file_loads_and_is_licensed() -> void:
	var licenses: String = FileAccess.get_file_as_string("res://ASSET_LICENSES.md")
	var plants: Dictionary = _json(MANIFEST)["plants"]
	for plant: String in plants:
		var entry: Dictionary = plants[plant]
		var files: Array = [["plants", entry["stages"][0]], ["plants", entry["stages"][1]], ["plants", entry["stages"][2]]]
		for key: String in FOLDERS:
			files.append([FOLDERS[key], entry[key]])
		for f: Array in files:
			assert_not_null(_tex(f[0], f[1]), "%s/%s loads" % f)
			assert_true(licenses.contains("assets/core/gardening/%s/%s.svg" % f), "license row for %s/%s" % f)


func test_stages_share_canvas_and_pivot_so_swapping_never_shifts_a_plant() -> void:
	var plants: Dictionary = _json(MANIFEST)["plants"]
	var geo: Dictionary = _json(GEOMETRY)
	for plant: String in plants:
		var entry: Dictionary = plants[plant]
		var canvas: Array = entry["canvas"]
		var pivot: Array = entry["pivot"]
		for stage: String in entry["stages"]:
			var tex: Texture2D = _tex("plants", stage)
			assert_eq(tex.get_size(), Vector2(canvas[0], canvas[1]), "%s canvas" % stage)
			assert_eq((geo[stage] as Array).slice(3, 5), pivot, "%s pivot" % stage)
		assert_true(float(pivot[1]) > float(canvas[1]) * 0.9, "%s pivot is on the soil line at the bottom" % plant)
		assert_eq(float(pivot[0]), float(canvas[0]) / 2.0, "%s pivot is bottom centre" % plant)


func test_geometry_matches_the_textures() -> void:
	var geo: Dictionary = _json(GEOMETRY)
	for name: String in geo:
		var entry: Array = geo[name]
		var folder: String = String(entry[0]).trim_prefix("gardening/")
		assert_eq(_tex(folder, name).get_size(), Vector2(entry[1], entry[2]), name)


func test_containers_and_basket_exist_with_wet_variants_on_one_canvas() -> void:
	for n: String in CONTAINERS:
		assert_not_null(_tex("containers", n), n)
	for pair: Array in [["plant_pot", "plant_pot_wet"], ["garden_bed", "garden_bed_wet"], ["soil_patch", "soil_patch_wet"]]:
		assert_eq(_tex("containers", pair[0]).get_size(), _tex("containers", pair[1]).get_size(), "%s keeps its canvas when wet" % pair[0])
