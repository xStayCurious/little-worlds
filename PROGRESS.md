# Progress

## Task board

Status: `ready` (dependencies done) · `waiting` (dependencies pending) · `in-progress` · `blocked` · `in-review` · `done` · `deferred`.

| Task | Title | Status | Assignee (role/provider) | Branch/PR |
|---|---|---|---|---|
| T00 | Architecture review (Claude auditors; D-020) | done (PR #1 merged) | claude-architect + 2 fresh auditors | PR #1 |
| T00b | Codex re-review (non-blocking) | done (merged) | reviewer / Codex | PR #10 |
| T01 | Project skeleton, tooling, CI, dev APK | done (merged) | implementer / Claude | task/T01-skeleton |
| T02 | Content schema classes | done (merged) | implementer / Claude | task/T02-T03-content (combined PR with T03) |
| T03 | Content registry and core pack scaffold | done (merged) | implementer / Claude | task/T02-T03-content (combined PR with T02) |
| T04 | World model and commands | done (merged) | implementer / Claude | PR #5 |
| T05 | Persistence | done (merged) | implementers / Claude + Codex | PR #7 |
| T06 | Asset validator | done (merged) | implementer / Claude | task/T06-validator |
| T07 | Room view and entity views | done (merged) | implementer / Claude | PR #6 |
| T08 | Touch, drag and drop | done (merged) | implementer / Codex | PR #9 |
| T08b | Walking skeleton (first playable APK) | done (owner played on Android) | implementer / Codex | task/T08b-walking-skeleton |
| T09 | Feedback service and SFX | deferred | — | — |
| T10 | Character rig and animation | done (PR #14) | Claude / integration by Codex | PR #14 |
| T11 | Clothing and equipment | waiting | — | — |
| T12 | Container peek | waiting | — | — |
| T13 | Bedroom content and art | done (merged) | implementer / Claude | PR #11 |
| T14 | Parent gate and settings | waiting | — | — |
| T15 | Slice integration and Android build | waiting | — | — |
| T16 | World map, travel and integration | done (owner played on Android) | Codex | PR #19 |
| T17 | Garden and map art | done (integrated with T16) | Claude | PR #17 |
| T18–T21 | Carry, migration, loading and aspect follow-ups | deferred | — | — |
| T22 | Gardening loop and facial animation | done (device smoke pending) | Codex | task/T22-gardening |
| T23 | Garden artwork and bounded bedroom enrichment | done (integrated with T22) | Claude | task/T23-garden-art |
| T24 | Eye enlargement fix and rig appearance API | done (device check pending) | Claude (subagent) | PR #23 |
| T25 | Character slots, tray, appearance editor, Dev 0.0.4 integration | done (device check pending) | Claude (lead) | PR #25 |
| T26 | Expanded 7680 px rooms and safe save migration | done (device check pending) | Claude (subagent) | PR #24 |
| T27 | A Living World runtime, Dev 0.0.4 QA and delivery | done (Android playtest pending) | Codex (lead) | task/T27-living-world-integration |
| T28 | A Living World art and visual effects | done (merged) | Claude | PRs #27 and #28 |

## Log (append-only, newest last)

- 2026-12-09 · Claude (architect) · Created the architecture and harness docs on branch `architecture`. T00 is ready for Codex.
- 2026-12-09 · Claude (architect) · Recorded the owner decisions (D-014 public, D-016 to D-019). Installed and verified Godot 4.7.2. Added the setup, verify, audit and keystore scripts plus DEVELOPMENT.md and RELEASING.md. Pushed, opened the architecture PR, and created the T00 review worktree.
- 2026-12-09 · Claude (architect) · T00 performed by two fresh read-only Claude auditors (Codex unavailable, D-020). 7 blockers and 20 majors resolved; contracts v0.2; D-020 to D-023 added; CI moved into T01; T08b walking skeleton added. Tooling hardened (pinned checksums, split verify_env, stronger audit). Awaiting owner approval of PR #1.
- 2026-12-09 · Owner approved and Claude merged PR #1. Phase 1 starts; target milestone T08b (first playable APK). Orchestrator rules: max 2 subagents, no recursion, a worktree per implementer, a fresh read-only reviewer per task, reproduce checks, `tools/audit_public.sh` before every push.
- 2026-12-09 · Claude (implementer) · T01 complete on `task/T01-skeleton`: project settings, two export presets, `check.sh` and runner (C9 rules 1-7), sandboxed Godot env, CI workflow, signed dev APK built locally. Awaiting a fresh reviewer.
- 2026-12-09 · Claude (implementer) · T02+T03 complete in one PR on `task/T02-T03-content`: all C2 classes with `validate()`, `ContentRegistry`, `Content` autoload, core pack scaffold (five DefSets, only `placeholder` filled), placeholder SVGs and the Logger-based load helper. Awaiting a fresh reviewer.
- 2026-12-09 · Claude (implementer) · T04 complete on `task/T04-world`, stacked on the T02+T03 branch: `WorldState`, `WorldCommands` (every C3 command and invariant), `WorldSeeder`, `RoomGeometry`, `WorldInvariants`, `World` autoload, 3 x 1,000-step property tests. Awaiting a fresh reviewer; retarget the PR to main after PR #3 merges.
- 2026-12-09 · Claude (implementer) · T06 complete on `task/T06-validator`: `tools/validate_assets.gd` plus rule classes in `tools/validator/` (content graph and load capture, DefSet listing, license table, textures and backgrounds, naming, SVG hygiene, hip-only position tracks, credits sync, export presets), 28 tests over 25 fixtures (plus SVGs built at run time) in `tests/fixtures/validator/`. Awaiting a fresh reviewer.
- 2026-12-09 · Claude (implementer) · T07 complete on `task/T07-room-view`: `RoomView` (event-driven, camera clamp, drag layer, tap registry), `EntityView`/`ItemView`, `EntityFactory`, `RoomCamera`, dev scene `scenes/dev/room_preview.tscn`, 38 headless tests. Awaiting a fresh reviewer.
- 2026-12-09 · Codex (orchestrator) · Confirmed T04 on main and merged T07 in PR #6 following independent review, a clean local gate and audit, and green exact-head CI. T08 starts from the integrated view.
- 2026-12-09 · Codex (implementer) · T08 implements finger ownership, view-only drag, cancellation, pan, and visual-order drop resolution. Fresh cross-provider review and manual playtests are pending.
- 2026-12-09 · Claude (implementer) · T05 complete on `task/T05-save`: `SaveCodec` (typed JSON, unknown keys, orphans), `SaveRepair`, `SaveMigrations`, `SaveStore`/`SaveFiles` (verified write, newest-valid load, quarantine, reset), `Save` autoload (debounce, lifecycle saves), 5 test files incl. fault injection and fuzz round trips. Awaiting a fresh reviewer.
- 2026-12-09 · Codex (implementer) · T05 restored recovery guarantees for interrupted rotation, dirty reset snapshots, UID decoding and orphan slot conflicts. Fresh review pending.
- 2026-12-09 · Codex (reviewer) · Completed the bounded T00b review of implemented systems. Follow-ups are recorded in `.agents/reviews/0002-codex-rereview.md` and leave the T08b path open. Updated T04 and T07 status to match Git.
- 2026-12-09 · Codex (implementer) · Addressed the two save-loss findings recorded in PR #8. Save timestamps advance across clock rollback, and save requests wait for World to adopt the loaded state.
- 2026-12-09 · Claude (implementer) · T13 complete on `task/T13-bedroom`: `core:bedroom` room, 12 defs, 15 generated SVGs, `art-src/bedroom` generators, 12 tests; rendered through RoomView. Awaiting review; not merged (Codex coordinates).
- 2026-12-09 · Codex (orchestrator) · Integrated T13, T05 and T08 after green exact-head checks. T05 addresses both save-loss reports in PR #8. PR #12 records the standing integration policy.
- 2026-12-09 · Codex (implementer) · T08b boots the bedroom, routes mouse/touch play, returns toys from storage, and hydrates saves. Desktop save/reopen smoke passed. Physical Android playtest is pending.
- 2026-12-09 · Owner and Codex · Product direction revised. T16 and T17 are the active milestone. T08b was installed and played by the owner on Android.
- 2026-12-09 · Claude (implementer) · T17 ready for review on `task/T17-garden-map`: garden room and set (`core:garden`, 2560x1440, C10 exit), 18 garden SVGs, navigation art (world map, bedroom and garden icons, map button, scenery kit). Needs Codex to register the garden set in `pack.tres`.
- 2026-12-09 · Claude (implementer) · T10 on `task/T10-characters`: shared cutout rig, palette shader, 7 poses, 4 expressions, two characters, seated/lying/held/tap behaviour, 22 tests; the bedroom now seeds both kids. Previews in `.agents/previews/T10/`. Not merged (Codex integrates).
- 2026-12-09 · Codex · Verified T10 upgrades pre-character bedroom saves by adding exactly two unseen seeds while preserving placements, payloads and character identity.
- 2026-12-10 · Codex · Integrated PR #17 garden and map art with T16. Device checks for the navigation update remain pending.
- 2026-12-10 · Codex and Claude · T22/T23 delivered gardening, eye pivot fix, garden detail and two bedroom toys. The owner played Dev 0.0.2 on Android and is satisfied with navigation. No specific v0.0.2 device checks were reported.
- 2026-12-10 · Claude (implementer) · Recorded the owner-approved Dev 0.0.4 decisions (`.agents/tasks/dev-0.0.4-decisions.md`, ROADMAP, HANDOFF, PRODUCT). Docs only; no implementation started.
- 2026-12-10 · Claude (lead) · Dev 0.0.4 milestone recorded; tasks T24 (eye fix, subagent), T25 (tray, lead), T26 (rooms, subagent) claimed with exclusive file ownership.
- 2026-12-10 · Claude (T24) · Fixed eyes ballooning during emotes: a cubic idle blink scale overshot to 4.4x; blinks are now texture swaps, no face part is animated, plus CharacterRig.apply_appearance, hair style registry and core:kid template.
- 2026-12-10 · Claude (T26) · Bedroom and garden redesigned as continuous 7680 x 1440 rooms with segmented backdrops, new exits and a schema 2 save migration with a pre-migration copy; previews and migration regression tests added. Device check pending.
- 2026-12-10 · Claude (T25) · Five persistent character slots on existing entities (Juniper 1, Theo 2, repair of bad or duplicate slots), atomic summon from any room or seat, floating character button with a five-portrait tray, drag-to-summon, random new characters, wordless appearance editor with confirmed reset; fixed a CharacterView script error for characters loaded with a stored look; Dev 0.0.4 (code 4).
- 2026-12-10 · Claude (lead) · Dev 0.0.4 integrated at beb2eb6; signed Dev APK 0.0.4 (code 4) built from the main checkout with the v0.0.3 certificate; owner device playtest pending.
- 2026-12-12 · Owner and Codex · Authorized Dev 0.0.5. The owner played 0.0.4 on Android and approved both expanded room dimensions. Other device checks remain unconfirmed.
- 2026-12-12 · Codex · T28 first delivery merged as PR #27. The owner returned exclusive T28 ownership to Claude. T27 continues in a separate worktree with the prior drafts preserved and final integration pending formal handback.
- 2026-12-12 · Codex · Integrated Claude’s final T28 refinements (PR #28), completed the wheelbarrow front layer and duck rebound, and verified T27 with strict QA and a fresh and legacy main-scene smoke. Android playtest is pending.
