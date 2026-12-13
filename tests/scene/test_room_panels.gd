extends TestCase
## T26: segmented room backdrops (RoomPanel, RoomDef.background_panels, RoomView), the full-width camera, the exits
## and the texture budget of the two shipped 7680 px rooms.

const ROOMS: Array[StringName] = [&"core:bedroom", &"core:garden"]
## Unique panel texture memory per room, RGBA8 (megabytes); the single 2560x1440 backgrounds cost 14.7 each.
const MAX_ROOM_TEXTURE_MB: float = 26.0

var _registry: ContentRegistry


func _reg() -> ContentRegistry:
	if _registry == null:
		_registry = ContentRegistry.new()
		_registry.load_index(load("res://content/index.tres") as ContentIndex)
	return _registry


func _def(size: Vector2, panels: Array[RoomPanel]) -> RoomDef:
	var def := RoomDef.new()
	def.id = &"t:room"
	def.size = size
	def.floor_y = 1060.0
	def.background_panels = panels
	return def


func _panel(rect: Rect2, w: int = 64, h: int = 64) -> RoomPanel:
	var panel := RoomPanel.new()
	panel.texture = ImageTexture.create_from_image(Image.create(w, h, false, Image.FORMAT_RGBA8))
	panel.rect = rect
	return panel


func test_panels_must_cover_the_room_and_stay_inside_it() -> void:
	var size := Vector2(2560, 1440)
	var whole: Array[RoomPanel] = [_panel(Rect2(0, 0, 1284, 1440)), _panel(Rect2(1280, 0, 1280, 1440))]
	assert_eq(_def(size, whole).validate(), PackedStringArray(), "overlapping panels that cover everything are fine")
	var gap: Array[RoomPanel] = [_panel(Rect2(0, 0, 1200, 1440)), _panel(Rect2(1280, 0, 1280, 1440))]
	assert_true(String(_def(size, gap).validate()[0]).contains("uncovered"), "a gap would show the clear colour")
	var out: Array[RoomPanel] = [_panel(Rect2(0, 0, 2700, 1440))]
	assert_true(String(_def(size, out).validate()[0]).contains("leaves the room"))
	var empty: Array[RoomPanel] = [_panel(Rect2(0, 0, 0, 0))]
	assert_false(_def(size, empty).validate().is_empty(), "empty rect")
	var no_tex: RoomPanel = _panel(Rect2(0, 0, 2560, 1440))
	no_tex.texture = null
	var missing: Array[RoomPanel] = [no_tex]
	assert_false(_def(size, missing).validate().is_empty(), "null texture")
	var nothing: Array[RoomPanel] = []
	assert_true(String(_def(size, nothing).validate()[0]).contains("background is null"), "still needs some backdrop")


func test_shipped_rooms_are_three_times_as_wide_and_validate() -> void:
	for id: StringName in ROOMS:
		var room: RoomDef = _reg().get_room(id)
		assert_eq(room.size, Vector2(7680, 1440))
		assert_eq(room.floor_y, 1060.0)
		assert_eq(room.validate(), PackedStringArray())
		assert_true(room.background_panels.size() >= 3)


func test_texture_budget_per_room() -> void:
	for id: StringName in ROOMS:
		var seen: Dictionary = {}
		var bytes: float = 0.0
		for panel: RoomPanel in _reg().get_room(id).background_panels:
			var path: String = panel.texture.resource_path
			assert_true(panel.texture.get_width() <= 2048 and panel.texture.get_height() <= 2048, "%s stays within 2048 px" % path)
			if not seen.has(path):
				seen[path] = true
				bytes += float(panel.texture.get_width() * panel.texture.get_height() * 4)
		var megabytes: float = bytes / 1048576.0
		print("      %s backdrop: %d unique textures, %.1f MB uncompressed" % [id, seen.size(), megabytes])
		assert_true(megabytes <= MAX_ROOM_TEXTURE_MB, "%s uses %.1f MB" % [id, megabytes])


