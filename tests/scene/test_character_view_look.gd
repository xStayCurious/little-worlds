extends TestCase
## A character that already has a stored look when its view is built (a loaded save, a tray-made character)
## shows that look without a script error (T25 integration regression).


func cleanup() -> void:
	super.cleanup()
	EntityFactory.clear()


func test_a_character_spawned_with_a_look_shows_it_on_first_build() -> void:
	var s: CharacterScene = CharacterScene.create(self)
	var look: Dictionary = {"skin": "#8A5A3C", "hair": "#E5598A", "eyes": "#4F8F5E", "style": "topknot"}
	var uid: int = s.commands.spawn(&"core:kid", CharacterScene.ROOM, Vector2(900, 1060), {"appearance": look})
	var view: CharacterView = s.view(uid)
	assert_not_null(view)
	assert_eq(view.rig.tint(&"hair"), Color.html("#E5598A"))
	assert_eq(view.rig.tint(&"skin"), Color.html("#8A5A3C"))
	s.commands.set_prop(uid, "appearance", "broken")
	assert_eq(view.rig.tint(&"hair"), (s.commands.content.get_def(&"core:kid") as CharacterDef).palette[&"hair"], "a bad value falls back to the def look")
	s.commands.set_prop(uid, "appearance", look)
	assert_eq(view.rig.tint(&"hair"), Color.html("#E5598A"))
