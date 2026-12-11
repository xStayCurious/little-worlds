extends TestCase
## T10: the shared character rig, the two shipped characters, poses derived from state, and CharacterView.
## Shipped content supplies the characters; a fixture pack "t" adds a bed with sit and lie anchors.

const ROOM: StringName = &"t:room"
const JUNIPER: StringName = &"core:juniper"
const THEO: StringName = &"core:theo"
const POSES: Array[StringName] = [&"idle", &"held_dangle", &"sit", &"lie", &"wave", &"happy", &"walk_in_place"]


func _registry() -> ContentRegistry:
	var bed: ItemDef = ContentFixtures.item("t:bed", [ContentFixtures.surface()] as Array[Capability])
	var cap := AnchorCap.new()
	var sit: AnchorSpec = ContentFixtures.anchor("sit", &"sit")
	sit.pos = Vector2(170, -237)
	var lie: AnchorSpec = ContentFixtures.anchor("lie", &"lie")
	lie.pos = Vector2(-20, -237)
	cap.anchors = [sit, lie] as Array[AnchorSpec]
	bed.capabilities.append(cap)
	var lamp: ItemDef = ContentFixtures.item("t:lamp")
	var set := DefSet.new()
	set.items = [bed, lamp] as Array[ItemDef]
	var room: RoomDef = ContentFixtures.room(String(ROOM))
	set.rooms = [room] as Array[RoomDef]
	var index := ContentIndex.new()
	var core: ContentIndex = load("res://content/index.tres") as ContentIndex
	var test_pack: PackManifest = ContentFixtures.index("t", [set] as Array[DefSet]).packs[0]
	index.packs = [core.packs[0], test_pack] as Array[PackManifest]
	var registry := ContentRegistry.new()
	registry.load_index(index)
	return registry


func cleanup() -> void:
	super.cleanup()
	EntityFactory.clear()   # the registry is static: never leak CharacterView into other tests


## A mounted view with CharacterView registered; spawns one of each requested character on the floor.
class Scene:
	var rig: ViewRig
	var commands: WorldCommands
	var uids: Array[int] = []
	var bed: int = 0


func _scene(count: int = 1) -> Scene:
	var s := Scene.new()
	EntityFactory.clear()
	s.commands = WorldCommands.new(WorldState.new(), _registry())
	s.rig = ViewRig.mount_commands(self, s.commands, ROOM)
	CharacterView.register(s.rig.view)
	s.commands.set_active_room(ROOM)
	s.bed = s.commands.spawn(&"t:bed", ROOM, Vector2(560, 1060))
	for i: int in count:
		s.uids.append(s.commands.spawn([JUNIPER, THEO][i], ROOM, Vector2(1200 + 200 * i, 1060)))
	return s


func _cv(s: Scene, i: int = 0) -> CharacterView:
	return s.rig.view.view_for(s.uids[i]) as CharacterView


func _eyes_of(view: CharacterView) -> Texture2D:
	return view.rig.parts[&"eyes"].texture


func _expression(def: CharacterDef, name: StringName) -> ExpressionSet:
	return def.expressions[name]


func _settle(view: CharacterView, pose: StringName) -> void:
	view.rig.player.play(pose)
	view.rig.player.seek(0.0, true)


# --- content -----------------------------------------------------------------------------------

func test_two_characters_from_data() -> void:
	var reg: ContentRegistry = _registry()
	assert_eq(reg.validate(), PackedStringArray(), "content validates")
	var a: CharacterDef = reg.get_def(JUNIPER) as CharacterDef
	var b: CharacterDef = reg.get_def(THEO) as CharacterDef
	assert_not_null(a)
	assert_not_null(b)
	assert_eq(a.body_shape, b.body_shape, "one body shape")
	assert_eq(a.joints, b.joints, "same rig layout")
	for key: StringName in [&"skin", &"hair", &"eyes"]:
		assert_ne(a.palette[key], b.palette[key], "palettes differ in %s" % key)
	assert_ne(a.parts[&"hair_front"], b.parts[&"hair_front"], "different hairstyles")
	assert_ne(a.parts[&"hair_back"], b.parts[&"hair_back"])
	assert_eq(a.parts[&"head"], b.parts[&"head"], "head art is shared; hair and palette differ")
	assert_not_null(reg.get_cap(a, DraggableCap))
	for name: StringName in [&"neutral", &"happy", &"surprised", &"sleepy"]:
		assert_true(a.expressions.has(name), "expression %s" % name)


# --- rig ---------------------------------------------------------------------------------------

