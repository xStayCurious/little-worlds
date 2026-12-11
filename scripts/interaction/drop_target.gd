class_name DropTarget
extends RefCounted

enum Kind { WEAR, HOLD, ANCHOR, CONTAINER, SURFACE, FLOOR, GARDEN }

var kind: Kind
var parent_uid: int
var slot: StringName
var land_pos: Vector2


static func at(type: Kind, parent: int, on_slot: StringName, point: Vector2) -> DropTarget:
	var target := DropTarget.new()
	target.kind = type
	target.parent_uid = parent
	target.slot = on_slot
	target.land_pos = point
	return target
