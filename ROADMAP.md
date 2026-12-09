# Roadmap and Backlog

Phases: **0 Architecture** → **1 Vertical slice (one room)** → **2 Navigation and growth** → **3 Content expansion**.
T00 closed; PR #1 approved and merged 2026-12-09. Phase 1 is underway; the active milestone is **T08b**.

## Rules

- Start a task only when all its `Depends` are `done` in `PROGRESS.md`.
- **Owns** lists the files a task may create or modify, **including each file's `.uid` and `.import` sidecars**. Two in-progress tasks never own the same file. Everything else is read-only except the shared append-only files in `AGENTS.md`.
- `project.godot` and `export_presets.cfg` are owned by **one task at a time**; a task that needs a change names the section in its Owns list (e.g. "`project.godot` [input map]"), and the architect sequences it. T01 owns the initial versions.
- Concurrent implementers each work in their own git worktree (`~/Projects/lw-wt/T<NN>`), on branch `task/T<NN>-<slug>`.
- A **fresh reviewer subagent** verifies every task (D-020): it receives the diff, the task file and the docs, re-runs `tools/check.sh` itself, and writes findings. The author never reviews their own task, and implementers' reported results are never trusted without reproduction.
- "Tests" means files run by `tools/check.sh`; "Manual" means TEST_MATRIX IDs a human performs.
- A task needing a contract change stops and files a decision (`AGENTS.md`).

## Complexity and context legend
Size: S ≈ 1 short session, M ≈ 1 full session, L ≈ 2 sessions or needs a plan first, XL not used. **Context** lists what an agent must read beyond `AGENTS.md`: keep it to this list.

## Dependency graph

```
T00 ─▶ (owner approves PR #1) ─▶ T01 ─▶ T02 ─▶ T03 ─┬─▶ T04 ─┬─▶ T05 ─────────────────────────────┐
                                                    │        └─▶ T07 ─┬─▶ T08 ─┬─▶ T08b ★ FIRST APK │
                                                    │                 ├─▶ T09 ◀(T04)  │            │
                                                    │                 └─▶ T10 ─▶ T11 ◀┘            │
                                                    ├─▶ T06 ─▶ T13 (art/content needs T07 to view) │
                                                    │                T12 ◀─ T08 (+T07 tap registry) │
                                                    └──────────────────  T14 ◀ T05,T09,T08b        │
                                          T05,T08b,T09,T11,T12,T13,T14 ─▶ T15 ◀──────────────────────┘
T00b (Codex re-review) is non-blocking and runs whenever Codex returns.
```

★ **Shortest path to the first playable Android APK:** `T01 → T02 → T03 → T04 → T07 → T08 → T08b` (7 tasks; T01 already yields a stub dev APK on day 1, so the export pipeline is proven early). Everything else (feedback, characters, clothing, peek, bedroom art, parent gate, persistence wiring) adds to a build that already runs on a device.

## Concurrency plan (at most 2 subagents; disjoint Owns; separate worktrees)

| Wave | Tasks that may run at the same time | Why it's safe |
|---|---|---|
| 1 | T01 alone | creates project, CI, runner |
| 2 | T02 alone, then T03 alone | T03 needs T02's classes |
| 3 | **T04 ∥ T06** | world logic vs asset validator: no shared files |
| 4 | **T05 ∥ T07** (both need T04) | save vs view: disjoint |
| 5 | **T08 ∥ T09** (both need T07) | touch vs feedback; T09 owns `Feedback.bind`, T08b wires it |
| 6 | T08b alone (short), then **T10 ∥ T13** | T10 characters; T13 room art/content (needs T06) |
| 7 | **T11 ∥ T12** (T11 needs T10+T08, T12 needs T08) | outfit vs peek: disjoint |
| 8 | T14 alone, then T15 | T14 needs T05, T09, T08b |

Never concurrent: T10 with T11 (T11 takes over `outfit_layerer.gd` from T10); anything with T01.

## Phase 0

### T00: Architecture review (gate): **done, see `.agents/reviews/0001-architecture.md`**
Performed by two fresh read-only Claude auditors (Technical Architecture, Quality and Development), consolidated by the architect. Verdict: **approve-with-changes**, all blockers and majors resolved in contract version 0.2. Limits of same-provider review: D-020. **Remaining gate: owner approval of PR #1.**

### T00b: Codex re-review (standing, non-blocking)
- **Depends:** Codex available. **Owns:** `.agents/reviews/0002-codex-rereview.md`.
- **Input:** `.agents/reviews/0001-architecture.md` and the documents as merged. Run from the worktree `~/Projects/little-worlds-t00-review` (commands in `.agents/roles/codex-reviewer.md`).
- **Acceptance:** findings in the review template; any blocker opens a decision entry.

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
- **Deliverables:** green local and CI runs (reproduced by the reviewer), a stub dev APK.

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
- **Acceptance:** boots a placeholder room with drag and drop, taps, and state toggle on desktop; `Android Dev` APK built by CI and installed on a device (TM-INT-01..05 smoke); `Save`/`Feedback` calls are no-ops if those tasks aren't merged yet.
- **Deliverable:** the first APK link, on a device for the owner to try.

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

## Phase 2 (outline)
T16 Navigator and exits; T17 kitchen room; T18 cross-room carry via exit dwell; T19 first real migration (schema 2) end to end; T20 per-room texture loading and cold-start budget; T21 split-screen/aspect pass.

## Phase 3 (outline)
Wordless map screen, themed packs, more parts and palettes, ambience/music, 1,000+ entity performance.
