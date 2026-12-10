extends TestCase
## RoomView, EntityView, ItemView, EntityFactory (C6). Every test mounts the view in a 1920x1080 SubViewport.
## Fixture content: tests/helpers/world_rig.gd. "den" is seeded with a table (ball and lamp resting on it),
## a lamp, a chest holding a block, a bed and a kid; "attic" has a table and a trunk.

const DEN: StringName = WorldRig.DEN
const ATTIC: StringName = WorldRig.ATTIC


func _entities(rig: ViewRig) -> Node:
	return rig.view.get_node("Entities")


# --- rendering -------------------------------------------------------------------------------------

func test_builds_background_and_every_visible_entity() -> void:
	var rig: ViewRig = ViewRig.mount(self)
	var bg: Sprite2D = rig.view.get_node("Background") as Sprite2D
	assert_eq(bg.texture, rig.world.den.background, "background texture is RoomDef.background")
	for seed_id: StringName in [&"table", &"ball_on_table", &"lamp", &"lamp_on_table", &"chest", &"bed", &"kid"]:
		var view: EntityView = rig.view.view_for(rig.uid(seed_id))
		assert_not_null(view, "view for %s" % seed_id)
		if view != null:
			assert_true(view.visible, "%s is visible" % seed_id)
			assert_true(view is ItemView, "%s is an ItemView by default (character stub too)" % seed_id)
	assert_null(rig.view.view_for(9999), "unknown uid has no view")


func test_top_level_views_follow_z_order() -> void:
	var rig: ViewRig = ViewRig.mount(self)
	var expected: Array[int] = []
	for e: EntityState in rig.world.state.in_room(DEN):
		expected.append(e.uid)
	assert_eq(rig.top_level_uids(), expected, "child order of Entities equals the model z order")
	var table: int = rig.uid(&"table")
	var instance: EntityView = rig.view.view_for(table)
	rig.world.commands.bring_to_front(table)
	assert_eq(rig.top_level_uids().back(), table, "bring_to_front moves the view to the end (drawn last)")
	assert_true(rig.view.view_for(table) == instance, "same instance, not rebuilt")


func test_children_are_node_children_drawn_after_their_parent() -> void:
	var rig: ViewRig = ViewRig.mount(self)
	var table: EntityView = rig.view.view_for(rig.uid(&"table"))
	var ball: EntityView = rig.view.view_for(rig.uid(&"ball_on_table"))
	var lamp: EntityView = rig.view.view_for(rig.uid(&"lamp_on_table"))
	assert_true(ball.get_parent() == table, "ball is a Node child of the table view")
	var order: Array[int] = rig.view.uids_bottom_to_top()
	assert_true(order.find(table.uid) < order.find(ball.uid), "parent before child in draw order")
	var kids: Array[EntityState] = rig.world.state.children_of(table.uid)
	assert_eq(table.get_child(0), rig.view.view_for(kids[0].uid), "first child is the lowest z")
	assert_eq(table.get_child(1), rig.view.view_for(kids[1].uid), "second child is the next z")
	assert_true(ball.get_parent() == lamp.get_parent(), "siblings share the parent view")


func test_surface_child_follows_parent_move_and_flip() -> void:
	var rig: ViewRig = ViewRig.mount(self)
	var table_uid: int = rig.uid(&"table")
	var ball_uid: int = rig.uid(&"ball_on_table")
	var ball: EntityView = rig.view.view_for(ball_uid)
	assert_eq(ball.position, Vector2(-60, -200), "offset from the table's pivot")
	assert_eq(ball.global_position, Vector2(340, 800), "room position")
	rig.world.commands.move(table_uid, Vector2(900, 950))
	assert_true(rig.view.view_for(ball_uid) == ball, "same ball view")
	assert_eq(ball.global_position, Vector2(840, 750), "ball moved with its parent")
	rig.world.commands.set_flip(table_uid, true)
	assert_eq(ball.position, Vector2(60, -200), "flipped parent mirrors the offset x")
	assert_eq(ball.global_position, RoomGeometry.room_position(rig.world.state, ball_uid), "matches RoomGeometry")
	assert_false(ball.is_flipped(), "the child's own flip is separate")
	assert_true(rig.view.view_for(table_uid).is_flipped(), "table view is flipped")


