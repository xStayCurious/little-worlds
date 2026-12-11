class_name RoomDef
extends Resource

@export var id: StringName
## >= 1920 x 1440 (see ART_GUIDE bleed rule).
@export var size: Vector2
## Single-texture backdrop. Optional when `background_panels` is set (rooms wider than one texture).
@export var background: Texture2D
## Ordered back to front; together they must cover the whole room.
@export var background_panels: Array[RoomPanel]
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
	if background == null and background_panels.is_empty():
		errors.append("background is null")
	errors.append_array(_panel_errors())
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


## Panels must lie inside the room and leave no uncovered cell (a gap would show the clear colour).
func _panel_errors() -> PackedStringArray:
	var errors := PackedStringArray()
	var room_rect := Rect2(Vector2.ZERO, size).grow(1.0)
	var valid: Array[Rect2] = []
	for i: int in background_panels.size():
		var panel: RoomPanel = background_panels[i]
		if panel == null:
			errors.append("background_panels[%d] is null" % i)
			continue
		var problems: PackedStringArray = panel.validate()
		errors.append_array(ContentUtil.prefixed(problems, "background_panels[%d]" % i))
		if problems.is_empty():
			if not room_rect.encloses(panel.rect):
				errors.append("background_panels[%d] rect %s leaves the room" % [i, panel.rect])
			valid.append(panel.rect)
	if background == null and errors.is_empty() and not _covers_room(valid):
		errors.append("background_panels leave part of the room uncovered")
	return errors


func _covers_room(rects: Array[Rect2]) -> bool:
	var step: float = 40.0
	var y: float = step * 0.5
	while y < size.y:
		var x: float = step * 0.5
		while x < size.x:
			var hit: bool = false
			for r: Rect2 in rects:
				if r.has_point(Vector2(x, y)):
					hit = true
					break
			if not hit:
				return false
			x += step
		y += step
	return true
