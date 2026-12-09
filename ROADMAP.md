# Roadmap and Backlog

Phases: **0 Architecture** → **1 Vertical slice (one room)** → **2 Navigation and growth** → **3 Content expansion**.
No Phase 1 work starts until **T00 (Codex architecture review)** is closed and its required changes are merged.

## Rules for this backlog

- Tasks are **dependency-ordered**. Start a task only when all its `Depends` are `done` in `PROGRESS.md`.
- **Owns** lists the files a task may create or modify. Two in-progress tasks never own the same file. Anything outside **Owns** is read-only for that task, except the *shared append-only files* (see `AGENTS.md`).
- **Provides** and **Consumes** refer to sections of `CONTRACTS.md`. A task that needs a contract change stops and files a decision (see `AGENTS.md` § Contract changes).
- "Tests" means files run by `tools/check.sh`. "Manual" means a check recorded in the PR using `TEST_MATRIX.md` IDs.
- Each task becomes a file in `.agents/tasks/` from `.agents/templates/task.md` when claimed.

## Dependency graph (Phase 0–1)

```
T00 ─▶ T01 ─▶ T02 ─▶ T03 ─┬─▶ T04 ─▶ T05 ─────────────┐
                          ├─▶ T06 (validator)          │
                          ├─▶ T09 (feedback) ◀─ T04    │
                          └─▶ T13 (bedroom art/content)│
                 T04 ─▶ T07 ─┬─▶ T08 ─▶ T12            │
                             └─▶ T10 ─▶ T11            │
                        T05 + T09 ─▶ T14               │
             T05..T14 all done ─▶ T15 (slice integration + Android)
```

Parallel lanes once T03 is done (two lanes keep file ownership disjoint; T10 also waits on T07):
**Lane A (logic):** T04 → T05 → T07 → T08 → T12. **Lane B (pipeline and art):** T06 → T13 → T09 → T10 → T11 → T14.

---

## Phase 0: Architecture

