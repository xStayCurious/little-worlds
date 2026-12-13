# Roadmap and Backlog

## Latest milestone · Dev 0.0.5 (A Living World)

- Preserve the owner-approved 7680 × 1440 bedroom and garden, their layouts and visual aesthetic. Add depth with animated fountain water, recognizable apple trees with pickable and replenishable fruit, ambient butterflies, visible wheelbarrow contents, duck squash and toggled car headlights.
- Codex completed T27 runtime, persistence, recovered Dev 0.0.4 QA and Android Dev delivery. Claude completed T28 art and visual effects in PRs #27 and #28. C13 records the integrated interactions. Android playtest remains pending.
- Stop at Dev 0.0.5, code 5. Physics overhaul, new locations, adults, dress-up, pets, cooking, audio, Adventure and broad redesign remain future scope.

## Previous milestone · Dev 0.0.4 (character management and expanded rooms)

- Owner-approved scope and the routine choices kept apart from it: `.agents/tasks/dev-0.0.4-decisions.md`.
- **T24** eye defect fix and rig appearance API (Claude subagent B). **T25** identity, tray, editor, integration, APK (Claude lead). **T26** both rooms at 7680 x 1440 with safe migration (Claude subagent A). Codex is unavailable (usage limit); Claude is lead orchestrator and may merge under the development policy.
- Stop at the signed Dev APK. Dress-up, pets, new destinations, Adventure, full physics and audio stay future scope.

## Previous milestone · Interactive gardening (delivered as Dev 0.0.3)

- **T22 · Codex** Fix facial animation, implement C11 planting and harvest, integrate saves and inputs, and build Dev 0.0.3. Owns gameplay code, shared pack and main wiring, integration tests, character rig/animation fix, and the Android Dev version.
- **T23 · Claude** Garden artwork, three crop varieties, garden enrichment and a bounded bedroom enrichment. Owns the new gardening DefSet, art and generators, the garden and bedroom seed additions, and content tests. C11 defines the shared contract.
- Stop at the signed APK. The owner played v0.0.2 on Android and is satisfied with navigation. Physics expansion, carry, character tray, wardrobe, pets, new destinations, Adventure and audio remain future scope.

## Later Sandbox milestones · provisional

1. Character-centered dress-up using the existing characters and unlimited clothing copies (T11). Decide the layout alongside appearance editing when needed.
2. Expand destinations and direct connections, and develop dogs, pet creation and the pet tray. Bakery, aquarium and fantasy forest are candidates after the bedroom and garden.
3. (The slots, tray and a four-option appearance editor moved into Dev 0.0.4.) Child and adult appearance editing, body customization, cooking, creative activities and world building.
4. Expand simple physics, basic contextual interactions and freely accessible minigames as they support Sandbox play. Priorities live in PRODUCT.md.

T12, T14 and release verification (T15) remain in the backlog. T09 and other low-priority features are deferred. T18 exit-dwell carry is outside the current milestone. T19–T21 remain follow-ups only when needed. Adventure and Studio are outside the roadmap.

## Task rules

Keep file ownership exclusive and coordinate shared content registration. Use separate worktrees for concurrent implementation. Automated checks, public audit and exact-head CI are required. Independent review is optional and risk-based. A milestone's authorized contract changes are recorded with the work.

## Initial delivery history and retained task specifications

## Phase 0

### T00: Architecture review (gate): **done, see `.agents/reviews/0001-architecture.md`**
Two read-only Claude auditors reviewed the initial architecture. The findings were addressed in contract version 0.2 before PR #1 merged.

### T00b: Codex re-review (done, non-blocking)

See `.agents/reviews/0002-codex-rereview.md` for findings and follow-ups.

## Phase 1

