# T05: Persistence

| Field | Value |
|---|---|
| Status | in-review |
| Role / provider | implementers / Claude + Codex |
| Branch | task/T05-save |
| Depends | T04 (done on main) |
| Reviewer | Claude and Codex review of initial PR #7 |

## Goal
C4 in full: versioned JSON save with atomic write, newest-valid load, quarantine, repair, migrations chain, debounced autosave and lifecycle saves, reset to `world.reset.json`.

## Owns (exclusive write)
- `autoload/save.gd`, `scripts/save/*.gd`, `tests/unit/test_save_*.gd`
- Added: `tests/helpers/save_*.gd`. Minimal edits outside: `WorldState.extra` (T04 file), CONTRACTS §C4 additions paragraph.

## Shared append-only files touched
- [x] PROGRESS.md  - [x] HANDOFF.md  - [x] FEATURES.md (F-13/F-14 status only)

## Interfaces
- **Provides:** CONTRACTS.md §C4 (`SaveCodec`, `SaveMigrations`, `SaveStore`, `SaveFiles`, `SaveRepair`, `Save` autoload).
- **Consumes:** C1, C3 (`WorldInvariants`, `WorldRules.check_attach`, `RoomGeometry.room_position`, `World.replace_state`).
- **Contract changes needed:** none blocking; clarifications are in the C4 "Additions made by T05" paragraph.

## Acceptance criteria
- [x] Write sequence with every store result checked and the tmp re-parsed; failure injection (write fails, disk full, short write, rename failures) never damages existing good files.
- [x] Load order primary/.bak/.tmp (newest valid), quarantine as `.corrupt-<unix>` (also newer schema), never overwritten.
- [x] `repair` cases, typed conversion, orphan and unknown-key preservation, fake 0 -> 1 migration (test only).
- [x] Debounce, sync save on pause/focus-out/go-back/close, `reset_world`.

## Tests
`tests/unit/test_save_codec.gd`, `test_save_repair.gd`, `test_save_files.gd`, `test_save_autoload.gd`, `test_save_fuzz.gd` (3 seeds x 1,000 steps, round trip every 100; 500-entity timing).

## Notes / findings
- `JSON.parse_string` logs an engine error on bad input and `JSON.stringify` warns on NaN (writes null) and writes INF as `1e99999`; the codec parses through a `JSON` instance and refuses to stringify non-finite data.
- Mutation-proved: 13 mutations of the save logic each fail at least one test.

- Codex reproduced the original gate and independently reviewed PR #7. Fault-injection regressions cover two failed promotions, a failed final rename with a previous backup, a clock rollback and dirty resets. Codec and repair regressions cover UID bounds, stale counters, position overflow and orphan slot conflicts.

- Schema 1 uses exact JSON integers. Entity IDs must be below 9,007,199,254,740,991 so the counter can store their successors. An exhausted counter refuses a new save. If an incoming entity ID exceeds the supported range, the whole candidate goes through normal quarantine and backup recovery.

- PR #8 findings 1 and 2 have regressions covering clock rollback across launches and deferred repair persistence until the decoded world is adopted.

## Completion
- `tools/check.sh`: see PR.
- Manual checks for a human: TM persistence checks on a device (kill the app mid-play, reopen); none run here.
