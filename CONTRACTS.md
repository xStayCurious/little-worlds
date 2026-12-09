# Contracts

These are the interfaces between systems. **Changing anything here needs a `DECISIONS.md` entry and a note in `HANDOFF.md`**, because other tasks code against it. Signatures are GDScript 4 with static types. Bodies are omitted.

Contract version: **0.1 (draft, pre-review)**

---

## C1. Identifiers

- Content ID: `StringName` matching `^[a-z][a-z0-9_]*:[a-z][a-z0-9_]*$` (e.g. `&"core:lamp"`).
- Entity uid: `int > 0`, allocated from `WorldState.next_uid` and never reused. `0` means "none".
- Slot names: `&""` (free), `&"contents"`, wear slots `&"head" &"top" &"bottom" &"feet" &"face"`, `&"hand"`, or an anchor ID defined by the parent's `AnchorCap`.
- Event names (Feedback): `pickup drop land_surface land_floor put_in take_out open close equip unequip hold sit lie toggle tap_react rejected navigate spawn`.

## C2. Content  (`scripts/content/`)

```gdscript
class_name ContentIndex extends Resource
@export var packs: Array[PackManifest]

class_name PackManifest extends Resource
@export var id: StringName                 # "core"
@export var version: int                   # bump when defs change meaningfully
@export var defs: Array[Resource]          # ItemDef | CharacterDef | RoomDef | FeedbackCueDef
@export var aliases: Dictionary            # { &"core:old_id": &"core:new_id" }

class_name ItemDef extends Resource
@export var id: StringName
@export var tags: PackedStringArray        # "toy", "clothing", "soft", "furniture"...
@export var material: StringName           # feedback material
@export var texture: Texture2D             # default sprite (StatefulCap may override)
@export var pivot: Vector2                 # bottom-centre convention, in texture px
@export var hitbox: Rect2                  # relative to pivot; empty = texture rect
@export var capabilities: Array[Resource]  # *Cap resources below

class_name DraggableCap extends Resource
@export var heavy: bool = false
class_name SurfaceCap extends Resource
@export var segments: Array[Vector2]       # pairs [a0,b0,a1,b1...] relative to pivot, horizontal
class_name ContainerCap extends Resource
@export var capacity: int = 8
@export var accepts_tags: PackedStringArray  # empty = anything draggable and not furniture
@export var peek_columns: int = 4
class_name StatefulCap extends Resource
@export var states: Array[StringName]      # first = default
@export var textures: Array[Texture2D]     # parallel to states (null = keep default)
@export var tap_cycles: bool = true
class_name AnchorCap extends Resource
@export var anchors: Dictionary            # { &"sit_left": {"pos": Vector2, "pose": &"sit"} }
class_name WearableCap extends Resource
@export var slot: StringName
@export var layers: Dictionary             # { &"main": Texture2D, &"back": Texture2D, &"front": Texture2D }
class_name HoldableCap extends Resource
@export var grip_offset: Vector2

class_name CharacterDef extends Resource
@export var id: StringName
@export var parts: Dictionary              # rig part name -> Texture2D (greyscale)
@export var palette: Dictionary            # &"skin"|&"hair"|&"eyes" -> Color
@export var expressions: Dictionary        # &"neutral" -> {"eyes": Texture2D, "mouth": Texture2D}

class_name RoomDef extends Resource
@export var id: StringName
@export var size: Vector2                  # room space px, >= 1920x1080
@export var background: Texture2D
@export var floor_y: float
@export var surfaces: Array[Vector2]       # room-level segments, same encoding as SurfaceCap
@export var initial_entities: Array[Dictionary]  # [{def, pos, parent_index?, slot?, props?}]
@export var exits: Array[Dictionary]       # [{rect: Rect2, to: StringName, arrive: Vector2}]  (Phase 2)
@export var ambience: AudioStream

class_name FeedbackCueDef extends Resource
@export var event: StringName
@export var match_def: StringName          # optional
@export var match_material: StringName     # optional
@export var sounds: Array[AudioStream]
@export var pitch_jitter: float = 0.08
@export var particles: PackedScene         # optional
@export var haptic_ms: int = 0
@export var squash: float = 0.0
```

