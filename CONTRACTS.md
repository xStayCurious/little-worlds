# Contracts

Interfaces between systems. **Changing anything here needs a `DECISIONS.md` entry and a `HANDOFF.md` note**, because other tasks code against it. GDScript 4 with static types; bodies omitted.

Contract version: **0.2** (revised after the T00 review, see `.agents/reviews/0001-architecture.md`).

---

## C1. Identifiers and conventions

- Content ID: `StringName` matching `^[a-z][a-z0-9_]*:[a-z][a-z0-9_]*$` (e.g. `&"core:lamp"`).
- Entity uid: `int > 0`, allocated from `WorldState.next_uid`, never reused. `0` means "none".
- Seed ID: `StringName`, unique within a room (e.g. `&"bed"`), stored on entities spawned from a `RoomDef` seed.
- Slots: `&""` (free, top-level), `&"surface"` (resting on a parent's surface), `&"contents"`, wear slots `&"head" &"top" &"bottom" &"feet" &"face"`, `&"hand"`, or an anchor ID from the parent's `AnchorCap`.
- **`z` is sibling order**: among top-level entities of a room, or among children of one parent. Higher draws on top and is hit-tested first. Children draw above their parent. Containers order `contents` by ascending `z`, kept compact by `WorldCommands`. `pos` is meaningful only for top-level (room coordinates) and `surface` children (offset from the parent's pivot).
- Feedback events: `pickup drop land_surface land_floor put_in take_out open close equip unequip hold sit lie toggle tap_react rejected navigate spawn`.
- All numbers in save files are read back as floats. Codecs convert explicitly (`int()`, `StringName()`, `typed_array.assign()`).

## C2. Content (`scripts/content/`)

Everything is a typed Resource. **No untyped nested `Dictionary`/`Array[Dictionary]` in defs**, so editor and validator catch typos. `Dictionary[K, V]` typed dictionaries are allowed.

```gdscript
class_name ContentIndex extends Resource
@export var packs: Array[PackManifest]

class_name PackManifest extends Resource
@export var id: StringName                       # "core"
@export var sets: Array[DefSet]                  # one DefSet file per owning task or theme
@export var aliases: Dictionary[StringName, StringName]   # reserved; resolution is Phase 2

class_name DefSet extends Resource               # one file per task: no two tasks edit one file
@export var items: Array[ItemDef]
@export var characters: Array[CharacterDef]
@export var rooms: Array[RoomDef]
@export var cues: Array[FeedbackCueDef]

class_name EntityDef extends Resource            # shared base of items and characters
@export var id: StringName
@export var tags: PackedStringArray              # "toy" "clothing" "soft" "furniture" "character"
@export var material: StringName                 # wood cloth plastic metal soft paper
@export var pivot: Vector2                       # bottom-centre convention, texture px
@export var hitbox: Rect2                        # relative to pivot; empty = texture rect
@export var capabilities: Array[Capability]

class_name ItemDef extends EntityDef
@export var texture: Texture2D

class_name CharacterDef extends EntityDef
@export var body_shape: StringName               # slice has exactly one
@export var parts: Dictionary[StringName, Texture2D]      # rig part -> greyscale texture
@export var joints: Dictionary[StringName, Vector2]       # rig part -> local joint offset
@export var palette: Dictionary[StringName, Color]        # &"skin" &"hair" &"eyes"
@export var expressions: Dictionary[StringName, ExpressionSet]

class_name ExpressionSet extends Resource
@export var eyes: Texture2D
@export var mouth: Texture2D
```

Capabilities (`class_name Capability extends Resource`, base is empty):

```gdscript
class_name DraggableCap extends Capability
@export var heavy: bool = false
class_name SurfaceCap extends Capability
@export var segments: PackedVector2Array     # point pairs [a0,b0,a1,b1..], horizontal, relative to pivot
class_name ContainerCap extends Capability
@export var capacity: int = 8
@export var accepts_tags: PackedStringArray  # empty = any draggable non-character, non-furniture
@export var peek_columns: int = 4
class_name StatefulCap extends Capability
@export var states: Array[StateSpec]         # first = default
@export var tap_cycles: bool = true
class_name StateSpec extends Resource
@export var id: StringName
@export var texture: Texture2D               # null = keep the default texture
class_name AnchorCap extends Capability
@export var anchors: Array[AnchorSpec]
class_name AnchorSpec extends Resource
@export var id: StringName
@export var pos: Vector2                     # relative to pivot
@export var pose: StringName                 # &"sit" | &"lie"
class_name WearableCap extends Capability
@export var slot: StringName
@export var pieces: Array[WearPiece]         # attached to individual rig parts, so cutout limbs carry them
class_name WearPiece extends Resource
@export var rig_part: StringName             # e.g. &"torso", &"arm_upper_l"
@export var texture: Texture2D
@export var offset: Vector2
@export var z_rel: int                       # -1 behind the part, +1 in front
class_name HoldableCap extends Capability
@export var grip_offset: Vector2

class_name RoomPanel extends Resource        # T26: `texture` is scaled to fill `rect` (room space); a far layer may be half resolution
@export var texture: Texture2D
@export var rect: Rect2

class_name RoomDef extends Resource
@export var id: StringName
@export var size: Vector2                    # >= 1920 x 1440 (see ART_GUIDE bleed rule)
@export var background: Texture2D            # optional when background_panels is set (T26)
@export var background_panels: Array[RoomPanel]  # ordered back to front; must cover the room (T26)
@export var floor_y: float
@export var surfaces: PackedVector2Array     # room-level segments, same encoding as SurfaceCap
@export var seeds: Array[EntitySeed]
@export var exits: Array[RoomExit]           # Phase 2
@export var ambience: AudioStream

class_name EntitySeed extends Resource
@export var seed_id: StringName
@export var def: StringName
@export var pos: Vector2
@export var parent_seed: StringName          # &"" = top-level
@export var slot: StringName
@export var props: Dictionary                # JSON-native values only (validated)
class_name RoomExit extends Resource
@export var rect: Rect2
@export var to: StringName
@export var arrive: Vector2

class_name FeedbackCueDef extends Resource
@export var event: StringName
@export var material: StringName             # &"" = the default cue for this event
@export var sounds: Array[AudioStream]
@export var pitch_jitter: float = 0.08
@export var particles: PackedScene
@export var haptic_ms: int = 0
@export var squash: float = 0.0
```

```gdscript
# ContentRegistry: RefCounted, no autoload dependency, buildable from fixtures in tests.
class_name ContentRegistry extends RefCounted
func load_index(index: ContentIndex) -> void
func get_def(id: StringName) -> EntityDef          # null if unknown
func get_room(id: StringName) -> RoomDef
func get_cap(def: EntityDef, cap_type: Script) -> Capability   # null if absent
func has_def(id: StringName) -> bool
func validate() -> PackedStringArray               # empty = OK

# autoload "Content" holds one ContentRegistry in `registry` and forwards the same calls.
```

Loading rules: the validator installs an `OS.add_logger` Logger while loading packs and fails on any engine error (a wrong element type empties a whole typed array with only a log line). It also compares each `.tres` set's element count in text with the loaded sizes. Duplicate IDs across packs are errors. Cross-pack overrides are forbidden.

## C3. World (`scripts/world/`, autoload `World`)

```gdscript
class_name EntityState extends RefCounted
var uid: int
var def_id: StringName
var seed_id: StringName = &""    # set for entities spawned from a RoomDef seed
var seed_room: StringName = &""  # the room whose RoomDef seeded it; (seed_room, seed_id) identifies the seed (D-024)
var room_id: StringName
var parent_uid: int = 0
var slot: StringName = &""
var pos: Vector2
var z: int = 0
var flip: bool = false
var props: Dictionary = {}       # JSON-native values only

class_name WorldState extends RefCounted
var next_uid: int = 1
var active_room: StringName
var seeded: Array[StringName]    # "room_id/seed_id" keys already spawned
var entities: Dictionary         # uid -> EntityState
func get_entity(uid: int) -> EntityState
func children_of(uid: int, slot: StringName = &"") -> Array[EntityState]   # &"" = all slots, in z order
func in_room(room_id: StringName) -> Array[EntityState]                    # top-level only, in z order
func top_z(room_id: StringName, parent_uid: int = 0, exclude_uid: int = 0) -> int   # -1 when no siblings

class_name WorldEvent extends RefCounted
enum Kind { SPAWNED, DESPAWNED, MOVED, ATTACHED, DETACHED, STATE_CHANGED, ROOM_CHANGED, REJECTED, RESET }
var kind: Kind
var uid: int
var data: Dictionary            # {from_parent, to_parent, slot, reason, ...}; per kind (see world_event.gd):
                                # MOVED {room_id, from_pos/to_pos | z | flip}, STATE_CHANGED {key, from, value} (key "*" = all props),
                                # ROOM_CHANGED {from_room, to_room, moved}, REJECTED {command, reason}

class_name Result extends RefCounted
var ok: bool
var reason: StringName          # &"capacity" &"tag" &"occupied" &"cycle" &"unknown_def" &"not_draggable"
                                # &"living" &"span" &"bad_slot" &"not_character"
                                # + &"unknown_entity" &"unknown_room" &"bad_value" &"not_stateful" (T04)
var displaced: Array[int]       # uids pushed out by a swap; already detached to the floor
```

```gdscript
# WorldCommands: the ONLY mutation path. Pure: takes the registry, never touches autoloads.
class_name WorldCommands extends RefCounted
signal event(e: WorldEvent)
func _init(state: WorldState, content: ContentRegistry)
func spawn(def_id: StringName, room_id: StringName, pos: Vector2, props: Dictionary = {}) -> int
func despawn(uid: int) -> Result                  # children fall to the floor
func move(uid: int, pos: Vector2) -> Result       # top-level placement
func bring_to_front(uid: int) -> void
func attach(uid: int, parent_uid: int, slot: StringName, pos: Vector2 = Vector2.ZERO) -> Result
func detach(uid: int, pos: Vector2) -> Result     # to top-level at pos
func set_state(uid: int, state: StringName) -> Result
func cycle_state(uid: int) -> Result
func set_prop(uid: int, key: String, value: Variant) -> Result   # rejects non-JSON-native values
func set_flip(uid: int, flip: bool) -> void
func move_to_room(uid: int, room_id: StringName, pos: Vector2) -> Result   # carries the subtree
func set_active_room(room_id: StringName) -> void    # spawns unseen seeds (see below)
func reset_room(room_id: StringName) -> void
```

**Dragging never touches the model** (D-021). Nothing a finger holds is in `WorldState` as "in flight". The model always holds the last committed state, so saving at any moment, including mid-drag, writes the pre-drag position.

**Seeding:** `set_active_room` spawns every seed of the room whose key `room/seed_id` is not in `seeded`, then records it. A later release that adds a seed therefore appears for existing players. `reset_room(room)` touches only entities whose `seed_room == room`: those in the room are removed and re-spawned, those living elsewhere are moved back instead of duplicated, missing ones are created. Visitors, including seeds of other rooms that were carried in, are untouched, though visitors resting on a removed seeded entity fall to the floor. Characters are unique per `def_id`. A seed that cannot be seated (for example a full container) is rolled back with a `REJECTED` event; visitors are never evicted. Seed placement uses `attach_authored`, which skips the draggable and holdable checks only.

**Additions made by T04:** extra `Result` reasons `unknown_entity`, `unknown_room`, `bad_value`, `not_stateful`; extra commands `attach_authored(uid, parent, slot, pos)`, `detach_authored(uid, pos)`, `restore_props(uid, props)`, `spawn_seeded(def, room, pos, props, seed_id)` and `WorldCommands.rebind(state)` (used by `World.replace_state`). Every command taking a position rejects a non-finite `Vector2` with `bad_value`; `spawn`, `spawn_seeded` and `move_to_room` reject a room id the registry does not know with `unknown_room` (the invariant checker does NOT, so orphan rooms from old saves stay tolerated). Attaching or moving into a parent in another room rewrites the room of the whole subtree; views derive a child's room from its parent chain, and `ROOM_CHANGED` (`moved` = carried descendants) precedes `ATTACHED`. A flipped parent mirrors the x of its surface children's offsets and of its own `SurfaceCap` segments.

**Displaced items:** `attach` detaches any displaced item to the parent's room position (floor). `DropResolver.apply` then re-attaches each to a surface in the same frame (`RoomGeometry`).

**Invariants (tested after *every* step of the property test):**
- no parent cycles, and children share their parent's `room_id`;
- `children_of(container, &"contents").size() <= capacity`, and a `contents` child's subtree contains **no character** (reason `&"living"`);
- one entity per (parent, wear slot), per (parent, `hand`), per (parent, anchor id); a hand child needs `HoldableCap` (else `&"bad_slot"`);
- no character in the subtree of any `contents` or `hand` child (reason `&"living"`);
- only characters have wear/hand slots or occupy anchors;
- a `surface` child's `pos.x` lies within one of its parent's `SurfaceCap` segments (reason `&"span"`);
- uids unique and below `next_uid`; sibling `z` values are unique.
- positions are finite.
- Invariant checks skip orphans (unknown defs). `WorldInvariants.check(state, content, strict_compact = true) -> PackedStringArray` implements them; `strict_compact` also requires children's `z` to be exactly `0..n-1` (commands guarantee it, a decoded save need not).

```gdscript
# World autoload
var state: WorldState
var commands: WorldCommands
func replace_state(s: WorldState) -> void    # used by Save on load; emits RESET

# Pure geometry (no nodes), used by DropResolver and cross-room carry
class_name RoomGeometry extends RefCounted
static func surfaces(state: WorldState, content: ContentRegistry, room_id: StringName) -> Array[Surface]
# Surface: {owner_uid:int (0=room), a:Vector2, b:Vector2} in room space
```

## C4. Save (autoload `Save`, `scripts/save/`)

```gdscript
const SCHEMA := 1
func load_world() -> WorldState        # newest valid of world.json, .bak, .tmp; else quarantine + fresh; never null
func save_now() -> Error               # synchronous; also called from pause/close notifications
func request_save() -> void            # debounced 2 s
func reset_world() -> void             # moves the save to world.reset.json, never deletes
static func encode(s: WorldState) -> Dictionary
static func decode(d: Dictionary) -> WorldState   # migrations -> typed conversion; preserves orphans
static func repair(s: WorldState, content: ContentRegistry) -> PackedStringArray   # report of fixes
```

`repair` runs after decode. It: detaches children whose slot is no longer valid, who exceed capacity, or whose parent is an orphan, to the floor at the parent's last room position (the orphan record itself is kept); clamps `next_uid` to `max(uid)+1`; drops duplicate uids; restores unique sibling `z`.

Write sequence (D-007 amended): write `world.json.tmp` → check every `store_*` result and `get_error()` → close → **re-open and parse the tmp** (abort, keep old files, retry later, on any failure) → rename `world.json` → `world.json.bak` → rename tmp → `world.json`. **No fsync exists in GDScript**, so a power loss can lose at most the last write. Hence the `.bak` rotation by rename (no new data blocks) and the quarantine rule: if no file parses, every existing file is renamed `world.json.corrupt-<unix>` **before** a fresh world starts. A newer-schema file is quarantined the same way and never overwritten.

Save file JSON (schema 2; schema 1 is the Dev 0.0.3 format and is migrated on load, see **Schema 2** below):

```json
{
  "schema": 2,
  "game_version": "0.1.0",
  "saved_at": 1765300000,
  "next_uid": 42,
  "active_room": "core:bedroom",
  "seeded": ["core:bedroom/bed", "core:bedroom/lamp"],
  "entities": [
    { "uid": 7, "def": "core:lamp", "seed": "lamp", "seed_room": "core:bedroom", "room": "core:bedroom", "parent": 0, "slot": "",
      "pos": [812.0, 640.0], "z": 3, "flip": false, "props": { "state": "on" } }
  ]
}
```

**Schema 2 (T26).** The step `_migrate_1_to_2` (`RoomLayoutMigration`, tables in `RoomLayoutTables`) re-lays both rooms out at 7680 px. For every top-level entity: still at its old default seed position in its home room, it moves to the seed's new default; anything else keeps its relative place through the room's piecewise-linear x remap (`ANCHORS`), is pushed out of furniture footprints and clamped to the room. Children (surface, container, held, seated, worn) store relative data and follow. `uid`, `seed`, `def`, `room`, `props`, `z` and `seeded` are never touched; new seeds spawn through the normal `seeded` rule. The migrated dictionary carries `room_layout: 2` (an unknown key, kept in `extra`). Before anything writes the migrated form, `SaveFiles.load_best` copies the loaded file to `world.pre-migration-s1.json` beside `world.json` (`SaveFiles.keep_pre_migration_copy`; an existing copy is never overwritten; if the copy cannot be made, saving is blocked). Migration runs on the raw dictionary, tolerates malformed rows (they are left for the codec to reject and quarantine) and is idempotent by schema and marker.

**Additions made by T05:** the codec is `SaveCodec` (`encode(state, saved_at = -1)`, `decode(d, migrations = null) -> WorldState` or null when the file is unusable, `decode_full` for the reason, `to_text` which returns `""` for non-finite data, `repair`); unknown top-level keys live in `WorldState.extra`. `reset_world()` returns `Error`, renames `world.json`, `.bak` and `.tmp` to `world.reset.json`, `world.reset.json.bak`, `.tmp` (replacing the previous generation) and then calls `World.replace_state(WorldState.new())`; the game re-seeds the active room afterwards. `load_world()` returns the decoded and repaired world. It enables saves and queues any repaired snapshot only after `World` adopts that state through `load_into_world()` or `World.replace_state(Save.load_world())`. Load picks the valid file with the highest `saved_at` (ties: primary, `.bak`, `.tmp`); a valid newer `.tmp` is promoted by finishing the rotation. Quarantine keeps the file's suffix (`world.json.bak.corrupt-<unix>`) and appends `-N` rather than overwrite; a failed quarantine rename blocks saving. A newer-schema or corrupt file is quarantined even when an older file loads. `save_now()` returns `ERR_UNAVAILABLE` until the world is adopted. Save timestamps advance past the last loaded or attempted save even when the system clock moves backwards. Pause/focus-out/back/close save only when something changed since the last save (a no-op save would rotate the `.bak` onto itself). The debounce is a window opened by the first request (not extended by later ones), polled from `_process`; a failed save retries with growing delay. `repair` raises `next_uid` to `max(uid)+1` but never lowers it (ids are never reused), keeps the lowest-`z` entity when a slot or capacity is contested, and also fixes room mismatches, top-level slots and invalid `props.state`. Numbers inside `props` that are integral come back as `int` (JSON cannot tell `3` from `3.0`). Unknown per-entity keys are not preserved.

Rules: unknown top-level keys are preserved on round-trip; entities with an unknown `def` are preserved and hidden; `props` values are JSON-native only. Positions round-trip losslessly as float32.

## C5. Interaction (`scripts/interaction/`)

```gdscript
class_name TouchConfig extends Resource
@export var slop_mm: float = 5.0            # converted with the screen DPI
@export var slop_min_px: float = 24.0       # floor at base resolution
@export var hit_padding_px: float = 24.0
@export var anchor_snap_px: float = 96.0
@export var follow_rate: float = 18.0       # 1 - exp(-rate*delta): frame-rate independent
@export var surface_tolerance_px: float = 48.0   # a drop up to this far BELOW a surface top still lands on it
@export var edge_autopan_px: float = 80.0
@export var max_pan_touches: int = 2        # pan suppressed when more fingers are down
@export var max_drags: int = 5
```

**Tap** = release with total movement below the slop, **at any duration** (preschoolers press long). **Drag** = movement past the slop. Long-press is unused.

```gdscript
class_name DragController extends Node
var clock: Callable                         # injectable, returns msec; used for exit dwell (Phase 2)
signal drag_started(uid: int, finger: int)
signal drag_moved(uid: int, finger: int, land_pos: Vector2)
signal drag_ended(uid: int, finger: int, target: DropTarget)   # emitted after commands are issued
signal drag_cancelled(uid: int, finger: int)                   # no command issued; view restored
signal tapped(uid: int)
func is_dragging(uid: int) -> bool          # the "held" pose reads this, not the model
func pick(room_pos: Vector2) -> int         # visually top-most entity (z order, children above parent)
func handle(event: InputEvent) -> void      # public so tests can drive it directly
```

Rules:
- `DragController` handles `InputEventScreenTouch/Drag` only and **ignores every `InputEventMouse*`** (desktop mouse emulation arrives as touch via `emulate_touch_from_mouse`; Godot also emulates mouse from touch index 0, which must not be double-handled).
- Per-finger drag state `{uid, grab_offset, start_pos}` lives in the controller. The `EntityView` is moved to a `DragLayer` above the room and follows the finger. The model is untouched until the drop issues its command.
- `canceled` touches, `NOTIFICATION_APPLICATION_FOCUS_OUT`/`PAUSED`, and fingers lost for any reason **cancel all drags**: views return to their pre-drag place and `drag_cancelled` fires. A release outside the room clamps the land point to the camera's visible rect.
- Only the **first** background touch pans, and panning is suppressed when more than `max_pan_touches` fingers are down. While dragging, holding within `edge_autopan_px` of a screen edge scrolls the camera.
- Entities being dragged, and their subtrees, are excluded from drop targets.

```gdscript
class_name DropTarget extends RefCounted
enum Kind { WEAR, HOLD, ANCHOR, CONTAINER, SURFACE, FLOOR }
var kind: Kind
var parent_uid: int        # 0 only for FLOOR; furniture uid for SURFACE
var slot: StringName
var land_pos: Vector2      # final resting position (room space, or offset for SURFACE)

class_name DropResolver extends RefCounted
func resolve(uid: int, land_pos: Vector2, room: RoomView, excluded: PackedInt64Array) -> DropTarget
func apply(uid: int, target: DropTarget) -> Result    # calls WorldCommands, re-seats displaced items
```

Resolution is from the dragged item's **pivot** (`land_pos = finger - grab_offset`), not the finger. Among all eligible targets under it the **visually topmost wins**; type priority (WEAR, HOLD, ANCHOR, CONTAINER, SURFACE) breaks ties only. WEAR is eligible only when the pivot lies within the target's socket region (a hat must be over the head, not the feet). A SURFACE accepts a pivot up to `surface_tolerance_px` below its top. A hat dropped on a seated character works because the character is drawn above the bed. Otherwise FLOOR.

## C6. View (`scripts/view/`, `scripts/character/`)

```gdscript
class_name RoomView extends Node2D
func build(room_id: StringName) -> void
func view_for(uid: int) -> EntityView
func entity_hitbox(uid: int) -> Rect2                 # room space, padded
func register_tap_handler(cap_type: Script, handler: Callable) -> void   # (uid) -> bool handled
var drag_layer: Node2D

class_name EntityView extends Node2D
var uid: int
func refresh() -> void                                # idempotent
func set_lifted(lifted: bool) -> void
func play_squash(amount: float) -> void

class_name EntityFactory extends RefCounted
static func register(def_script: Script, builder: Callable) -> void   # Callable(EntityState) -> EntityView
static func create(e: EntityState) -> EntityView      # ItemView by default; builders registered by main.gd

class_name CharacterRig extends Node2D
func apply_joints(joints: Dictionary) -> void         # from CharacterDef.joints, at build time
func socket(slot: StringName) -> Node2D
func part(name: StringName) -> Node2D
func set_pose(pose: StringName) -> void               # idle held sit lie
func set_expression(expr: StringName) -> void
func play_gesture(name: StringName) -> void           # wave happy
```

**Additions made by T07** (scenes `scenes/rooms/room_view.tscn`, `scenes/dev/room_preview.tscn`):
- `RoomView.commands: WorldCommands` (defaults to the World autoload's) must be set before `build`; `rejected(uid, reason)` signal; `dispatch_tap(uid) -> bool` runs the handlers whose `cap_type` is a capability the def has, or a def script it is/extends (e.g. `CharacterDef`), in registration order, first `true` wins.
- Drag layer: `lift_view(uid)` moves the view into `drag_layer` (same screen place, `set_lifted(true)`); `drop_view(uid)` puts it back where the **model** says (parent, offset, `z` slot). Call `drop_view` after the drop command or on cancel. Lifted views ignore events (no re-parent, no move) until dropped; a lifted view is freed if its entity despawns.
- Camera (`RoomCamera`, `RoomView.camera`): `pan_by(delta_screen)` = content follows the finger (camera moves by `-delta`); `camera.scroll_by(delta_room)` moves the camera (edge auto-pan); `camera_visible_rect()`, `screen_to_room`, `room_to_screen` (zoom is fixed at 1). The vertical axis stays centred (safe band) unless `camera.allow_vertical_pan`. Re-clamped on viewport `size_changed`.
- `entity_hitbox(uid)` comes from the committed model, is `Rect2()` for anything not drawn (hidden stubs, orphans, other rooms), and is padded by `hit_padding` (24) then grown to `min_hit_size` (96). `uids_bottom_to_top()` lists drawn views in draw order.
- `EntityFactory.create(e, def = null)` (def optional; falls back to the `Content` autoload) and `EntityFactory.clear()`; builders match by def script including base scripts. Slots other than top-level and `surface` (contents, wear, hand, anchors) have **hidden stub views** until T10/T11/T12 render them.

Animations key only `rotation` and `scale`, plus `position` on `hip`. The validator rejects other position tracks (joint offsets come from data).

## C7. Feedback (autoload `Feedback`)

```gdscript
func play(event: StringName, at: Vector2, def_id: StringName = &"") -> void   # material cue, else default
func bind(world: WorldCommands, drag: DragController) -> void                 # subscribe; called by main.gd
func set_haptics_enabled(on: bool) -> void
func set_bus_volume(bus: StringName, linear: float) -> void
```

Def-specific cue overrides are deferred until a real need exists.

## C8. Asset license table (machine-parsed)

`ASSET_LICENSES.md` contains exactly one Markdown table under `## Registry`: `| path | license | author | source | notes |`. `path` is repo-relative under `assets/` (no globs). `license` is one of `Original-Project`, `CC0-1.0`, `CC-BY-4.0`, `OFL-1.1`, `MIT`. Sidecars (`.import`, `.uid`) are exempt.

## C9. Tooling

```
tools/check.sh            # gate: verify_env --core, --import, load-all-scripts, tests, validator
tools/verify_env.sh [--core|--android|--release]
godot --headless --path . --script res://tests/run_tests.gd [-- --filter <substr>]
godot --headless --path . --script res://tools/validate_assets.gd
```

Runner rules (D-008 amended):
1. `check.sh` runs `godot --headless --import` first (fresh checkouts have no `class_name` cache; `--import` exits 0 even on parse errors).
2. The runner `await`s one frame before loading tests (autoloads don't exist in `_init`) and never names autoloads itself.
3. The runner `load()`s **every** `res://**/*.gd` and fails on any load error.
4. It registers an `OS.add_logger` Logger. **Any error logged during a test fails that test**, because a runtime error otherwise aborts the function silently and the test "passes".
5. Every test has a 10 s timeout; every Godot invocation in scripts runs under `timeout 300`. A script error can leave `quit()` unreached, and the process would hang forever.
6. Exit codes are `min(failures, 1)`, with the count printed (exit codes wrap modulo 256). Same for `verify_env.sh`, `audit_public.sh` and the validator. `check.sh` also fails if output contains `SCRIPT ERROR` or `WARNING:`.
7. Scene and input tests mount the room in a fixed `SubViewport(1920,1080)` and use `push_input` there (the headless root window is 64×64 and distorts coordinates). Gesture logic is tested by calling `DragController.handle()` directly, plus one end-to-end `push_input` test. Tests never depend on wall-clock time.

`$GODOT` overrides the binary. The version must be exactly `4.7.2.stable.official.ed1daf0bf`.


## C10. World navigation · T16/T17

- Destination keys are `core:bedroom` and `core:garden`, equal to their RoomDef IDs. The provisional region is `core:home_region`. No map or region keys are written into saves.
- Codex owns shared registration in `content/core/pack.tres`, navigation Resources and UI, `bedroom.tres` exits, world/save integration and main scene. Claude owns `content/core/sets/garden.tres`, `content/core/rooms/garden.tres`, `assets/core/garden/`, `assets/core/navigation/`, corresponding generators under `art-src/`, and garden-only tests. Claude appends license rows. Codex registers the garden set at integration. For a standalone gate Claude can register it temporarily in the isolated checkout and restore the manifest before committing.
- **T26 (Dev 0.0.4):** both rooms are 7680×1440 room pixels, floor at y=1060, drawn from `RoomDef.background_panels` (three half-resolution far panels plus outlined decor panels). The garden keeps its left exit pad `Rect2(35, 575, 180, 180)` and now frames the bedroom at `Vector2(7470, 720)`. The bedroom's exit is the door at its far right, `Rect2(7446, 530, 180, 180)`, framing the garden at `Vector2(210, 720)`. Camera bounds are the room rect (pans the full 7680 and stops at both ends). Keep both pads free of seeds. Rectangles and arrival points are in room space. Arrival frames the camera. (Before T26 the rooms were 2560 wide with pad/arrival `Rect2(2365, 530, 180, 180)` / `(2350, 720)`.)
- Map assets are original SVGs with no text in `assets/core/navigation/`: `world_map.svg` at 1920×1080, `bedroom.svg` and `garden.svg` with transparent padding and a square 256–384 px viewport, and `map_button.svg` as a square pictogram. Design the map for destination centers at (0.30, 0.57) and (0.70, 0.57), fractions of the art rectangle. Leave visual breathing room around the icons. Codex owns their generous input areas and the close/back treatment.
- Navigator validates the target, cancels previews, and uses `set_active_room`. Existing rooms and subtrees stay intact. The model's `move_to_room` remains the identity-preserving path for future trays and carry. No tray or carry gesture ships in this milestone.


## C11. Gardening · T22/T23

- T22 owns `scripts/gardening/`, drop integration, registration in `content/core/pack.tres`, main wiring and save regression coverage. T23 owns `content/core/sets/gardening.tres`, gardening artwork, garden and bedroom seeds and matching generators, and content tests. Keep existing ids, seeds, checkpoints and asset paths.
- A reusable draggable seed packet has `GardenCropCap` (script `scripts/gardening/garden_crop_cap.gd`) with `produce_id: StringName` and `stages: Array[StringName]` in planted, sprout, mature order. Packet ids are `core:carrot_seed_packet`, `core:tomato_seed_packet`, `core:sunflower_seed_packet`. Produce ids are `core:harvest_carrot`, `core:harvest_tomato`, `core:harvest_sunflower` with DraggableCap. Stage names are e.g. `carrot_planted`, `carrot_sprout`, `carrot_mature`.
- Soil is tagged `garden_soil`. Add `core:garden_plot` with StatefulCap, default `empty` first, `tap_cycles = false`, and all nine named stages. Every texture uses the same canvas/pivot with a touch area that covers soil and mature plants. Crop art makes the matching packet, sprouts and harvest obvious. Add several seeded plots and one packet of each variety with generous spacing. Give existing `core:watering_can` the `garden_water` tag in the garden set.
- Drag a packet onto empty soil, then drag the can onto it twice. The tools return to their starting locations after use. Each accepted watering advances one stage immediately. Tap a mature plot to lift out an ordinary movable harvest and clear the plot. Packet supply is unrestricted. Save only the existing entity state and produce records. Use new seed keys for new garden and bedroom items.
- T23 registers the gardening set temporarily for a local gate if needed. T22 integrates the permanent registration. The bedroom pass is at most two additional tactile objects, with no audio, furniture physics or wardrobe interface.

## C13 · A Living World interaction contract

T27 owns authoritative state, input and integration. T28 owns art and visual-only scripts. Both branch from integrated Dev 0.0.4 (892470e).

- Apples use `core:apple` and `assets/core/garden/toys/apple.svg`, a 72 × 72 texture with a bottom-center pivot (36, 66). Draw the same asset on branches at 56 × 56. The tree panels keep their existing placements and sizes and carry no painted apples. Tree origins in room space are (5980, 200), (1930, 380), (7370, 380). Fruit center offsets from the big origin are (-60, 230), (120, 170), (-150, 120). For both small trees use (-42, 161), (84, 119), (-105, 84). Tree masks live on unmovable seeded `core:apple_tree` marker entities with IDs `apple_tree_big`, `apple_tree_small`, `apple_tree_far`. The saved JSON property `picked_apples` is a three-bit mask, with absent meaning full fruit. Taps select one visible fruit or replenish a depleted tree by tapping its canopy or trunk. Harvest uses a world command that commits the mask and the newly spawned apple together.
- Keep `core:bird_bath`, the existing on/off state and both bird bath texture paths and geometry. Remove painted splashes. T28 provides `scripts/view/fountain_water.gd`, class `FountainWater extends Node2D`, with `set_running(running: bool)` and `splash()`. T27 attaches one instance to the item view at pivot-local (0, -198.5), the basin surface. State refresh calls `set_running`, and a successful tap calls `splash` in either direction. Bound the visual to that one node with a finite burst and a quiet loop. Pause when not visible and clean up automatically when freed.
- T28 provides `scripts/view/butterfly_panel.gd`, class `ButterflyPanel extends Sprite2D`. T27 instantiates it for backdrop textures named `garden_butterfly_0.svg` through `garden_butterfly_2.svg`. RoomView sets texture, centered=false, position and scale before adding it. Keep the existing 120 × 90 panel rects and starting placement. Animate around each artwork center with a local flutter. No input.
- Keep `core:rubber_duck` art geometry. T27 uses a tap-only 60 ms squeeze and 350 ms elastic rebound. Repeated taps replace the current tween and lifting restores the proper scale. Keep `core:toy_car` geometry (170 × 100, pivot 85, 90). T28 supplies `assets/core/toys/toy_car_on.svg` as the entire lit state texture. T27 owns the stateful DefSet and generator wiring. Existing saves default to off.
- Only `core:wheelbarrow` shows stored previews. T27 draws the most recent three real child textures at pivot-local x = -76, -18, 40 and y = -124, bounded to about 54 × 54 each. Draw the preloaded wheelbarrow front over the item previews, then draw an overflow mark when more items are stored. Previews follow position and flip, take no input, and use the existing last-in retrieval path.
- T28 owns `art-src/garden/gen_art.py`, `gen_room.py`, generated `geometry.json` and `panels.json`, their changed tree, butterfly, bird bath, wheelbarrow and new apple SVG outputs, `art-src/bedroom/gen_art.py`, new lit-car SVG and corresponding `geometry.json`, and the two effect scripts. T28 appends asset license rows. T27 owns generator content wiring, garden layout seeds, all DefSets and room resources, shared registrations, existing runtime files, tests, project milestones and Android Dev preset. Coordinate before touching any other file. T27 runs content generators after combining the visual patch.
