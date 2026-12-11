class_name TrayDraw
extends RefCounted
## Wordless icon drawing for the character tray and editor: every control is a picture, never text.

const INK := Color("#513d46")
const CREAM := Color("#fff1ce")
const RIM := Color("#b37563")
const SOFT := Color("#f6dcb0")
const GO := Color("#6fbf8e")
const STOP := Color("#f27c6b")
const GLOW := Color("#ffd15c")

static var _boxes: Dictionary = {}


static func box(canvas: CanvasItem, rect: Rect2, fill: Color, radius: float, border: Color = RIM, width: float = 5.0) -> void:
	var key: String = "%s|%s|%s|%s" % [fill.to_html(), radius, border.to_html(), width]
	var style: StyleBoxFlat = _boxes.get(key) as StyleBoxFlat
	if style == null:
		style = StyleBoxFlat.new()
		style.bg_color = fill
		style.set_corner_radius_all(int(radius))
		style.set_border_width_all(int(width))
		style.border_color = border
		style.anti_aliasing = true
		_boxes[key] = style
	canvas.draw_style_box(style, rect)


static func badge(canvas: CanvasItem, rect: Rect2, fill: Color = CREAM) -> void:
	box(canvas, rect, fill, rect.size.x * 0.5)


## A friendly face: the character button's icon.
static func face(canvas: CanvasItem, rect: Rect2) -> void:
	var c: Vector2 = rect.get_center()
	var r: float = rect.size.x * 0.27
	canvas.draw_circle(c + Vector2(0, r * 0.15), r, Color("#ffd8b8"))
	canvas.draw_arc(c + Vector2(0, r * 0.15), r, 0.0, TAU, 32, INK, 4.0, true)
	canvas.draw_circle(c + Vector2(-r * 0.38, 0), r * 0.1, INK)
	canvas.draw_circle(c + Vector2(r * 0.38, 0), r * 0.1, INK)
	canvas.draw_arc(c + Vector2(0, r * 0.25), r * 0.4, 0.25, PI - 0.25, 12, INK, 4.0, true)
	canvas.draw_arc(c + Vector2(0, -r * 0.45), r * 1.02, PI * 1.12, PI * 1.88, 16, Color("#8a5a3c"), 9.0, true)


static func plus(canvas: CanvasItem, rect: Rect2, color: Color = RIM) -> void:
	var c: Vector2 = rect.get_center()
	var s: float = rect.size.x * 0.22
	canvas.draw_line(c - Vector2(s, 0), c + Vector2(s, 0), color, 9.0, true)
	canvas.draw_line(c - Vector2(0, s), c + Vector2(0, s), color, 9.0, true)


static func cross(canvas: CanvasItem, rect: Rect2, color: Color = INK, width: float = 8.0) -> void:
	var c: Vector2 = rect.get_center()
	var s: float = rect.size.x * 0.2
	canvas.draw_line(c - Vector2(s, s), c + Vector2(s, s), color, width, true)
	canvas.draw_line(c - Vector2(s, -s), c + Vector2(s, -s), color, width, true)


static func check(canvas: CanvasItem, rect: Rect2, color: Color = INK) -> void:
	var c: Vector2 = rect.get_center()
	var s: float = rect.size.x * 0.22
	canvas.draw_polyline(PackedVector2Array([c + Vector2(-s, 0), c + Vector2(-s * 0.2, s * 0.8), c + Vector2(s, -s * 0.7)]), color, 10.0, true)


## A circular arrow: "go back to how it was".
static func reset_arrow(canvas: CanvasItem, rect: Rect2, color: Color = INK) -> void:
	var c: Vector2 = rect.get_center()
	var r: float = rect.size.x * 0.24
	canvas.draw_arc(c, r, -PI * 0.2, PI * 1.45, 24, color, 8.0, true)
	var tip: Vector2 = c + Vector2.from_angle(-PI * 0.2) * r
	canvas.draw_colored_polygon(PackedVector2Array([tip + Vector2(-14, -18), tip + Vector2(16, -4), tip + Vector2(-8, 14)]), color)


## A selection ring around a choice.
static func ring(canvas: CanvasItem, center: Vector2, radius: float) -> void:
	canvas.draw_arc(center, radius + 7.0, 0.0, TAU, 40, GLOW, 8.0, true)
	canvas.draw_arc(center, radius + 7.0, 0.0, TAU, 40, INK, 2.5, true)
