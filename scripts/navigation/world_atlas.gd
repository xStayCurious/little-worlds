class_name WorldAtlas
extends Resource

@export var background: Texture2D
@export var map_icon: Texture2D
@export var regions: Array[MapRegion]


func destination(room_id: StringName) -> MapDestination:
	for region: MapRegion in regions:
		if region == null:
			continue
		for entry: MapDestination in region.destinations:
			if entry != null and entry.room_id == room_id:
				return entry
	return null


func validate(registry: ContentRegistry) -> PackedStringArray:
	var errors := PackedStringArray()
	if background == null or map_icon == null:
		errors.append("map background and map button need artwork")
	var region_ids: Dictionary[StringName, bool] = {}
	var room_ids: Dictionary[StringName, bool] = {}
	for region: MapRegion in regions:
		if region == null or not ContentUtil.is_valid_id(region.id) or region_ids.has(region.id):
			errors.append("invalid or duplicate map region")
			continue
		region_ids[region.id] = true
		for entry: MapDestination in region.destinations:
			if entry == null:
				errors.append("missing map destination")
				continue
			if registry.get_room(entry.room_id) == null or room_ids.has(entry.room_id):
				errors.append("unknown or duplicate destination %s" % entry.room_id)
			room_ids[entry.room_id] = true
			var point: Vector2 = entry.map_position
			if entry.icon == null or not point.is_finite() or point != point.clamp(Vector2.ZERO, Vector2.ONE):
				errors.append("destination %s needs an icon and a normalized map position" % entry.room_id)
	if room_ids.is_empty():
		errors.append("map needs a destination")
	return errors