func test_view_draws_one_sprite_per_panel_and_the_camera_spans_the_room() -> void:
	EntityFactory.clear()
	for id: StringName in ROOMS:
		var commands := WorldCommands.new(WorldState.new(), _reg())
		commands.set_active_room(id)
		var rig: ViewRig = ViewRig.mount_commands(self, commands, id)
		var room: RoomDef = _reg().get_room(id)
		assert_eq(rig.view.panel_count(), room.background_panels.size())
		var sprites: Node = rig.view.get_node("Panels")
		for i: int in room.background_panels.size():
			var sprite: Sprite2D = sprites.get_child(i) as Sprite2D
			var panel: RoomPanel = room.background_panels[i]
			assert_eq(sprite.texture, panel.texture)
			var corner: Vector2 = sprite.position + sprite.get_rect().position * sprite.scale
			assert_eq(corner, panel.rect.position, "panel %d preserves its authored corner before animation" % i)
			assert_true(sprite.scale.is_equal_approx(panel.rect.size / panel.texture.get_size()), "panel %d fills its rect" % i)
		assert_null((rig.view.get_node("Background") as Sprite2D).texture, "no single-texture backdrop")
		rig.view.pan_by(Vector2(100000, 0))
		assert_eq(rig.view.camera_visible_rect().position.x, 0.0, "%s: stops at the left end" % id)
		rig.view.pan_by(Vector2(-100000, 0))
		assert_eq(rig.view.camera_visible_rect().end.x, 7680.0, "%s: reaches the right end" % id)
		rig.view.pan_by(Vector2(1900, 0))
		assert_eq(rig.view.camera_visible_rect().position.x, 5760.0 - 1900.0, "%s: a drag moves the view with the finger" % id)
		var cam: Camera2D = rig.view.camera
		assert_eq([cam.limit_left, cam.limit_top, cam.limit_right, cam.limit_bottom], [0, 0, 7680, 1440])


func test_exits_and_arrivals_line_up_with_each_other() -> void:
	var bedroom: RoomDef = _reg().get_room(&"core:bedroom")
	var garden: RoomDef = _reg().get_room(&"core:garden")
	var to_garden: RoomExit = bedroom.exits[0]
	var to_bedroom: RoomExit = garden.exits[0]
	assert_eq(to_garden.to, &"core:garden")
	assert_eq(to_bedroom.to, &"core:bedroom")
	for pair: Array in [[bedroom, to_garden, garden, to_bedroom], [garden, to_bedroom, bedroom, to_garden]]:
		var here: RoomDef = pair[0]
		var door: RoomExit = pair[1]
		var there: RoomDef = pair[2]
		var back: RoomExit = pair[3]
		assert_true(Rect2(Vector2.ZERO, here.size).encloses(door.rect), "%s door pad is inside the room" % here.id)
		assert_true(Rect2(Vector2.ZERO, there.size).has_point(door.arrive), "%s arrival is inside the destination" % here.id)
		assert_true(absf(door.arrive.x - back.rect.get_center().x) <= 400.0, "arriving frames the door you came through")
	assert_eq(to_garden.rect, Rect2(7446, 530, 180, 180), "CONTRACTS C10")
	assert_eq(to_bedroom.rect, Rect2(35, 575, 180, 180), "CONTRACTS C10")


func test_no_seed_stands_on_a_door_pad_and_everything_is_inside_the_room() -> void:
	for id: StringName in ROOMS:
		var room: RoomDef = _reg().get_room(id)
		for s: EntitySeed in room.seeds:
			if s.parent_seed != &"":
				continue
			assert_true(s.pos.x > 60.0 and s.pos.x < room.size.x - 60.0 and s.pos.y <= room.size.y, "%s/%s is inside the room" % [id, s.seed_id])
			var def: ItemDef = _reg().get_def(s.def) as ItemDef
			if def == null:
				continue
			var box := Rect2(s.pos - def.pivot, def.texture.get_size())
			for door: RoomExit in room.exits:
				assert_false(box.intersects(door.rect), "%s/%s keeps the door pad free" % [id, s.seed_id])