func test_contents_are_hidden_stubs() -> void:
	var rig: ViewRig = ViewRig.mount(self)
	var block: EntityView = rig.view.view_for(rig.uid(&"block_in_chest"))
	assert_not_null(block, "contents keep a stub view so lookups work")
	assert_false(block.visible, "hidden while in a container")
	assert_eq(block.position, Vector2.ZERO)
	assert_eq(rig.view.entity_hitbox(block.uid), Rect2(), "a hidden view has no hit area")
	assert_false(rig.view.uids_bottom_to_top().is_empty())
	var toy: int = rig.world.spawn("t:ball", Vector2(10, 10))
	var visible_before: bool = rig.view.view_for(toy).visible
	assert_true(visible_before)
	rig.world.commands.attach(toy, rig.uid(&"chest"), &"contents")
	assert_false(rig.view.view_for(toy).visible, "moving into the chest hides the same view")
	rig.world.commands.detach(toy, Vector2(30, 30))
	assert_true(rig.view.view_for(toy).visible, "and taking it out shows it again")


func test_orphans_and_their_descendants_are_not_rendered() -> void:
	var rig: ViewRig = ViewRig.mount(self, DEN, false)
	var state := WorldState.new()
	state.active_room = DEN
	state.next_uid = 10
	state.entities[1] = _entity(1, &"t:table", Vector2(500, 900))
	state.entities[2] = _entity(2, &"gone:thing", Vector2(100, 900))
	var kid_of_orphan: EntityState = _entity(3, &"t:ball", Vector2.ZERO)
	kid_of_orphan.parent_uid = 2
	kid_of_orphan.slot = &"surface"
	state.entities[3] = kid_of_orphan
	rig.world.commands.rebind(state)
	assert_not_null(rig.view.view_for(1), "the known def is drawn")
	assert_null(rig.view.view_for(2), "unknown def is not drawn")
	assert_null(rig.view.view_for(3), "its child is not drawn either")
	assert_eq(rig.view.entity_hitbox(2), Rect2())


func test_entities_of_other_rooms_are_not_rendered() -> void:
	var rig: ViewRig = ViewRig.mount(self)
	var before: int = rig.view.uids_bottom_to_top().size()
	var away: int = rig.world.spawn("t:ball", Vector2(5, 5), ATTIC)
	assert_null(rig.view.view_for(away), "spawned in another room: no view")
	assert_eq(rig.view.uids_bottom_to_top().size(), before)
	var attic_table: int = rig.world.spawn("t:table", Vector2(300, 900), ATTIC)
	assert_null(rig.view.view_for(attic_table), "nor are later entities of that room")


func test_state_change_swaps_texture_and_restore_props_refreshes() -> void:
	var rig: ViewRig = ViewRig.mount(self)
	var def: ItemDef = rig.world.registry.get_def(&"t:lamp") as ItemDef
	var off := PlaceholderTexture2D.new()
	var on := PlaceholderTexture2D.new()
	def.texture = off
	var states: Array[StateSpec] = (rig.world.registry.get_cap(def, StatefulCap) as StatefulCap).states
	states[1].texture = on
	var uid: int = rig.uid(&"lamp")
	var view: ItemView = rig.view.view_for(uid) as ItemView
	view.refresh()
	assert_true(view.current_texture() == on, "seeded state is on")
	rig.world.commands.set_state(uid, &"off")
	assert_true(view.current_texture() == off, "off: the state has no texture, so the default shows")
	rig.world.commands.set_state(uid, &"on")
	assert_true(view.current_texture() == on, "STATE_CHANGED refreshed the same view")
	rig.world.commands.restore_props(uid, {"state": "off"})
	assert_true(view.current_texture() == off, "key * (restore_props) refreshes too")
	assert_true(rig.view.view_for(uid) == view)


# --- events: no rebuild ----------------------------------------------------------------------------

func test_spawned_and_despawned_create_and_free_views() -> void:
	var rig: ViewRig = ViewRig.mount(self, DEN, false)
	assert_true(rig.view.uids_bottom_to_top().is_empty(), "empty world, empty room")
	var uid: int = rig.world.spawn("t:ball", Vector2(200, 300))
	var view: EntityView = rig.view.view_for(uid)
	assert_not_null(view, "SPAWNED creates the view")
	assert_eq(view.global_position, Vector2(200, 300))
	assert_eq(view.uid, uid)
	rig.world.commands.despawn(uid)
	assert_null(rig.view.view_for(uid), "DESPAWNED forgets it")
	assert_false(view.is_inside_tree(), "and removes it from the tree")
	await host.get_tree().process_frame
	assert_false(is_instance_valid(view), "and frees it")


