class_name AppearanceMenu
extends Node2D
## The character-management menu: big picture choices (skin, hair colour, eye colour, hairstyle), a live preview and a
## confirmed reset. Wordless. Every change is applied straight to the character through CharacterSlots, so the room
## and the tray update live. While it is open it consumes all input.

signal closed

const TAP_SLOP: float = 28.0
const PANEL := Vector2(1700, 900)
const SWATCH: float = 112.0
const STYLE_SIDE: float = 150.0
const GAP: float = 20.0
const ROW_Y: Array[float] = [70.0, 230.0, 390.0, 560.0]
const ROWS: Array[String] = ["skin", "hair", "eyes", "style"]

var commands: WorldCommands
var uid: int = 0
var confirming: bool = false
var _press_start: Dictionary = {}
var _press_target: Dictionary = {}
var _preview: CharacterPortrait
var _origin: CharacterPortrait
var _styles: Array[CharacterPortrait] = []


func _ready() -> void:
	visible = false
	_preview = _make_portrait()
	_origin = _make_portrait()
	for i: int in AppearanceOptions.STYLES.size():
		_styles.append(_make_portrait())


func is_open() -> bool:
	return visible


func open_for(new_uid: int) -> void:
	uid = new_uid
	confirming = false
	visible = true
	refresh()


func close() -> void:
	if visible:
		visible = false
		confirming = false
		_press_start.clear()
		closed.emit()


## Re-reads the character after any change and re-renders the pictures.
func refresh() -> void:
	var e: EntityState = commands.state.get_entity(uid) if commands != null else null
	if e == null or not WorldRules.is_character(commands.content, e.def_id):
		close()
		return
	var def: CharacterDef = commands.content.get_def(e.def_id) as CharacterDef
	var look: Dictionary = CharacterSlots.current_look(commands, e)
	_preview.show_look(def, look)
	_origin.show_look(def, AppearanceOptions.normalized(e.props.get("appearance_origin"), CharacterSlots.authored_look(commands, e)))
	for i: int in _styles.size():
		var variant: Dictionary = look.duplicate()
		variant["style"] = AppearanceOptions.STYLES[i]
		_styles[i].show_look(def, variant)
	queue_redraw()


func panel_rect() -> Rect2:
	var view: Vector2 = get_viewport_rect().size
	return Rect2((view - PANEL) * 0.5, PANEL)


func close_rect() -> Rect2:
	var p: Rect2 = panel_rect()
	return Rect2(p.end.x - 132.0, p.position.y + 24.0, 108.0, 108.0)


func preview_rect() -> Rect2:
	var p: Rect2 = panel_rect()
	return Rect2(p.position + Vector2(70, 110), Vector2(420, 420))


func reset_rect() -> Rect2:
	var pr: Rect2 = preview_rect()
	return Rect2(pr.get_center().x - 60.0, pr.end.y + 50.0, 120.0, 120.0)


func choice_rect(row: int, index: int) -> Rect2:
	var p: Rect2 = panel_rect()
	var side: float = STYLE_SIDE if row == 3 else SWATCH
	return Rect2(p.position + Vector2(580.0 + index * (side + GAP), ROW_Y[row]), Vector2(side, side))


func confirm_rect() -> Rect2:
	var view: Vector2 = get_viewport_rect().size
	return Rect2((view - Vector2(860, 480)) * 0.5, Vector2(860, 480))


func yes_rect() -> Rect2:
	var c: Rect2 = confirm_rect()
	return Rect2(c.position + Vector2(c.size.x * 0.5 - 250.0, c.size.y - 150.0), Vector2(120, 120))


func no_rect() -> Rect2:
	var c: Rect2 = confirm_rect()
	return Rect2(c.position + Vector2(c.size.x * 0.5 + 130.0, c.size.y - 150.0), Vector2(120, 120))


## Consumes everything while open. A tap on a choice applies it.
func handle(event: InputEvent) -> bool:
	if not visible:
		return false
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event as InputEventScreenTouch
		if touch.canceled:
			_press_start.erase(touch.index)
		elif touch.pressed:
			_press_start[touch.index] = touch.position
			_press_target[touch.index] = target_at(touch.position)
		elif _press_start.has(touch.index):
			var start: Vector2 = _press_start[touch.index]
			var target: Dictionary = _press_target.get(touch.index, {})
			_press_start.erase(touch.index)
			if start.distance_to(touch.position) < TAP_SLOP and target == target_at(touch.position):
				_activate(target)
		return true
	return event is InputEventScreenDrag


func target_at(pos: Vector2) -> Dictionary:
	if confirming:
		if yes_rect().has_point(pos):
			return {"kind": "yes"}
		if no_rect().has_point(pos) or not confirm_rect().has_point(pos):
			return {"kind": "no"}
		return {}
	if close_rect().has_point(pos) or not panel_rect().has_point(pos):
		return {"kind": "close"}
	if reset_rect().has_point(pos):
		return {"kind": "reset"}
	for row: int in ROWS.size():
		for index: int in AppearanceOptions.options_for(ROWS[row]).size():
			if choice_rect(row, index).grow(GAP * 0.4).has_point(pos):
				return {"kind": "pick", "key": ROWS[row], "value": AppearanceOptions.options_for(ROWS[row])[index]}
	return {}


