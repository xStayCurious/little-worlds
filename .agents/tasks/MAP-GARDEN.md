# MAP-GARDEN: World map art and garden content

| Field | Value |
|---|---|
| Status | in-review (PR open; not merged) |
| Role / provider | implementer / Claude; Codex orchestrates navigation |
| Worktree / branch | `~/Projects/lw-wt/map-garden`, `task/map-garden-assets` (from main 27d72a5) |
| Depends | T03, T06, T13 (merged). T10 (PR #14) not needed: no characters appear in the garden |

## Ownership (kept disjoint from navigation)
Touched: `assets/core/{map,garden}/**`, `art-src/{map,garden,shared}/**`, `content/core/{sets,rooms}/garden.tres`, `tests/unit/test_{garden_content,map_assets}.gd`, one line in `content/core/pack.tres` (lists the `garden` set), the set-count assertion in `test_content_registry.gd`, `ASSET_LICENSES.md`, previews, this file.
Not touched: navigation code, scenes, `main.gd`, persistence, bedroom content, T10 files.

## Delivered
- **Garden** `core:garden`, 3200x1440, `floor_y` 1180. House wall with the door home on the left, picket fence with flower beds, lawn with a stepping-stone walkway, apple tree on the right edge, sky and hills. Wider than the bedroom, so it needs camera scroll (render-checked at left, middle, right).
- 6 furniture defs (bench with two `sit` anchors and a surface, picnic table surface, planter box surface, doghouse roof surface, bird bath on/off toggle, lantern on/off toggle), 3 scenery defs (no caps), 9 draggable play objects (watering can, bucket and wheelbarrow containers, spade, two flower pots, gnome, food bowl, water bowl). 21 SVGs including the background. Seeds put pots on the planter, a gnome on the bench, a watering can and ball on the table.
- Pet-ready space: doghouse, two bowls and open lawn. No behaviour.
- **Map art (assets only)**: 1920x1080 terrain (meadow, lake, stream with bridge, room at the right and top for later regions), `home_landmark`, `garden_landmark`, `path_home_garden`, 5 scenery pieces, `destination_glow` and `pin_here` markers. 11 SVGs. A composite example is in `.agents/previews/MAP-GARDEN/map_composite_example.jpg`; its coordinates are illustrative only.
- Generators: `art-src/shared/svgkit.py`, `art-src/garden/{gen_art,gen_content}.py`, `art-src/map/gen_art.py`. Run gen_art, then gen_content.

## Integration requirements (for the navigation owner)
1. No navigation contract was published, so none was invented. The garden's single `RoomExit` (door rect 250,500,320x700 -> `core:bedroom`, arrive 1100,1180) is **provisional**; replace or move it freely.
2. The bedroom has no matching exit to the garden; add one when navigation lands. That edits `bedroom.tres`, which is not mine.
3. The `garden` set is the sixth in the frozen `pack.tres`. If the registration policy changes, move that one line.
4. Map coordinates, destination ids and hit areas are yours. Suggested placements (advisory): home near (300,260) and garden near (1020,240), pivots at the ground line.
5. `core:garden` is wider than the bedroom; the camera scroll works with it already.

## Verification
`tools/check.sh`: 343 passed, 0 failed, validator 0 findings. Garden rendered through the real `RoomView` at three camera positions. Unverified: real-device touch/performance, drag play in the garden by hand (covered by unit tests of seeds and surfaces, not manual play), characters in the garden.

## Limitations
Single static scene (no day/night). The tree and bush artwork in the background is baked, not interactive. The bush and wheelbarrow overlap at the right edge by design. The map has no animated states.
