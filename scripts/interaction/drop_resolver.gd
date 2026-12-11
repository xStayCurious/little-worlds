class_name DropResolver
extends RefCounted

var config: TouchConfig = preload("res://content/core/touch_config.tres")
# Rig views supply the transformed room-space socket rect for this character and slot.
var socket_region: Callable
var _room: RoomView
var _excluded: PackedInt64Array


func resolve(uid: int, land_pos: Vector2, room: RoomView, excluded: PackedInt64Array) -> DropTarget:
	_room = room
	_excluded = excluded
	var state: WorldState = room.commands.state
	var item: EntityState = state.get_entity(uid)
	var room_def: RoomDef = room.commands.content.get_room(room.room_id)
	if item == null or room_def == null or not WorldRules.finite(land_pos):
		return null
	var bounds: Rect2 = room.camera_visible_rect().intersection(Rect2(Vector2.ZERO, room_def.size))
	var pivot: Vector2 = land_pos.clamp(bounds.position, bounds.end)
	var landings: Dictionary[int, float] = {}
	for surface: Surface in RoomGeometry.surfaces(state, room.commands.content, room.room_id):
		if surface.spans(pivot.x) and surface.a.y >= pivot.y - config.surface_tolerance_px:
			landings[surface.owner_uid] = minf(landings.get(surface.owner_uid, INF), surface.a.y)
	var order: Array[int] = room.uids_bottom_to_top()
	order.reverse()
	for owner: int in order:
		if owner == uid or excluded.has(owner) or WorldRules.is_descendant(state, owner, uid):
			continue
		var hitbox: Rect2 = room.entity_hitbox(owner)
		if not hitbox.has_area():
			continue
		var surface_y: float = landings.get(owner, INF)
		var target: DropTarget = _on_entity(item, state.get_entity(owner), pivot, hitbox, surface_y)
		if target != null:
			return target
	var y: float = landings.get(0, room_def.floor_y)
	return DropTarget.at(DropTarget.Kind.FLOOR, 0, &"", Vector2(pivot.x, y))


func apply(uid: int, target: DropTarget) -> Result:
	if not is_instance_valid(_room) or target == null:
		return Result.fail(&"bad_slot")
	var commands: WorldCommands = _room.commands
	var item: EntityState = commands.state.get_entity(uid)
	if item == null:
		return Result.fail(&"unknown_entity")
	if item.room_id != _room.room_id:
		return Result.fail(&"unknown_room")
	if WorldRules.cap_of(commands.content, item.def_id, DraggableCap) == null:
		return Result.fail(&"not_draggable")
	if target.kind == DropTarget.Kind.GARDEN:
		var plot: EntityState = commands.state.get_entity(target.parent_uid)
		if plot == null or plot.room_id != _room.room_id or _excluded.has(plot.uid):
			return Result.fail(&"bad_slot")
		return GardenActivity.use_tool(commands, uid, plot.uid)
	if target.kind == DropTarget.Kind.FLOOR:
		return commands.move(uid, target.land_pos) if item.parent_uid == 0 else commands.detach(uid, target.land_pos)
	var plan: Result = _check(uid, target)
	if not plan.ok:
		return plan
	var result: Result = commands.attach(uid, target.parent_uid, target.slot, target.land_pos)
	for displaced: int in result.displaced:
		_reseat(displaced)
	return result


