class_name CharacterTray
extends Node2D
## The global character tray (T25): a floating button that opens five slot portraits. Tap a portrait to manage that
## character, tap an empty slot to meet a new random character, drag a portrait into the room to bring that exact
## character there. A successful drop closes the tray; a cancelled or rejected one changes nothing and keeps it open.
## The tray holds no data of its own: it shows the characters that exist (CharacterSlots), so it cannot duplicate one.

const INSET: float = 26.0
const BUTTON: float = 124.0
const SLOT: float = 150.0
const GAP: float = 14.0
const PAD: float = 18.0
const SLOP: float = 26.0
## A dropped character's feet land this far below the finger, so the finger holds its head.
const FEET_BELOW_FINGER: float = 90.0
const GHOST: float = 170.0
## A new character keeps this much floor between itself and the others.
const CLEAR_SPACING: float = 150.0

class Press:
	var kind: int
	var slot: int
	var uid: int
	var start: Vector2

enum Kind { BUTTON, SLOT, PANEL }

var room: RoomView
var drag: DragController
var navigator: WorldNavigator
var menu: AppearanceMenu
var tray_open: bool = false
## The shared body template new characters are made from.
var template: StringName = CharacterSlots.TEMPLATE
var rng := RandomNumberGenerator.new()
var _commands: WorldCommands
var _portraits: Dictionary[int, CharacterPortrait] = {}
var _presses: Dictionary[int, Press] = {}
var _ghost_uid: int = 0
var _ghost_finger: int = -1
var _ghost_pos: Vector2
var _ghost_home: Tween
var _redraw_frames: int = 0


func _ready() -> void:
	rng.randomize()
	_commands = room.commands
	_commands.event.connect(_on_event)
	if navigator != null:
		navigator.previews_cancelled.connect(_clear_gestures)
	CharacterSlots.ensure(_commands)
	menu = AppearanceMenu.new()
	menu.commands = _commands
	menu.closed.connect(queue_redraw)
	add_child(menu)


func _exit_tree() -> void:
	if _commands != null and _commands.event.is_connected(_on_event):
		_commands.event.disconnect(_on_event)


func button_rect() -> Rect2:
	var view: Vector2 = get_viewport_rect().size
	var side: float = minf(BUTTON, view.y * 0.17)
	return Rect2(Vector2(view.x - INSET - side, INSET), Vector2.ONE * side)


func panel_rect() -> Rect2:
	var button: Rect2 = button_rect()
	var width: float = PAD * 2.0 + SLOT * CharacterSlots.COUNT + GAP * (CharacterSlots.COUNT - 1)
	return Rect2(button.position.x - 16.0 - width, INSET, width, SLOT + PAD * 2.0)


func slot_rect(slot: int) -> Rect2:
	var panel: Rect2 = panel_rect()
	return Rect2(panel.position + Vector2(PAD + (slot - 1) * (SLOT + GAP), PAD), Vector2.ONE * SLOT)


func set_open(opened: bool) -> void:
	if opened and not tray_open:
		drag.cancel_all()
	tray_open = opened
	queue_redraw()


func is_blocking(pos: Vector2) -> bool:
	if _hidden():
		return false
	return button_rect().has_point(pos) or (tray_open and panel_rect().has_point(pos)) or menu.is_open()


func handle(event: InputEvent) -> bool:
	if _hidden():
		return false
	if menu.is_open():
		return menu.handle(event)
	if event is InputEventScreenTouch:
		return _handle_touch(event as InputEventScreenTouch)
	if event is InputEventScreenDrag:
		return _handle_drag(event as InputEventScreenDrag)
	return false


func _input(event: InputEvent) -> void:
	if handle(event):
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if menu != null and menu.is_open():
			menu.close()
		elif tray_open:
			set_open(false)
	elif what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_clear_gestures()


func _clear_gestures() -> void:
	_presses.clear()
	_ghost_finger = -1
	_stop_home()
	_ghost_uid = 0
	queue_redraw()


func _hidden() -> bool:
	return navigator != null and navigator.overlay != null and navigator.overlay.map_open


