# T04: World model and commands

| Field | Value |
|---|---|
| Status | in-review |
| Role / provider | implementer / Claude |
| Branch | task/T04-world (stacked on task/T02-T03-content, PR #3) |
| Depends | T03 (in review on PR #3; this branch is based on it) |
| Reviewer (different provider) | Claude (fresh context, D-020) |

## Goal
`WorldState`, `EntityState`, `WorldEvent`, `Result`, `WorldCommands` (every C3 command and invariant), `RoomGeometry`, and the `World` autoload, with a property test that checks every invariant after every step.

## Owns (exclusive write)
- `scripts/world/*.gd`, `autoload/world.gd`, `tests/unit/test_world_*.gd`
- Added: `tests/helpers/world_rig.gd`, `world_test_case.gd`, `world_fuzzer.gd`

## Shared append-only files touched
- [x] PROGRESS.md  - [x] HANDOFF.md  - [ ] FEATURES.md (status)  - [ ] ASSET_LICENSES.md (rows)  - [ ] content/core/pack.tres (defs)

## Interfaces
- **Provides:** CONTRACTS.md §C3 (plus the additions listed in HANDOFF: reasons `unknown_entity`, `unknown_room`, `bad_value`, `not_stateful`; commands `attach_authored`, `detach_authored`, `restore_props`, `spawn_seeded`, `rebind`).
- **Consumes:** CONTRACTS.md §C1, §C2 (registry, capabilities, `RoomDef`, `EntitySeed`).
- **Contract changes needed:** none blocking. Additions are listed for the architect.

## Acceptance criteria
- [x] Every C3 command and invariant, including the `surface` span check, no character in containers, seed-based spawning and `reset_room`, displaced items detached to the floor, sibling-`z` ordering, `set_prop` rejecting non-JSON values.
- [x] Subtrees move together, including across rooms. `RoomGeometry.surfaces` is pure.
- [x] Rejections return `Result.ok=false`, emit one `REJECTED` event and leave the state unchanged.

## Tests
- Automated: `tests/unit/test_world_{basic,attach,props,rooms,geometry,invariants,property,autoload}.gd`. The property test runs 3 fixed seeds x 1,000 steps and requires each run to reach every rejection reason and the swap, nesting, subtree-carry and seeding paths.
- Manual (TEST_MATRIX IDs): none.

## Plan
1. Pure rules (`WorldRules`) shared by the commands and the checker; `RoomGeometry` with `Surface`.
2. `WorldCommands` (public API, events, rejection plumbing) and `WorldSeeder` (seeding and `reset_room`, short-lived, no reference cycle).
3. `WorldInvariants` as an independent checker; `World` autoload with `setup()` and `replace_state()`.
4. Fixture rig built in code (`WorldRig`), then tests per command, reason and event; geometry and checker-can-fail tests; the seeded random sequence last.
5. Mutation-check the property test (drop the capacity check, the compaction, the living chain, the cycle check) and confirm it fails.

## Notes / findings
- Draggability: `attach` and `detach` of a child without `DraggableCap` are refused. `move`, `move_to_room`, `bring_to_front` and `set_flip` never check it (furniture placement is authored). `attach_authored` / `detach_authored` skip the check for seeds and resets.
- A seeded entity is recognised by `(seed_id, def_id)` because `EntityState` stores no origin room. Same id and def in two rooms is handled by treating an entity as "home" in a room whose `RoomDef` seeds it.
- The fuzzer found that `reset_room` can legitimately fail to seat a seed (a recalled chest already full of visitor items). The seed is rolled back with a `REJECTED capacity` event; visitors are never evicted.
- The ROADMAP asks for an encode/decode round trip every 100 steps; `Save` does not exist until T05, so that part moves to T05's tests, which can reuse `WorldFuzzer` and `WorldInvariants.check(state, content, false)`.

## Completion
- `tools/check.sh` output summary: see the PR description.
- Remaining manual checks for a human: none.
