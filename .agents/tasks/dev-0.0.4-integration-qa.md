# Dev 0.0.4 integration QA

Codex owns this record, `tests/fixtures/dev004_integration/`, `tests/scene/test_dev004_integration_*.gd` and their Godot UID files. Branch `qa/dev-0.0.4-integration`, isolated worktree named `lw-dev004-qa`, base `e1ac427`. Paths are disjoint from Claude's T24/T25/T26 ownership. Status: bounded QA delivered. Combine with T24/T25/T26 for the remaining checks.

## Fixture and results
- QA branch baseline gate passed with 388 runner passes and zero validator findings. Four of the five QA cases had candidate-dependent assertions skipped on this baseline.

- `populated_v003.json` is synthetic schema 1 data generated through Dev 0.0.3 world commands. It represents 39 entities from both seeded rooms. Juniper (13) is seated in the bedroom and Theo (14) is in the garden. Includes two stored toys, a book moved on its shelf, near-boundary objects, lamp, fountain, lantern and curtain toggles, three species/stages and two harvests. Dev 0.0.3 shipped no holdable item defs. T25's existing command tests exercise held items with a synthetic def.
- T25 model `ecbafb7`: five slots and shared template, selected-only editing, random look persistence, invalid summon atomicity, seated transfer, reset and repeated save/reopen all passed on the legacy fixture. T25 UI `ff6eec8`: 4 runner passes and 1 failure, including 1 migration case with candidate assertions skipped. Repeated tray toggling, cancelled/rejected gestures, far-end summon in the old-size room, and model/persistence passed. The standalone normal-scene smoke exposed the startup error below.
- Pending on the combined candidate: actual 7680 × 1440 remap, original backup after multiple save rotations, T24 rig/portrait rendering, far-end summon in expanded rooms, and final retest of the two defects. No physical Android checks.

## Reproduced defects for T25

1. **High — A portrait drag survives map travel and mutates the save on release.** In the garden, open the tray and start dragging Juniper with finger 1. Keep it held while finger 2 opens the map and enters the bedroom. Release finger 1 onto the room. On `ff6eec8`, Juniper detaches from the bed (parent UID 4 becomes 0) and the world changes. Expected: room travel cancels the drag and keeps her seated. Automated case `test_map_travel_interrupts_a_portrait_drag_without_a_delayed_drop`.
2. **Medium — Normal-main-scene startup logs a duplicate-parent error.** On `ff6eec8`, run `bash -c 'source tools/godot_env.sh; "$GODOT" --headless --path . --quit-after 12'` after import. `scripts/main.gd:47` adds `tray.menu` to the canvas layer after the tray has already parented it. Expected: clean startup. The scene otherwise opens.

## Run against the combined candidate

Bring the QA commit into a disposable checkout of the integration candidate. Run `tools/check.sh -- --filter dev004_integration --require-dev004` after importing through the standard gate. The strict flag fails if migration or tray code is missing. The default suite can run on the old baseline and prints which candidate assertions it skipped. Rerun the normal-scene smoke above and check for engine errors, then check the tray and live appearance preview on Android.


## Retest on integrated Dev 0.0.4 and the Dev 0.0.5 candidate

- **Portrait interrupted by map travel — fixed.** On `892470e`, strict QA reproduced the portrait release after map travel mutating Juniper's attachment. The fix clears pending tray presses and previews when navigation starts, and on active-room changes or resets. The regression passes with Juniper retaining her original UID and seat.
- **Duplicate-parent startup — already resolved on integrated 0.0.4.** Fresh and legacy-save normal-main launches on the final combined candidate produced no engine diagnostics. The intermediate second add was already gone from integrated main.
- **Combined migration and save QA — passed.** All five strict cases ran without skips. It covers real expanded-room coordinate remapping, original character UIDs and looks, cancelled and rejected portrait gestures, reopening after repeated saves, and byte-for-byte retention of `world.pre-migration-s1.json`.
- The owner approved the expanded bedroom and garden after playing Dev 0.0.4 on Android. Individual Android QA criteria are still unverified.
