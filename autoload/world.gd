extends Node
## Holds the one WorldState and the commands that mutate it (D-006). The logic lives in pure classes
## under scripts/world/; this node only wires them to the Content registry.

var state: WorldState = WorldState.new()
var commands: WorldCommands = WorldCommands.new(state, ContentRegistry.new())


func _ready() -> void:
	setup(Content.registry)


## (Re)initialises with a registry and an optional state. Tests use this with fixture registries; it
## builds a new `commands`, so call it before anything subscribes to `commands.event`.
func setup(registry: ContentRegistry, initial: WorldState = null) -> void:
	state = initial if initial != null else WorldState.new()
	commands = WorldCommands.new(state, registry)


## Used by Save on load. Keeps the same `commands` object, so subscribers survive; emits RESET.
func replace_state(s: WorldState) -> void:
	state = s if s != null else WorldState.new()
	commands.rebind(state)