func test_rig_builds_every_part_from_the_def() -> void:
	var s: Scene = _scene()
	var rig: CharacterRig = _cv(s).rig
	var def: CharacterDef = rig.def()
	assert_eq(rig.parts.size(), ContentUtil.RIG_PARTS.size(), "one node per rig part")
	for part: StringName in ContentUtil.RIG_PARTS:
		var sprite: Sprite2D = rig.parts[part]
		assert_eq(sprite.get_parent(), rig if PartLayout.PARENT[part] == &"" else rig.parts[PartLayout.PARENT[part]], "%s parent" % part)
		var joint: Vector2 = def.joints[part]
		if part == &"eyes":
			joint += Vector2(0, -50)
		assert_eq(sprite.position, joint, "%s sits at its visual joint" % part)
		assert_eq(sprite.offset, -PartLayout.PIVOT[part], "%s rotates about its pivot" % part)
		if part not in [&"eyes", &"mouth"]:
			assert_eq(sprite.texture, def.parts[part], "%s texture" % part)
	assert_eq(rig.parts[&"head"].self_modulate, def.palette[&"skin"], "skin colour through self_modulate")
	assert_eq(rig.parts[&"hair_front"].self_modulate, def.palette[&"hair"])
	assert_eq(rig.parts[&"eyes"].self_modulate, def.palette[&"eyes"])
	assert_eq(rig.parts[&"mouth"].self_modulate, Color.WHITE, "mouth is untinted")


func test_one_shared_material_for_all_parts_and_characters() -> void:
	var s: Scene = _scene(2)
	var material: ShaderMaterial = CharacterRig.shared_material()
	assert_not_null(material.shader)
	assert_eq(material.shader.get_mode(), Shader.MODE_CANVAS_ITEM)
	for i: int in 2:
		for part: StringName in ContentUtil.RIG_PARTS:
			assert_true(_cv(s, i).rig.parts[part].material == material, "%s of character %d uses the shared material" % [part, i])
	assert_true(material.shader.code.contains("COLOR"), "the shader reads the tint from COLOR (self_modulate)")


func test_hairstyle_swap_reuses_the_rig() -> void:
	var s: Scene = _scene(2)
	var rig: CharacterRig = _cv(s, 0).rig
	var nodes_before: int = rig.find_children("*", "Sprite2D", true, false).size()
	var def: CharacterDef = rig.def().duplicate() as CharacterDef
	var other: CharacterDef = _cv(s, 1).rig.def()
	def.parts = def.parts.duplicate()
	def.parts[&"hair_front"] = other.parts[&"hair_front"]
	def.parts[&"hair_back"] = other.parts[&"hair_back"]
	rig.setup(def)
	assert_eq(rig.parts[&"hair_front"].texture, other.parts[&"hair_front"], "hair swapped")
	assert_eq(rig.find_children("*", "Sprite2D", true, false).size(), nodes_before, "no nodes added or removed")
	assert_eq(rig.parts[&"hair_front"].self_modulate, def.palette[&"hair"], "keeps its own hair colour")


func test_sockets_for_every_wear_slot_and_hand() -> void:
	var rig: CharacterRig = _cv(_scene()).rig
	for slot: StringName in [&"head", &"top", &"bottom", &"feet", &"face", &"hand"]:
		assert_not_null(rig.socket(slot), "socket for %s" % slot)
	assert_eq(rig.socket(&"hand").get_parent(), rig.parts[&"hand_r"])
	OutfitLayerer.apply(rig, [] as Array[EntityState])   # T11's stub must exist and accept the call


func test_node_budget_per_character() -> void:
	var rig: CharacterRig = _cv(_scene()).rig
	var count: int = 1
	for child: Node in rig.find_children("*", "", true, false):
		count += 1
	assert_true(count <= 40, "rig has %d nodes" % count)


# --- animation library -------------------------------------------------------------------------

