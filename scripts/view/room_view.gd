class_name RoomView
extends Node2D
## The active room as nodes (C6, ARCH 4.2/4.3). Views mirror the model and are driven by WorldEvents from
## `commands.event`; the room is built once and then patched, so an EntityView instance survives every
## move, re-parent, re-order and state change. Nothing here writes to the model (D-006, D-021).
##
## Tree: Background, Entities (top-level views in sibling `z` order; children are Node children of their
## parent's view, also in `z` order, drawn above it), DragLayer (above everything) and the RoomCamera.
## The node must sit at the origin of its canvas: room space is its local space.
## `commands` defaults to the World autoload's (looked up by node name, so tests inject their own).

signal rejected(uid: int, reason: StringName)

## Added around an entity's hitbox on every side, then grown to at least `min_hit_size` (ART_GUIDE: 96 px).
@export var hit_padding: float = 24.0
@export var min_hit_size: float = 96.0

var commands: WorldCommands
var room_id: StringName = &""
var drag_layer: Node2D
var camera: RoomCamera

var _background: Sprite2D
var _panels: Node2D
var orchard: OrchardView
var _entities: Node2D
var _views: Dictionary[int, EntityView] = {}
var _connected: WorldCommands
var _tap_caps: Array[Script] = []
var _tap_handlers: Array[Callable] = []


func _ready() -> void:
	_background = $Background as Sprite2D
	_panels = $Panels as Node2D
	_entities = $Entities as Node2D
	orchard = OrchardView.new()
	add_child(orchard)
	move_child(orchard, _panels.get_index() + 1)
	orchard.picked.connect(_animate_picked_apple)
	drag_layer = $DragLayer as Node2D
	camera = $Camera as RoomCamera
	camera.set_room_size(RoomCamera.DEFAULT_ROOM_SIZE)
	camera.recenter()
	get_viewport().size_changed.connect(camera.reclamp)


func _exit_tree() -> void:
	_disconnect()


func _enter_tree() -> void:
	if room_id != &"" and commands != null:
		_connect()


## Rebuilds everything for `new_room`. Needs to be in the tree.
func build(new_room: StringName) -> void:
	if not _resolve_commands():
		return
	_clear()
	room_id = new_room
	var def: RoomDef = commands.content.get_room(new_room)
	_background.texture = def.background if def != null else null
	var size: Vector2 = def.size if def != null else RoomCamera.DEFAULT_ROOM_SIZE
	var tex_size: Vector2 = _background.texture.get_size() if _background.texture != null else Vector2.ZERO
	_background.scale = size / tex_size if tex_size.x > 0.0 and tex_size.y > 0.0 else Vector2.ONE
	_build_panels(def)
	orchard.commands = commands
	orchard.rebuild(new_room)
	camera.set_room_size(size)
	camera.recenter()
	for e: EntityState in commands.state.in_room(new_room):
		_sync_subtree(e.uid)


## One Sprite2D per RoomPanel, stretched to its rect (a far layer may be authored at lower resolution).
func _build_panels(def: RoomDef) -> void:
	for child: Node in _panels.get_children():
		_panels.remove_child(child)
		child.queue_free()
	if def == null:
		return
	for panel: RoomPanel in def.background_panels:
		var tex_size: Vector2 = panel.texture.get_size()
		var sprite: Sprite2D
		if panel.texture.resource_path.get_file().begins_with("garden_butterfly_"):
			sprite = ButterflyPanel.new()
		else:
			sprite = Sprite2D.new()
		sprite.texture = panel.texture
		sprite.centered = false
		sprite.position = panel.rect.position
		sprite.scale = panel.rect.size / tex_size
		_panels.add_child(sprite)


## Number of backdrop sprites currently drawn (tests).
func panel_count() -> int:
	return _panels.get_child_count()


func view_for(uid: int) -> EntityView:
	return _views.get(uid) as EntityView


## Room-space hit rect from the committed model (a view being dragged does not move it): the def's hitbox
## or texture rect, padded, and at least `min_hit_size` square. Empty for anything not drawn.
func entity_hitbox(uid: int) -> Rect2:
	var view: EntityView = view_for(uid)
	if view == null or not view.is_visible_in_tree():
		return Rect2()
	var local: Rect2 = view.local_bounds()
	if view.is_flipped():
		local.position.x = -(local.position.x + local.size.x)
	var box: Rect2 = local.grow(hit_padding)
	box.position += view.committed_room_position()
	var missing: Vector2 = (Vector2(min_hit_size, min_hit_size) - box.size).max(Vector2.ZERO)
	return box.grow_individual(missing.x * 0.5, missing.y * 0.5, missing.x * 0.5, missing.y * 0.5)


