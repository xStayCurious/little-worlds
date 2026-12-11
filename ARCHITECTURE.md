# Architecture

Status: **v0.2. T00 review complete (Claude-only, see `.agents/reviews/0001-architecture.md`); pending owner approval of PR #1.**
Exact signatures and schemas: `CONTRACTS.md`. Rationale: `DECISIONS.md`. Toolchain: `DEVELOPMENT.md`. Build, signing, distribution: `RELEASING.md`.

## 1. Shape of the system

```
          ┌──────────────┐  immutable defs   ┌───────────────┐
          │   Content    │──────────────────▶│     World     │  pure model (RefCounted)
          │ (Resources)  │                   │  state + cmds │──┐ emits WorldEvent
          └──────────────┘                   └───────▲───────┘  │
                                                     │ one command per COMMITTED action
┌────────────┐  touch  ┌──────────────┐  drop/tap    │          ▼
│ Input (OS) │────────▶│ Interaction  │──────────────┘   ┌──────────────┐
└────────────┘         │ (view-only   │                  │     View     │  Nodes mirror model
                       │  drag state) │                  │ room/entity/ │
                       └──────┬───────┘                  │  character   │
                              │ signals                  └──────────────┘
                              ▼                          ┌──────────────┐
                       ┌──────────────┐                  │     Save     │◀── WorldEvent (debounced)
                       │   Feedback   │◀── WorldEvent ── └──────────────┘
                       └──────────────┘
```

**Two rules.**
1. `WorldState` changes only through `WorldCommands`. Views and interaction never write state directly.
2. **A drag never touches the model.** While a finger holds an item, only its view moves (D-021). The model always holds the last committed state, so a save at any instant, including mid-drag, writes the pre-drag position, and several fingers can't interfere.

## 2. Repository layout

```
project.godot
autoload/              # exactly four singletons; a fifth needs a DECISIONS entry
  content.gd world.gd save.gd feedback.gd
scripts/
  content/             # Def, DefSet and Capability Resource classes, ContentRegistry
  world/               # world_state, entity_state, world_commands, world_event, room_geometry
  save/                # save_codec.gd, migrations.gd
  interaction/         # drag_controller, drop_resolver, touch_config
  view/                # room_view, entity_view, item_view, entity_factory, container_peek
  character/           # character_rig, character_view, outfit_layerer
  navigation/          # navigator.gd (Phase 2)
  ui/                  # parent_gate, parent_settings
scenes/ ; shaders/ ; animations/
content/
  index.tres           # ContentIndex: explicit list of packs
  core/pack.tres       # PackManifest: lists DefSet files, written once by T03
  core/sets/<owner>.tres   # one DefSet per owning task (placeholder, feedback, characters, clothing, bedroom)
  core/touch_config.tres
assets/core/           # imported sprites and audio
art-src/               # editable sources and generators (has .gdignore; not shipped)
tools/                 # check.sh, setup_godot.sh, verify_env.sh, audit_public.sh, validate_assets.gd, gen_sfx.py
tests/                 # run_tests.gd, test_case.gd, unit/, scene/, fixtures/
.agents/ ; .claude/agents/ ; .github/
```

## 3. Engine configuration

- Godot **4.7.2-stable** (`4.7.2.stable.official.ed1daf0bf`), standard build, GDScript with static typing. `untyped_declaration` is an error.
- Renderer **Compatibility** (D-002). Viewport 1920×1080, `canvas_items`, aspect `expand`, `sensor_landscape`, **immersive mode on**. With `expand`, 16:10 and 4:3 screens see more vertical space, so backgrounds carry bleed (see §7 and `ART_GUIDE.md`).
- `application/config/quit_on_go_back = false` (the Android back gesture must not quit the app); `NOTIFICATION_WM_GO_BACK_REQUEST` is ignored, and saving happens on `FOCUS_OUT`, `PAUSED` and `CLOSE_REQUEST`.
- `rendering/textures/vram_compression/import_etc2_astc = true` (Android export fails without it). Character parts, clothing and toys import **Lossless** (greyscale ramps and flat vector edges break under block compression); only room backgrounds may use VRAM compression.
- No physics engine for gameplay (D-012).

