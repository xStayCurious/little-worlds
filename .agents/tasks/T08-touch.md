# T08: Touch, drag and drop

| Field | Value |
|---|---|
| Status | in-review |
| Role / provider | implementer / Codex |
| Branch | task/T08-touch |
| Depends | T07 (PR #6 merged at ef946c6) |
| Reviewer | Claude reviewed ee45e94. Owner waived another independent review for this milestone. |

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
- [x] Claude independently reproduced the gate and reviewed ee45e94.
- [ ] Exact-head CI after the response to review.

## Integration notes

- T10/T11 supply the character socket regions via the resolver hook. The resolver scene tests provide seated character and hand regions because T07's placeholder views hide attached characters.
- C3's existing swap command detaches the displaced item and emits an event before completing attachment. T08 reseats the item in the same frame and excludes swaps that would displace an active drag. Revisit event visibility before clothing swaps ship in T11.
- T08b must align the placeholder table's segment and seed with the painted edge, and align the ball pivot with its painted bottom. T08b also wires the main scene and tap handlers.

## Review response

- C5 specifies eligible targets in visual order. For a given owner, the fall lands on its highest eligible segment. Room-owned segments have the background's draw order. D-012 is Proposed.
- Added regressions for landings that outlive a view rebuild and controllers mounted before the room binds its commands.
- C5 calls for canceling all drags when a finger is lost. A duplicate press indicates a missed release.
- The controller remains a Node subtype. Node2D supplies rendering for the drop indicator.
- Manual playtests use the T08b build, which follows T08 integration.