## Uids of the drawn views, bottom to top: each parent just before its children (lifted views excluded).
func uids_bottom_to_top() -> Array[int]:
	var out: Array[int] = []
	_collect(_entities, out)
	return out


## `handler` is `Callable(uid) -> bool handled`. It runs for entities that have the capability `cap_type`
## (or whose def script is/extends `cap_type`, e.g. CharacterDef).
func register_tap_handler(cap_type: Script, handler: Callable) -> void:
	_tap_caps.append(cap_type)
	_tap_handlers.append(handler)


## Calls the matching handlers in registration order; the first to return true wins. T08 calls this on a tap.
func dispatch_tap(uid: int) -> bool:
	var e: EntityState = commands.state.get_entity(uid) if commands != null else null
	var def: EntityDef = commands.content.get_def(e.def_id) if e != null else null
	if def == null:
		return false
	for i: int in _tap_caps.size():
		if _tap_handlers[i].is_valid() and _matches(def, _tap_caps[i]) and _tap_handlers[i].call(uid) == true:
			return true
	return false


## Moves the view into the drag layer, keeping its place on screen. The model is untouched.
func lift_view(uid: int) -> void:
	var view: EntityView = view_for(uid)
	if view == null or view.is_lifted():
		return
	view.reparent(drag_layer, true)
	view.set_lifted(true)


## Returns the view to the place the model says (parent, position, sibling order). Call it after the drop
## command, or after a cancel; either way the view ends where the model is.
func drop_view(uid: int) -> void:
	var view: EntityView = view_for(uid)
	if view == null or not view.is_lifted():
		return
	view.set_lifted(false)
	_sync_subtree(uid)
	_reorder_around(uid, {})


func pan_by(delta_screen: Vector2) -> void:
	camera.pan_by(delta_screen)


func camera_visible_rect() -> Rect2:
	return camera.visible_rect()


func screen_to_room(p: Vector2) -> Vector2:
	return camera.screen_to_room(p)


func room_to_screen(p: Vector2) -> Vector2:
	return camera.room_to_screen(p)


func _on_event(e: WorldEvent) -> void:
	var changed: EntityState = commands.state.get_entity(e.uid)
	if (changed != null and changed.def_id == AppleOrchard.TREE) or e.data.get("def_id") == AppleOrchard.TREE:
		orchard.rebuild(room_id)
	for key: String in ["from_parent", "to_parent"]:
		var parent: EntityView = view_for(int(e.data.get(key, 0)))
		if parent != null:
			parent.queue_redraw()
	if changed != null and changed.slot == WorldCommands.CONTENTS:
		var parent: EntityView = view_for(changed.parent_uid)
		if parent != null:
			parent.queue_redraw()
	match e.kind:
		WorldEvent.Kind.SPAWNED, WorldEvent.Kind.ATTACHED, WorldEvent.Kind.DETACHED:
			_sync_subtree(e.uid)
			_reorder_around(e.uid, e.data)
		WorldEvent.Kind.MOVED:
			_sync_subtree(e.uid)
			if e.data.has("z"):
				_reorder_around(e.uid, e.data)
		WorldEvent.Kind.DESPAWNED:
			_drop_view(e.uid)
			_reorder_around(0, e.data)
		WorldEvent.Kind.STATE_CHANGED:
			var view: EntityView = view_for(e.uid)
			if view != null:
				view.refresh()
		WorldEvent.Kind.ROOM_CHANGED:
			_on_room_changed(e)
		WorldEvent.Kind.REJECTED:
			rejected.emit(e.uid, StringName(e.data.get("reason", &"")))
		WorldEvent.Kind.RESET:
			var active: StringName = commands.state.active_room
			build(active if active != &"" else room_id)


func _on_room_changed(e: WorldEvent) -> void:
	if e.uid == 0:
		var to_room: StringName = StringName(e.data.get("to_room", &""))
		if to_room != room_id:
			build(to_room)
		return
	_sync_subtree(e.uid)
	_reorder_around(e.uid, e.data)