func test_despawn_drops_children_to_the_floor_without_rebuilding_them() -> void:
	var rig: ViewRig = ViewRig.mount(self)
	var ball_uid: int = rig.uid(&"ball_on_table")
	var ball: EntityView = rig.view.view_for(ball_uid)
	rig.world.commands.despawn(rig.uid(&"table"))
	assert_true(rig.view.view_for(ball_uid) == ball, "the ball's view survives")
	assert_true(ball.get_parent() == _entities(rig), "now a top-level view")
	assert_eq(ball.global_position, Vector2(340, 800), "where it was in the room")
	var order: Array[int] = rig.top_level_uids()
	assert_true(order.find(ball_uid) >= order.size() - 2, "drawn on top (z stacks above): %s" % [order])


func test_moved_updates_the_same_view() -> void:
	var rig: ViewRig = ViewRig.mount(self)
	var uid: int = rig.uid(&"lamp")
	var view: EntityView = rig.view.view_for(uid)
	rig.world.commands.move(uid, Vector2(123, 456))
	assert_true(rig.view.view_for(uid) == view)
	assert_eq(view.position, Vector2(123, 456))
	var ball: EntityView = rig.view.view_for(rig.uid(&"ball_on_table"))
	rig.world.commands.move(ball.uid, Vector2(-100, -200))
	assert_eq(ball.position, Vector2(-100, -200), "surface child slid along its parent")


func test_detach_without_positions_rereads_the_model() -> void:
	var rig: ViewRig = ViewRig.mount(self)
	var ball_uid: int = rig.uid(&"ball_on_table")
	var ball: EntityView = rig.view.view_for(ball_uid)
	rig.world.commands.detach(ball_uid, Vector2(700, 1000))
	assert_true(rig.view.view_for(ball_uid) == ball, "same instance")
	assert_true(ball.get_parent() == _entities(rig))
	assert_eq(ball.position, Vector2(700, 1000))
	assert_eq(rig.top_level_uids().back(), ball_uid, "z: on top")
	var table: EntityView = rig.view.view_for(rig.uid(&"table"))
	assert_eq(table.get_child_count(), 1, "only the lamp is left on the table")


func test_attach_reparents_and_orders_by_z() -> void:
	var rig: ViewRig = ViewRig.mount(self)
	var table: int = rig.uid(&"table")
	var toy: int = rig.world.spawn("t:block", Vector2(900, 900))
	var view: EntityView = rig.view.view_for(toy)
	rig.world.commands.attach(toy, table, &"surface", Vector2(100, -200))
	assert_true(rig.view.view_for(toy) == view, "same instance")
	assert_true(view.get_parent() == rig.view.view_for(table))
	assert_eq(view.position, Vector2(100, -200))
	assert_eq(view.get_index(), 2, "third child: highest z of the table's three children")
	var kids: Array[EntityState] = rig.world.state.children_of(table)
	for i: int in kids.size():
		assert_eq(rig.view.view_for(kids[i].uid).get_index(), i, "child %d in z order" % i)


func test_cross_room_attach_derives_room_from_the_parent_chain() -> void:
	var rig: ViewRig = ViewRig.mount(self)
	var away: int = rig.world.spawn("t:ball", Vector2(5, 5), ATTIC)
	assert_null(rig.view.view_for(away))
	var table: int = rig.uid(&"table")
	var result: Result = rig.world.commands.attach(away, table, &"surface", Vector2(-80, -200))
	assert_true(result.ok, "attach across rooms")
	var view: EntityView = rig.view.view_for(away)
	assert_not_null(view, "the ball arrives in the den")
	if view != null:
		assert_true(view.get_parent() == rig.view.view_for(table))
	var trunk_ball: int = rig.world.spawn("t:ball", Vector2(5, 5), DEN)
	var den_view: EntityView = rig.view.view_for(trunk_ball)
	assert_not_null(den_view)
	var attic_table: int = rig.world.spawn("t:table", Vector2(300, 900), ATTIC)
	rig.world.commands.attach(trunk_ball, attic_table, &"surface", Vector2(-80, -200))
	assert_null(rig.view.view_for(trunk_ball), "attached to a parent in another room: leaves the view")
	assert_false(den_view.is_inside_tree())


func test_move_to_room_carries_the_subtree_out_and_back() -> void:
	var rig: ViewRig = ViewRig.mount(self)
	var table: int = rig.uid(&"table")
	var ball: int = rig.uid(&"ball_on_table")
	rig.world.commands.move_to_room(table, ATTIC, Vector2(600, 900))
	assert_null(rig.view.view_for(table), "table left the room")
	assert_null(rig.view.view_for(ball), "and its ball with it")
	rig.world.commands.move_to_room(table, DEN, Vector2(650, 950))
	assert_not_null(rig.view.view_for(table), "back again")
	assert_not_null(rig.view.view_for(ball), "the carried descendant is drawn again")
	assert_true(rig.view.view_for(ball).get_parent() == rig.view.view_for(table))
	assert_eq(rig.view.view_for(ball).global_position, Vector2(590, 750))