```gdscript
# autoload "Content"
func get_item(id: StringName) -> ItemDef            # null if unknown (aliases resolved)
func get_character(id: StringName) -> CharacterDef
func get_room(id: StringName) -> RoomDef
func get_cap(def: ItemDef, cap_type: Script) -> Resource   # null if absent
func has_def(id: StringName) -> bool
func pack_versions() -> Dictionary                  # { &"core": 1 }
func validate() -> PackedStringArray                # human-readable errors; empty = OK
```

## C3. World  (`scripts/world/`, autoload `World`)

```gdscript
class_name EntityState extends RefCounted
var uid: int
var def_id: StringName
var room_id: StringName
var parent_uid: int = 0
var slot: StringName = &""
var pos: Vector2           # room space if parent_uid == 0, else offset/ordering relative to parent
var z: int = 0
var flip: bool = false
var props: Dictionary = {} # StatefulCap: {"state": &"on"}; free-form, JSON-safe values only

class_name WorldState extends RefCounted
var next_uid: int = 1
var active_room: StringName
var seeded_rooms: Array[StringName]
var entities: Dictionary   # uid -> EntityState
func get_entity(uid: int) -> EntityState
func children_of(uid: int, slot: StringName = &"") -> Array[EntityState]  # &"" = all slots
func in_room(room_id: StringName) -> Array[EntityState]                  # top-level only
func top_z(room_id: StringName) -> int

class_name WorldEvent extends RefCounted
enum Kind { SPAWNED, DESPAWNED, MOVED, ATTACHED, DETACHED, STATE_CHANGED, ROOM_CHANGED, REJECTED, RESET }
var kind: Kind
var uid: int
var data: Dictionary       # kind-specific: {from_parent, to_parent, slot, reason, ...}
var transient: bool        # true = don't trigger autosave

class_name Result extends RefCounted
var ok: bool
var reason: StringName     # &"capacity" &"tag" &"occupied" &"cycle" &"unknown_def" &"not_draggable"
var displaced: Array[int]  # uids pushed out by a swap
```

```gdscript
# WorldCommands: the ONLY mutation path. Each method validates, mutates, emits events.
signal event(e: WorldEvent)
func spawn(def_id: StringName, room_id: StringName, pos: Vector2, props := {}) -> int
func despawn(uid: int) -> Result                       # also detaches children to floor
func move(uid: int, pos: Vector2) -> Result            # top-level placement in its room
func bring_to_front(uid: int) -> void
func attach(uid: int, parent_uid: int, slot: StringName) -> Result  # contents/wear/hand/anchor
func detach(uid: int, pos: Vector2) -> Result          # to top-level at pos
func set_state(uid: int, state: StringName) -> Result
func cycle_state(uid: int) -> Result
func set_flip(uid: int, flip: bool) -> void
func move_to_room(uid: int, room_id: StringName, pos: Vector2) -> Result  # carries children
func set_active_room(room_id: StringName) -> void      # seeds lazily
func reset_room(room_id: StringName) -> void
```

```gdscript
# autoload "World"
var state: WorldState
var commands: WorldCommands
func replace_state(s: WorldState) -> void    # used by Save on load; emits RESET
```

**Invariants (tested):** no parent cycles; `children_of(container, &"contents").size() <= capacity`; at most one entity per (parent, wear slot), per (parent, `hand`), per (parent, anchor id); only characters attach to anchors or have wear/hand slots; children share their parent's `room_id`; uids unique and below `next_uid`.

## C4. Save  (autoload `Save`)

```gdscript
const SCHEMA := 1
func load_world() -> WorldState         # primary -> .bak -> fresh world; never null
func save_now() -> Error
func request_save() -> void             # debounced 2 s
func reset_world() -> void
static func encode(s: WorldState) -> Dictionary
static func decode(d: Dictionary) -> WorldState   # runs migrations, preserves orphans
```