## Makes the view of `uid` and of everything below it match the model: creates, re-parents, lays out or
## frees. An entity is drawn only if its def is known, its room (taken from its parent chain) is this
## room, and its parent is drawn.
func _sync_subtree(uid: int) -> void:
	var e: EntityState = commands.state.get_entity(uid)
	if e == null or not _is_drawn(e):
		_drop_view(uid)
		if e != null:
			for child: EntityState in commands.state.children_of(uid):
				_sync_subtree(child.uid)
		return
	var view: EntityView = view_for(uid)
	if view == null:
		view = EntityFactory.create(e, commands.content.get_def(e.def_id))
		view.uid = uid
		view.commands = commands
		_views[uid] = view
	var target: Node = _entities if e.parent_uid == 0 else view_for(e.parent_uid)
	if not view.is_lifted() and view.get_parent() != target and not view.is_ancestor_of(target):
		if view.get_parent() != null:
			view.reparent(target, false)
		else:
			target.add_child(view)
	view.refresh()
	for child: EntityState in commands.state.children_of(uid):
		_sync_subtree(child.uid)


func _is_drawn(e: EntityState) -> bool:
	if e.def_id == AppleOrchard.TREE or commands.content.get_def(e.def_id) == null or _room_of(e) != room_id:
		return false
	return e.parent_uid == 0 or view_for(e.parent_uid) != null


func _room_of(e: EntityState) -> StringName:
	var current: EntityState = e
	for _i: int in RoomGeometry.MAX_DEPTH:
		if current.parent_uid == 0:
			return current.room_id
		var parent: EntityState = commands.state.get_entity(current.parent_uid)
		if parent == null:
			return current.room_id
		current = parent
	return current.room_id


## Sibling order is `z`; only views that sit under that parent count, so lifted ones are skipped.
func _reorder(parent_uid: int) -> void:
	var node: Node = _entities if parent_uid == 0 else view_for(parent_uid)
	if node == null:
		return
	var siblings: Array[EntityState] = commands.state.in_room(room_id) if parent_uid == 0 else commands.state.children_of(parent_uid)
	var index: int = 0
	for s: EntityState in siblings:
		var view: EntityView = view_for(s.uid)
		if view != null and view.get_parent() == node:
			if view.get_index() != index:
				node.move_child(view, index)
			index += 1


func _reorder_around(uid: int, data: Dictionary) -> void:
	var e: EntityState = commands.state.get_entity(uid)
	var parents: Array[int] = [0, int(data.get("from_parent", 0)), int(data.get("to_parent", 0))]
	if e != null:
		parents.append(e.parent_uid)
	var done: Array[int] = []
	for p: int in parents:
		if not done.has(p):
			done.append(p)
			_reorder(p)


func _drop_view(uid: int) -> void:
	var view: EntityView = view_for(uid)
	if view == null:
		return
	_forget(view)
	if view.get_parent() != null:
		view.get_parent().remove_child(view)
	view.queue_free()


func _forget(node: Node) -> void:
	if node is EntityView:
		_views.erase((node as EntityView).uid)
	for child: Node in node.get_children():
		if child is EntityView:
			_forget(child)


func _clear() -> void:
	for view: EntityView in _views.values():
		if view.get_parent() != null:
			view.get_parent().remove_child(view)
		view.queue_free()
	_views.clear()


func _collect(node: Node, out: Array[int]) -> void:
	for child: Node in node.get_children():
		var view: EntityView = child as EntityView
		if view != null:
			out.append(view.uid)
			_collect(view, out)


func _matches(def: EntityDef, cap_type: Script) -> bool:
	if commands.content.get_cap(def, cap_type) != null:
		return true
	var script: Script = def.get_script() as Script
	while script != null:
		if script == cap_type:
			return true
		script = script.get_base_script()
	return false


func _resolve_commands() -> bool:
	if commands == null:
		var world: Node = get_tree().root.get_node_or_null("World")
		commands = world.get("commands") as WorldCommands if world != null else null
	if commands == null:
		push_error("RoomView: no WorldCommands (set `commands` or add the World autoload)")
		return false
	_connect()
	return true


func _connect() -> void:
	if _connected == commands:
		return
	_disconnect()
	commands.event.connect(_on_event)
	_connected = commands


func _disconnect() -> void:
	if _connected != null and _connected.event.is_connected(_on_event):
		_connected.event.disconnect(_on_event)
	_connected = null


func _animate_picked_apple(uid: int) -> void:
	var view: EntityView = view_for(uid)
	if view != null:
		view.play_squash(0.14)
