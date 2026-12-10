# T00b architecture review · Codex · 2026-12-09

Author provider: Claude
Scope: Integrated T04 and T07, the T05 branch, and the C3–C6 boundaries relevant to T08b. Original architecture context is in `0001-architecture.md`.

The T04 probes ran against `2ca1281` on Godot 4.7.2. PR #6 and PR #7 have separate exact-head gate results and independent reviews.

| # | Severity | Location | Finding | Follow-up |
|---|---|---|---|---|
| 1 | Should | `scripts/world/world_seeder.gd` | Recalling an existing seeded child moved to another room changes its room and position before checking that its destination slot can accept it. A full chest emitted `REJECTED(capacity)` after the child had already moved from the attic to the den floor. | Add rollback coverage and fix before T14 exposes room reset. |
| 2 | Should | `scripts/world/world_commands.gd` | A synchronous `DETACHED` observer during a hand or wear swap sees the slot empty and the incoming item still in its previous placement. The probe confirmed the final state is correct. | Resolve event publication before T11 exposes clothing swaps. T08 rejects targets that would displace part of a held subtree. |
| 3 | Addressed in T08 | `scripts/world/room_geometry.gd` | The height-ranked geometry helper has different ordering from C5's visual target priority. | T08 ranks eligible owners by draw order and uses geometric height within one owner's segments and for displaced items. |
| 4 | Addressed in T08 | `scripts/view/room_view.gd` | Reparenting one view to the drag layer requires the controller to reserve its model subtree. Otherwise two fingers can claim a parent and its descendant. | T08 checks both ancestry directions and tests simultaneous claims. |
| 5 | Integration follow-up | `scripts/view/entity_view.gd` | Attached character views are hidden until rig rendering exists. There are no real socket regions in the placeholder room. | T08 tests a seated fixture through the resolver's room-space socket hook. T10/T11 wire the rendered socket geometry. |

**Verdict:** Approve with changes. The two reproduced T04 defects are outside the first playable room's exposed operations. T08 has regressions for the two interaction risks. The separate T05 review tracks persistence data-loss fixes. No new architecture decision gates T08b.
