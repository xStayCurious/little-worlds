class_name RoomDef
extends Resource

@export var id: StringName
## >= 1920 x 1440 (see ART_GUIDE bleed rule).
@export var size: Vector2
@export var background: Texture2D
@export var floor_y: float
## Room-level segments, same encoding as SurfaceCap.
@export var surfaces: PackedVector2Array
@export var seeds: Array[EntitySeed]
## Phase 2.
@export var exits: Array[RoomExit]
@export var ambience: AudioStream


func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if not ContentUtil.is_valid_id(id):
		errors.append("id '%s' does not match pack:name" % id)
	if size.x < ContentUtil.MIN_ROOM_SIZE.x or size.y < ContentUtil.MIN_ROOM_SIZE.y:
		errors.append("size %s is below the minimum 1920x1440" % size)
	if background == null:
		errors.append("background is null")
	if floor_y <= 0.0 or floor_y >= size.y:
		errors.append("floor_y %s must lie inside the room height" % floor_y)
	errors.append_array(ContentUtil.segment_errors(surfaces, "RoomDef.surfaces"))
	var ids: Dictionary = {}
	for i: int in seeds.size():
		var entry: EntitySeed = seeds[i]
		if entry == null:
			errors.append("seeds[%d] is null" % i)
			continue
		errors.append_array(ContentUtil.prefixed(entry.validate(), "seeds[%d]" % i))
		if ids.has(entry.seed_id):
			errors.append("duplicate seed_id '%s'" % entry.seed_id)
		ids[entry.seed_id] = true
	for entry: EntitySeed in seeds:
		if entry != null and entry.parent_seed != &"" and not ids.has(entry.parent_seed):
			errors.append("seed '%s' parent_seed '%s' does not exist in this room" % [entry.seed_id, entry.parent_seed])
	errors.append_array(_seed_cycle_errors())
	for i: int in exits.size():
		var exit: RoomExit = exits[i]
		if exit == null:
			errors.append("exits[%d] is null" % i)
		else:
			errors.append_array(ContentUtil.prefixed(exit.validate(), "exits[%d]" % i))
	return errors


func _seed_cycle_errors() -> PackedStringArray:
	var errors := PackedStringArray()
	var parents: Dictionary = {}
	for entry: EntitySeed in seeds:
		if entry != null:
			parents[entry.seed_id] = entry.parent_seed
	for start: StringName in parents:
		var seen: Dictionary = {}
		var current: StringName = start
		while current != &"" and parents.has(current):
			if seen.has(current):
				if current == start and parents[start] != start:
					errors.append("seed '%s' is part of a parent_seed cycle" % start)
				break
			seen[current] = true
			current = parents[current]
	return errors
