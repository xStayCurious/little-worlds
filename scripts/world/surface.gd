class_name Surface
extends RefCounted
## A horizontal walkable segment in room space. owner_uid 0 means the room itself.

var owner_uid: int = 0
var a: Vector2 = Vector2.ZERO
var b: Vector2 = Vector2.ZERO


static func make(owner: int, from: Vector2, to: Vector2) -> Surface:
	var s := Surface.new()
	s.owner_uid = owner
	s.a = from if from.x <= to.x else to
	s.b = to if from.x <= to.x else from
	return s


func spans(x: float) -> bool:
	return x >= a.x and x <= b.x
