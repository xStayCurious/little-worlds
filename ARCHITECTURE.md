# Architecture

Status: **Draft v0.1. Awaiting independent Codex review** (gate T00 in `ROADMAP.md`).
Exact signatures and schemas are in `CONTRACTS.md`. Rationale is in `DECISIONS.md`. Toolchain: `DEVELOPMENT.md`. Build, signing and distribution: `RELEASING.md`.

## 1. Shape of the system

```
          ┌──────────────┐  immutable defs   ┌───────────────┐
          │   Content    │──────────────────▶│     World     │  pure model (RefCounted)
          │ (Resources)  │                   │  state + cmds │──┐ emits WorldEvent
          └──────────────┘                   └───────▲───────┘  │
                                                     │ commands │
┌────────────┐  touch  ┌──────────────┐   intents    │          ▼
│ Input (OS) │────────▶│ Interaction  │──────────────┘   ┌──────────────┐
└────────────┘         │ drag/tap/drop│                  │     View     │  Nodes mirror model
                       └──────┬───────┘                  │ room/entity/ │
                              │ events                   │  character   │
                              ▼                          └──────────────┘
                       ┌──────────────┐                  ┌──────────────┐
                       │   Feedback   │◀── WorldEvent ── │     Save     │◀── WorldEvent (debounced)
                       │ audio/vfx/hap│                  │ JSON on disk │
                       └──────────────┘                  └──────────────┘
```

**The one rule:** `WorldState` changes only through `WorldCommands`. Views and interaction code never write state directly. They call a command and then react to the resulting `WorldEvent`. This keeps the model unit-testable headlessly, makes persistence trivial (serialize the model), and stops "view drift" bugs.

## 2. Repository layout

```
project.godot
autoload/              # exactly four singletons; adding a fifth needs a DECISIONS entry
  content.gd           # ContentRegistry
  world.gd             # owns the WorldState and WorldCommands instances
  save.gd              # SaveService
  feedback.gd          # Feedback
scripts/
  content/             # Def and capability Resource classes (no logic beyond validation)
  world/               # world_state.gd, entity_state.gd, world_commands.gd, world_event.gd
  save/                # save_codec.gd, migrations.gd
  interaction/         # drag_controller.gd, drop_resolver.gd, touch_config.gd
  view/                # room_view.gd, entity_view.gd, entity_factory.gd, container_peek.gd
  character/           # character_rig.gd, outfit_layerer.gd
  navigation/          # navigator.gd (Phase 2)
  ui/                  # parent_gate.gd
scenes/                # main.tscn, rooms/, character/, ui/
content/
  index.tres           # ContentIndex: explicit list of packs
  core/                # pack.tres + items/, characters/, rooms/, feedback/
assets/core/           # imported sprites (svg/png) and audio (wav/ogg), mirrored by pack
art-src/               # editable sources and generator scripts (not loaded at runtime)
tools/                 # check.sh, validate_assets.gd, gen_sfx.py
tests/                 # run_tests.gd, test_case.gd, unit/, scene/
.agents/               # roles, templates, reviews (agent harness)
```

## 3. Engine configuration

- Godot **4.7.2-stable**, pinned (D-001). GDScript with **static typing everywhere** (`untyped_declaration` warning set to error).
- Renderer: **Compatibility** (OpenGL ES 3 / WebGL2 class) for the widest Android coverage (D-002).
- Viewport 1920×1080, stretch `canvas_items`, aspect `expand`, orientation `sensor_landscape` (D-003). Rooms are designed to a 1920×1080 safe area. Extra width and height reveal more background, never critical interactables.
- Physics engine: **not used** for gameplay. Hit-testing and "gravity" are simple geometry (D-012). This avoids jitter, tunnelling and per-frame cost.

## 4. Systems

### 4.1 Content and data-driven packs  (`scripts/content/`, `autoload/content.gd`)

- Content is **typed Godot Resources** (`.tres`) authored in the editor or by agents as text (D-004).
- `ContentIndex` (`res://content/index.tres`) lists `PackManifest`s explicitly. Each manifest lists its defs explicitly. Nothing scans directories at runtime, because export remapping makes that unreliable on Android. The validator catches defs that exist on disk but aren't listed.
- IDs are namespaced: `<pack>:<name>`, e.g. `core:lamp`. They never change once shipped. To rename an ID, add an alias in the manifest.
- Def kinds: `ItemDef` (props, furniture, toys, clothing), `CharacterDef`, `RoomDef`, `FeedbackCueDef`.
- Behaviour is **composed from capability resources** attached to an `ItemDef`. There's no inheritance tree of item types:
  - `DraggableCap`: can be picked up (furniture can set `false`, or `heavy` for slow drag)
  - `SurfaceCap`: other things can rest on its top segment(s)
  - `ContainerCap`: capacity, accepted tags, peek layout
  - `StatefulCap`: named states, tap cycles them, per-state sprite and cue
  - `AnchorCap`: named anchor points with pose (`sit`, `lie`) and occupancy 1
  - `WearableCap`: wear slot (`head`, `top`, `bottom`, `feet`, `face`) and rig layer offsets
  - `HoldableCap`: can be held in a character's hand