func test_active_room_change_rebuilds_for_the_new_room() -> void:
	var rig: ViewRig = ViewRig.mount(self)
	var den_table: EntityView = rig.view.view_for(rig.uid(&"table"))
	rig.world.commands.set_active_room(ATTIC)
	assert_eq(rig.view.room_id, ATTIC)
	assert_not_null(rig.view.view_for(rig.uid(&"trunk", ATTIC)), "attic seeds drawn")
	assert_null(rig.view.view_for(rig.uid(&"table")), "den views are gone")
	assert_false(den_table.is_inside_tree())
	assert_eq(rig.view.camera_visible_rect().size, Vector2(1920, 1080))


func test_activating_the_shown_room_again_keeps_the_views() -> void:
	var rig: ViewRig = ViewRig.mount(self, DEN, false)
	rig.world.commands.set_active_room(DEN)
	var table: EntityView = rig.view.view_for(rig.uid(&"table"))
	assert_not_null(table, "seeds arrived as SPAWNED/ATTACHED events, no rebuild needed")
	rig.world.commands.set_active_room(DEN)
	assert_true(rig.view.view_for(rig.uid(&"table")) == table, "same room: no rebuild")
	assert_true(rig.view.view_for(rig.uid(&"ball_on_table")).get_parent() == table)


func test_reset_rebuilds_from_the_new_state() -> void:
	var rig: ViewRig = ViewRig.mount(self)
	var old: EntityView = rig.view.view_for(rig.uid(&"table"))
	var state := WorldState.new()
	state.active_room = DEN
	state.entities[7] = _entity(7, &"t:ball", Vector2(10, 20))
	state.next_uid = 8
	rig.world.commands.rebind(state)
	assert_not_null(rig.view.view_for(7), "entity of the loaded state is drawn")
	assert_null(rig.view.view_for(rig.uid(&"table")), "previous views are gone")
	assert_false(old.is_inside_tree())
	assert_eq(rig.view.uids_bottom_to_top(), [7] as Array[int])


func test_rejected_emits_a_signal_with_the_reason() -> void:
	var rig: ViewRig = ViewRig.mount(self)
	var probe := ViewRig.Probe.new()
	rig.view.rejected.connect(probe.on_rejected)
	var chest: int = rig.uid(&"chest")
	var kid: int = rig.uid(&"kid")
	var result: Result = rig.world.commands.attach(kid, chest, &"contents")
	assert_false(result.ok)
	assert_eq(probe.uids, [kid] as Array[int], "uid of the refused command")
	assert_eq(probe.reasons.size(), 1)
	if probe.reasons.size() == 1:
		assert_eq(probe.reasons[0], result.reason, "the reason")
	assert_eq(rig.world.state.get_entity(kid).parent_uid, 0, "view side effects: none")


func test_views_survive_a_command_burst() -> void:
	var rig: ViewRig = ViewRig.mount(self)
	var before: Dictionary = {}
	for uid: int in rig.view.uids_bottom_to_top():
		before[uid] = rig.view.view_for(uid)
	var lamp: int = rig.uid(&"lamp")
	var c: WorldCommands = rig.world.commands
	c.move(lamp, Vector2(50, 60))
	c.set_flip(lamp, true)
	c.bring_to_front(rig.uid(&"table"))
	c.cycle_state(lamp)
	c.detach(rig.uid(&"ball_on_table"), Vector2(1, 2))
	for uid: int in before:
		assert_true(rig.view.view_for(uid) == before[uid], "view %d is the same instance" % uid)


# --- hit areas -------------------------------------------------------------------------------------

func test_hitbox_is_padded_and_at_least_96_square() -> void:
	var rig: ViewRig = ViewRig.mount(self, DEN, false)
	rig.size_texture(&"t:table", Vector2(320, 192), Vector2(160, 192))
	rig.size_texture(&"t:ball", Vector2(40, 40), Vector2(20, 40))
	var table: int = rig.world.spawn("t:table", Vector2(1000, 800))
	var ball: int = rig.world.spawn("t:ball", Vector2(300, 400))
	rig.view.hit_padding = 10.0
	assert_eq(rig.view.entity_hitbox(table), Rect2(1000 - 170, 800 - 202, 340, 212), "texture rect plus 10 px each side")
	assert_eq(rig.view.entity_hitbox(ball), Rect2(300 - 48, 400 - 68, 96, 96), "small art is grown to 96x96 around its centre")
	rig.view.hit_padding = 0.0
	var box: Rect2 = rig.view.entity_hitbox(ball)
	assert_eq(box.size, Vector2(96, 96), "min size holds with zero padding")
	assert_eq(box.get_center(), Vector2(300, 380), "centred on the art")


