# Handoff

## Current · Dev 0.0.5 (A Living World)

- T28 art and refinements are integrated through PRs #27 and #28. T27 adds persistent apple picking and replenishment, animated water and butterflies, layered wheelbarrow previews with tap retrieval, a rubber duck squeeze and persistent car headlights. Both rooms retain their approved layouts and dimensions.
- Recovered Dev 0.0.4 QA confirmed and fixed the portrait release after travel. The duplicate-parent startup path had already been removed in integrated 0.0.4. Fresh and legacy-save startup are clean. The strict combined tests cover the expanded-room remap, original character UIDs and looks, repeated saves and exact retention of the pre-migration backup.
- The release checks and Android Dev signing verification are recorded in the T27 task record and integration PR. The local artifact is `build/little-worlds-v0.0.5-dev.apk`, package `com.xstaycurious.littleworlds.dev`, version 0.0.5, code 5.
- Android device playtest remains pending. Install over 0.0.4, check the saved rooms and characters, then exercise the garden and bedroom interactions across travel and relaunch. Stop at this milestone.

## Previous · Dev 0.0.4 (Claude is lead orchestrator while Codex is unavailable)

- **Milestone:** character tray and appearance editor, eye-enlargement fix, both rooms 7680 x 1440 with safe migration. Requirements: `.agents/tasks/dev-0.0.4-decisions.md`; task records T24–T26.
- **State:** T24 (#23), T26 (#24) and T25 (#25) merged; main `beb2eb6`. Dev APK `build/little-worlds-v0.0.4-dev.apk` (local, not committed): package `com.xstaycurious.littleworlds.dev`, 0.0.4 code 4, no permissions, signing certificate identical to the v0.0.3 APK. Delivered for owner playtest.
- **Saves:** schema 2; the first launch keeps `world.pre-migration-s1.json` beside `world.json`. Slots and looks are added to existing characters on first launch (idempotent).
- **Next:** owner device checklist (in the T25 PR and the delivery report). Then retire worktrees `lw-wt/{T24,T25,T26,v004-docs,gardening,map-garden}`.
- **Known:** no Android device here; device behaviour stays unverified. Texture memory for the two rooms is about 41 MB uncompressed (old: 29 MB).

## Previous · Interactive gardening (Dev 0.0.3)

- T22/T23 gardening runtime is `0903208`. Claude's art is in `47246d0`. Baseline was `6a85028` (PR #19). The owner installed and played Dev 0.0.2 on Android and is satisfied with navigation. Individual device checks were not reported.
- Plant a carrot, tomato or sunflower packet in empty soil. Drop the can over the plot twice and tap the mature plant. Tools return to their positions; harvests are ordinary movable objects. Plant data uses the existing saved entity state. The bedroom also gains a toy train and stacking rings.
- A regression reproduced a 46 px eye drift when the blink scaled around the chin and blended into wave or hop. Scaling now pivots at the eye line. All existing poses were sampled and rendered frames checked.
- Local gate passed 383 tests with zero validator findings. Main-scene smoke upgraded a copy of Dev 0.0.2, exercised touch planting, watering and harvest, and reopened with the garden growth, harvests, room toggles and character identities intact.
- Verified APK `build/little-worlds-gardening-dev.apk`, Dev 0.0.3, version code 3. The package and signing certificate match the local Dev 0.0.2 APK. Device playtesting for the new APK is pending.
- Stop after integrating and delivering v0.0.3. On hardware, install over v0.0.2, check both room layouts, grow and harvest each crop, relaunch with a sprout, and tap Juniper and Theo to wave and hop. Future product work remains in PRODUCT.md and ROADMAP.md.

## Historical entries

---

## 2026-12-09 · Claude (architect) · Phase 0 architecture draft

**State:** Architecture and harness docs drafted on branch `architecture`. No game code exists yet, by design.

**Done**
- Product definition, architecture, contracts (C1–C9), 15 decisions (D-001 to D-015), a dependency-ordered backlog (T00 to T15 detailed, Phase 2–3 outlined), feature list, test matrix, art guide, and license policy.
- Harness: `AGENTS.md` (canonical), `CLAUDE.md`, role definitions in `.agents/roles/`, templates in `.agents/templates/`, Claude Code subagents in `.claude/agents/`, and a PR template.

**Next (in order)**
1. **Owner:** resolve D-014. The GitHub repo is currently public, but the brief says private.
2. **Codex:** run T00 using `.agents/reviews/0001-architecture-request.md`, and write `.agents/reviews/0001-architecture.md`.
3. **Claude (architect):** respond to the review, update the docs, and flip accepted decisions to `Accepted`.
4. Then T01 (project skeleton) becomes `ready`.

**Open questions for the owner**
- D-014 repo visibility.
- Minimum Android API 26 (Android 8)? This is assumed in `PRODUCT.md`.
- Name and package ID (e.g. `com.<you>.littleworlds`) are needed by T01's export preset.

**Environment notes**
- Godot is **not installed** on the dev machine. Install the official 4.7.2-stable Linux binary and export templates. Point `GODOT=/path/to/Godot_v4.7.2-stable_linux.x86_64`, or put it on `PATH` as `godot`. Don't use a rolling distro package, because it won't match the pin.
- Android export (T15) needs JDK 17, the Android SDK (build-tools and platform for the chosen target API), and a debug keystore configured in Editor Settings. That's never committed.

**Risks**
- SVG import fidelity (ThorVG) for complex character art. T10 should spike one character early.
- Palette-swap shader on Mali GLES3 drivers. Verify on DV-1 during T10, not at T15.
- Agent-generated art quality and consistency. `ART_GUIDE.md` and the character template are the mitigation, and a human visual review should be part of T13 and T10 sign-off.

---

## 2026-12-09 · Claude (architect) · Owner decisions, toolchain, signing, publish

**State:** Owner decisions recorded (D-001 and D-014 Accepted; D-016 to D-019 added). Toolchain installed and verified. Pushed. Architecture PR open (not merged). Codex T00 worktree created. **T01 has not started**, and nothing is implemented.

**Done**
- Decisions: public repo, the app name and package ID `com.xstaycurious.littleworlds`, min API 26, GitHub Releases APK distribution, no monetization, no network, accounts or analytics.
- Verified Godot 4.7.2-stable on the official GitHub release, then installed the editor and export templates user-local with SHA-512 verification (`tools/setup_godot.sh`). The editor reports `4.7.2.stable.official.ed1daf0bf`.
- `DEVELOPMENT.md` and `tools/verify_env.sh` for reproducible setup. `RELEASING.md`, D-018 and `tools/make_release_keystore.sh` for the signing strategy.
- `tools/audit_public.sh`: history and tree scan for secrets, keys, personal data and machine paths. Unpushed commits were rewritten to use the GitHub no-reply identity before the first push.

**Next (in order)**
1. **Codex:** T00 review in the `review/t00-architecture` worktree (commands in the PR description). Write `.agents/reviews/0001-architecture.md`.
2. **Claude (architect):** respond to the findings on the `architecture` branch and update the docs and decisions. The owner merges the PR when T00 closes.
3. Then T01 becomes `ready`.

**Owner actions (not blocking T00)**
- Before the first release: run `tools/make_release_keystore.sh`, make two offline backups plus a password-manager entry, and paste the SHA-256 fingerprint into `RELEASING.md`.
- Before T15: install the full JDK 17 (`jdk17-openjdk`). Only the Java 17 runtime is present now, and `verify_env.sh` warns about it.

**Risks**
- If the release key is lost, no update can keep existing players' worlds (see D-018).

---

## 2026-12-09 · Claude (architect) · T00 review complete (Claude-only), architecture v0.2

**State:** Revised architecture on branch `architecture` (PR #1). T01 has **not** started and won't until the owner approves the PR.

**Done**
- T00 by two fresh read-only auditors; consolidated in `.agents/reviews/0001-architecture.md` (verdict approve-with-changes; 7 blockers, 20 majors, all resolved). Same-provider limits recorded in D-020.
- Biggest corrections: min SDK is 24 in the APK (26+ supported, no Gradle); drags never touch the model; `&"surface"` slot; per-task DefSets instead of one shared `pack.tres`; hardened save write and quarantine; a test runner spec that can't be falsely green; stronger parent gate; CI and a dev APK in T01; a T08b walking skeleton.
- Tooling: `verify_env.sh` modes, pinned SHA-512 in `setup_godot.sh`, stronger `audit_public.sh`.

**Next:** owner reviews PR #1 → on approval merge → T01 (`ROADMAP.md`). Recommended first assignments are in the PR description.

**Open / owner**
- Release key creation and backups before the first release (RELEASING.md).
- Auditor leftovers: `~/.local/share/godot/app_userdata/{p1,AuditTech,[unnamed project]}` (throwaway logs) could be deleted by you; my removal was blocked by a safety check.
- T00b Codex re-review when Codex returns.

**Risks:** same-provider review blind spots; palette shader on Mali and ThorVG fidelity are unverified until T10's device spike; Android `rename` semantics verified on Linux only.

---

## 2026-12-09 · Claude (implementer) · T01 project skeleton, tooling, CI, dev APK

**State:** T01 is implemented on `task/T01-skeleton` and in review. `tools/check.sh` exits 0; a signed `Android Dev` APK builds locally.

**Done**
- `project.godot` (Compatibility, 1920x1080 canvas_items expand, sensor landscape, `quit_on_go_back=false`, ETC2/ASTC, untyped_declaration as error, four autoloads in order), `export_presets.cfg` (two presets, no credentials), stub scene, autoload stubs, icon.
- `tools/check.sh` and `tests/run_tests.gd` implement C9 rules 1-7. `check.sh` also fails on any `ERROR:` line, not only `SCRIPT ERROR` and `WARNING:`.
- `tools/godot_env.sh` sandboxes Godot's config, data and cache under `.sandbox/`; `verify_env.sh`, `check.sh` and `build_dev_apk.sh` source it. `tools/build_dev_apk.sh` builds the dev APK with a throwaway keystore.
- `.github/workflows/check.yml` (audit + check on PRs and pushes; APK job on `main`). `setup_godot.sh` now skips work already installed, so a cached CI run does no downloads.

**Next (in order)**
1. Fresh reviewer re-runs `tools/check.sh` and the negative checks listed in the PR.
2. T02 (content schema classes).

**Manual checks still needed**
- Install `build/little-worlds-dev.apk` on a device and confirm it launches (TM-DV-1 area); not possible headless.
- First CI run on `main` after merge: confirms the APK job (it only runs on pushes to `main`).

**Risks / gotchas for the next agent**
- Run `tools/check.sh` from any directory; it sources `tools/godot_env.sh`, so Godot never reads your real `~/.config/godot`. Source that file yourself to reproduce results by hand.
- Any engine error logged while a test runs fails that test. A test that deliberately provokes an engine error needs a runner feature; none exists yet.
- A synchronous infinite loop in a test can't be interrupted by the 10 s per-test timeout; the `timeout 300` around Godot catches it.
- Godot prints `cannot connect to daemon at tcp:5037` during import and export (an adb probe). It is harmless and unrelated to the tests.

---

## 2026-12-09 · Claude (implementer) · T02 + T03 content schema, registry and core pack scaffold

**State:** both tasks are implemented in one PR on `task/T02-T03-content` (a deliberate deviation from one-task-per-PR; T03 needs T02's classes and both are small). `tools/check.sh` exits 0 (41 tests pass).

**Done**
- `scripts/content/`: every C2 class with `validate()`, plus `ContentUtil` (ID regex, JSON-native check, segment check, name lists) and `ContentRegistry`.
- `autoload/content.gd` wraps one registry in `registry`, loads `res://content/index.tres`, never crashes, and `push_error`s each `validate()` problem.
- `content/index.tres`, `content/core/pack.tres` (final, never edit again) and five DefSets under `content/core/sets/`. Only `placeholder.tres` has content: `core:box`, `core:ball` (draggable toys), `core:lamp` (non-draggable, on/off StatefulCap), `core:chest` (container, capacity 4, not draggable), `core:table` (SurfaceCap), `core:kid` (all 20 rig parts use one placeholder texture) and `core:placeholder_room` (2560x1440, floor 1060, five seeds, `ball_on_table` has `parent_seed = table`, slot `surface`).
- `tests/helpers/load_logger.gd` (Logger-based loader plus text-level element counting) and `tests/helpers/content_fixtures.gd` (valid defs built in code).

**Next:** T04 (world) can use `core:*` placeholders and `ContentFixtures`. Later tasks fill their own DefSet file (`feedback`, `characters`, `clothing`, `bedroom`) with `ResourceSaver` or by hand and must not edit `pack.tres`.

**Risks / gotchas for the next agent**
- A wrongly-typed element in a `.tres` empties the whole typed array and logs `Unable to convert array index 0 from "Object" to "Object"` (verified). The runner fails any test that logs it, so tests cover this at text level (`LoadLogger.check_text`); use `LoadLogger.load_capturing` on files that should load cleanly.
- The registry does not serve defs that fail `validate()` (they are reported); an id prefix must equal its pack id, which is also what blocks cross-pack overrides.
- `seed` is a GDScript builtin, so fixture helpers are named `make_seed`.
- Saved `.tres` files list script ext_resources without UIDs; Godot adds nothing else, so hand edits are safe but prefer regenerating through `ResourceSaver`.


**T02+T03 review follow-ups (deferred, for T04/T06/T07):** the registry doesn't check that a seed's slot exists on its parent's def (T04 spawn must), nor that characters aren't parented under containers (T04 `living` rule); `props.state` semantics are defined by T04; `get_cap` must be called with a concrete capability script; T06 must call `LoadLogger.load_capturing` for real and check unlisted DefSets/missing textures; the end-to-end wrong-kind load is covered at text level only (runner rule 4 forbids provoking an engine error inside a test); `core:table` segment y is ~6 px above the art (cosmetic).

## 2026-12-09 · Claude (implementer) · T04 world model and commands

**State:** implemented on `task/T04-world`, stacked on `task/T02-T03-content` (PR #3); retarget the PR to `main` after PR #3 merges. `tools/check.sh` exits 0.

**Done**
- `scripts/world/`: `EntityState`, `WorldState`, `WorldEvent`, `Result`, `Surface`, `WorldCommands` (all C3 commands), `WorldSeeder` (`set_active_room` and `reset_room`), `WorldRules` (pure placement rules), `RoomGeometry` (`surfaces`, `room_position`, `surface_below`), `WorldInvariants.check(state, content, strict_compact = true)`.
- `autoload/world.gd`: `state`, `commands`, `setup(registry, state = null)` for tests, `replace_state(s)` (keeps the same `commands`, emits RESET).
- Tests in `tests/unit/test_world_*.gd`; fixtures `tests/helpers/world_rig.gd` (registry and events built in code), `world_test_case.gd`, `world_fuzzer.gd` (reusable by T05).

**Additions beyond CONTRACTS C3 (architect to fold in)**
- Result reasons: `unknown_entity` (uid not found), `unknown_room` (set_active_room/reset_room), `bad_value` (non-JSON or non-finite prop, bad state id, empty room id), `not_stateful`.
- Extra commands: `attach_authored` / `detach_authored` (skip the draggable check; used for seeds and resets), `restore_props`, `spawn_seeded`, `rebind(state)`. `WorldState.top_z` gained an optional `exclude_uid`.
- `props["state"]` is stored as a String. Surface children's `pos` is an offset in the parent's local (unflipped) frame; a flipped parent mirrors the x of its surface children and of its own `SurfaceCap` segments.
- `move` always emits MOVED, even for the same position, so a view that was showing a drag settles. `move_to_room` only accepts top-level entities (`bad_slot` for children); ROOM_CHANGED lists the carried descendants in `moved`.
- Seeded entities carry `seed_room` (D-024) and are matched on `(seed_room, seed_id)`; `reset_room` touches only its own room's seeds. Save must write the `seed_room` key (C4).
- `reset_room` never evicts visitors. A seed that cannot be seated (a recalled chest already full) is rolled back with a REJECTED event.
- The hand slot needs `HoldableCap` (`bad_slot`) and no character anywhere below a held item (`living`); `attach_authored` skips only the HoldableCap/draggable checks. Non-finite positions are rejected (`bad_value`); `spawn`/`spawn_seeded`/`move_to_room` reject unknown rooms (`unknown_room`), but the invariant checker tolerates orphan rooms.
- Attaching or moving into another room rewrites the whole subtree's `room_id`: T07 must derive a child's room from its parent chain. `ROOM_CHANGED` (with `moved`) is emitted before `ATTACHED` in that case. `RoomGeometry.surface_below`'s `excluded` must list every uid of the dragged subtree.
- `World.commands` is null until `World._ready`; connect after that and never cache `World.state`.
- CONTRACTS C3/C4 now record these additions (architect-authorised edit).

**Next (in order)**
1. T05 can reuse `WorldFuzzer` for the "encode/decode every 100 steps" round trip the ROADMAP asks for (Save does not exist yet) and `WorldInvariants.check(state, content, false)` after `Save.repair`.
2. T07/T08 read `RoomGeometry.surfaces`, `surface_below` and `room_position`; they never mutate `EntityState`.

**Risks / gotchas for the next agent**
- Never connect a lambda that captures the test object to `commands.event` in tests: it forms a reference cycle and the runner's exit reports leaked objects (use `WorldRig.EventLog`).
- `World._ready` builds `commands` from `Content.registry`; code that subscribes to `World.commands.event` must do so after autoloads are ready (any scene or `_ready` is fine).
## 2026-12-09 · Claude (implementer) · T06 asset validator

**State:** implemented on `task/T06-validator`; `tools/check.sh` runs the validator step and it is clean on the real repo (0 findings, about 50 ms).

**Done**
- `tools/validate_assets.gd` (thin SceneTree script, `-- --root <dir>`, default `res://`, exit `min(n,1)`) over `AssetValidator` in `tools/validator/`. Stages: `content`, `licenses`, `naming`, `svg`, `animations`, `credits`, `export`; `AssetValidator.run(root, only)` runs all or some.
- Content stage: scans text references first and never loads anything with a missing dependency (so a missing file is one finding, not engine noise), then loads leaf-first with `LoadLogger.load_capturing`, runs `ContentRegistry.validate()`, checks DefSet listing, pack folder = pack id, texture limits and background minimum.
- Fixtures are mini-projects in `tests/fixtures/validator/<case>/`. The folder has `.gdignore`, so the editor never imports them; textures there are `PlaceholderTexture2D` `.tres` files because `png`/`svg` would need import.
- The engine-error rule is tested end to end by running a child Godot process on `bad_element/` (runner rule 4 forbids provoking the error in-process).

**Next:** T13/T10/T14 etc. just add content; run `tools/check.sh`. T14 defines `content/core/credits.tres`; until then the credits rule only requires each non-`Original-Project` row's path and author to appear in its text.

**Risks / gotchas**
- Every file under `assets/` including `.md`/`.txt` licence texts needs a row; image files must be imported (`--import`) or the texture rule reports them.
- `permissions/vibrate` is the only permission switch allowed on (haptics); everything else under `permissions/*` must be off.
- Animation scan covers `.tres` files under `assets/`, `content/`, `animations/` whose text declares an `Animation`/`AnimationLibrary`; animations embedded in `.tscn` scenes are not scanned yet.

**T06 review follow-up:** SVG rule narrowed to `inkscape:export-filename`, `sodipodi:docname`, `<script` and machine paths inside link-like attribute values (`<metadata>` allowed; documented in ART_GUIDE.md and ARCHITECTURE 4.10). Animation scan now includes `.tscn` sub-resources and `global_position`. The generic 2048 px side limit is skipped when the content graph failed to load (no false positive on backgrounds). Any non-false `permissions/*` value counts as enabled. An unimported image referenced by a def is one finding, not an engine-error cascade.

## 2026-12-09 · Claude (implementer) · T07 room view and entity views

**State:** implemented on `task/T07-room-view`; `tools/check.sh` green; the preview scene renders the placeholder room (checked with a movie-maker frame).

**Done**
- `RoomView` (scene `scenes/rooms/room_view.tscn`): `build`, `view_for`, `entity_hitbox`, `register_tap_handler` / `dispatch_tap`, `lift_view` / `drop_view`, camera API, `rejected` signal. Driven by `commands.event`; views are patched, never rebuilt (RESET and an active-room change rebuild).
- `EntityView`/`ItemView` draw in `_draw`, so a parent's art precedes its child views; `EntityFactory` (register by def script, subclasses match; `create(e, def = null)`); `RoomCamera`.
- Contents, wear, hand and anchor children are hidden stub views (lookups work, nothing drawn). T10/T11/T12 decide how to draw them; seated characters are therefore invisible until T10.
- CONTRACTS C6 now lists the additions.

**Next (in order)**
1. T08: set `view.commands` (or rely on the World autoload), call `dispatch_tap`, `lift_view`/`drop_view` (after the drop command), `camera.scroll_by` for edge auto-pan, `entity_hitbox` and `uids_bottom_to_top()` for `pick`.
2. T08b: reuse `scenes/dev/room_preview.tscn` (builds the view, then `set_active_room`, so seeds arrive as events).
3. T10: `EntityFactory.register(CharacterDef, builder)` from main.gd; until then characters are a skin-coloured box.

**Risks / gotchas**
- `build` needs the node in the tree (it uses the viewport); set `commands` first or the World autoload must exist.
- `drop_view` should be called after the command (events do not touch a lifted view); a cancelled drag calls it alone.
- Tests must call `EntityFactory.clear()` if they register builders (static state).
- Dropped views are `queue_free`d: freed one frame later, but already out of the tree and `_views`.

## 2026-12-09 · Codex (orchestrator) · T07 integration and T08 touch implementation

**State:** PR #6 merged at `ef946c6`. T08 is in review. The main scene still launches the stub.

**Done**

- Reproduced T07's 205 tests, validator and public audit. Exact-head CI succeeded. Five SubViewport sizes matched the rendered camera transform. The independent review is on PR #6.
- Implemented C5 touch processing, visual previews, camera gestures and pivot-based placement. The tests cover multi-touch, invalidation, overlap, cancellation, and viewport input.
- Confirmed that the placeholder ball's gap comes from the authored table and ball geometry. T08b owns the correction.
- Reproduced T05's save-loss windows; the recovery changes are tracked in PR #7, independently of the walking skeleton.

**Next**

1. Obtain fresh human or Claude review of the T08 head and verify its CI before merging.
2. Implement T08b on integrated T08, verify the development APK, then run TM-INT-01 through TM-INT-06 on the available devices.

**Open**

- The T07 reviewer scratch logs record stale views if the same RoomView is removed and re-added after intervening model changes. The active room flow creates or rebuilds the view. Retain a regression if a later feature reuses detached views.

## 2026-12-09 · Claude (implementer) · T05 persistence

**State:** implemented on `task/T05-save`; `tools/check.sh` is green with the save tests included.

**Done**
- `scripts/save/`: `SaveCodec` (encode/decode/to_text/parse_text/repair), `SaveRepair`, `SaveMigrations` (`_migrate_N_to_N1` chain, none shipped), `SaveStore` (file seam), `SaveFiles` (write sequence, load, quarantine, set-aside). `autoload/save.gd` is the timing and World wiring.
- `WorldState.extra` added (T04 file, one field) for unknown top-level keys. C4 got an "Additions made by T05" paragraph.
- Tests: codec, repair (each case ends in a clean `WorldInvariants.check`), files (corruption matrix, fault injection), autoload (debounce, notifications, reset), fuzz (3 seeds x 1,000 steps, round trip every 100) and 500-entity timing.

**Next (for T08b / T14)**
1. Boot: `Save.load_into_world()` (or `World.replace_state(Save.load_world())`), then `World.commands.set_active_room(...)` to seed. After `reset_world()` do the same.
2. T14 calls `Save.reset_world()` behind the gate.
3. FEATURES F-13/F-14 status is still `planned` (not in T05's Owns).

**Risks / gotchas**
- Never call `JSON.parse_string` on untrusted text (it logs an engine error); use `SaveCodec.parse_text`.
- `Save.save_now()` refuses until `load_world()` ran, so a boot-time empty world cannot replace a real save.
- Lifecycle notifications only save when something changed; `quit()` does not trigger a save by itself (the 2 s window applies).
- Tests build their own `Save`/`World` nodes (`SaveTestCase.harness`); the real autoload writes to `user://saves`.


## 2026-12-09 · Codex (implementer) · T05 persistence review fixes

**State:** Recovery fixes for PR #7 are ready for fresh review.

**Done**
- Preserved the newest valid temporary save across failed promotions and later write attempts. An interrupted rotation can restore the previous backup before trying the promotion again. A valid backup newer than the primary remains in place when committing the next save.
- Assigned each save an increasing timestamp even when the system clock repeats or moves backwards. Reset flushes pending edits before moving the save to its undo filename.
- Fixed repair for stale numeric UID counters and orphan slot conflicts. The codec rejects UIDs outside exact JSON integer bounds and position values that overflow float32.

**Next**
1. Review the updated PR and reproduce the full gate.
2. Verify Android background, force-stop and relaunch with a populated world using the persistence checks in TEST_MATRIX.md.



## 2026-12-09 · Codex (implementer) · T05 loaded-world adoption

**State:** The two T05 save-loss findings from PR #8 are addressed on PR #7.

- Use `Save.load_into_world()` or `World.replace_state(Save.load_world())` before seeding the room. `load_world()` alone leaves autosave disarmed until the returned state is adopted. Repairs are scheduled for persistence on adoption.
- Save timestamps advance from the loaded timestamp across launches, preserving save order when the device clock goes backwards. A failed quarantine leaves the original file untouched and saving stays blocked for that session.

## T13 bedroom content (Claude, 2026-12-09)
**State:** done on `task/T13-bedroom`, `tools/check.sh` green (217 passed, validator 0 findings). Not merged.
**What exists:** room `core:bedroom` (2560x1440, floor_y 1060) in `content/core/rooms/bedroom.tres`, referenced by `content/core/sets/bedroom.tres` (12 items: bed, wardrobe, toy_box, shelf, bedside_lamp, curtains, teddy, book, blocks, beach_ball, toy_car, rubber_duck). Seeds: teddy and car rest on the bed, book and duck on the shelf. IDs avoid the placeholder ones (`core:lamp`, `core:ball`).
**To show it:** `scenes/dev/room_preview.tscn` hardcodes `core:placeholder_room`; T08b should load `core:bedroom` (rename the constant). Seed props: lamp `state=off`, curtains `state=open`.
**Geometry:** every pivot is the outer edge of the outline, so a resting object touches its surface exactly (this also fixes the T07 review's floating-ball issue for the new room; the placeholder room is untouched). Bed surface: mattress y=-237 (x -40..200) and pillow y=-275 (x -170..-60). Anchors (relative to the bed pivot): `sit` (150,-237), `lie` (-40,-237). T10 may need to nudge them to the character rig's seat point; change `gen_content.py` and regenerate.
**Gotchas for others:** furniture has no `DraggableCap` (stays put); toys are tagged `toy`, the toy box accepts only `toy`, the wardrobe only `clothing` (T11 clothing must carry the tag `clothing`). Contents of containers are hidden by RoomView until T12. The shelf and curtains float (wall items) at fixed y. Curtains and lamp are tap-state items; the lamp-on glow is baked into `lamp_on.svg`.
**Regenerate:** `python3 art-src/bedroom/gen_art.py && python3 art-src/bedroom/gen_content.py`, then `tools/check.sh`.
**Unverified:** on-device appearance, hitbox feel, draw-call count with the full room (about 15 entities, each one `_draw`), Mali performance of the 2560x1440 SVG background (rasterised once at import).

## 2026-12-09 · Codex · First playable bedroom

- T13, T05 and T08 are integrated. PR #8's clock rollback and pre-adoption autosave findings have regressions. T08 ignores the hidden stub hitboxes. The placeholder table's minor paint gap stays outside the bedroom path.
- The bedroom opens on a fresh world. Move toys, tap the curtains and lamp, or tap a filled toy box to return its most recent toy. The temporary return action keeps storage reversible until T12.
- The gate passed 329 tests with a clean validator. Desktop smoke exercised mouse-to-touch, placement, toy return, and save/reopen. Run TM-INT-01 through TM-INT-06 and Android background/kill/reopen on hardware.
- Continue with feedback (T09), character and outfit work (T10/T11), container peek (T12), the parent gate (T14), and the release slice (T15).

---

## 2026-12-09 · Claude (implementer) · T17 garden content and navigation art

**State:** PR from `task/T17-garden-map` is open, not merged. Details in `.agents/tasks/T17-garden-map.md`.

**Done:** `core:garden` (2560x1440, floor 1060) with the C10 exit pad and arrival; 18 SVGs; `assets/core/navigation/` with `world_map`, `bedroom`, `garden`, `map_button` and a scenery kit; generators; tests. With the garden set temporarily registered: 345 passed, validator clean.

**Next (Codex):** register `content/core/sets/garden.tres` in `pack.tres` (this PR's CI fails only on that until you do; bump the set count assertion in `test_content_registry.gd`), add the bedroom's reciprocal exit, build the map screen.

**Unverified:** device touch and performance; hand-played drag in the garden.
## T10 characters (Claude, 2026-12-09)
**State:** done on `task/T10-characters`; `tools/check.sh` 346 passed, validator 0 findings; headless boot of `main.tscn` clean. Not merged. Mali/device untested.
**Wiring (already in this PR):** `main.gd` calls `CharacterView.register(_room)` before `build`; the bedroom seeds `juniper` and `theo` (x 1900/2060). Existing saves get the new seeds only if the seeder spawns unseeded seed ids on activation; a fresh world always does. Check with a save made before this PR.
**Behaviour:** a character is a `CharacterView` (EntityView + `CharacterRig`). Pose is derived in `refresh`/`set_lifted`; expression follows pose (surprised held, sleepy lying) and goes happy for 1.4 s after a landing squash or a tap. Tap = `wave`, then `happy` alternately (handler matches `CharacterDef`). Seated characters are drawn at the anchor, mirrored with a flipped furniture parent. Hit areas by pose: `SIT_BOUNDS`, `LIE_BOUNDS` (approximate, tune on device).
**Rig contract for T11:** `CharacterRig.parts[name]` (Sprite2D per rig part; clothing goes in as children of the matching part, `z_rel` via sibling order or `z_index`), `rig.socket(slot)` for head/face/top/bottom/feet/hand, `OutfitLayerer.apply` is a stub for you to fill. Clothing must not move or reorder rig parts. Hair is `hair_back`/`hair_front`: hats must hide or sit above `hair_front`.
**Art model:** skin/hair/eyes art is GREY (0.5 = base colour, white stays white); coloured pixels (cocoa outlines, shorts, shoes, mouth) pass through. Never use semi-transparent coloured pixels in recoloured parts (blush is opaque on purpose). The shader divides the tint back out of `COLOR` because this Godot version delivers `COLOR` already multiplied by the texture.
**Regenerate:** the three commands in `.agents/tasks/T10-characters.md`. Animation tracks are absolute: `hip:position` assumes `joints[hip] = (0,-96)`; another body shape needs its own tracks.
**Known limits:** front-view cutout only (seated legs are foreshortened, lying is a rotated front view); no walk yet (`walk_in_place` exists, unused); both characters share the same body and clothing placeholders (cream top, mint shorts, coral shoes) until T11; no character creator (hair/palette are data fields it can set).
