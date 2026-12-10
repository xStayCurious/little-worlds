# T08: Touch, drag and drop

| Field | Value |
|---|---|
| Status | in-review |
| Role / provider | implementer / Codex |
| Branch | task/T08-touch |
| Depends | T07 (PR #6 merged at ef946c6) |
| Reviewer | Human or Claude, pending |

## Goal

Implement C5 for the first playable room and extend the same resolution path to authored anchors and character sockets.

## Owns

- `scripts/interaction/*.gd`, `content/core/touch_config.tres`
- `tests/unit/test_drop_resolver.gd`, `tests/scene/test_drag_controller.gd`

## Shared files

- [x] PROGRESS.md
- [x] HANDOFF.md
- [x] FEATURES.md (F-01–F-04 status)

## Interfaces

- **Provides** C5 types and gesture processing.
- **Consumes** C2 capabilities, C3 commands and geometry, and C6 room order, hitboxes, and drag layer.
- **Contract changes needed** none.

## Plan

1. Classify each touch from travel and retain ownership by index. Capture the grab point in room coordinates, then lift only the view.
2. Rank candidates by draw order and evaluate their slot rules before selection. Clamp the release to the visible room and issue the placement command after resolution.
3. Test both synthetic events and a SubViewport input sequence. Reproduce the full gate and obtain independent review before T08b.

## Acceptance

- [x] Tap at any duration below the movement threshold, ignore mouse input, and prevent simultaneous parent and child claims.
- [x] View-only preview, app and touch cancellation, and failed-drop restoration.
- [x] First background touch pans, extra touches suppress panning, and holds near the edge scroll.
- [x] Pivot-based target ranking, socket and anchor checks, surface tolerance, and excluded subtrees.
- [x] Resolver table and gesture regressions, including SubViewport `push_input`.
- [ ] Manual TM-INT-01 through TM-INT-06 during T08b play.
- [ ] Fresh review by a different provider and exact-head CI.

## Integration notes

- T10/T11 supply the character socket regions via the resolver hook. The resolver scene tests provide seated character and hand regions because T07's placeholder views hide attached characters.
- C3's existing swap command detaches the displaced item and emits an event before completing attachment. T08 reseats the item in the same frame and excludes swaps that would displace an active drag. Revisit event visibility before clothing swaps ship in T11.
- T08b must align the placeholder table's segment and seed with the painted edge, and align the ball pivot with its painted bottom. T08b also wires the main scene and tap handlers.