### T01: Project skeleton, tooling, CI and dev APK (M; context: DEVELOPMENT.md, RELEASING.md, CONTRACTS C9, D-016/D-022)
- **Depends:** T00 closed and PR #1 approved. **Role:** implementer.
- **Owns:** `project.godot`, `export_presets.cfg`, `icon.svg`, `scenes/main.tscn` (stub), `autoload/*.gd` (stubs; ownership passes to T03/T04/T05/T09), `art-src/.gdignore`, `tools/check.sh`, `tools/verify_env.sh`, `tools/setup_godot.sh`, `tools/audit_public.sh` (the architect pre-fixed these; T01 wires and tests them), `tests/run_tests.gd`, `tests/test_case.gd`, `tests/unit/test_smoke.gd`, `.github/workflows/check.yml`
- **Provides:** C9.
- **Acceptance:**
  - Godot 4.7.2 opens the project with zero errors or warnings. Settings per ARCHITECTURE §3: Compatibility renderer; 1920×1080 `canvas_items` `expand` `sensor_landscape`; immersive mode; `quit_on_go_back=false`; `import_etc2_astc=true`; `untyped_declaration` as error; four autoloads in order `Content, World, Save, Feedback`.
  - Presets `Android Release` and `Android Dev` per D-016/D-018. Min SDK left at the template (24), target 36, **arm64-v8a and armeabi-v7a**, `INTERNET` off, backup off, `exclude_filter="tests/*,tools/*"`, version 0.0.1/code 1, no credentials in the file.
  - `tools/check.sh` per CONTRACTS C9 rules 1–6: verify_env `--core`, `--import`, load every script, tests, validator (skipped cleanly until T06), fail on `SCRIPT ERROR`/`WARNING:`, `timeout` around Godot, exit `min(n,1)`.
  - The runner meets C9 rules 2–7 (Logger-based error failing, per-test timeout, SubViewport helper, no autoload names).
  - `.github/workflows/check.yml` runs audit + check on pull requests and pushes (pinned action SHAs, no secrets) and builds the **`Android Dev` stub APK** on `main`, then asserts no `uses-permission` (TM-SAF-01 mechanized). The APK from the stub also builds locally.
- **Tests:** `test_smoke.gd` passes. **Negative checks recorded in the PR (not committed):** a test with a runtime error, a test that hangs, and a script with a parse error must each make `check.sh` fail.
- **Deliverables:** green local and CI runs, a stub dev APK.

### T02: Content schema classes (S; context: CONTRACTS C2)
- **Depends:** T01. **Owns:** `scripts/content/*.gd`, `tests/unit/test_content_defs.gd`
- **Provides:** every C2 class (no registry). Each def has `validate() -> PackedStringArray` (ID regex, required fields, `SurfaceCap.segments` even length, JSON-native `EntitySeed.props`, `AnchorSpec.pose` in `sit|lie`, wear slot names, `RoomDef.size ≥ 1920×1440`).
- **Acceptance:** valid and invalid instances built in code and asserted. A `.tres` round-trip test (save and load a DefSet) confirms typed arrays and typed dictionaries survive; a deliberately wrong element is detected via the Logger-based loader helper.

### T03: Content registry and core pack scaffold (S; context: C2)
- **Depends:** T02. **Owns:** `scripts/content/content_registry.gd`, `autoload/content.gd`, `content/index.tres`, `content/core/pack.tres`, `content/core/sets/placeholder.tres`, `assets/core/_placeholder/*.svg`, `tests/unit/test_content_registry.gd`
- **Acceptance:** loads index → packs → DefSets and indexes defs; duplicate IDs and cross-pack overrides reported by `validate()`; placeholder defs (box, toggle lamp, container, surface table, a character stub) exist; the registry builds from fixture defs without autoloads. T03 pre-creates `pack.tres` listing five DefSet files (`placeholder`, `feedback`, `characters`, `clothing`, `bedroom`), each an empty set that its owning task later fills. **After T03, `pack.tres` is never edited again**, so no two tasks ever touch the same content file.

### T04: World model and commands (L; plan first; context: C1, C3, ARCH §4.2)
- **Depends:** T03. **Owns:** `scripts/world/*.gd` (incl. `room_geometry.gd`), `autoload/world.gd`, `tests/unit/test_world_*.gd`
- **Acceptance:** every C3 command and invariant (incl. `surface` slot with segment-span check, no character in containers, seed-based spawning and `reset_room`, `displaced` detached to floor, sibling-`z` ordering, `set_prop` rejecting non-JSON values). Subtrees move together, including across rooms. `RoomGeometry.surfaces` is pure.
- **Tests:** at least one test per command and invariant; a **seeded 1,000-step random sequence with invariants checked after every step**, command weights that exercise anchors, full containers and nested carry, and a round-trip encode/decode every 100 steps; on failure print the seed and step index.

### T05: Persistence (M; context: C4, ARCH §4.9)
- **Depends:** T04. **Owns:** `autoload/save.gd`, `scripts/save/*.gd`, `tests/unit/test_save_*.gd`
- **Acceptance:** C4 in full: write sequence with injected-failing-writer tests (disk full, truncated tmp), load order primary/.bak/.tmp, quarantine as `.corrupt-<unix>` (also for newer schema), `repair` (each case), `next_uid` clamping, typed JSON conversion, orphan preservation, sync save on pause/focus-out/go-back/close, debounce, `reset_world` → `world.reset.json`, a test-only fake `0→1` migration.
- **Tests:** round-trip with unknown keys and orphans; corruption matrix; each repair case; float32 round-trip; 500-entity timing logged.