## 4. Systems

### 4.1 Content and data-driven packs
- Typed Resources (D-004), **no untyped nested dictionaries**. Defs derive from `EntityDef`; behaviour is composed from `Capability` resources (`DraggableCap`, `SurfaceCap`, `ContainerCap`, `StatefulCap`, `AnchorCap`, `WearableCap`, `HoldableCap`). There is no item-type inheritance tree.
- `ContentIndex` → `PackManifest` → **`DefSet` files**. Each owning task has its own DefSet file, so concurrent tasks never edit the same file (a Godot-serialized `defs` array is one line and can't be merged by hand). Per-kind typed arrays inside a DefSet.
- Nothing scans directories at runtime (Godot converts text resources to binary on export by default). The validator checks DefSets for kinds, element counts, duplicates and unlisted files, and runs with an error-capturing Logger, because a wrongly-typed element silently empties a typed array.
- Aliases are reserved in the manifest; resolution is Phase 2. Packs add IDs, never override.
- `ContentRegistry` is a plain RefCounted that the `Content` autoload wraps. `WorldCommands` takes one in its constructor, so unit tests build a registry from fixtures and never touch shipped content.
- Cold-start note: defs hard-reference textures, so the registry loads every texture of every pack. Fine for the slice. Before Phase 3, move to per-room loading (tracked by TM-PRF-02).

### 4.2 Persistent world state
One entity model for everything placeable (D-005). `EntityState` is in C3. The **parent + slot relation** expresses every attachment:

| Situation | parent_uid | slot | `pos` |
|---|---|---|---|
| On the floor, top-level | 0 | `&""` | room coordinates |
| **Resting on a surface** (teddy on the bed, book on the shelf) | furniture uid | `&"surface"` | offset from the parent's pivot |
| Inside a container | container uid | `&"contents"` | ignored (order by `z`) |
| Worn by a character | character uid | wear slot | ignored |
| Held by a character | character uid | `&"hand"` | ignored |
| Seated or lying on furniture | furniture uid | anchor id | ignored |

Moving a parent moves its whole subtree, including across rooms. Dragging a bed carries the sleeping child **and** the teddy resting on it. Invariants are listed in C3 and checked after every step of the property test. In short: no cycles; capacity; **no character inside a container**; one per wear/hand/anchor slot; surface children stay within a segment of their parent. Peek shows one container level; an inner container appears as an item and must be dragged out to open.

**Seeding** is per seed ID, not per room. Each `RoomDef` seed has a stable `seed_id`; the world records which `room/seed_id` pairs have been spawned. Items added to a room in a later release therefore appear for existing players. `reset_room` re-creates only that room's seeded entities and leaves visitors alone.

### 4.3 Touch interaction and drag and drop
- `DragController` handles screen touch/drag events only and **ignores mouse events** (emulation is a touch source on desktop; Godot also emulates mouse from touch 0).
- **Gestures (tuned for ages 3–4):** a *tap* is a release with movement under the slop, **at any duration**. A *drag* is movement past the slop. The slop is 5 mm using the screen DPI (min 24 px). Follow smoothing is frame-rate independent. All values live in `touch_config.tres` for playtest tuning.
- **Multi-touch:** each finger owns at most one drag (up to 5). The first background touch pans; panning is suppressed when more than 2 fingers are down, so a palm doesn't jitter the camera. Holding a dragged item within 80 px of a screen edge auto-scrolls, so a one-handed child can carry an item across a wide room.
- **During a drag:** the `EntityView` moves to a `DragLayer`, is lifted (shadow, squash) and follows the finger; the resolver highlights the candidate target. Nothing is written to the model.
- **Cancel:** `canceled` touches, focus loss, pause, and lost fingers return every held item to its pre-drag place with no command issued.
- **On drop**, `DropResolver.resolve` uses the item's **pivot**, not the finger, excludes items currently held by other fingers (and their subtrees), and picks the **visually topmost eligible target**; type order (wear → hold → anchor → container → surface) breaks ties only. WEAR needs the pivot over the target's socket region. A surface accepts a drop up to 48 px below its top. Otherwise the floor. Items then ease down to the landing point. A swapped-out item is re-seated on a surface via pure `RoomGeometry` in the same frame.
- **Tap** routes to the entity's primary action through handlers registered on `RoomView` (cycle state, toggle container peek, character reaction).

### 4.4 Character composition and animation
- One shared cutout rig scene: pivoted parts (`hip > torso > neck > head`, arms, legs) plus sockets for each wear slot and `hand`. Skeleton2D is not used, because there is no mesh deformation.
- `CharacterDef` supplies part textures, **joint offsets** (so different head/torso sizes fit one rig), and palette colours. **One shared palette `ShaderMaterial`** serves all characters; the target colour comes in through each part's `self_modulate` (read as `COLOR` in the shader), so batching depends only on the texture and stays within the draw-call budget.
- One shared `AnimationLibrary` (`idle`, `held_dangle`, `sit`, `lie`, `wave`, `happy`, `walk_in_place`). Tracks key **rotation and scale only** (plus position on `hip`); per-body offsets come from data. The slice has **one body shape**; variation comes from heads, hair, palette and clothing. Per-body-shape clothing variants are a later extension.
- Expressions swap eye and mouth textures. Pose is derived, never stored: anchor pose if seated, `held` if `DragController.is_dragging(uid)`, else `idle`.

### 4.5 Clothing and equipment
- `WearableCap.pieces` attach each texture to a **specific rig part** (e.g. a shirt has pieces on `torso`, `arm_upper_l/r`, `arm_lower_l/r`), so sleeves rotate with the arms. `z_rel` puts a piece behind or in front of its part. A hood behind the head and a sleeve in front of an arm are both expressible.
- Equipping is `attach(item, character, slot)`. `OutfitLayerer` rebuilds only the affected parts on ATTACHED/DETACHED events. A swap detaches the old piece to the floor and the resolver seats it on a surface.

### 4.6 Containers
- No separate inventory. "Inventory" means containers plus character hands (D-005).
- Tapping a container opens a **peek tray built from Node2D** (not UI Controls) and picked by the same `DragController`, so multi-touch and drag-out work identically. The tray clamps to the visible rect and scales items to a grid cell. Dropping onto an open tray counts as dropping into its container.

### 4.7 World navigation

The world map and authored RoomExit connections use the same RoomDef IDs. Room travel switches the active room through WorldCommands and rebuilds the existing RoomView. One WorldState holds every room. A travel request cancels touch previews before activation and does not transfer entities. See CONTRACTS C10 for data and authoring conventions.

### 4.8 Audio and visual feedback
`Feedback.play(event, at, def_id)` resolves a material cue, else the default for the event. Cues carry sound variants (±8% pitch jitter), optional particles, optional haptics and squash. Bus layout `Master > SFX, Ambience, Music`, a polyphony cap per event, no loud transients. `Feedback.bind(world, drag)` subscribes to events; gameplay never calls audio players directly. Def-level overrides are deferred.

### 4.9 Persistence
- One slot, `user://saves/world.json`; versioned JSON; sequential migrations; orphans preserved (D-007).
- **Write:** tmp file → check every write result → re-open and parse the tmp → rename primary to `.bak` → rename tmp to primary. GDScript has **no fsync**; renames (not copies) avoid fresh unsynced data blocks for the backup, and the load order (primary, `.bak`, `.tmp`) recovers from a torn write.
- **Quarantine:** if nothing parses, or the schema is newer than supported, existing files are renamed `world.json.corrupt-<unix>` before a fresh world starts. They're never overwritten.
- **Repair** after decode (`SaveCodec.repair`) re-seats children whose slot, capacity or parent became invalid (content drift between releases) and fixes `next_uid`.
- **When:** debounced 2 s after any WorldEvent, and synchronously on `PAUSED`, `FOCUS_OUT`, `GO_BACK_REQUEST` and `CLOSE_REQUEST`. Because drags never touch the model, no "mid-drag" state exists to save. The loss window is at most the debounce interval.
- Parent-gate "Reset world" moves the save to `world.reset.json` (one-generation undo); it never deletes.

### 4.10 Asset validation (`tools/validate_assets.gd`)
Fails on: missing textures/audio/scenes referenced by defs; files under `assets/` without a license row, or rows without files (sidecars exempt); disallowed licenses; texture size/naming violations; duplicate IDs; DefSet files not listed, or entries missing; typed-array element-count mismatches and engine errors during load; character parts missing required rig names; animation position tracks other than on `hip`; backgrounds smaller than 1920×1440; SVGs containing editor metadata paths (`inkscape:export-filename`, `sodipodi:docname`); credits data out of date; forbidden permissions in `export_presets.cfg` (D-010).
The validator also fails on a pack not listed by `content/index.tres`, an image that is not imported, and path-like `href` attribute values in SVGs (only `inkscape:export-filename`, `sodipodi:docname`, `<script` and machine paths in link attributes are rejected; `<metadata>` is allowed). Animations in `.tres` and in `.tscn` sub-resources are both scanned.

## 5. Scene flow
`main.tscn` → `Save.load_world()` + `repair` → `World` hydrated → `RoomView` for `active_room` → play. A parent-gate button sits in a top corner: **a single, 2 s hold with no other touches**, then an adult-skill challenge (arithmetic with the numbers written as words and three numeric choices, re-randomized each time). Text is allowed behind the gate.

## 6. Build and distribution
- Two Android presets: `Android Release` (`com.xstaycurious.littleworlds`, release key from env vars) and `Android Dev` (`….littleworlds.dev`, debug key). Non-Gradle export: the APK declares the **template minSdk 24** and targets 36 (D-016 amended; supported and tested from API 26). `INTERNET` off, auto-backup off, **arm64-v8a and armeabi-v7a** (budget Android Go phones are often 32-bit userspace), immersive mode.
- Packaging: `exclude_filter` for `tests/*`, `tools/*`; `art-src/` has `.gdignore`. Credits come from `content/core/credits.tres`, generated from `ASSET_LICENSES.md` and checked by the validator (a `.md` file isn't exported).
- A signed `Android Dev` debug APK of the stub is produced **in T01**, proving the export pipeline on day 1. JRE 17 is sufficient for this non-Gradle export (verified); Godot also needs `export/android/java_sdk_path` or `JAVA_HOME`.
- **CI from T01** (D-015 superseded by D-022): GitHub Actions (free hosted runners, no secrets) run `tools/audit_public.sh` and `tools/check.sh`; a dev-APK build job runs on `main`.
- Saves survive updates because package ID and signing certificate never change, and survive format changes through schema migrations.

## 6a. Performance budgets (minimum device)
60 fps in the slice room, at most 150 draw calls, at most 200 MB PSS (`dumpsys meminfo`), cold start under 5 s, save under 50 ms for 500 entities, APK under 150 MB.

## 7. Art geometry
Rooms pan horizontally only. Backgrounds are **2560×1440** (180 px bleed above and below the 1080 safe band), so 16:10 and 4:3 tablets don't show void. The floor line is at y = 1060 in background pixels. Camera limits are the room rect. `size_changed` re-clamps the camera (split-screen).

## 8. Deliberately not built
No ECS, DI container, generic event bus, mod loader, runtime pack download, undo stack, networking, localisation pipeline, long-press, def-level feedback overrides, pack versions, alias resolution (field reserved), per-body-shape clothing, Gradle build. No more than four autoloads.

## 9. Extension path
A new room, character or item is **data plus art**: add defs to your own DefSet, list it in the pack, add license rows, run `tools/check.sh`. Code changes are needed only for a **new capability**, recorded in `DECISIONS.md`.
