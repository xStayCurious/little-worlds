extends TestCase
## T24: CharacterRig.apply_appearance and CharacterView applying props.appearance (decisions section 9).

const KID: StringName = &"core:kid"
const LOOK_A: Dictionary = {"skin": "#8A5A3C", "hair": "#112233", "eyes": "#00AA55", "style": "topknot"}
const LOOK_B: Dictionary = {"skin": "#F0BE9C", "hair": "#C7683A", "eyes": "#4A9AAE", "style": "bob"}


func cleanup() -> void:
	super.cleanup()
	EntityFactory.clear()


func _kid(s: CharacterScene, look: Variant = null) -> CharacterView:
	var uid: int = s.spawn(KID)
	if look != null:
		assert_true(s.commands.set_prop(uid, "appearance", look).ok, "set_prop accepts the appearance")
	return s.view(uid)


func _expect_look(view: CharacterView, look: Dictionary, label: String) -> void:
	var rig: CharacterRig = view.rig
	assert_eq(rig.parts[&"head"].self_modulate, Color.html(look["skin"]), label + " skin")
	assert_eq(rig.parts[&"torso"].self_modulate, Color.html(look["skin"]), label + " body skin")
	assert_eq(rig.parts[&"hair_front"].self_modulate, Color.html(look["hair"]), label + " hair")
	assert_eq(rig.parts[&"eyes"].self_modulate, Color.html(look["eyes"]), label + " eyes")
	var hair: Array[Texture2D] = HairStyles.textures(look["style"])
	assert_eq(rig.parts[&"hair_back"].texture, hair[0], label + " back hair")
	assert_eq(rig.parts[&"hair_front"].texture, hair[1], label + " front hair")


func _all_valid(view: CharacterView, label: String) -> void:
	assert_not_null(view.rig.parts[&"hair_front"].texture, label + ": hair texture")
	for part: StringName in PartLayout.TINT:
		var c: Color = view.rig.parts[part].self_modulate
		assert_true(c.a == 1.0 and c.r >= 0.0 and c.r <= 1.0 and c.g >= 0.0 and c.g <= 1.0 and c.b >= 0.0 and c.b <= 1.0, "%s: %s colour %s" % [label, part, c])


func test_core_kid_is_a_template_with_the_same_rig() -> void:
	var s: CharacterScene = CharacterScene.create(self)
	var kid: CharacterDef = s.commands.content.get_def(KID) as CharacterDef
	var juniper: CharacterDef = s.commands.content.get_def(&"core:juniper") as CharacterDef
	assert_eq(s.commands.content.validate(), PackedStringArray())
	assert_eq(kid.body_shape, juniper.body_shape)
	assert_eq(kid.joints, juniper.joints)
	assert_eq(kid.parts.keys(), juniper.parts.keys())
	assert_eq(kid.expressions.keys(), juniper.expressions.keys())
	assert_ne(kid.palette[&"skin"], juniper.palette[&"skin"], "its own neutral default look")
	assert_not_null(s.commands.content.get_cap(kid, DraggableCap))
	assert_eq(_kid(s).rig.def(), kid)


func test_appearance_prop_recolours_and_rerenders_on_state_change() -> void:
	var s: CharacterScene = CharacterScene.create(self)
	var view: CharacterView = _kid(s)
	var default_skin: Color = view.rig.parts[&"head"].self_modulate
	assert_eq(default_skin, s.commands.content.get_def(KID).palette[&"skin"], "no appearance: the def's palette")
	assert_true(s.commands.set_prop(view.uid, "appearance", LOOK_A).ok)
	_expect_look(view, LOOK_A, "after set_prop")
	assert_true(s.commands.set_prop(view.uid, "appearance", LOOK_B).ok)
	_expect_look(view, LOOK_B, "second change")
	assert_true(s.commands.set_prop(view.uid, "appearance", {"skin": "#102030"}).ok)
	assert_eq(view.rig.parts[&"head"].self_modulate, Color.html("#102030"), "partial: given key applies")
	assert_eq(view.rig.parts[&"eyes"].self_modulate, s.commands.content.get_def(KID).palette[&"eyes"], "partial: the rest is the def's")


func test_two_entities_of_one_template_stay_independent() -> void:
	var s: CharacterScene = CharacterScene.create(self)
	var a: CharacterView = _kid(s, LOOK_A)
	var b: CharacterView = _kid(s, LOOK_B)
	var c: CharacterView = _kid(s)
	_expect_look(a, LOOK_A, "a")
	_expect_look(b, LOOK_B, "b")
	assert_eq(c.rig.parts[&"head"].self_modulate, s.commands.content.get_def(KID).palette[&"skin"], "c keeps the template look")
	assert_true(s.commands.set_prop(a.uid, "appearance", LOOK_B).ok)
	_expect_look(a, LOOK_B, "a changed")
	_expect_look(b, LOOK_B, "b untouched")
	assert_eq(c.rig.parts[&"hair_front"].texture, s.commands.content.get_def(KID).parts[&"hair_front"], "c untouched")


