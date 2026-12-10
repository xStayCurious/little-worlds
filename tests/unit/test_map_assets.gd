extends TestCase
## World-map art (assets only: no map def or navigation contract lives here). Checks the files exist, load, have the
## documented sizes, and are licensed. The map is placed by the navigation task; this only guards the art.

const TERRAIN := "res://assets/core/map/terrain/map_terrain.svg"
const LANDMARKS: Array[String] = ["res://assets/core/map/landmarks/home_landmark.svg", "res://assets/core/map/landmarks/garden_landmark.svg"]
const PARTS: Array[String] = [
	"res://assets/core/map/paths/path_home_garden.svg", "res://assets/core/map/markers/destination_glow.svg", "res://assets/core/map/markers/pin_here.svg",
	"res://assets/core/map/scenery/tree_round.svg", "res://assets/core/map/scenery/tree_pine.svg", "res://assets/core/map/scenery/bush_round.svg",
	"res://assets/core/map/scenery/flower_patch.svg", "res://assets/core/map/scenery/rock.svg"]


func test_terrain_is_a_full_landscape_canvas() -> void:
	var tex: Texture2D = load(TERRAIN) as Texture2D
	assert_not_null(tex, "terrain loads")
	assert_eq(tex.get_size(), Vector2(1920, 1080))


func test_landmarks_and_parts_load_within_texture_limits() -> void:
	for p: String in LANDMARKS + PARTS:
		var tex: Texture2D = load(p) as Texture2D
		assert_not_null(tex, p)
		if tex != null:
			assert_true(tex.get_width() <= 1920 and tex.get_height() <= 1080, "%s is small" % p)
	for p: String in LANDMARKS:
		var sz: Vector2 = (load(p) as Texture2D).get_size()
		assert_true(sz.x >= 400 and sz.y >= 300, "%s is a readable landmark" % p)


func test_every_map_asset_is_licensed() -> void:
	var text: String = FileAccess.get_file_as_string("res://ASSET_LICENSES.md")
	for p: String in [TERRAIN] + LANDMARKS + PARTS:
		assert_true(text.contains(p.trim_prefix("res://")), "license row for %s" % p)
