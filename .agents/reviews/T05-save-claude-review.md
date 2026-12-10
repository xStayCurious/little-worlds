# Review: T05 persistence · reviewer Claude (fresh read-only context) · 2026-12-09

Author provider: Claude (same family; D-020 limits apply)
Scope reviewed: PR #7, commit 30266d9 (PR open, **conflicting with main** after T07 merged; not yet merged)
`tools/check.sh` re-run by reviewer: pass (240 passed, validator 0 findings, audit clean)
Verdict: **approve-with-changes**. No crash-safety bug found; findings 1 and 2 should be fixed before merge.

## What the reviewer verified
- C4 write sequence, load order, quarantine and schema handling conform. Hand-built crash states (truncated tmp, missing primary, newer tmp, equal saved_at, all three corrupt, zero-byte, newer schema, pre-existing `.corrupt-*`, read-only dir) all loaded the best valid world; no good file lost; quarantined files never overwritten.
- Fuzz: 30 seeds x 1000 steps through encode, JSON text, decode, repair, invariants and `SaveFiles.write`/`load_best`: 300 checkpoints, 0 divergences. Debounce: 1000 events over 10 s of fake time gave 5 saves.
- Codec attack: 44 of 48 hostile top-level mutations rejected, 4 decoded and repaired clean; no crashes.
- Mutations: 19 applied; survivors listed in finding 4.

## Findings
| # | Sev | Location | Finding | Proposed change |
|---|---|---|---|---|
| 1 | should (high) | `scripts/save/save_files.gd` `load_best`; `autoload/save.gd` `_unix_now` | "Newest valid" trusts wall-clock `saved_at`. If the clock goes backwards (date change, RTC reset) a stale `.bak` beats the real latest file; the `.bak` is overwritten on the next save, so the loss is unrecoverable. Reproduced: saved_at 100 (2 entities) then saved_at 50 (3 entities) loaded the 2-entity world. | Add a top-level `save_counter` int (put it in C4 schema 1 now); `Save` keeps `max(loaded)+1`; order candidates by `(save_counter, saved_at)`, missing counter = 0, ties primary, `.bak`, `.tmp`; ignore far-future `saved_at`; add a clock-backwards test. |
| 2 | should | `autoload/save.gd` `load_world()` end (`request_save()` after repair) | `load_world()` does not hydrate World but can schedule a save: after 2 s the empty boot World overwrites the real save (reproduced: primary then had 0 entities, real save moved to `.bak`). | Move the post-repair `request_save()` into `load_into_world()` after `replace_state`; add an adopted-state flag that `save_now` checks; document that `load_world()` alone is read-only. |
| 3 | should | `autoload/save.gd` `save_now` (`write_blocked` -> `ERR_LOCKED`) | If a bad file cannot be quarantined, saving is blocked for the session with no retry or signal; rule untested (mutant passes all 73 tests). | Test it with `fail_renames`; consider retrying quarantine in `tick`. |
| 4 | should (tests) | `tests/unit/test_save_files.gd` | Surviving mutants: tie rule `>` to `>=`; `write_blocked` ignored; `reset_world` not clearing `_dirty`. (Skipping only the tmp text compare, or only the re-parse, survive individually; both layers are redundant, together they are caught.) | Test equal `saved_at` with different content in primary, `.bak`, `.tmp` (primary wins); test `reset_world` then PAUSED writes nothing. |
| 5 | nit | `save_codec.gd` `_fill`/`_decode_entity` | One malformed entity row makes the whole file unusable, falling back to an older `.bak`. | Drop only the bad row with a note, or state the policy in C4. |
| 6 | nit | `SaveCodec` `extra` | `normalize_numbers` not applied to `extra`; ints in unknown top-level keys return as floats. | Apply it or note it. |
| 7 | nit | `save_repair.gd` `_fix_structure`/`_to_floor` | A crafted 4000-deep parent chain takes ~108 s to repair (freeze on a hostile but parseable file). 30000 flat entities (5 MB) are fine. | Cap chain depth or entity count at decode. |
| 8 | nit | `SaveFiles.write` | A directory at `world.json` makes writes fail forever (no data loss); an uncreatable `user://saves` logs an engine error on every retry. | Treat a non-file as a quarantine candidate or log once. |
| 9 | nit | `SaveCodec.parse_text` | `1e999` logs an engine WARNING; `check.sh` fails on any `WARNING:`. | Avoid such text in committed tests. |
| 10 | nit | `save.gd` | `set_process(true)` stays on after `tick` fails with `ERR_UNAVAILABLE`/`ERR_LOCKED`. | `set_process(false)` when no retry is scheduled. |
| 11 | nit | C4 additions | Not stated: `.corrupt` names keep the file suffix; `reset_world` cancels a pending save; `quit()` does not flush (programmatic quit must call `Save.flush()`); a repair that floors children of an orphan persists on the next save. | One sentence each. |

## Downstream
- Boot: `Save.load_into_world()` (not `load_world()` alone), then `set_active_room`; the same after `Save.reset_world()`. `settings.cfg` is a separate file.
- T14: `reset_world()` returns `Error`; on failure the world is unchanged. No user-visible signal exists yet for blocked or failing saves.
- Unverified: real Android kill/reopen, PAUSED/FOCUS_OUT delivery to autoloads, real disk-full, power cut.

## Same-provider limits
Same model family as the author; no device or power-cut test was run.