func test_look_survives_poses_flip_and_animations() -> void:
	var s: CharacterScene = CharacterScene.create(self)
	var view: CharacterView = _kid(s, LOOK_A)
	view.react()
	view.rig.player.advance(0.5)
	_expect_look(view, LOOK_A, "wave")
	view.react()
	view.rig.player.advance(0.5)
	_expect_look(view, LOOK_A, "hop")
	view.set_lifted(true)
	view.rig.player.advance(0.5)
	_expect_look(view, LOOK_A, "held")
	view.set_lifted(false)
	s.commands.set_flip(view.uid, true)
	_expect_look(view, LOOK_A, "flipped")
	view.rig.blink()
	view.play_squash(0.2)
	_expect_look(view, LOOK_A, "squash+blink")
	assert_true(s.commands.attach(view.uid, s.bed, &"lie").ok)
	view.rig.player.advance(1.0)
	_expect_look(view, LOOK_A, "lying")
	assert_true(s.commands.attach(view.uid, s.bed, &"sit").ok)
	_expect_look(view, LOOK_A, "sitting")
	view.rig.setup(view.rig.def())   # a rebuilt rig keeps the look too
	_expect_look(view, LOOK_A, "after setup")


func test_bad_or_partial_appearances_fall_back_safely() -> void:
	var s: CharacterScene = CharacterScene.create(self)
	var view: CharacterView = _kid(s)
	var def: CharacterDef = view.rig.def()
	var rig: CharacterRig = view.rig
	var bad: Array[Dictionary] = [
		{}, {"skin": 5}, {"skin": null, "hair": [], "eyes": {}}, {"skin": "red"}, {"skin": "#12"}, {"skin": "#GGHHII"},
		{"skin": "#1234567"}, {"skin": "-12345"}, {"skin": "0x1234"}, {"skin": ""}, {"style": "mohawk"}, {"style": 3},
		{"style": null}, {"unknown": "x"}, {"hair": "#FFFFFF80"}, {"eyes": Color.RED},
	]
	for look: Dictionary in bad:
		rig.apply_appearance(look)   # must not crash
		_all_valid(view, var_to_str(look))
		assert_eq(rig.parts[&"head"].self_modulate, def.palette[&"skin"], "bad skin falls back: %s" % var_to_str(look))
		assert_eq(rig.parts[&"hair_front"].texture, def.parts[&"hair_front"], "bad style falls back: %s" % var_to_str(look))
	rig.apply_appearance({"skin": "#102030", "style": "nope", "eyes": "zzz"})
	assert_eq(rig.parts[&"head"].self_modulate, Color.html("#102030"), "valid keys still apply")
	assert_eq(rig.parts[&"eyes"].self_modulate, def.palette[&"eyes"])
	# bad prop values through the view path
	for value: Variant in ["nonsense", 7, [1, 2], {"skin": "bogus"}]:
		s.commands.set_prop(view.uid, "appearance", value)   # may be rejected; either way the view must stay valid
		_all_valid(view, "prop %s" % var_to_str(value))
	assert_true(rig.parts[&"head"].self_modulate == def.palette[&"skin"], "view fell back to the def look")
	rig.apply_appearance({"skin": "#abcdef"})   # lower case is fine
	assert_eq(rig.parts[&"head"].self_modulate, Color.html("#abcdef"))
	rig.apply_appearance({})
	assert_eq(rig.parts[&"head"].self_modulate, def.palette[&"skin"], "an empty look resets")


func test_all_four_hairstyles_fit_the_head() -> void:
	var s: CharacterScene = CharacterScene.create(self)
	var view: CharacterView = _kid(s)
	var head: Sprite2D = view.rig.parts[&"head"]
	var head_rect: Rect2 = Rect2(head.texture.get_image().get_used_rect())
	var canvas := Rect2(Vector2.ZERO, head.texture.get_size())
	var eyes: Image = view.rig.def().expressions[&"neutral"].eyes.get_image()
	assert_eq(HairStyles.IDS.size(), 4)
	for style: StringName in HairStyles.IDS:
		var pair: Array[Texture2D] = HairStyles.textures(style)
		assert_eq(pair.size(), 2, String(style))
		for texture: Texture2D in pair:
			assert_eq(texture.get_size(), head.texture.get_size(), "%s shares the head canvas" % style)
			var used: Rect2 = Rect2(texture.get_image().get_used_rect())
			assert_true(canvas.encloses(used), "%s inside the canvas %s" % [style, used])
			assert_true(used.size.x <= head_rect.size.x + 40.0 and used.size.y <= head_rect.size.y + 40.0, "%s is head sized %s vs %s" % [style, used.size, head_rect.size])
			assert_true(absf(used.get_center().x - head_rect.get_center().x) < 4.0, "%s is centred on the head" % style)
		var front: Image = pair[1].get_image()
		for p: Vector2i in [Vector2i(60, 82), Vector2i(100, 82), Vector2i(60, 90), Vector2i(100, 90)]:
			assert_true(front.get_pixelv(p).a < 0.05 and eyes.get_pixelv(p).a > 0.5, "%s leaves the eyes visible at %s" % [style, p])
		view.rig.apply_appearance({"style": String(style)})
		assert_eq(view.rig.parts[&"hair_front"].texture, pair[1], String(style))
		assert_eq(view.rig.parts[&"hair_back"].texture, pair[0], String(style))
