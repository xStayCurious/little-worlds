class_name WorldEvent
extends RefCounted
## Emitted by WorldCommands after a mutation. `uid` is 0 when no single entity is involved.
## Payloads (all keys optional beyond those listed):
##   SPAWNED       def_id, room_id, seed_id, to_parent (0), slot
##   DESPAWNED     def_id, room_id, from_parent, slot
##   MOVED         room_id, from_pos/to_pos (placement), z (bring_to_front) or flip (set_flip)
##   ATTACHED      from_parent, to_parent, slot, from_slot, displaced (uids)
##   DETACHED      from_parent, to_parent (0), slot (the slot it left); listeners re-read sibling order
##   STATE_CHANGED key, from, value; key "*" means every prop was replaced (restore_props, value = all props)
##   ROOM_CHANGED  from_room, to_room (+ moved: descendant uids for move_to_room, uid 0 for set_active_room)
##   REJECTED      command, reason, plus the arguments that were refused
##   RESET         the whole state object was replaced (World.replace_state)
## Exactly one REJECTED follows a refused command, except set_active_room/reset_room, where each seed that
## cannot be seated (for example into a full container) adds its own REJECTED while the rest proceed.
## ATTACHED across rooms is preceded by ROOM_CHANGED (carried descendants in `moved`).
## There is deliberately no transient or drag-preview concept (D-021).

enum Kind { SPAWNED, DESPAWNED, MOVED, ATTACHED, DETACHED, STATE_CHANGED, ROOM_CHANGED, REJECTED, RESET }

var kind: Kind = Kind.SPAWNED
var uid: int = 0
var data: Dictionary = {}


static func make(k: Kind, entity_uid: int, payload: Dictionary = {}) -> WorldEvent:
	var e := WorldEvent.new()
	e.kind = k
	e.uid = entity_uid
	e.data = payload
	return e
