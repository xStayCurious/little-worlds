extends TestCase


func test_assertions_work() -> void:
	assert_true(true)
	assert_eq(1 + 1, 2)
	assert_ne("a", "b")
	assert_almost_eq(0.1 + 0.2, 0.3)


func test_viewport_helper_is_fixed_size() -> void:
	var viewport: SubViewport = make_viewport()
	assert_eq(viewport.size, Vector2i(1920, 1080))
	assert_true(viewport.is_inside_tree(), "viewport must be mounted in the tree")


func test_autoloads_exist_in_order() -> void:
	var names: Array[String] = []
	for child: Node in host.get_tree().root.get_children():
		names.append(String(child.name))
	var expected: Array[String] = ["Content", "World", "Save", "Feedback"]
	var found: Array[String] = names.filter(func(n: String) -> bool: return n in expected)
	assert_eq(found, expected, "autoload order")


func test_main_scene_is_set_and_loads() -> void:
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	assert_eq(path, "res://scenes/main.tscn")
	assert_true(load(path) is PackedScene, "main scene loads")
