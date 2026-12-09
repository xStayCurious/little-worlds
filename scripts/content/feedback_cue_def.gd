class_name FeedbackCueDef
extends Resource

@export var event: StringName
## &"" = the default cue for this event.
@export var material: StringName
@export var sounds: Array[AudioStream]
@export var pitch_jitter: float = 0.08
@export var particles: PackedScene
@export var haptic_ms: int = 0
@export var squash: float = 0.0


func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if not event in ContentUtil.FEEDBACK_EVENTS:
		errors.append("FeedbackCueDef.event '%s' is not a known feedback event" % event)
	if material != &"" and not material in ContentUtil.MATERIALS:
		errors.append("FeedbackCueDef.material '%s' is not a known material" % material)
	if pitch_jitter < 0.0:
		errors.append("FeedbackCueDef.pitch_jitter must be >= 0")
	if haptic_ms < 0:
		errors.append("FeedbackCueDef.haptic_ms must be >= 0")
	if squash < 0.0:
		errors.append("FeedbackCueDef.squash must be >= 0")
	for i: int in sounds.size():
		if sounds[i] == null:
			errors.append("FeedbackCueDef.sounds[%d] is null" % i)
	return errors
