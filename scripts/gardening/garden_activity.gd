class_name GardenActivity
extends RefCounted

const SOIL_TAG := "garden_soil"
const WATER_TAG := "garden_water"
const EMPTY: StringName = &"empty"


static func is_soil(content: ContentRegistry, plot: EntityState) -> bool:
	return _has_tag(content, plot, SOIL_TAG)


static func accepts_tool(content: ContentRegistry, tool: EntityState, plot: EntityState) -> bool:
	return is_soil(content, plot) and (_has_tag(content, tool, WATER_TAG) or _crop(content, tool) != null)


static func use_tool(commands: WorldCommands, tool_uid: int, plot_uid: int) -> Result:
	var tool: EntityState = commands.state.get_entity(tool_uid)
	var plot: EntityState = commands.state.get_entity(plot_uid)
	if not accepts_tool(commands.content, tool, plot) or tool.room_id != plot.room_id:
		return Result.fail(&"bad_slot")
	var stage: StringName = StringName(plot.props.get("state", EMPTY))
	var packet: GardenCropCap = _crop(commands.content, tool)
	if packet != null:
		if stage != EMPTY:
			return Result.fail(&"occupied")
		if not _usable_crop(commands.content, packet, plot.def_id):
			return Result.fail(&"bad_value")
		return commands.set_state(plot_uid, packet.stages[0])

	var growing: GardenCropCap = _crop_at(commands.content, stage)
	if growing == null or not _usable_crop(commands.content, growing, plot.def_id):
		return Result.fail(&"bad_value")
	var next: int = growing.stages.find(stage) + 1
	if next >= growing.stages.size():
		return Result.fail(&"occupied")
	return commands.set_state(plot_uid, growing.stages[next])


static func harvest(commands: WorldCommands, plot_uid: int, placement: Vector2) -> int:
	var plot: EntityState = commands.state.get_entity(plot_uid)
	if not is_soil(commands.content, plot):
		return 0
	var stage: StringName = StringName(plot.props.get("state", EMPTY))
	var crop: GardenCropCap = _crop_at(commands.content, stage)
	if crop == null or not _usable_crop(commands.content, crop, plot.def_id) or crop.stages.back() != stage:
		return 0
	var uid: int = commands.spawn(crop.produce_id, plot.room_id, placement)
	if uid != 0 and not commands.set_state(plot_uid, EMPTY).ok:
		commands.despawn(uid)
		return 0
	return uid


static func _has_tag(content: ContentRegistry, entity: EntityState, tag: String) -> bool:
	var def: EntityDef = content.get_def(entity.def_id) if entity != null else null
	return def != null and tag in def.tags


static func _crop(content: ContentRegistry, entity: EntityState) -> GardenCropCap:
	return WorldRules.cap_of(content, entity.def_id, GardenCropCap) as GardenCropCap if entity != null else null


static func _crop_at(content: ContentRegistry, stage: StringName) -> GardenCropCap:
	if stage != EMPTY:
		for id: StringName in content.def_ids():
			var crop: GardenCropCap = WorldRules.cap_of(content, id, GardenCropCap) as GardenCropCap
			if crop != null and stage in crop.stages:
				return crop
	return null


static func _usable_crop(content: ContentRegistry, crop: GardenCropCap, plot: StringName) -> bool:
	if not crop.validate().is_empty() or WorldRules.cap_of(content, crop.produce_id, DraggableCap) == null:
		return false
	var states: Array[String] = WorldRules.state_ids(content, plot)
	for stage: StringName in crop.stages:
		if not String(stage) in states:
			return false
	return String(EMPTY) in states
