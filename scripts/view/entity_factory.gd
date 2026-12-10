class_name EntityFactory
extends RefCounted
## Builds the EntityView for an entity (C6). Def kinds register a builder, `Callable(EntityState) -> EntityView`,
## keyed by the def's script (ItemDef, CharacterDef or a subclass). The default is ItemView.
## T10 registers CharacterDef from main.gd; until then a character is an ItemView drawing a plain
## placeholder box in the def's skin colour (ItemView falls back to that when a def has no texture).
## Builders registered for a base script also serve its subclasses.

static var _builders: Dictionary[Script, Callable] = {}


static func register(def_script: Script, builder: Callable) -> void:
	_builders[def_script] = builder


## Tests call this so registrations never leak between them.
static func clear() -> void:
	_builders.clear()


## `def` is optional (C6 only passes the entity): when null the Content autoload is asked.
static func create(e: EntityState, def: EntityDef = null) -> EntityView:
	var resolved: EntityDef = def if def != null else _lookup(e.def_id)
	var script: Script = resolved.get_script() as Script if resolved != null else null
	while script != null:
		var builder: Callable = _builders.get(script, Callable())
		if builder.is_valid():
			var built: EntityView = builder.call(e) as EntityView
			if built != null:
				return built
		script = script.get_base_script()
	return ItemView.new()


static func _lookup(def_id: StringName) -> EntityDef:
	var loop: SceneTree = Engine.get_main_loop() as SceneTree
	var content: Node = loop.root.get_node_or_null("Content") if loop != null else null
	return content.call("get_def", def_id) as EntityDef if content != null else null