func _on_entity(item: EntityState, owner: EntityState, p: Vector2, hitbox: Rect2, surface_y: float) -> DropTarget:
	var content: ContentRegistry = _room.commands.content
	var owner_def: EntityDef = content.get_def(owner.def_id)
	if hitbox.has_point(p) and GardenActivity.accepts_tool(content, item, owner):
		return DropTarget.at(DropTarget.Kind.GARDEN, owner.uid, &"", p)
	var candidates: Array[DropTarget] = []
	if owner_def is CharacterDef and socket_region.is_valid():
		var wear: WearableCap = WorldRules.cap_of(content, item.def_id, WearableCap) as WearableCap
		if wear != null and _over_socket(owner.uid, wear.slot, p):
			candidates.append(DropTarget.at(DropTarget.Kind.WEAR, owner.uid, wear.slot, Vector2.ZERO))
		if WorldRules.cap_of(content, item.def_id, HoldableCap) != null and _over_socket(owner.uid, WorldRules.HAND, p):
			candidates.append(DropTarget.at(DropTarget.Kind.HOLD, owner.uid, WorldRules.HAND, Vector2.ZERO))

	var origin: Vector2 = RoomGeometry.room_position(_room.commands.state, owner.uid)
	var anchors: AnchorCap = content.get_cap(owner_def, AnchorCap) as AnchorCap
	if anchors != null and WorldRules.is_character(content, item.def_id):
		var near: float = config.anchor_snap_px
		var anchor: AnchorSpec
		for spec: AnchorSpec in anchors.anchors:
			var offset: Vector2 = Vector2(-spec.pos.x if owner.flip else spec.pos.x, spec.pos.y)
			var distance: float = p.distance_to(origin + offset)
			if distance <= near:
				var candidate: DropTarget = DropTarget.at(DropTarget.Kind.ANCHOR, owner.uid, spec.id, Vector2.ZERO)
				if _check(item.uid, candidate).ok:
					anchor = spec
					near = distance
		if anchor != null:
			candidates.append(DropTarget.at(DropTarget.Kind.ANCHOR, owner.uid, anchor.id, Vector2.ZERO))
	if hitbox.has_point(p) and content.get_cap(owner_def, ContainerCap) != null:
		candidates.append(DropTarget.at(DropTarget.Kind.CONTAINER, owner.uid, WorldRules.CONTENTS, Vector2.ZERO))

	if is_finite(surface_y):
		var offset: Vector2 = Vector2(p.x, surface_y) - origin
		if owner.flip:
			offset.x = -offset.x
		candidates.append(DropTarget.at(DropTarget.Kind.SURFACE, owner.uid, WorldRules.SURFACE, offset))
	for candidate: DropTarget in candidates:
		if _check(item.uid, candidate).ok:
			return candidate
	return null


func _check(uid: int, target: DropTarget) -> Result:
	var commands: WorldCommands = _room.commands
	if _excluded.has(target.parent_uid):
		return Result.fail(&"occupied")
	var owner: EntityState = commands.state.get_entity(target.parent_uid)
	if owner != null and owner.room_id != _room.room_id:
		return Result.fail(&"unknown_room")
	var result: Result = WorldRules.check_attach(commands.state, commands.content, uid, target.parent_uid, target.slot, target.land_pos, true)
	for displaced: int in result.displaced:
		for held: int in _excluded:
			if held == displaced or WorldRules.is_descendant(commands.state, held, displaced):
				return Result.fail(&"occupied")
	return result


func _reseat(uid: int) -> void:
	var commands: WorldCommands = _room.commands
	var e: EntityState = commands.state.get_entity(uid)
	var surfaces: Array[Surface] = RoomGeometry.surfaces(commands.state, commands.content, e.room_id)
	var excluded: PackedInt64Array = _excluded.duplicate()
	excluded.append_array(PackedInt64Array(WorldRules.subtree(commands.state, uid)))
	var surface: Surface = RoomGeometry.surface_below(surfaces, e.pos, config.surface_tolerance_px, excluded)
	if surface == null:
		return
	var land: Vector2 = Vector2(e.pos.x, surface.a.y)
	if surface.owner_uid == 0:
		commands.move(uid, land)
		return
	var offset: Vector2 = land - RoomGeometry.room_position(commands.state, surface.owner_uid)
	if commands.state.get_entity(surface.owner_uid).flip:
		offset.x = -offset.x
	commands.attach(uid, surface.owner_uid, WorldRules.SURFACE, offset)


func _over_socket(uid: int, slot: StringName, p: Vector2) -> bool:
	var region: Rect2 = socket_region.call(uid, slot)
	return region.has_point(p)