- Pack loading order is index order. A later pack may **add** defs, never override another pack's ID (D-004). This avoids load-order bugs while the game is single-developer.

### 4.2 Persistent world state  (`scripts/world/`, `autoload/world.gd`)

A single entity model covers everything placeable: furniture, toys, clothing and characters (D-005).

`EntityState`: `uid:int`, `def_id:StringName`, `room_id:StringName`, `parent_uid:int` (0 = none), `slot:StringName`, `pos:Vector2`, `z:int`, `flip:bool`, `props:Dictionary`.

The **parent + slot relation** expresses every attachment:

| Situation | parent_uid | slot |
|---|---|---|
| On the floor or a surface in a room | 0 | `&""` |
| Inside a container | container uid | `&"contents"` (order kept by `pos.x` index) |
| Worn by a character | character uid | wear slot, e.g. `&"head"` |
| Held by a character | character uid | `&"hand"` |
| Character sitting or lying on furniture | furniture uid | anchor id, e.g. `&"sit_left"` |

Moving a parent moves its children, so dragging the bed carries the sleeping character. `WorldCommands` enforces the invariants: no cycles, capacity limits, one occupant per anchor, one item per wear slot, and accepted tags. An invalid request returns a typed `Result` and emits `WorldEvent.REJECTED` so feedback can play a gentle "nope" wobble. It never throws.

Rooms are **seeded lazily**: the first time a room is visited, its `RoomDef.initial_entities` are spawned and the room ID goes into `seeded_rooms`.

### 4.3 Touch interaction and drag and drop  (`scripts/interaction/`)

- One `DragController` per room view handles `InputEventScreenTouch` and `InputEventScreenDrag`. Mouse is emulated for the desktop editor via the project's "emulate touch from mouse" setting.
- **Multi-touch:** each finger index owns at most one drag. Two children, or two hands, can move two things at once (D-011).
- **Picking:** hit-test entity hitboxes (def-supplied rect or polygon, padded by `TouchConfig.hit_padding` for small fingers) in descending `z`. Picked entities jump to top `z`.
- **Gestures:** tap is a release within 250 ms and less than 16 px of movement at base resolution. Drag is anything past the slop. Long-press (500 ms) is reserved and unused in the slice. Pressing on empty background **pans the camera** (rooms can be wider than the viewport).
- **During a drag**, the entity view follows the finger with a soft lag (lerp), shows a "lifted" shadow, and the `DropResolver` highlights the current candidate target.
- **On drop**, `DropResolver.resolve(entity, point) -> DropTarget` checks in priority order:
  1. A character under the point that can **wear** or **hold** the item
  2. An **anchor** within snap radius (characters only)
  3. A **container** under the point that accepts the item
  4. Otherwise a **surface**: the highest surface segment below the point whose x-span covers it, else the floor. The item falls there with an eased tween.
- Then it calls the matching `WorldCommands` method. Displaced items (an old hat replaced by a new one) drop to the nearest surface.
- **Tap** routes to the entity's primary action: cycle `StatefulCap`, open/close the `ContainerCap` peek, or character "react" (wave or giggle).

### 4.4 Character composition and animation  (`scripts/character/`, `scenes/character/`)

- One shared **cutout rig scene** (`character_rig.tscn`): a Node2D hierarchy of pivoted parts (`hip > torso > neck > head`, arms with upper/lower/hand, legs with upper/lower/foot) and named **sockets** for each wear slot plus `hand`.
- `CharacterDef` picks part sprites (body shape, head, hair front/back, eyes and mouth frame sets) and **palette colours** (skin, hair, eyes), applied through a small palette-swap shader. One white-ish greyscale sprite therefore serves every skin tone.
- Because every character shares part names, **one `AnimationLibrary`** (`idle`, `held_dangle`, `sit`, `lie`, `wave`, `happy`, `walk_in_place`) drives all characters. A new character is data only.
- Expressions (`neutral`, `happy`, `surprised`, `sleepy`) swap eye and mouth frames. They're triggered by events: being picked up means surprised, then happy; lying down means sleepy.
- Pose is derived from world state, never stored separately: parent anchor pose, else `held` if being dragged, else `idle`.

### 4.5 Clothing and equipment  (`scripts/character/outfit_layerer.gd`)

- An item with `WearableCap` attaches to the socket for its slot. A wearable can have up to three layers (`back`, `main`, `front`; for example a hood behind the head, a sleeve over the arm) with a z offset relative to the rig part.
- Equipping is just `WorldCommands.attach(item, character, slot)`. The outfit layerer listens for attach and detach events and rebuilds only the affected socket.
- Dragging a worn item off the character detaches it. Equipping into an occupied slot swaps, and the old item falls nearby.

### 4.6 Inventory and containers  (`scripts/view/container_peek.gd`)

- There's no separate inventory system. "Inventory" means containers (toy box, wardrobe, fridge later) plus character hands (D-005).
- Tapping a container opens a **peek tray** anchored to it: contents laid out in a grid at full size, still draggable straight out into the room. Tapping again, or tapping elsewhere, closes it.
- Contents are not rendered in the room while closed. Their state still lives in the world model.