Save file JSON (schema 1):

```json
{
  "schema": 1,
  "game_version": "0.1.0",
  "saved_at": 1765300000,
  "packs": { "core": 1 },
  "next_uid": 42,
  "active_room": "core:bedroom",
  "seeded_rooms": ["core:bedroom"],
  "entities": [
    { "uid": 7, "def": "core:lamp", "room": "core:bedroom", "parent": 0, "slot": "",
      "pos": [812.0, 640.0], "z": 3, "flip": false, "props": { "state": "on" } }
  ]
}
```

Rules: unknown top-level keys are preserved on round-trip; entities with unknown `def` are preserved and hidden; `props` values are restricted to JSON-native types (no Vector2 or objects).

## C5. Interaction  (`scripts/interaction/`)

```gdscript
class_name TouchConfig extends Resource
@export var tap_max_ms: int = 250
@export var drag_slop_px: float = 16.0      # at 1920x1080 base
@export var hit_padding_px: float = 24.0
@export var anchor_snap_px: float = 96.0
@export var follow_lerp: float = 0.35

class_name DragController extends Node
signal drag_started(uid: int, finger: int)
signal drag_moved(uid: int, finger: int, room_pos: Vector2)
signal drag_ended(uid: int, finger: int, target: DropTarget)
signal tapped(uid: int)
signal pan_requested(delta: Vector2)
func pick(room_pos: Vector2) -> int          # top-most uid or 0

class_name DropTarget extends RefCounted
enum Kind { WEAR, HOLD, ANCHOR, CONTAINER, SURFACE, FLOOR }
var kind: Kind
var parent_uid: int        # 0 for SURFACE/FLOOR
var slot: StringName
var land_pos: Vector2      # final resting position in room space

class_name DropResolver extends RefCounted
func resolve(uid: int, room_pos: Vector2, room: RoomView) -> DropTarget   # pure given room geometry
func apply(uid: int, target: DropTarget) -> Result                        # calls WorldCommands
```

## C6. View  (`scripts/view/`, `scripts/character/`)

```gdscript
class_name RoomView extends Node2D
func build(room_id: StringName) -> void
func view_for(uid: int) -> EntityView
func surfaces_world() -> Array[Vector2]      # room + furniture SurfaceCap segments in room space
func entity_hitbox(uid: int) -> Rect2        # room space, padded

class_name EntityView extends Node2D
var uid: int
func refresh() -> void                       # re-read EntityState/def; idempotent
func set_lifted(lifted: bool) -> void
func play_squash(amount: float) -> void

class_name EntityFactory extends RefCounted
static func create(e: EntityState) -> EntityView   # CharacterView for CharacterDef, else ItemView

class_name CharacterRig extends Node2D
func socket(slot: StringName) -> Node2D
func set_pose(pose: StringName) -> void      # idle held sit lie
func set_expression(expr: StringName) -> void
func play_gesture(name: StringName) -> void  # wave happy
```

## C7. Feedback  (autoload `Feedback`)

```gdscript
func play(event: StringName, at: Vector2, def_id: StringName = &"") -> void
func set_haptics_enabled(on: bool) -> void
func set_bus_volume(bus: StringName, linear: float) -> void
```

## C8. Asset license table (machine-parsed)

`ASSET_LICENSES.md` contains exactly one Markdown table under the heading `## Registry`, with the columns:

`| path | license | author | source | notes |`

- `path`: repo-relative, under `assets/` (globs not allowed).
- `license`: one of `Original-Project`, `CC0-1.0`, `CC-BY-4.0`, `OFL-1.1`, `MIT`.

## C9. Tooling commands

```
tools/check.sh                       # import + tests + validator; exit 0 = mergeable
godot --headless --path . --script res://tests/run_tests.gd [-- --filter <substr>]
godot --headless --path . --script res://tools/validate_assets.gd
```

`$GODOT` overrides the binary (default `godot`). It must report `4.7.2.stable`, and `check.sh` refuses any other version.
