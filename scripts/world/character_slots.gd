class_name CharacterSlots
extends RefCounted
## Five persistent character slots (T25). Identity is the entity uid; the slot number lives in props["slot"] and the
## look in props["appearance"] / props["appearance_origin"] (AppearanceOptions). Nothing here keeps a roster: the
## tray is derived from the characters that exist, so a character can never be duplicated by it.
## Every change goes through WorldCommands.set_prop / spawn. All functions are idempotent.

const COUNT: int = 5
const TEMPLATE: StringName = &"core:kid"
## Predefined characters keep their long-standing slots.
const PREFERRED: Dictionary = {&"core:juniper": 1, &"core:theo": 2}


## A valid slot number from a stored value, or 0. JSON round trips turn ints into floats, so whole floats count.
static func parse_slot(value: Variant) -> int:
	var number: int = 0
	if value is int:
		number = value
	elif value is float and is_finite(value) and absf(value - roundf(value)) < 0.000001:
		number = int(roundf(value))
	return number if number >= 1 and number <= COUNT else 0


static func slot_of(e: EntityState) -> int:
	return parse_slot(e.props.get("slot"))


static func characters(state: WorldState, content: ContentRegistry) -> Array[EntityState]:
	var out: Array[EntityState] = []
	for e: EntityState in state.entities.values():
		if WorldRules.is_character(content, e.def_id):
			out.append(e)
	out.sort_custom(func(a: EntityState, b: EntityState) -> bool: return a.uid < b.uid)
	return out


## The character managed in `slot`, or null. After ensure() this is unique.
static func in_slot(state: WorldState, content: ContentRegistry, slot: int) -> EntityState:
	for e: EntityState in characters(state, content):
		if slot_of(e) == slot:
			return e
	return null


## Gives every character a unique valid slot and a valid appearance. Existing valid slots and looks are never changed.
## A duplicate keeps its slot only for the lowest uid; the others move to a free slot, or stay unmanaged (slot 0) when
## all five are taken. Returns how many props were written.
static func ensure(commands: WorldCommands) -> int:
	var state: WorldState = commands.state
	var content: ContentRegistry = commands.content
	var all: Array[EntityState] = characters(state, content)
	var taken: Dictionary = {}
	var pending: Array[EntityState] = []
	for e: EntityState in all:
		var slot: int = slot_of(e)
		if slot != 0 and not taken.has(slot):
			taken[slot] = e.uid
		else:
			pending.append(e)
	var writes: int = 0
	pending.sort_custom(func(a: EntityState, b: EntityState) -> bool: return _rank(a, taken) < _rank(b, taken))
	for e: EntityState in pending:
		var want: int = int(PREFERRED.get(e.def_id, 0))
		var slot: int = want if want != 0 and not taken.has(want) else _lowest_free(taken)
		if slot != 0:
			taken[slot] = e.uid
			if commands.set_prop(e.uid, "slot", slot).ok:
				writes += 1
	for e: EntityState in all:
		writes += _ensure_looks(commands, e)
	return writes


static func create_in_slot(commands: WorldCommands, slot: int, room_id: StringName, pos: Vector2, rng: RandomNumberGenerator, template: StringName = TEMPLATE) -> int:
	if slot < 1 or slot > COUNT or in_slot(commands.state, commands.content, slot) != null:
		return 0
	if not WorldRules.is_character(commands.content, template):
		return 0
	var look: Dictionary = AppearanceOptions.random(rng)
	var uid: int = commands.spawn(template, room_id, pos, {"slot": slot, "appearance": look, "appearance_origin": look.duplicate()})
	return uid


static func set_appearance(commands: WorldCommands, uid: int, look: Dictionary) -> Result:
	var e: EntityState = commands.state.get_entity(uid)
	if e == null or not WorldRules.is_character(commands.content, e.def_id):
		return Result.fail(&"unknown_entity")
	return commands.set_prop(uid, "appearance", AppearanceOptions.normalized(look, current_look(commands, e)))


## Restores the look recorded when the slot was initialized; uid, slot, location and attached items are untouched.
static func reset_appearance(commands: WorldCommands, uid: int) -> Result:
	var e: EntityState = commands.state.get_entity(uid)
	if e == null or not WorldRules.is_character(commands.content, e.def_id):
		return Result.fail(&"unknown_entity")
	return commands.set_prop(uid, "appearance", AppearanceOptions.normalized(e.props.get("appearance_origin"), authored_look(commands, e)))


static func current_look(commands: WorldCommands, e: EntityState) -> Dictionary:
	return AppearanceOptions.normalized(e.props.get("appearance"), authored_look(commands, e))


static func authored_look(commands: WorldCommands, e: EntityState) -> Dictionary:
	return AppearanceOptions.from_def(commands.content.get_def(e.def_id) as CharacterDef)


static func _ensure_looks(commands: WorldCommands, e: EntityState) -> int:
	var writes: int = 0
	var authored: Dictionary = authored_look(commands, e)
	var origin_ok: bool = AppearanceOptions.is_complete(e.props.get("appearance_origin"))
	if not origin_ok:
		var origin: Dictionary = AppearanceOptions.normalized(e.props.get("appearance"), authored) if AppearanceOptions.is_complete(e.props.get("appearance")) else authored
		if commands.set_prop(e.uid, "appearance_origin", origin).ok:
			writes += 1
	if not AppearanceOptions.is_complete(e.props.get("appearance")):
		if commands.set_prop(e.uid, "appearance", AppearanceOptions.normalized(e.props.get("appearance_origin"), authored)).ok:
			writes += 1
	return writes


static func _lowest_free(taken: Dictionary) -> int:
	for slot: int in range(1, COUNT + 1):
		if not taken.has(slot):
			return slot
	return 0


## Predefined characters claim their preferred slot first, then by uid.
static func _rank(e: EntityState, taken: Dictionary) -> int:
	return (0 if PREFERRED.has(e.def_id) and not taken.has(PREFERRED[e.def_id]) else 1) * 1000000 + e.uid
