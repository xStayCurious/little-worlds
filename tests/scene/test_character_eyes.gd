extends TestCase
## T24: the eyes must stay inside the head, at their authored size, through WHOLE animation transitions.
## Regression for the idle blink: a cubic scale key set overshot to 4.4x about half a second before every
## blink and ballooned the eyes past the head (blends into emotes carried it along). Geometry is sampled every
## step of the real CharacterView/RoomView paths, never only at pose endpoints.

const CHARACTERS: Array[StringName] = [&"core:juniper", &"core:theo"]
const STEP: float = 0.02
const TOLERANCE: float = 0.75
const SCALE_TOLERANCE: float = 0.02
## Never keyed at all. The head may rotate but never scale away from 1 (its children ride on it).
const FACE_PARTS: Array[StringName] = [&"eyes", &"mouth", &"hair_back", &"hair_front"]

var _used: Dictionary = {}   # Texture2D -> opaque Rect2 in texture pixels


func cleanup() -> void:
	super.cleanup()
	EntityFactory.clear()


func _used_rect(texture: Texture2D) -> Rect2:
	if not _used.has(texture):
		_used[texture] = Rect2(texture.get_image().get_used_rect())
	return _used[texture]


## Returns "" when fine, else what is wrong. Eye corners are mapped into the head sprite's own space, so the
## test cannot be fooled by the head, flip or landing squash moving the whole character.
func _eye_problem(view: CharacterView) -> String:
	var rig: CharacterRig = view.rig
	var eyes: Sprite2D = rig.parts[&"eyes"]
	var head: Sprite2D = rig.parts[&"head"]
	var ratio: Vector2 = eyes.global_transform.get_scale() / head.global_transform.get_scale()
	if absf(ratio.x - 1.0) > SCALE_TOLERANCE or absf(ratio.y - 1.0) > SCALE_TOLERANCE:
		return "eye scale relative to the head is %s" % ratio
	if (eyes.scale - Vector2.ONE).length() > SCALE_TOLERANCE or not rig.scale.abs().is_equal_approx(Vector2.ONE):
		return "eyes.scale %s rig.scale %s" % [eyes.scale, rig.scale]
	var box: Rect2 = _used_rect(head.texture)
	box.position += head.offset
	var art: Rect2 = _used_rect(eyes.texture)
	art.position += eyes.offset
	var inside: Rect2 = box.grow(TOLERANCE)
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	for corner: Vector2 in [art.position, Vector2(art.end.x, art.position.y), art.end, Vector2(art.position.x, art.end.y)]:
		var p: Vector2 = head.to_local(eyes.to_global(corner))
		low = low.min(p)
		high = high.max(p)
		if not inside.has_point(p):
			return "eye corner %s left the head rect %s" % [p, box]
	var size: Vector2 = high - low
	if size.distance_to(art.size) > 2.0 * TOLERANCE:
		return "eye extent %s differs from the artwork %s" % [size, art.size]
	return ""


## Advances `seconds` in STEP slices (like frames), failing on the first bad sample.
func _run(view: CharacterView, label: String, seconds: float) -> bool:
	var t: float = 0.0
	while t < seconds:
		view.rig.player.advance(STEP)
		var problem: String = _eye_problem(view)
		if problem != "":
			failures.append("%s at +%.2fs: %s" % [label, t, problem])
			return false
		t += STEP
	return true


func _each_character(check: Callable) -> void:
	for id: StringName in CHARACTERS:
		var s: CharacterScene = CharacterScene.create(self)
		var uid: int = s.spawn(id)
		check.call(s, s.view(uid), String(id))


func _idle_at(view: CharacterView, time: float) -> void:
	view.rig.play_pose(&"idle")
	view.rig.player.seek(time, true)


# --- the animation library -----------------------------------------------------------------------

func test_no_animation_keys_a_face_part_scale() -> void:
	var lib: AnimationLibrary = load(CharacterRig.LIBRARY_PATH) as AnimationLibrary
	for pose: StringName in lib.get_animation_list():
		var anim: Animation = lib.get_animation(pose)
		for i: int in anim.get_track_count():
			var node: String = String(anim.track_get_path(i)).get_slice(":", 0).get_file()
			assert_false(node in FACE_PARTS, "%s keys the face part %s (%s)" % [pose, node, anim.track_get_path(i)])
			if node == "head" and String(anim.track_get_path(i)).ends_with(":scale"):
				for k: int in anim.track_get_key_count(i):
					assert_eq(anim.track_get_key_value(i, k), Vector2.ONE, "%s scales the head" % pose)


func test_interpolated_scale_never_leaves_its_key_range() -> void:
	var lib: AnimationLibrary = load(CharacterRig.LIBRARY_PATH) as AnimationLibrary
	for pose: StringName in lib.get_animation_list():
		var anim: Animation = lib.get_animation(pose)
		for i: int in anim.get_track_count():
			if not String(anim.track_get_path(i)).ends_with(":scale"):
				continue
			var low := Vector2(INF, INF)
			var high := Vector2(-INF, -INF)
			for k: int in anim.track_get_key_count(i):
				low = low.min(anim.track_get_key_value(i, k))
				high = high.max(anim.track_get_key_value(i, k))
			var t: float = 0.0
			while t <= anim.length:
				var v: Vector2 = anim.value_track_interpolate(i, t)
				assert_true(v.x >= low.x - 0.05 and v.y >= low.y - 0.05 and v.x <= high.x + 0.05 and v.y <= high.y + 0.05,
					"%s %s overshoots at %.2fs: %s outside %s..%s" % [pose, anim.track_get_path(i), t, v, low, high])
				t += 0.01


