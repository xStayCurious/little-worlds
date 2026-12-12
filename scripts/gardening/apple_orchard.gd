class_name AppleOrchard
extends RefCounted

const TREE: StringName = &"core:apple_tree"
const APPLE: StringName = &"core:apple"
const PICKED: String = "picked_apples"
const FULL_MASK: int = 0b111
const REPLENISH: int = 3

const BIG_POINTS: Array[Vector2] = [Vector2(-60, 230), Vector2(120, 170), Vector2(-150, 120)]
const SMALL_POINTS: Array[Vector2] = [Vector2(-42, 161), Vector2(84, 119), Vector2(-105, 84)]


static func picked(tree: EntityState) -> int:
	var raw: Variant = tree.props.get(PICKED, 0)
	if raw is int or raw is float:
		var number: float = float(raw)
		if number >= 0.0 and number <= FULL_MASK and number == floorf(number):
			return int(number)
	return 0


static func points(tree: EntityState) -> Array[Vector2]:
	return BIG_POINTS if tree.seed_id == &"apple_tree_big" else SMALL_POINTS


static func hit(tree: EntityState, at: Vector2) -> int:
	var local: Vector2 = at - tree.pos
	var mask: int = picked(tree)
	if mask == FULL_MASK:
		var shape_scale: float = 1.0 if tree.seed_id == &"apple_tree_big" else 0.7
		var canopy: Vector2 = (local - Vector2(20, 155) * shape_scale) / (Vector2(350, 235) * shape_scale)
		var trunk_bottom: float = 735.0 if tree.seed_id == &"apple_tree_big" else 555.0
		var trunk := Rect2(-54.0, 275.0 * shape_scale, 118.0, trunk_bottom - 275.0 * shape_scale)
		return REPLENISH if canopy.length_squared() <= 1.0 or trunk.has_point(local) else -1
	var fruit: Array[Vector2] = points(tree)
	var nearest: int = -1
	var distance: float = 48.0 * 48.0
	for index: int in fruit.size():
		var to_fruit: float = local.distance_squared_to(fruit[index])
		if (mask & (1 << index)) == 0 and to_fruit < distance:
			distance = to_fruit
			nearest = index
	return nearest
