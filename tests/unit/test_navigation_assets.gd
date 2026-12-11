extends TestCase
## Navigation art (CONTRACTS C10): assets only; the map definition, input areas and travel live with the navigation task.
## Checks that the files exist, load, have the contract sizes and are licensed.

const DIR := "res://assets/core/navigation/"
const SCENERY: Array[String] = ["tree_round", "tree_pine", "bush_round", "flower_patch", "rock"]


func _tex(path: String) -> Texture2D:
	return load(path) as Texture2D


func test_world_map_is_a_full_landscape_canvas() -> void:
	var tex: Texture2D = _tex(DIR + "world_map.svg")
	assert_not_null(tex, "world_map loads")
	assert_eq(tex.get_size(), Vector2(1920, 1080))


func test_destination_icons_are_square_with_a_contract_viewport() -> void:
	for n: String in ["bedroom", "garden"]:
		var tex: Texture2D = _tex(DIR + n + ".svg")
		assert_not_null(tex, n)
		if tex != null:
			assert_eq(tex.get_width(), tex.get_height(), "%s is square" % n)
			assert_true(tex.get_width() >= 256 and tex.get_width() <= 384, "%s viewport is 256-384 px" % n)


func test_map_button_is_a_square_pictogram() -> void:
	var tex: Texture2D = _tex(DIR + "map_button.svg")
	assert_not_null(tex)
	assert_eq(tex.get_width(), tex.get_height())


func test_scenery_kit_loads_and_is_small() -> void:
	for n: String in SCENERY:
		var tex: Texture2D = _tex(DIR + "scenery/" + n + ".svg")
		assert_not_null(tex, n)
		if tex != null:
			assert_true(tex.get_width() <= 256 and tex.get_height() <= 300, "%s is a small piece" % n)


func test_every_navigation_asset_is_licensed() -> void:
	var text: String = FileAccess.get_file_as_string("res://ASSET_LICENSES.md")
	var names: Array[String] = ["world_map", "bedroom", "garden", "map_button"]
	for n: String in SCENERY:
		names.append("scenery/" + n)
	for n: String in names:
		assert_true(text.contains("assets/core/navigation/" + n + ".svg"), "license row for %s" % n)