### T00: Independent architecture review (gate)
- **Depends:** none. **Role:** `codex-reviewer` (must not be the author's provider).
- **Owns:** `.agents/reviews/0001-architecture.md`
- **Input:** `.agents/reviews/0001-architecture-request.md`
- **Acceptance:** The review covers every item in the request checklist. Each finding has a severity (`blocker`, `should`, `nit`) and a concrete proposed change. It ends with a verdict: `approve`, `approve-with-changes` or `rework`.
- **Then:** The architect (Claude) answers every blocker and should-level finding in the review file and updates the docs. Accepted changes flip `Proposed` decisions to `Accepted`. T00 is `done` when the verdict is approve, or approve-with-changes and all blockers are resolved.

## Phase 1: Vertical slice

### T01: Project skeleton and tooling
- **Depends:** T00. **Role:** implementer.
- **Owns:** `project.godot`, `export_presets.cfg`, `icon.svg`, `scenes/main.tscn` (stub), `autoload/*.gd` (empty stubs only; ownership passes to T03/T04/T05/T09), `tools/check.sh`, `tests/run_tests.gd`, `tests/test_case.gd`, `tests/unit/test_smoke.gd`
- **Provides:** C9.
- **Acceptance:**
  - Godot 4.7.2 opens the project with zero errors or warnings. Renderer, stretch, orientation and warnings are set per D-001–D-003.
  - Four autoloads are registered (`Content`, `World`, `Save`, `Feedback`) in that order.
  - Two Android presets per D-016 and D-018: `Android Release` (`com.xstaycurious.littleworlds`, name "Little Worlds") and `Android Dev` (`com.xstaycurious.littleworlds.dev`, name "Little Worlds Dev"). Min SDK 26, target SDK recorded, version 0.0.1 / code 1, `INTERNET` off, user-data backup off, landscape.
  - No keystore paths, aliases or passwords in `export_presets.cfg`. Release signing comes only from `GODOT_ANDROID_KEYSTORE_RELEASE_*` env vars.
  - `check.sh` calls `tools/verify_env.sh` (without `--release`) before anything else.
  - `tools/check.sh` verifies the Godot version, imports, runs the tests and the validator (or skips cleanly if the validator is absent), and exits non-zero on failure.
  - The runner discovers `tests/**/test_*.gd`, supports `--filter`, prints a summary, and exits with the failure count.
- **Tests:** `test_smoke.gd` (passes), plus a deliberately failing test checked locally to confirm a non-zero exit (not committed).
- **Deliverables:** an openable project, a green `check.sh`, and a PR with the output summary.

### T02: Content schema classes
- **Depends:** T01. **Role:** implementer.
- **Owns:** `scripts/content/*.gd`, `tests/unit/test_content_defs.gd`
- **Provides:** the C2 classes (not the registry).
- **Acceptance:** Every class and field in C2 exists with types and `class_name`. Each def has a `validate() -> PackedStringArray` that checks the ID regex, required fields and capability-specific rules (e.g. `SurfaceCap.segments` has even length, `StatefulCap` states and textures arrays are parallel).
- **Tests:** Valid and invalid instances for each class are constructed in code, and the validate output is asserted.

### T03: Content registry and core pack scaffold
- **Depends:** T02. **Role:** implementer.
- **Owns:** `autoload/content.gd`, `content/index.tres`, `content/core/pack.tres` (creator; then shared append-only), `content/core/_placeholder/*.tres`, `assets/core/_placeholder/*.svg`, `tests/unit/test_content_registry.gd`
- **Provides:** the C2 registry API. **Consumes:** C2 classes.
- **Acceptance:**
  - Loads the index, then the packs, then indexes defs by ID and resolves aliases.
  - Duplicate IDs, cross-pack overrides and invalid defs are reported by `validate()`, and the game still boots with valid defs.
  - Three placeholder defs (a box, a toggle lamp, a container) exist so downstream tasks can work before the art lands.
- **Tests:** lookup, alias resolution, duplicate detection, `get_cap`, and an unknown ID returning null.

### T04: World model and commands
- **Depends:** T03. **Role:** implementer.
- **Owns:** `scripts/world/*.gd`, `autoload/world.gd`, `tests/unit/test_world_*.gd`
- **Provides:** C3. **Consumes:** the C2 registry.
- **Acceptance:** Every C3 command is implemented. Every listed invariant is enforced, and violations return `Result.ok == false` with the right `reason` and a `REJECTED` event. Swaps return `displaced`. Moving a parent carries its children across rooms. `reset_room` re-seeds from `initial_entities`. Drag-preview events are flagged `transient`.
- **Tests:** at least one test per command and per invariant, plus a seeded randomized sequence (1,000 random commands on placeholder content, fixed seed) after which all invariants still hold.

### T05: Persistence
- **Depends:** T04. **Role:** implementer.
- **Owns:** `autoload/save.gd`, `scripts/save/*.gd`, `tests/unit/test_save_*.gd`
- **Provides:** C4. **Consumes:** C3.
- **Acceptance:**
  - Encode/decode round-trips are lossless, including unknown keys and orphan entities.
  - Atomic write with `.bak`. A corrupt primary falls back to `.bak`, and a corrupt `.bak` falls back to a fresh world. A newer-schema save is refused without being overwritten.
  - Saves are debounced, and flushed on Android pause or quit.
  - The migration chain has a framework, plus a test-only fake `0→1` migration.
- **Tests:** round-trip, a corrupt-file matrix, a newer-schema refusal, orphan preservation, and a 500-entity save under 50 ms (headless timing, logged rather than asserted on CI-class machines).

### T06: Asset validator
- **Depends:** T03. **Role:** implementer.
- **Owns:** `tools/validate_assets.gd`, `tests/unit/test_validator.gd`, `tests/fixtures/validator/**`, `ASSET_LICENSES.md` (header and table schema only; rows are shared append-only)
- **Provides:** §4.10 of `ARCHITECTURE.md` and C8.
- **Acceptance:** Every rule in ARCHITECTURE §4.10 is implemented, along with the D-010 forbidden-permission check on `export_presets.cfg`. The output is a file:line-style list, and the exit code is the error count. It runs in under 10 s on the full repo.
- **Tests:** one fixture per rule that must fail, and one clean fixture that must pass.

### T07: Room view and entity views
- **Depends:** T04. **Role:** implementer.
- **Owns:** `scripts/view/room_view.gd`, `scripts/view/entity_view.gd`, `scripts/view/item_view.gd`, `scripts/view/entity_factory.gd`, `scenes/rooms/room_view.tscn`, `tests/scene/test_room_view.gd`
- **Provides:** C6 (except CharacterRig). **Consumes:** C2, C3.
- **Acceptance:**
  - `RoomView.build()` renders the background and all top-level entities sorted by `z`. Children render under their parent's node.
  - Views refresh on events without rebuilding the room. A `StatefulCap` swaps textures.
  - The camera clamps to the room bounds and pans horizontally.
  - Orphans are not rendered.
- **Tests:** A headless scene test builds the room from placeholder content, issues commands, and asserts node tree and positions.

### T08: Touch, drag and drop
- **Depends:** T07. **Role:** implementer.
- **Owns:** `scripts/interaction/*.gd`, `content/core/touch_config.tres`, `tests/unit/test_drop_resolver.gd`, `tests/scene/test_drag_controller.gd`
- **Provides:** C5. **Consumes:** C3, C6.
- **Acceptance:**
  - Tap, drag and pan follow the C5 thresholds. Up to 5 simultaneous finger drags work.
  - The resolver follows the priority order in ARCHITECTURE §4.3 and lands on the highest surface. Displaced items fall.
  - Mouse emulation works on desktop.
  - No state is saved mid-drag.
- **Tests:** a resolver geometry table (at least 12 cases), plus synthetic `InputEventScreenTouch`/`Drag` sequences covering a tap, a drag onto a surface, two fingers at once, and a pan.
- **Manual:** TM-INT-01..05 on a phone.

### T09: Feedback service and SFX
- **Depends:** T03 (and T04 for event wiring). **Role:** implementer.
- **Owns:** `autoload/feedback.gd`, `scripts/feedback/*.gd`, `content/core/feedback/*.tres`, `tools/gen_sfx.py`, `assets/core/audio/**`, `art-src/audio/**`, `default_bus_layout.tres`, `tests/unit/test_feedback.gd`
- **Provides:** C7.
- **Acceptance:**
  - Resolution order is def, then material, then default. Pitch jitter and the polyphony cap work. Haptics can be toggled.
  - Every C1 event has a default cue.
  - `gen_sfx.py` is deterministic: the same seed gives byte-identical output, using only the Python standard library. Every audio file has a license row.
- **Tests:** cue resolution, the polyphony cap (count active players), and a missing cue falling back silently with a warning.

### T10: Character rig and animation
- **Depends:** T07. **Role:** implementer (art portions follow `ART_GUIDE.md`).
- **Owns:** `scenes/character/character_rig.tscn`, `scripts/character/character_rig.gd`, `scripts/character/character_view.gd`, `shaders/palette_swap.gdshader`, `assets/core/characters/**`, `art-src/characters/**`, `content/core/characters/*.tres`, `animations/character_library.tres`, `tests/scene/test_character_rig.gd`
- **Provides:** C6 CharacterRig. **Consumes:** C2, C3.
- **Acceptance:**
  - Two characters with different palettes and parts are built from data only.
  - Every animation in ARCHITECTURE §4.4 exists in one shared library. Expressions swap.
  - Pose is derived from world state (anchor, held, idle). The palette shader runs on the Compatibility renderer.
- **Tests:** The rig has every required part and socket for both defs. Pose derivation is tested for each parent/slot case.
- **Manual:** TM-CHR-01..03.

### T11: Clothing and equipment
- **Depends:** T10, T08. **Role:** implementer.
- **Owns:** `scripts/character/outfit_layerer.gd`, `content/core/items/clothing/*.tres`, `assets/core/clothing/**`, `art-src/clothing/**`, `tests/scene/test_outfit.gd`
- **Consumes:** C3 attach/detach, C5 WEAR target, C6 sockets.
- **Acceptance:**
  - Six pieces across at least 3 slots, with back/main/front layering correct on both characters.
  - A swap drops the old piece. Dragging a piece off the character unequips it.
  - Outfits persist across save and load.
- **Tests:** equip, swap, unequip, and layer z-order assertions.

### T12: Container peek
- **Depends:** T08. **Role:** implementer.
- **Owns:** `scripts/view/container_peek.gd`, `scenes/ui/container_peek.tscn`, `tests/scene/test_container_peek.gd`
- **Acceptance:**
  - Tapping opens a tray showing the contents in grid order, and tapping again or tapping outside closes it.
  - Items drag straight out of the tray into the room, and dropping onto an open or closed container puts them in.
  - Capacity rejection plays `rejected`.
- **Tests:** open/close, put-in, take-out via a synthetic drag, and a capacity limit.

### T13: Bedroom content and art
- **Depends:** T03, T06 (needed to validate; can start before T06 merges, but must pass it to finish). **Role:** asset steward and implementer.
- **Owns:** `content/core/rooms/bedroom.tres`, `content/core/items/furniture/*.tres`, `content/core/items/toys/*.tres`, `assets/core/rooms/**`, `assets/core/furniture/**`, `assets/core/toys/**`, `art-src/rooms/**`, `art-src/furniture/**`, `art-src/toys/**`
- **Acceptance:**
  - The full slice inventory from `PRODUCT.md` exists, except characters and clothing (T10, T11): bed with anchors, lamp, curtains, toy box, wardrobe, shelf, and 6 toys.
  - Art follows `ART_GUIDE.md`. Every asset has a license row. The validator is clean.
  - The room is about 2560 px wide, with the safe area respected.
- **Tests:** The validator passes. A content test asserts that every bedroom `initial_entities` def resolves.

### T14: Parent gate and settings
- **Depends:** T05, T09. **Role:** implementer.
- **Owns:** `scripts/ui/parent_gate.gd`, `scenes/ui/parent_gate.tscn`, `scenes/ui/parent_settings.tscn`, `scripts/ui/parent_settings.gd`, `tests/scene/test_parent_gate.gd`
- **Acceptance:**
  - A 2 s hold on the corner button opens a wordless matching challenge, and only then the settings panel.
  - Settings: SFX, ambience and music volume, haptics on/off, reset room, reset world (double confirm), and credits generated from `ASSET_LICENSES.md`.
  - Settings persist in `user://settings.cfg`, separate from the world save.
- **Tests:** the gate rejects a short press and a wrong answer. Reset room restores the seed.

### T15: Slice integration and Android build
- **Depends:** T05, T08, T09, T11, T12, T13, T14. **Role:** implementer, then `codex-reviewer` for the PR review.
- **Owns:** `scenes/main.tscn`, `scenes/rooms/bedroom.tscn`, `export_presets.cfg` (transferred from T01), `TEST_MATRIX.md` result columns, `RELEASING.md` (corrections only)
- **Acceptance:**
  - Boots into the bedroom with the save restored. Every `PRODUCT.md` slice row is playable.
  - An `Android Dev` APK installs on the minimum device and a tablet. A release-signed `Android Release` APK builds via `RELEASING.md` and passes TM-SAF-01 and TM-SAF-03. Publishing a GitHub Release is a separate owner-approved step.
  - Every slice-gate row in `TEST_MATRIX.md` passes, and the results are recorded.
- **Deliverables:** any corrections to `RELEASING.md` found while building, a filled `TEST_MATRIX.md` results table, and a short screen recording or screenshots linked in the PR.

## Phase 2: Navigation and growth (outline; tasks get detailed when Phase 1 closes)

- **T16** Headless CI workflow (GitHub Actions running `tools/check.sh` with a pinned Godot container).
- **T17** Navigator and exits (ARCHITECTURE §4.7), plus a second room (kitchen) with a fridge container and stove state.
- **T18** Cross-room carry via exit dwell, with tests for carried children.
- **T19** A real migration (schema 2) exercised end to end, using the room-exit fields as the motivating change.
- **T20** Holding polish: two-hand hold and a character "eat" reaction (needs a new capability, so a decision is required).

## Phase 3: Content expansion (outline)

A wordless map screen, a pack-per-theme workflow (`garden`, `school`), more character parts and palettes, an ambience and music system, and performance passes at 1,000+ entities.