### T06: Asset validator (M; context: ARCH §4.10, C8)
- **Depends:** T03. **Owns:** `tools/validate_assets.gd`, `tests/unit/test_validator.gd`, `tests/fixtures/validator/**`, `ASSET_LICENSES.md` (header only)
- **Acceptance:** every rule in ARCH §4.10, exit `min(n,1)`, under 10 s. **Tests:** one failing fixture per rule and one clean fixture.

### T07: Room view and entity views (M; context: C6, ARCH §4.2–4.3)
- **Depends:** T04. **Owns:** `scripts/view/room_view.gd`, `entity_view.gd`, `item_view.gd`, `entity_factory.gd`, `scenes/rooms/room_view.tscn`, `tests/scene/test_room_view.gd`
- **Provides:** C6 except CharacterRig: `EntityFactory.register`, `RoomView.register_tap_handler`, `DragLayer`, `entity_hitbox`.
- **Acceptance:** renders background and entities in `z` order with children above their parent; refreshes on events without rebuilding; camera clamps to the room rect (horizontal pan, vertical bleed) and re-clamps on `size_changed`; orphans hidden; surface children follow parents.
- **Tests:** headless scene test in a fixed 1920×1080 `SubViewport`.

### T08: Touch, drag and drop (L; plan first; context: C5, ARCH §4.3)
- **Depends:** T07. **Owns:** `scripts/interaction/*.gd`, `content/core/touch_config.tres`, `tests/unit/test_drop_resolver.gd`, `tests/scene/test_drag_controller.gd`
- **Acceptance:** all C5 rules: tap at any duration, mm-based slop, per-finger view-only drags, mouse events ignored, cancel/focus-out restore, pan rules, edge auto-pan, excluded subtrees, pivot-based topmost-eligible resolution with tolerances, WEAR by socket region, no model writes before drop.
- **Tests:** resolver table with ≥ 16 cases including the review's: hat onto a seated character (over head vs over feet), ball over a toy box behind a character, release 10 px under a shelf top, drop on a surface child's parent; synthetic sequences through `handle()` (tap, long tap, drag, two fingers, five fingers, pan, cancel, release off-screen); one end-to-end `push_input` test; a test that `World` state is unchanged until the drop.
- **Manual:** TM-INT-01..06.

### T08b: Walking skeleton, first playable build (S; context: C5–C7)
- **Depends:** T01, T08. **Owns:** `scenes/main.tscn`, `scripts/main.gd` (shared append-only registration block for `EntityFactory.register`/tap handlers), `content/core/sets/placeholder.tres` additions
- **Acceptance:** boots `core:bedroom` when available, otherwise the placeholder room. Supports desktop drag and drop, taps, and state toggles. Builds a verified `Android Dev` APK. Integrates Save and Feedback when present. Record TM-INT-01..05 device results when a device is available.
- **Deliverable:** a verified APK location and a short playtest checklist.

### T09: Feedback service and SFX (M; context: C7, ART_GUIDE audio)
- **Depends:** T03, T04, T07. **Owns:** `autoload/feedback.gd`, `scripts/feedback/*.gd`, `content/core/sets/feedback.tres`, `tools/gen_sfx.py`, `assets/core/audio/**`, `art-src/audio/**`, `default_bus_layout.tres`, `tests/unit/test_feedback.gd`
- **Acceptance:** material cue then default; ±8% pitch jitter; polyphony cap; haptics toggle; `bind(world, drag)`; a default cue for every C1 event; `gen_sfx.py` deterministic (stdlib only). **Tests:** resolution, polyphony count, missing-cue fallback with a warning-free path.

### T10: Character rig and animation (L; plan first; context: C2 characters, C6, ARCH §4.4, ART_GUIDE)
- **Depends:** T07. **Owns:** `scenes/character/character_rig.tscn`, `scripts/character/character_rig.gd`, `character_view.gd`, `outfit_layerer.gd` (**stub; ownership passes to T11**), `shaders/palette_swap.gdshader`, `animations/character_library.tres`, `assets/core/characters/**`, `art-src/characters/**`, `content/core/sets/characters.tres`, `tests/scene/test_character_rig.gd`
- **Acceptance:** two characters from data only, one body shape; joints from `CharacterDef.joints`; one shared palette material using `self_modulate`; the shared library keys rotation/scale only; pose derived from anchor/`is_dragging`/idle; registers via `EntityFactory.register`. **Spike first:** one character on a Mali-class device (dev APK) to validate SVG import and the shader before drawing the second.
- **Manual:** TM-CHR-01..03.