func test_hitbox_honours_def_hitbox_flip_and_surface_parent() -> void:
	var rig: ViewRig = ViewRig.mount(self, DEN, false)
	rig.size_texture(&"t:table", Vector2(320, 192), Vector2(160, 192))
	(rig.world.registry.get_def(&"t:table") as ItemDef).hitbox = Rect2(-100, -150, 300, 150)
	var table: int = rig.world.spawn("t:table", Vector2(1000, 800))
	rig.view.hit_padding = 0.0
	assert_eq(rig.view.entity_hitbox(table), Rect2(900, 650, 300, 150), "def hitbox is relative to the pivot")
	rig.world.commands.set_flip(table, true)
	assert_eq(rig.view.entity_hitbox(table), Rect2(800, 650, 300, 150), "flip mirrors it about the pivot")
	var ball: int = rig.world.spawn("t:ball", Vector2(0, 0))
	rig.world.commands.attach(ball, table, &"surface", Vector2(-60, -200))
	var box: Rect2 = rig.view.entity_hitbox(ball)
	assert_true(box.has_point(Vector2(1060, 600)), "ball on a flipped table is mirrored to x+60: %s" % box)
	assert_false(box.has_point(Vector2(940, 600)))


# --- camera ----------------------------------------------------------------------------------------

func test_default_framing_shows_the_safe_band() -> void:
	var rig: ViewRig = ViewRig.mount(self)
	var rect: Rect2 = rig.view.camera_visible_rect()
	assert_eq(rect.size, Vector2(1920, 1080))
	assert_eq(rect.position.y, 180.0, "1080 safe band centred in 1440")
	assert_eq(rect.end.y, 1260.0)
	rig.view.pan_by(Vector2(0, 5000))
	assert_eq(rig.view.camera_visible_rect().position.y, 180.0, "no vertical pan by default")


func test_camera_clamps_at_left_and_right() -> void:
	var rig: ViewRig = ViewRig.mount(self)
	rig.view.pan_by(Vector2(100000, 0))
	assert_eq(rig.view.camera_visible_rect().position.x, 0.0, "left edge")
	rig.view.pan_by(Vector2(-300, 0))
	assert_eq(rig.view.camera_visible_rect().position.x, 300.0, "pan_by: content follows the finger (camera moves +x)")
	rig.view.pan_by(Vector2(-100000, 0))
	assert_eq(rig.view.camera_visible_rect().end.x, 2560.0, "right edge")


func test_camera_clamps_at_top_and_bottom_when_vertical_pan_is_on() -> void:
	var rig: ViewRig = ViewRig.mount(self)
	rig.view.camera.allow_vertical_pan = true
	rig.view.pan_by(Vector2(0, 100000))
	assert_eq(rig.view.camera_visible_rect().position.y, 0.0, "top edge")
	rig.view.pan_by(Vector2(0, -100000))
	assert_eq(rig.view.camera_visible_rect().end.y, 1440.0, "bottom edge")


func test_camera_reclamps_when_the_viewport_changes() -> void:
	var rig: ViewRig = ViewRig.mount(self)
	rig.view.pan_by(Vector2(-100000, 0))
	await rig.resize(Vector2i(1920, 1200))
	var tall: Rect2 = rig.view.camera_visible_rect()
	assert_eq(tall.size, Vector2(1920, 1200), "16:10 sees more height")
	assert_eq(tall.position.y, 120.0, "bleed is revealed symmetrically")
	assert_eq(tall.end.x, 2560.0, "still glued to the right edge")
	await rig.resize(Vector2i(1920, 1440))
	var full: Rect2 = rig.view.camera_visible_rect()
	assert_eq(full.position.y, 0.0, "4:3 shows the whole height")
	assert_eq(full.end.y, 1440.0)
	rig.view.camera.allow_vertical_pan = true
	rig.view.pan_by(Vector2(0, 1000))
	assert_eq(rig.view.camera_visible_rect().position.y, 0.0, "nothing to pan vertically")
	await rig.resize(Vector2i(2400, 1080))
	var wide: Rect2 = rig.view.camera_visible_rect()
	assert_true(wide.position.x >= 0.0 and wide.end.x <= 2560.0, "a wider viewport pulls the camera back inside: %s" % wide)
	await rig.resize(Vector2i(3000, 1080))
	assert_eq(rig.view.camera_visible_rect().get_center().x, 1280.0, "a viewport wider than the room is centred")
	await rig.resize(Vector2i(1920, 1080))
	assert_eq(rig.view.camera_visible_rect().size, Vector2(1920, 1080))