func _activate(target: Dictionary) -> void:
	match target.get("kind", ""):
		"close":
			close()
		"reset":
			confirming = true
			queue_redraw()
		"no":
			confirming = false
			queue_redraw()
		"yes":
			confirming = false
			CharacterSlots.reset_appearance(commands, uid)
			refresh()
		"pick":
			var e: EntityState = commands.state.get_entity(uid)
			if e != null:
				var look: Dictionary = CharacterSlots.current_look(commands, e)
				look[target["key"]] = target["value"]
				CharacterSlots.set_appearance(commands, uid, look)
				refresh()


func _draw() -> void:
	if not visible:
		return
	var view: Vector2 = get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, view), Color(TrayDraw.INK, 0.55))
	var p: Rect2 = panel_rect()
	TrayDraw.box(self, p, TrayDraw.CREAM, 44.0, TrayDraw.RIM, 8.0)
	TrayDraw.box(self, preview_rect(), TrayDraw.SOFT, 40.0)
	draw_texture_rect(_preview.picture(), preview_rect().grow(-12.0), false)
	TrayDraw.badge(self, reset_rect(), TrayDraw.SOFT)
	TrayDraw.reset_arrow(self, reset_rect())
	TrayDraw.badge(self, close_rect(), TrayDraw.SOFT)
	TrayDraw.cross(self, close_rect())
	var e: EntityState = commands.state.get_entity(uid)
	if e == null:
		return
	var look: Dictionary = CharacterSlots.current_look(commands, e)
	for row: int in ROWS.size():
		var key: String = ROWS[row]
		var options: Array[String] = AppearanceOptions.options_for(key)
		for index: int in options.size():
			var rect: Rect2 = choice_rect(row, index)
			var selected: bool = look.get(key) == options[index]
			if key == "style":
				TrayDraw.box(self, rect, TrayDraw.SOFT, 28.0)
				draw_texture_rect(_styles[index].picture(), rect.grow(-6.0), false)
			else:
				_draw_swatch(key, rect, AppearanceOptions.color_of(options[index]))
			if selected:
				TrayDraw.ring(self, rect.get_center(), rect.size.x * 0.5)
	if confirming:
		_draw_confirm()


func _draw_swatch(key: String, rect: Rect2, color: Color) -> void:
	var c: Vector2 = rect.get_center()
	var r: float = rect.size.x * 0.5
	match key:
		"skin":
			draw_circle(c, r, color)
			draw_arc(c, r, 0.0, TAU, 32, TrayDraw.INK, 4.0, true)
			draw_circle(c + Vector2(-r * 0.32, -r * 0.05), r * 0.08, TrayDraw.INK)
			draw_circle(c + Vector2(r * 0.32, -r * 0.05), r * 0.08, TrayDraw.INK)
			draw_arc(c + Vector2(0, r * 0.12), r * 0.36, 0.3, PI - 0.3, 10, TrayDraw.INK, 4.0, true)
		"hair":
			draw_circle(c, r, TrayDraw.SOFT)
			draw_circle(c + Vector2(0, -r * 0.1), r * 0.78, color)
			draw_arc(c, r, 0.0, TAU, 32, TrayDraw.INK, 4.0, true)
			draw_arc(c + Vector2(0, r * 0.2), r * 0.62, PI * 1.05, PI * 1.95, 16, Color(1, 1, 1, 0.45), 6.0, true)
		_:
			draw_circle(c, r, TrayDraw.SOFT)
			draw_arc(c, r, 0.0, TAU, 32, TrayDraw.INK, 4.0, true)
			draw_circle(c, r * 0.62, Color.WHITE)
			draw_circle(c, r * 0.46, color)
			draw_circle(c, r * 0.2, TrayDraw.INK)
			draw_circle(c + Vector2(-r * 0.14, -r * 0.16), r * 0.1, Color.WHITE)


func _draw_confirm() -> void:
	var box: Rect2 = confirm_rect()
	draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), Color(TrayDraw.INK, 0.35))
	TrayDraw.box(self, box, TrayDraw.CREAM, 40.0, TrayDraw.RIM, 8.0)
	var now: Rect2 = Rect2(box.position + Vector2(70, 50), Vector2(250, 250))
	var after: Rect2 = Rect2(box.end - Vector2(320, 250 + 130), Vector2(250, 250))
	TrayDraw.box(self, now, TrayDraw.SOFT, 32.0)
	draw_texture_rect(_preview.picture(), now.grow(-8.0), false)
	TrayDraw.box(self, after, TrayDraw.SOFT, 32.0)
	draw_texture_rect(_origin.picture(), after.grow(-8.0), false)
	var mid: Vector2 = Vector2(box.get_center().x, now.get_center().y)
	draw_line(mid - Vector2(70, 0), mid + Vector2(60, 0), TrayDraw.INK, 9.0, true)
	draw_colored_polygon(PackedVector2Array([mid + Vector2(30, -34), mid + Vector2(86, 0), mid + Vector2(30, 34)]), TrayDraw.INK)
	TrayDraw.badge(self, yes_rect(), TrayDraw.GO)
	TrayDraw.check(self, yes_rect(), Color.WHITE)
	TrayDraw.badge(self, no_rect(), TrayDraw.STOP)
	TrayDraw.cross(self, no_rect(), Color.WHITE)


func _make_portrait() -> CharacterPortrait:
	var portrait := CharacterPortrait.new()
	add_child(portrait)
	return portrait