func _handle_touch(touch: InputEventScreenTouch) -> bool:
	var press: Press = _presses.get(touch.index)
	if touch.canceled:
		_presses.erase(touch.index)
		if touch.index == _ghost_finger:
			_cancel_ghost()
		return press != null
	if touch.pressed:
		var made: Press = _press_at(touch.position)
		if made == null:
			return false
		drag.cancel_all()
		made.start = touch.position
		_presses[touch.index] = made
		return true
	_presses.erase(touch.index)
	if press == null:
		return false
	if touch.index == _ghost_finger:
		_drop(touch.position)
		return true
	if press.start.distance_to(touch.position) >= SLOP:
		return true
	_tap(press)
	return true


func _handle_drag(motion: InputEventScreenDrag) -> bool:
	var press: Press = _presses.get(motion.index)
	if press == null:
		return false
	if motion.index == _ghost_finger:
		_ghost_pos = motion.position
		queue_redraw()
	elif press.kind == Kind.SLOT and press.uid != 0 and _ghost_finger == -1 and press.start.distance_to(motion.position) >= SLOP:
		_stop_home()
		_ghost_uid = press.uid
		_ghost_finger = motion.index
		_ghost_pos = motion.position
		queue_redraw()
	return true


func _press_at(pos: Vector2) -> Press:
	var made := Press.new()
	if button_rect().has_point(pos):
		made.kind = Kind.BUTTON
		return made
	if not tray_open or not panel_rect().has_point(pos):
		return null
	made.kind = Kind.PANEL
	for slot: int in range(1, CharacterSlots.COUNT + 1):
		if slot_rect(slot).grow(GAP * 0.5).has_point(pos):
			made.kind = Kind.SLOT
			made.slot = slot
			var e: EntityState = CharacterSlots.in_slot(_commands.state, _commands.content, slot)
			made.uid = e.uid if e != null else 0
	return made


func _tap(press: Press) -> void:
	match press.kind:
		Kind.BUTTON:
			set_open(not tray_open)
		Kind.SLOT:
			if press.uid != 0:
				menu.open_for(press.uid)
			else:
				_create(press.slot)
	queue_redraw()


func _create(slot: int) -> void:
	var def: RoomDef = _commands.content.get_room(room.room_id)
	var visible_rect: Rect2 = room.camera_visible_rect().intersection(Rect2(Vector2.ZERO, def.size))
	var uid: int = CharacterSlots.create_in_slot(_commands, slot, room.room_id, Vector2(free_floor_x(visible_rect), def.floor_y), rng, template)
	if uid != 0:
		var view: EntityView = room.view_for(uid)
		if view != null:
			view.play_squash(0.08)


## The visible floor spot nearest the screen centre with no character standing too close.
func free_floor_x(visible_rect: Rect2) -> float:
	var centre: float = visible_rect.get_center().x
	var taken: Array[float] = []
	for e: EntityState in CharacterSlots.characters(_commands.state, _commands.content):
		if e.room_id == room.room_id and e.parent_uid == 0:
			taken.append(e.pos.x)
	for step: int in 12:
		for side: float in [1.0, -1.0]:
			var x: float = centre + side * step * CLEAR_SPACING
			if x < visible_rect.position.x + 80.0 or x > visible_rect.end.x - 80.0:
				continue
			var clear: bool = true
			for other: float in taken:
				clear = clear and absf(other - x) >= CLEAR_SPACING
			if clear:
				return x
	return centre


## Releases a dragged portrait: only a drop in the room changes anything.
func _drop(screen: Vector2) -> void:
	var uid: int = _ghost_uid
	_ghost_finger = -1
	_ghost_uid = 0
	if uid == 0 or is_blocking(screen) or not get_viewport_rect().has_point(screen) or not WorldRules.finite(screen):
		_return_ghost(screen, uid)
		return
	var def: RoomDef = _commands.content.get_room(room.room_id)
	var bounds: Rect2 = room.camera_visible_rect().intersection(Rect2(Vector2.ZERO, def.size))
	var pivot: Vector2 = room.screen_to_room(screen) + Vector2(0, FEET_BELOW_FINGER)
	var target: DropTarget = drag.resolver.resolve(uid, pivot, room, PackedInt64Array())
	var floor_pos := Vector2(clampf(pivot.x, bounds.position.x + 40.0, bounds.end.x - 40.0), def.floor_y)
	if not _commands.summon_character(uid, room.room_id, floor_pos).ok:
		_return_ghost(screen, uid)
		return
	if target != null and (target.kind == DropTarget.Kind.ANCHOR or target.kind == DropTarget.Kind.SURFACE):
		drag.resolver.apply(uid, target)
	var view: EntityView = room.view_for(uid)
	if view != null:
		view.play_squash(0.08)
	set_open(false)
	queue_redraw()


