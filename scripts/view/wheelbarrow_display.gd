class_name WheelbarrowDisplay
extends RefCounted

const FRONT: Texture2D = preload("res://assets/core/garden/toys/wheelbarrow_front.svg")
const CENTERS: Array[Vector2] = [Vector2(-76, -124), Vector2(-18, -124), Vector2(40, -124)]
const LIMIT: float = 54.0


static func draw(view: ItemView) -> void:
	var contents: Array[EntityState] = view.commands.state.children_of(view.uid, WorldCommands.CONTENTS)
	var shown: int = mini(contents.size(), CENTERS.size())
	for index: int in shown:
		var item: EntityState = contents[contents.size() - shown + index]
		var def: ItemDef = view.commands.content.get_def(item.def_id) as ItemDef
		var texture: Texture2D = ItemView.texture_for(view.commands.content, def, item)
		if texture == null:
			continue
		var native: Vector2 = texture.get_size()
		var size: Vector2 = native * minf(1.0, LIMIT / maxf(native.x, native.y))
		var rect := Rect2(CENTERS[index] - size * 0.5, size)
		if item.flip:
			rect.position.x += rect.size.x
			rect.size.x = -rect.size.x
		view.draw_texture_rect(texture, rect, false)
	view.draw_texture(FRONT, -view.def().pivot)
	if contents.size() > CENTERS.size():
		for offset: float in [-10.0, 0.0, 10.0]:
			view.draw_circle(Vector2(50.0 + offset, -73.0), 3.5, Color("#84502c"), true, -1.0, true)