func test_screen_and_room_coordinates_round_trip() -> void:
	var rig: ViewRig = ViewRig.mount(self)
	rig.view.pan_by(Vector2(-250, 0))
	var rect: Rect2 = rig.view.camera_visible_rect()
	assert_eq(rig.view.screen_to_room(Vector2.ZERO), rect.position, "screen origin is the visible rect corner")
	assert_eq(rig.view.screen_to_room(Vector2(1920, 1080)), rect.end)
	for p: Vector2 in [Vector2(10, 20), Vector2(960, 540), Vector2(1900.5, 1000.25)]:
		assert_eq(rig.view.room_to_screen(rig.view.screen_to_room(p)), p, "round trip %s" % p)
	var lamp: EntityView = rig.view.view_for(rig.uid(&"lamp"))
	assert_eq(rig.view.room_to_screen(lamp.global_position), lamp.global_position - rect.position)


func test_camera_limits_are_the_room_rect() -> void:
	var rig: ViewRig = ViewRig.mount(self)
	var cam: Camera2D = rig.view.camera
	assert_eq([cam.limit_left, cam.limit_top, cam.limit_right, cam.limit_bottom], [0, 0, 2560, 1440])


# --- drag layer ------------------------------------------------------------------------------------

func test_lift_and_drop_restore_parent_and_order() -> void:
	var rig: ViewRig = ViewRig.mount(self)
	var ball_uid: int = rig.uid(&"ball_on_table")
	var ball: EntityView = rig.view.view_for(ball_uid)
	var parent: Node = ball.get_parent()
	var index: int = ball.get_index()
	var spot: Vector2 = ball.global_position
	var fingerprint: String = rig.world.state.fingerprint()
	rig.view.lift_view(ball_uid)
	assert_true(ball.get_parent() == rig.view.drag_layer, "in the drag layer")
	assert_eq(ball.global_position, spot, "stays where it is on screen")
	assert_true(ball.is_lifted())
	assert_eq(rig.world.state.fingerprint(), fingerprint, "model untouched (D-021)")
	assert_true(rig.view.view_for(ball_uid) == ball, "lookups still work")
	ball.global_position = Vector2(1000, 300)
	rig.world.commands.set_flip(rig.uid(&"table"), true)
	assert_true(ball.get_parent() == rig.view.drag_layer, "events do not pull a lifted view back")
	assert_eq(ball.global_position, Vector2(1000, 300), "nor move it")
	rig.world.commands.set_flip(rig.uid(&"table"), false)
	rig.view.drop_view(ball_uid)
	assert_false(ball.is_lifted())
	assert_true(ball.get_parent() == parent, "back under the table view")
	assert_eq(ball.get_index(), index, "same sibling position")
	assert_eq(ball.global_position, spot)
	assert_eq(ball.scale, Vector2.ONE)


func test_drop_after_a_model_change_lands_where_the_model_says() -> void:
	var rig: ViewRig = ViewRig.mount(self)
	var lamp_uid: int = rig.world.spawn("t:block", Vector2(100, 100))
	var lamp: EntityView = rig.view.view_for(lamp_uid)
	rig.view.lift_view(lamp_uid)
	rig.world.commands.attach(lamp_uid, rig.uid(&"table"), &"surface", Vector2(100, -200))
	assert_true(lamp.get_parent() == rig.view.drag_layer, "still in the layer until dropped")
	rig.view.drop_view(lamp_uid)
	assert_true(lamp.get_parent() == rig.view.view_for(rig.uid(&"table")), "re-parented per the model")
	assert_eq(lamp.position, Vector2(100, -200))
	assert_eq(lamp.get_index(), 2, "on top of the table's other children")
	rig.view.lift_view(lamp_uid)
	rig.world.commands.despawn(lamp_uid)
	assert_null(rig.view.view_for(lamp_uid), "a lifted view is freed with its entity")
	assert_eq(rig.view.drag_layer.get_child_count(), 0)