func _cancel_ghost() -> void:
	_return_ghost(_ghost_pos, _ghost_uid)
	_ghost_finger = -1
	_ghost_uid = 0


func _return_ghost(from: Vector2, uid: int) -> void:
	var e: EntityState = _commands.state.get_entity(uid)
	var slot: int = CharacterSlots.slot_of(e) if e != null else 0
	if slot == 0:
		queue_redraw()
		return
	_ghost_uid = uid
	_ghost_pos = from
	_stop_home()
	var home: Vector2 = slot_rect(slot).get_center()
	_ghost_home = create_tween()
	_ghost_home.tween_method(_move_ghost, from, home, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_ghost_home.tween_callback(_stop_home)


func _move_ghost(pos: Vector2) -> void:
	_ghost_pos = pos
	queue_redraw()


func _stop_home() -> void:
	if _ghost_home != null:
		_ghost_home.kill()
		_ghost_home = null
		if _ghost_finger == -1:
			_ghost_uid = 0
	queue_redraw()


func _on_event(e: WorldEvent) -> void:
	if e.kind == WorldEvent.Kind.RESET or (e.kind == WorldEvent.Kind.ROOM_CHANGED and e.uid == 0):
		_clear_gestures()
	match e.kind:
		WorldEvent.Kind.ROOM_CHANGED, WorldEvent.Kind.RESET, WorldEvent.Kind.SPAWNED:
			CharacterSlots.ensure(_commands)
			_redraw_frames = 4
		WorldEvent.Kind.STATE_CHANGED, WorldEvent.Kind.DESPAWNED, WorldEvent.Kind.MOVED:
			_redraw_frames = 4
	if menu != null and menu.is_open() and e.kind == WorldEvent.Kind.DESPAWNED:
		menu.refresh()


func _process(_delta: float) -> void:
	if _redraw_frames > 0:
		_redraw_frames -= 1
		queue_redraw()


func _portrait_for(e: EntityState) -> CharacterPortrait:
	var slot: int = CharacterSlots.slot_of(e)
	var portrait: CharacterPortrait = _portraits.get(slot)
	if portrait == null:
		portrait = CharacterPortrait.new()
		add_child(portrait)
		_portraits[slot] = portrait
	var look: Dictionary = CharacterSlots.current_look(_commands, e)
	var def: CharacterDef = _commands.content.get_def(e.def_id) as CharacterDef
	if portrait.rig == null or portrait.rig.def() != def or portrait.shown_look != look:
		portrait.show_look(def, look)
		_redraw_frames = 4
	return portrait


func _draw() -> void:
	if _hidden():
		return
	var button: Rect2 = button_rect()
	TrayDraw.badge(self, button, TrayDraw.SOFT if tray_open else TrayDraw.CREAM)
	TrayDraw.face(self, button)
	if not tray_open:
		return
	TrayDraw.box(self, panel_rect(), Color(TrayDraw.CREAM, 0.96), 36.0)
	for slot: int in range(1, CharacterSlots.COUNT + 1):
		var rect: Rect2 = slot_rect(slot)
		var e: EntityState = CharacterSlots.in_slot(_commands.state, _commands.content, slot)
		if e == null:
			TrayDraw.box(self, rect, Color(TrayDraw.SOFT, 0.55), 30.0, Color(TrayDraw.RIM, 0.55), 4.0)
			TrayDraw.plus(self, rect)
			continue
		TrayDraw.box(self, rect, TrayDraw.SOFT, 30.0)
		var shown: bool = not (e.uid == _ghost_uid)
		draw_texture_rect(_portrait_for(e).picture(), rect.grow(-6.0), false, Color(1, 1, 1, 1.0 if shown else 0.35))
		var here: bool = e.room_id == room.room_id
		draw_circle(rect.end - Vector2(24, 24), 13.0, TrayDraw.GO if here else Color(TrayDraw.RIM, 0.55))
	if _ghost_uid != 0:
		var e: EntityState = _commands.state.get_entity(_ghost_uid)
		if e != null:
			var box := Rect2(_ghost_pos - Vector2.ONE * GHOST * 0.5, Vector2.ONE * GHOST)
			TrayDraw.box(self, box, Color(TrayDraw.CREAM, 0.92), 36.0, TrayDraw.GLOW, 6.0)
			draw_texture_rect(_portrait_for(e).picture(), box.grow(-8.0), false)