func test_library_has_every_pose_and_only_rotation_scale_tracks() -> void:
	var rig: CharacterRig = _cv(_scene()).rig
	var lib: AnimationLibrary = load(CharacterRig.LIBRARY_PATH) as AnimationLibrary
	for pose: StringName in POSES:
		assert_true(lib.has_animation(pose), "animation %s" % pose)
		var anim: Animation = lib.get_animation(pose)
		var keyed: Dictionary = {}
		for i: int in anim.get_track_count():
			var path: NodePath = anim.track_get_path(i)
			var property: String = path.get_concatenated_subnames()
			var node_path: String = String(path).get_slice(":", 0)
			assert_not_null(rig.get_node_or_null(node_path), "%s: %s resolves" % [pose, path])
			if node_path == "hip":
				assert_true(property in ["position", "rotation"], "%s: hip keys %s" % [pose, property])
			else:
				assert_true(property in ["rotation", "scale"], "%s: %s keys only rotation/scale (%s)" % [pose, node_path, property])
			keyed["%s:%s" % [node_path, property]] = true
		assert_true(keyed.has("hip:position") and keyed.has("hip/torso:rotation") and keyed.has("hip/torso/neck/head:rotation"), "%s keys the core parts" % pose)
	for looping: StringName in [&"idle", &"held_dangle", &"sit", &"lie", &"walk_in_place"]:
		assert_eq(lib.get_animation(looping).loop_mode, Animation.LOOP_LINEAR, "%s loops" % looping)
	for once: StringName in [&"wave", &"happy"]:
		assert_eq(lib.get_animation(once).loop_mode, Animation.LOOP_NONE, "%s is a one-shot" % once)


func test_eyes_stay_at_the_head_eye_line_during_poses_and_emote_blends() -> void:
	var view: CharacterView = _cv(_scene())
	var rig: CharacterRig = view.rig
	var player: AnimationPlayer = rig.player
	var expected: Vector2 = rig.def().joints[&"eyes"] + Vector2(0, -50)
	for pose: StringName in POSES:
		_settle(view, pose)
		if pose == &"held_dangle":
			rig.set_expression(&"surprised")
		var length: float = player.get_animation(pose).length
		for sample: int in 16:
			player.seek(length * sample / 16.0, true)
			assert_true(_eye_center(rig).distance_to(expected) < 0.05, "%s drift at sample %d" % [pose, sample])
	for emote: StringName in [&"wave", &"happy"]:
		_settle(view, &"idle")
		player.seek(3.22, true)
		assert_true(_eye_center(rig).distance_to(expected) < 0.05, "blink eye line moved to %s" % _eye_center(rig))
		rig.set_expression(&"happy")
		rig.play_once(emote)
		for step: int in 12:
			player.advance(0.04)
			assert_true(_eye_center(rig).distance_to(expected) < 0.05, "%s blend drift at step %d" % [emote, step])


func _eye_center(rig: CharacterRig) -> Vector2:
	var eyes: Sprite2D = rig.parts[&"eyes"]
	var head: Sprite2D = rig.parts[&"head"]
	return head.to_local(eyes.to_global(eyes.offset + Vector2(80, 82)))


func test_pose_geometry() -> void:
	var view: CharacterView = _cv(_scene())
	var rig: CharacterRig = view.rig
	_settle(view, &"idle")
	var head: Vector2 = rig.parts[&"head"].position
	var stand_head: Vector2 = rig.to_local(rig.parts[&"head"].global_position)
	assert_true(absf(stand_head.y - (-206.0)) < 4.0, "standing head origin about 206 above the feet (%s)" % stand_head)
	assert_eq(head, rig.def().joints[&"head"])
	_settle(view, &"sit")
	var sit_head: Vector2 = rig.to_local(rig.parts[&"head"].global_position)
	assert_true(absf(sit_head.y - (-132.0)) < 4.0, "seated head is lower (%s)" % sit_head)
	_settle(view, &"lie")
	var lie_head: Vector2 = rig.to_local(rig.parts[&"head"].global_position)
	assert_true(absf(lie_head.x - (-110.0)) < 4.0 and absf(lie_head.y - (-26.0)) < 4.0, "lying head points left, low (%s)" % lie_head)
	var lie_foot: Vector2 = rig.to_local(rig.parts[&"foot_l"].global_position)
	assert_true(lie_foot.x > 40.0, "feet point right (%s)" % lie_foot)
	_settle(view, &"held_dangle")
	var held_hand: Vector2 = rig.to_local(rig.parts[&"hand_l"].global_position)
	assert_true(held_hand.y < stand_head.y, "arms are raised above the head when held (%s)" % held_hand)


# --- view: derived pose, anchors, reactions -----------------------------------------------------

func test_factory_builds_character_views() -> void:
	var s: Scene = _scene(2)
	for i: int in 2:
		assert_not_null(_cv(s, i), "CharacterView for character %d" % i)
	assert_true(s.rig.view.view_for(s.bed) is ItemView, "furniture is still an ItemView")
	assert_eq(_cv(s).pose(), &"idle")
	assert_true(_cv(s).visible)