### T11: Clothing and equipment (M; context: C2 WearableCap, ARCH §4.5)
- **Depends:** T10, T08. **Owns:** `scripts/character/outfit_layerer.gd` (from T10), `content/core/sets/clothing.tres`, `assets/core/clothing/**`, `art-src/clothing/**`, `tests/scene/test_outfit.gd`
- **Acceptance:** six pieces over at least three slots with per-rig-part pieces and `z_rel` correct on both characters; sleeves follow arm rotation; swap seats the old piece; drag-off unequips; outfits persist across save and load. **Tests:** equip, swap, unequip, z-order, persistence round-trip.

### T12: Container peek (M; context: ARCH §4.6, C5/C6)
- **Depends:** T08. **Owns:** `scripts/view/container_peek.gd`, `scenes/ui/container_peek.tscn`, `tests/scene/test_container_peek.gd`
- **Acceptance:** Node2D tray picked by the shared controller; clamps to the visible rect; scales items to cells; drag out and drop in (including onto an open tray); capacity and "no character" rejection play `rejected`; registers its tap handler through `RoomView.register_tap_handler`.

### T13: Bedroom content and art (L by volume; context: ART_GUIDE, C2 RoomDef)
- **Depends:** T03, T06. **Owns:** `content/core/sets/bedroom.tres`, `content/core/rooms/bedroom.tres`, `assets/core/{rooms,furniture,toys}/**`, `art-src/{rooms,furniture,toys}/**`, `tests/unit/test_bedroom_content.gd`
- **Acceptance:** the PRODUCT slice inventory (bed with anchors, lamp, curtains, toy box, wardrobe, shelf, 6 toys) with surface segments and seeds; background **2560×1440** with bleed; validator clean; every asset has a license row; `test_bedroom_content.gd` asserts every seed's def resolves and every seed parent exists.

### T14: Parent gate and settings (M; context: ARCH §5, D-023)
- **Depends:** T05, T09, T08b. **Owns:** `scripts/ui/parent_gate.gd`, `parent_settings.gd`, `scenes/ui/parent_gate.tscn`, `parent_settings.tscn`, `tools/gen_credits.gd`, `content/core/credits.tres`, `tests/scene/test_parent_gate.gd`
- **Acceptance:** single-touch 2 s hold (cancelled if another touch appears), arithmetic-in-words challenge re-randomized each attempt, volume/haptics/reset room/reset world (→ `world.reset.json`, double confirm), credits from `credits.tres` (validator checks it's current); settings in `user://settings.cfg`.
- **Manual:** TM-UI-01..03.

### T15: Slice integration and release build (M; context: TEST_MATRIX, RELEASING)
- **Depends:** T05, T08b, T09, T11, T12, T13, T14. **Owns:** `scenes/main.tscn`, `scenes/rooms/bedroom.tscn`, `export_presets.cfg` edits, `TEST_MATRIX.md` result rows, `RELEASING.md` corrections
- **Acceptance:** boots into the bedroom with the save restored; every PRODUCT slice row is playable; the slice gate in TEST_MATRIX passes on listed devices; a release-signed APK builds locally (owner-run signing) and passes TM-SAF-01/03. Publishing a GitHub Release stays a separate owner-approved step.

## Navigation task specifications

### T16 · World navigation and integration

- **Depends:** T05, T07, T08, T10 integration. Final delivery consumes T17.
- **Owns:** shared navigation code and scene wiring, world/save integration, core pack registration and bedroom exits, navigation tests, Android Dev export version. Uses existing room IDs, room exits and model commands.
- **Acceptance:** open the wordless map, enter either destination, return to the map, and travel directly in both directions. Cancel active drags before transitions. Keep persistent room state and character identity, validate references and handle unavailable destinations. Verify repeated travel, upgraded saves and reloads.

### T17 · Garden content and illustrated map assets

- **Depends:** T03, T06 and C10. Replaces the earlier kitchen-room assignment. Bakery remains a candidate under PRODUCT.md.
- **Owns:** garden and map art, garden DefSet and room, their generators and content tests, and append-only asset license rows. Codex integrates shared registration.