func test_lifted_view_carries_its_children_and_has_a_shadow_scale() -> void:
	var rig: ViewRig = ViewRig.mount(self)
	var table: int = rig.uid(&"table")
	var ball: EntityView = rig.view.view_for(rig.uid(&"ball_on_table"))
	rig.view.lift_view(table)
	assert_true(ball.get_parent() == rig.view.view_for(table), "children travel inside the lifted view")
	assert_eq(rig.view.view_for(table).scale, Vector2.ONE * EntityView.LIFT_SCALE)
	rig.view.drop_view(table)
	assert_eq(rig.view.view_for(table).scale, Vector2.ONE)
	assert_eq(rig.top_level_uids().find(table), rig.world.state.in_room(DEN).find(rig.world.get_e(table)), "z slot restored")


func test_squash_is_short_and_returns_to_rest() -> void:
	var rig: ViewRig = ViewRig.mount(self)
	var view: EntityView = rig.view.view_for(rig.uid(&"lamp"))
	assert_true(EntityView.SQUASH_TIME <= 0.25, "tween is at most 250 ms")
	view.play_squash(0.2)
	assert_eq(view.scale, Vector2(1.2, 0.9), "squash 1+a / 1-a*0.5")
	assert_true(view.is_squashing())
	view.set_lifted(true)
	assert_false(view.is_squashing(), "lifting cancels the tween")
	view.set_lifted(false)
	assert_eq(view.scale, Vector2.ONE)


# --- tap registry ----------------------------------------------------------------------------------

func test_tap_handlers_first_true_wins_and_unhandled_is_false() -> void:
	var rig: ViewRig = ViewRig.mount(self)
	var lamp: int = rig.uid(&"lamp")
	var chest: int = rig.uid(&"chest")
	var calls: Array[int] = []
	var first := ViewRig.Probe.new()
	var second := ViewRig.Probe.new()
	var third := ViewRig.Probe.new()
	for entry: Array in [[first, 1], [second, 2], [third, 3]]:
		(entry[0] as ViewRig.Probe).id = entry[1]
		(entry[0] as ViewRig.Probe).shared = calls
	rig.view.register_tap_handler(StatefulCap, first.on_tap)
	rig.view.register_tap_handler(StatefulCap, second.on_tap)
	rig.view.register_tap_handler(ContainerCap, third.on_tap)
	assert_false(rig.view.dispatch_tap(lamp), "all matching handlers declined")
	assert_eq(calls, [1, 2] as Array[int], "both stateful handlers ran, the container one did not")
	second.result = true
	calls.clear()
	assert_true(rig.view.dispatch_tap(lamp), "second handler handled it")
	assert_eq(calls, [1, 2] as Array[int])
	first.result = true
	calls.clear()
	assert_true(rig.view.dispatch_tap(lamp))
	assert_eq(calls, [1] as Array[int], "first true wins; later handlers are not called")
	assert_false(rig.view.dispatch_tap(rig.uid(&"bed")), "no capability match: unhandled")
	assert_false(rig.view.dispatch_tap(31337), "unknown entity: unhandled")
	third.result = true
	assert_true(rig.view.dispatch_tap(chest), "container capability routes to its own handler")
	assert_eq(third.uids.back(), chest)


func test_tap_handler_can_match_a_def_script() -> void:
	var rig: ViewRig = ViewRig.mount(self)
	var probe := ViewRig.Probe.new()
	probe.result = true
	rig.view.register_tap_handler(CharacterDef, probe.on_tap)
	assert_true(rig.view.dispatch_tap(rig.uid(&"kid")), "characters match by def script")
	assert_false(rig.view.dispatch_tap(rig.uid(&"lamp")))


# --- factory ---------------------------------------------------------------------------------------

class CustomView:
	extends ItemView


func test_factory_default_registration_and_clear() -> void:
	EntityFactory.clear()
	var rig: ViewRig = ViewRig.mount(self, DEN, false)
	var e: EntityState = _entity(1, &"t:lamp", Vector2.ZERO)
	var plain: EntityView = EntityFactory.create(e, rig.world.registry.get_def(&"t:lamp"))
	assert_true(plain is ItemView, "ItemView by default")
	plain.free()
	var builder := FactoryProbe.new()
	EntityFactory.register(CharacterDef, builder.build)
	var kid: EntityState = _entity(2, &"t:kid", Vector2.ZERO)
	var built: EntityView = EntityFactory.create(kid, rig.world.registry.get_def(&"t:kid"))
	assert_true(built is CustomView, "registered builder serves CharacterDef")
	assert_eq(builder.seen, [2] as Array[int], "builder receives the EntityState")
	built.free()
	var item: EntityView = EntityFactory.create(e, rig.world.registry.get_def(&"t:lamp"))
	assert_false(item is CustomView, "items still default")
	item.free()
	EntityFactory.register(ItemDef, builder.build)
	item = EntityFactory.create(e, rig.world.registry.get_def(&"t:lamp"))
	assert_true(item is CustomView, "ItemDef builder")
	item.free()
	EntityFactory.clear()
	built = EntityFactory.create(kid, rig.world.registry.get_def(&"t:kid"))
	assert_false(built is CustomView, "clear removes registrations")
	built.free()
	EntityFactory.register(EntityDef, builder.build)
	built = EntityFactory.create(kid, rig.world.registry.get_def(&"t:kid"))
	assert_true(built is CustomView, "a builder for a base def script serves its subclasses")
	built.free()
	EntityFactory.clear()


