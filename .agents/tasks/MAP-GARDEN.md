# MAP-GARDEN: World map art and garden content

| Field | Value |
|---|---|
| Status | in-progress |
| Role / provider | implementer / Claude (assigned by the owner; Codex orchestrates navigation) |
| Worktree / branch | `~/Projects/lw-wt/map-garden`, `task/map-garden-assets` (from main 27d72a5) |
| Depends | T03, T06, T13 (merged). T10 (PR #14, unmerged) only for character-scale previews |

## Claimed ownership (disjoint from Codex's navigation work)
- Assets: `assets/core/map/**`, `assets/core/garden/**`; sources `art-src/map/**`, `art-src/garden/**`, `art-src/shared/**`
- Content: `content/core/sets/garden.tres`, `content/core/rooms/garden.tres`; `tests/unit/test_garden_content.gd`
- One-line shared edits: `content/core/pack.tres` (list the new `garden` set) and the set-count assertion in `tests/unit/test_content_registry.gd`; `ASSET_LICENSES.md` rows; `PROGRESS.md`/`HANDOFF.md` appends.
- NOT touched: navigation code, scenes, `main.gd`, persistence, `bedroom.tres`, T10 files, destination/coordinate contracts.

## Contract position
No navigation contract is published yet. Used only what exists: room ids `core:bedroom` and `core:garden` (proposed), and the existing `RoomExit {rect, to, arrive}` schema on the garden room. The map gets assets only; no map def or coordinates are defined here (suggested landmark placements are advisory, in the handoff).

## Scope
Map art (terrain, home and garden landmarks, paths, scenery, a destination glow), and a playable garden room with surfaces, anchors, containers, toggles and draggable play objects. No gardening sim, pet behaviour or new mechanics.
