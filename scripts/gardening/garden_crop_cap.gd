class_name GardenCropCap
extends Capability

@export var produce_id: StringName
@export var stages: Array[StringName]


func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if not ContentUtil.is_valid_id(produce_id):
		errors.append("garden crop needs a valid produce id")
	if stages.size() != 3:
		errors.append("garden crop needs planted, sprout and mature stages")
	var seen: Array[StringName] = []
	for stage: StringName in stages:
		if stage == &"" or stage == &"empty" or seen.has(stage):
			errors.append("garden crop stages must be distinct and nonempty")
		seen.append(stage)
	return errors