func test_pose_is_derived_from_lifting() -> void:
	var s: Scene = _scene()
	var view: CharacterView = _cv(s)
	var def: CharacterDef = view.rig.def()
	view.set_lifted(true)
	assert_eq(view.pose(), &"held_dangle")
	assert_eq(_eyes_of(view), _expression(def, &"surprised").eyes, "surprised while held")
	view.set_lifted(false)
	assert_eq(view.pose(), &"idle")
	assert_eq(_eyes_of(view), _expression(def, &"neutral").eyes)


func test_seated_character_is_drawn_at_its_anchor() -> void:
	var s: Scene = _scene()
	var view: CharacterView = _cv(s)
	assert_true(s.commands.attach(s.uids[0], s.bed, &"sit").ok)
	assert_true(view.visible, "an anchor child is drawn, not a hidden stub")
	assert_eq(view.pose(), &"sit")
	assert_eq(view.position, Vector2(170, -237))
	assert_eq(s.rig.view.entity_hitbox(view.uid).get_center(), s.rig.view.to_local(view.global_position) + view.local_bounds().get_center())
	assert_eq(view.get_parent(), s.rig.view.view_for(s.bed), "child view of the bed")
	s.commands.set_flip(s.bed, true)
	assert_eq(view.position, Vector2(-170, -237), "mirrored with a flipped bed")
	s.commands.set_flip(s.bed, false)
	assert_true(s.commands.detach(s.uids[0], Vector2(900, 1060)).ok)
	assert_eq(view.pose(), &"idle")
	assert_eq(view.position, Vector2(900, 1060))


func test_lying_sleeps_and_has_a_wide_hit_area() -> void:
	var s: Scene = _scene()
	var view: CharacterView = _cv(s)
	var stand: Rect2 = s.rig.view.entity_hitbox(s.uids[0])
	assert_true(s.commands.attach(s.uids[0], s.bed, &"lie").ok)
	assert_eq(view.pose(), &"lie")
	assert_eq(_eyes_of(view), _expression(view.rig.def(), &"sleepy").eyes, "sleepy face when lying")
	var lying: Rect2 = s.rig.view.entity_hitbox(s.uids[0])
	assert_true(lying.size.x > lying.size.y, "wider than tall when lying (%s)" % lying)
	assert_true(stand.size.y > stand.size.x, "taller than wide when standing (%s)" % stand)
	assert_true(stand.size.x >= 96.0 and stand.size.y >= 96.0)


func test_flip_mirrors_the_rig() -> void:
	var s: Scene = _scene()
	assert_eq(_cv(s).rig.scale.x, 1.0)
	s.commands.set_flip(s.uids[0], true)
	assert_eq(_cv(s).rig.scale.x, -1.0)


func test_tap_reacts_only_for_characters() -> void:
	var s: Scene = _scene()
	var view: CharacterView = _cv(s)
	assert_true(s.rig.view.dispatch_tap(s.uids[0]), "tapping a character is handled")
	assert_eq(view.rig.current_pose(), &"wave", "first tap waves")
	assert_eq(_eyes_of(view), _expression(view.rig.def(), &"happy").eyes, "happy face")
	assert_true(s.rig.view.dispatch_tap(s.uids[0]))
	assert_eq(view.rig.current_pose(), &"happy", "second tap hops")
	assert_false(s.rig.view.dispatch_tap(s.bed), "furniture is not handled by the character handler")


func test_one_shot_returns_to_the_base_pose() -> void:
	var s: Scene = _scene()
	var view: CharacterView = _cv(s)
	view.react()
	var player: AnimationPlayer = view.rig.player
	player.advance(5.0)   # past the end of the one-shot (and its blend)
	player.advance(0.1)
	assert_eq(view.rig.current_pose(), &"idle", "back to idle after the wave")


func test_landing_squash_shows_a_happy_face() -> void:
	var s: Scene = _scene()
	_cv(s).play_squash(0.1)
	assert_eq(_eyes_of(_cv(s)), _expression(_cv(s).rig.def(), &"happy").eyes)
	assert_true(_cv(s).is_squashing())


func test_standing_hitbox_matches_the_def() -> void:
	var s: Scene = _scene()
	var box: Rect2 = s.rig.view.entity_hitbox(s.uids[0])
	assert_almost_eq(box.size.y, 334.0 + 2.0 * s.rig.view.hit_padding, 0.5)
	assert_almost_eq(box.end.y, 1060.0 + s.rig.view.hit_padding, 0.5, "bottom edge is at the feet")
