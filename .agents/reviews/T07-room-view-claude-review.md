# Review: T07 room view and entity views · reviewer Claude (fresh read-only context) · 2026-12-09

Author provider: Claude (same family; D-020 limits apply)
Scope reviewed: PR #6, commit 2495c3f (merged to main as ef946c6 **before these findings were applied**)
`tools/check.sh` re-run by reviewer: pass (205 passed, validator 0 findings, audit clean)
Verdict: **approve-with-changes**. No blockers. Findings 1, 3 and 4 are still open on main.

## What the reviewer verified
- Event fuzz: `WorldFuzzer`, 4 seeds x 1000 steps, incremental RoomView compared with a freshly built RoomView (tree, parents, visibility, positions, flip, texture, scale, z, hitboxes, `uids_bottom_to_top`): 0 divergences. Lift/drop fuzz: 3 seeds x 1500 steps, 635 lifts, 0 divergences.
- Camera clamp matches engine `canvas_transform` / `get_screen_center_position` within 0.5 px on 14 viewport sizes (16:9, 16:10, 4:3, 20:9, tiny, huge).
- 200 `build()` and 200 `reset_room` calls: orphan node count 0, object count flat. No `_process`; `queue_redraw` only in `refresh`/`set_lifted`.
- Mutations: 26 of 30 caught. Survivors: flip in `_draw`, pivot in `draw_texture`, background scale, lift shadow (the rendering maths is untested).
- Nothing rendered by the reviewer; headless renderer cannot read pixels.

## Findings
| # | Sev | Location | Finding | Proposed change |
|---|---|---|---|---|
| 1 | should | `room_view.gd` `_collect` / `uids_bottom_to_top` | The list includes hidden stub views (contents, wear, hand, anchor); C6 says "drawn views". T08 `pick` would treat a block inside a chest as a candidate (`entity_hitbox` is `Rect2()`). | Skip `not view.visible` subtrees in `_collect`; test that a contents child and a worn item are absent; keep `view_for` working for stubs. |
| 2 | should | `entity_view.gd` `_draw`, `item_view.gd` `_draw_body`, `room_view.gd` `build` | Flip, pivot, background scale and lift shadow are untested (4 surviving mutants). | Expose pure queries (`draw_origin()`, `draw_x_scale()`, `shadow_visible()`), assert them; assert background scale == room.size / texture.size for fixture and shipped room. |
| 3 | should | `room_view.gd` `_enter_tree`/`_exit_tree` | `_exit_tree` disconnects, `_enter_tree` reconnects without rebuilding: events missed while detached leave stale views (probe: remove_child, spawn, despawn, add_child differs from a fresh build). | Call `build(room_id)` in `_enter_tree` when `room_id != &""`, or stay connected until PREDELETE; add a test. |
| 4 | should | `content/core/sets/placeholder.tres` (table SurfaceCap and `ball_on_table` seed), `ball.svg`, `table.svg` | Ball floats ~9 px above the table: table top visible at image y 5.5 (-186.5 from pivot) but SurfaceCap/seed use -190; ball outer circle ends 5.5 px above its pivot. Arithmetic from the art; reviewer did not render. | SurfaceCap segments y and seed y to -186; ball pivot to (48, 91); update the shipped-room test assertion (1500, 870) to (1500, 874). Do it in T08b or with the placeholder owner. |
| 5 | nit | `RoomView.screen_to_room`/`room_to_screen` | Ignore the RoomView node's own transform (offset or scaled view reports wrong coordinates). | Document in C6 that the view must sit at identity; optional warning in `build`. |
| 6 | nit | `entity_factory.gd` `create(e, def=null)` | Content-autoload fallback by node name is untested and impure; static `_builders` is process-global (tests must call `clear()`). | Drop the fallback or test it. |
| 7 | nit | `room_view.gd` | 323 lines (limit ~300). | Optional: move tap registry to a helper. |
| 8 | nit | `FEATURES.md` | F-04, F-05, F-12 not updated. | Note "view side only" or update. |
| 9 | nit | `room_view.gd` `_resolve_commands` | `build` before the node is in the tree hits null `get_tree()`/`$Background`. | `push_error` + return when not inside tree. |
| 10 | nit | ROADMAP T07 Owns | `room_camera.gd`, dev scene, `view_rig.gd` declared only in the task file. | Mirror in ROADMAP or record as accepted. |

## Notes for T08 / T08b
- Picking: use `uids_bottom_to_top()` reversed, after fix 1. Lifted views are excluded from that list; `entity_hitbox` still reads the committed model. T08 should call `drop_view` after the drop command.
- `pan_by(delta)` moves the camera by `-delta` (content follows the finger); `scroll_by` is the camera-move variant for edge auto-pan. Vertical pan is locked unless `camera.allow_vertical_pan`.
- T08b `main.gd` must register `EntityFactory` builders (call `EntityFactory.clear()` in tests) and call `dispatch_tap`. `scenes/dev/room_preview.tscn` is reusable but hardcodes `core:placeholder_room`.
- Wear/hand/anchor/contents children are hidden stubs until T10/T11/T12.

## Same-provider limits
Same model family as the author; no pixels were inspected by the reviewer; real `size_changed` under stretch and on-device behaviour unverified.