### 4.7 Room transitions and navigation  (`scripts/navigation/`, Phase 2)

Defined now so the slice doesn't paint itself into a corner. Implementation comes after the slice.
- `RoomDef.exits`: rect, target room ID, arrival point.
- Only the **active room** is instantiated. Other rooms exist purely as world data.
- `Navigator.go_to(room_id, carried_uids)`: fade out, free the old `RoomView`, seed the target if needed, set `active_room`, build the new `RoomView`, fade in. Entities being dragged into an exit (600 ms dwell) are moved to the target room and stay under the finger.
- Phase 3 adds a wordless map screen made of room thumbnails.

### 4.8 Audio and visual feedback  (`autoload/feedback.gd`)

- `Feedback.play(event: StringName, at: Vector2, def_id: StringName)` resolves a `FeedbackCueDef` in this order: def-specific override, then the def's material (`wood`, `cloth`, `plastic`, `metal`, `soft`, `paper`), then the global default for that event.
- A cue holds sound variants with random pick and ±8% pitch jitter, an optional particle preset, an optional haptic pulse (ms), and an optional squash-and-stretch tween on the entity view.
- Mixer buses: `Master > SFX, Ambience, Music`. There's a polyphony cap per event (e.g. 4 pickups at once) so mashing doesn't produce noise. Volume is capped so it never startles.
- Feedback subscribes to `WorldEvent`s and `DragController` signals. Gameplay code never calls audio players directly.

### 4.9 Persistence  (`autoload/save.gd`, `scripts/save/`)

- One slot: `user://saves/world.json`. JSON is diffable, debuggable and easy to migrate (D-007).
- **Atomic write:** write `world.json.tmp`, copy the current file to `world.json.bak`, then rename tmp over the real file. On load, fall back to `.bak` if the primary fails to parse or validate.
- **Autosave:** debounced 2 s after any non-transient `WorldEvent`, and immediately on `NOTIFICATION_APPLICATION_PAUSED` and `NOTIFICATION_WM_CLOSE_REQUEST`. Transient drags are never saved mid-flight. The pre-drag position counts.
- **Schema versioning:** an integer `schema`. `migrations.gd` has one `_migrate_N_to_N1(data)` function per bump, applied in sequence. Newer-than-known saves are refused read-only, with the file preserved.
- **Orphans:** entities whose `def_id` no longer resolves are **kept in the save** and hidden, never deleted. Reinstalling or fixing a pack brings them back.
- Parent-gate "Reset room" re-seeds one room. "Reset world" deletes the save after a second confirmation.

### 4.10 Asset validation  (`tools/validate_assets.gd`)

A headless script, run by `tools/check.sh` and before every merge, that fails on:
- A def referencing a missing texture, audio file or scene.
- A file under `assets/` with no row in `ASSET_LICENSES.md` (the table is machine-parsed), or a row pointing to a missing file.
- A disallowed license value.
- Texture size limits: over 2048 px on any side, or not a power of two when marked for atlas.
- Naming: lowercase snake_case files, and a pack prefix folder matching the def namespace.
- Duplicate IDs across packs, defs on disk but not listed in a manifest, and manifest entries missing on disk.
- Character part sprites missing a required rig part name.

## 5. Scene flow

`main.tscn` → (first launch: brief wordless splash) → `Save.load()` → `World` hydrated → `RoomView` built for `active_room` → play.
A parent-gate button sits in a top corner and needs a 2 s hold, then shows a non-reading challenge (drag the shape that matches).

## 6. Build and distribution

- Two Android export presets: `Android Release` (`com.xstaycurious.littleworlds`, release key from environment variables) and `Android Dev` (`com.xstaycurious.littleworlds.dev`, debug key). Min SDK 26. `INTERNET` off. Auto-backup off. Details and rationale: `RELEASING.md`, D-016 to D-018.
- Saves survive app updates because the package ID and signing certificate never change. Saves survive *format* changes because of schema migrations (§4.9). Both are required.

## 6a. Performance budgets (minimum device)

60 fps in the slice room, at most 150 draw calls, at most 200 MB RAM, cold start under 5 s, save under 50 ms for 500 entities, APK under 150 MB. All textures pass through import compression (ETC2/ASTC via VRAM compression on Android).

## 7. Deliberately not built (avoid premature abstraction)

- No ECS framework, dependency-injection container, generic event bus, or plugin and mod loader.
- No runtime download of packs. Packs ship inside the APK.
- No undo stack. Dragging back *is* the undo. Revisit after playtests.
- No networking layer of any kind.
- No localisation pipeline beyond Godot `tr()` for parent-gate text.
- No CI until the slice exists (D-015). `tools/check.sh` is the gate.
- No more than four autoloads.

## 8. Extension path (how the world "grows forever")

A new room, character or item is **data plus art only**: add defs and assets to a pack, list them in `pack.tres`, add license rows, and run `tools/check.sh`. Code changes are needed only for a **new capability**, which is a deliberate, reviewed decision recorded in `DECISIONS.md`.