func test_room_view_uses_registered_builders() -> void:
	EntityFactory.clear()
	var builder := FactoryProbe.new()
	EntityFactory.register(CharacterDef, builder.build)
	var rig: ViewRig = ViewRig.mount(self)
	assert_true(rig.view.view_for(rig.uid(&"kid")) is CustomView, "RoomView builds characters through the factory")
	assert_true(rig.view.view_for(rig.uid(&"lamp")) is ItemView and not rig.view.view_for(rig.uid(&"lamp")) is CustomView)
	EntityFactory.clear()


class FactoryProbe:
	extends RefCounted
	var seen: Array[int] = []

	func build(e: EntityState) -> EntityView:
		seen.append(e.uid)
		return CustomView.new()


# --- shipped placeholder room ----------------------------------------------------------------------

func test_shipped_placeholder_room_renders() -> void:
	EntityFactory.clear()
	var registry := ContentRegistry.new()
	registry.load_index(load("res://content/index.tres") as ContentIndex)
	var commands := WorldCommands.new(WorldState.new(), registry)
	var room_id: StringName = &"core:placeholder_room"
	commands.set_active_room(room_id)
	var rig: ViewRig = ViewRig.mount_commands(self, commands, room_id)
	var table: EntityState = _by_seed(commands.state, &"table")
	var ball: EntityState = _by_seed(commands.state, &"ball_on_table")
	var lamp: EntityState = _by_seed(commands.state, &"lamp")
	var table_view: EntityView = rig.view.view_for(table.uid)
	var ball_view: EntityView = rig.view.view_for(ball.uid)
	assert_not_null(table_view)
	assert_not_null(ball_view)
	assert_true(ball_view.get_parent() == table_view, "ball sits on the table")
	assert_eq(table_view.global_position, Vector2(1500, 1060))
	assert_eq(ball_view.global_position, Vector2(1500, 870))
	assert_eq(rig.view.uids_bottom_to_top().size(), 5, "table, ball, lamp, chest, box")
	var lamp_view: ItemView = rig.view.view_for(lamp.uid) as ItemView
	var off_texture: Texture2D = lamp_view.current_texture()
	assert_not_null(off_texture, "lamp has art")
	commands.cycle_state(lamp.uid)
	assert_true(lamp_view.current_texture() != off_texture, "toggling the lamp swaps its texture")
	assert_eq((rig.view.get_node("Background") as Sprite2D).texture, registry.get_room(room_id).background)
	assert_eq(rig.view.camera_visible_rect().size, Vector2(1920, 1080))
	var hit: Rect2 = rig.view.entity_hitbox(ball.uid)
	assert_true(hit.size.x >= 96.0 and hit.size.y >= 96.0)


func test_view_stops_listening_when_removed() -> void:
	var rig: ViewRig = ViewRig.mount(self)
	var commands: WorldCommands = rig.world.commands
	var connected: int = commands.event.get_connections().size()
	rig.viewport.remove_child(rig.view)
	assert_eq(commands.event.get_connections().size(), connected - 1, "disconnected on exit_tree")
	commands.move(rig.uid(&"lamp"), Vector2(1, 1))
	rig.viewport.add_child(rig.view)
	assert_eq(commands.event.get_connections().size(), connected, "reconnected on enter_tree")


func _entity(uid: int, def_id: StringName, pos: Vector2) -> EntityState:
	var e := EntityState.new()
	e.uid = uid
	e.def_id = def_id
	e.room_id = DEN
	e.pos = pos
	e.z = uid
	return e


func _by_seed(state: WorldState, seed_id: StringName) -> EntityState:
	for e: EntityState in state.entities.values():
		if e.seed_id == seed_id:
			return e
	return null