# --- whole transitions through CharacterView -----------------------------------------------------

func test_idle_loops_including_the_blink() -> void:
	_each_character(func(_s: CharacterScene, view: CharacterView, who: String) -> void:
		_run(view, who + " idle x2", 7.4)
		view.rig.blink()
		assert_true(view.rig.is_blinking(), who + " blinks")
		_run(view, who + " blink texture", 0.1))


func test_emotes_blended_from_every_idle_phase() -> void:
	_each_character(func(_s: CharacterScene, view: CharacterView, who: String) -> void:
		for phase: float in [0.0, 1.8, 2.5, 2.9, 3.1, 3.22, 3.4, 3.55]:
			_idle_at(view, phase)
			view.react()   # wave
			_run(view, "%s wave from idle %.2f" % [who, phase], 1.8)
			_idle_at(view, phase)
			view.react()   # happy hop
			_run(view, "%s hop from idle %.2f" % [who, phase], 1.4))


func test_wave_into_hop_and_rapid_taps() -> void:
	_each_character(func(_s: CharacterScene, view: CharacterView, who: String) -> void:
		view.react()
		_run(view, who + " wave", 0.5)
		view.react()   # interrupts the wave with the hop
		_run(view, who + " wave->hop", 1.6)
		for tap: int in 16:
			view.react()
			if not _run(view, "%s rapid tap %d" % [who, tap], 0.1):
				return
		_run(view, who + " after the taps", 3.0))


func test_blink_during_an_emote() -> void:
	_each_character(func(_s: CharacterScene, view: CharacterView, who: String) -> void:
		view.rig.blink()
		view.react()
		_run(view, who + " blink+wave", 0.3)
		view.rig.blink()
		view.react()
		_run(view, who + " blink+hop", 1.6))


func test_surprised_while_dragged_and_released() -> void:
	_each_character(func(_s: CharacterScene, view: CharacterView, who: String) -> void:
		view.react()
		_run(view, who + " wave", 0.2)
		view.set_lifted(true)
		assert_eq(view.pose(), &"held_dangle")
		_run(view, who + " held surprised", 2.0)
		view.react()   # tapping while held must not bend the eyes either
		_run(view, who + " held + emote", 1.5)
		view.set_lifted(false)
		_run(view, who + " released", 2.0))


func test_landing_squash_and_flip() -> void:
	_each_character(func(s: CharacterScene, view: CharacterView, who: String) -> void:
		view.play_squash(0.25)
		_run(view, who + " squash", 0.5)
		view.react()
		s.commands.set_flip(view.uid, true)
		assert_eq(view.rig.scale.x, -1.0)
		_run(view, who + " flipped wave", 1.5)
		view.play_squash(0.25)
		view.react()
		_run(view, who + " flipped squash+hop", 1.5)
		s.commands.set_flip(view.uid, false)
		_run(view, who + " unflipped", 1.0))


func test_seated_and_lying() -> void:
	_each_character(func(s: CharacterScene, view: CharacterView, who: String) -> void:
		assert_true(s.commands.attach(view.uid, s.bed, &"sit").ok)
		_run(view, who + " sit", 4.0)
		view.react()
		_run(view, who + " sit + emote", 1.6)
		assert_true(s.commands.attach(view.uid, s.bed, &"lie").ok)
		_run(view, who + " lie", 4.5)
		s.commands.set_flip(s.bed, true)
		_run(view, who + " lie, flipped bed", 1.0))


# --- blinking is a texture swap -------------------------------------------------------------------

func test_blink_swaps_the_texture_and_restores_it() -> void:
	_each_character(func(_s: CharacterScene, view: CharacterView, who: String) -> void:
		var rig: CharacterRig = view.rig
		var open: Texture2D = rig.parts[&"eyes"].texture
		var closed: Texture2D = rig.def().expressions[&"blink"].eyes
		assert_ne(open, closed, who)
		rig.blink()
		assert_eq(rig.parts[&"eyes"].texture, closed, who + " closed")
		assert_eq(rig.parts[&"eyes"].scale, Vector2.ONE, who + " no scaling")
		rig._process(CharacterRig.BLINK_TIME + 0.01)
		assert_eq(rig.parts[&"eyes"].texture, open, who + " reopened")
		rig.set_expression(&"happy")
		rig.blink()
		assert_false(rig.is_blinking(), who + ": only the neutral face blinks")
		rig.set_expression(&"neutral")
		rig.blink()
		rig.set_expression(&"surprised")
		assert_false(rig.is_blinking(), who + ": a new expression cancels the blink")
		assert_eq(rig.parts[&"eyes"].texture, rig.def().expressions[&"surprised"].eyes, who))


func test_a_fresh_character_idles_from_the_start() -> void:
	_each_character(func(_s: CharacterScene, view: CharacterView, who: String) -> void:
		assert_eq(view.rig.current_pose(), &"idle", who))
