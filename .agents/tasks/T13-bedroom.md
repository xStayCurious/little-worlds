# T13: Bedroom content and art

| Field | Value |
|---|---|
| Status | in-review |
| Role / provider | implementer / Claude (assigned by the owner while Codex orchestrates) |
| Branch | task/T13-bedroom |
| Depends | T03, T06 (done: yes); T07 merged, used only to render and inspect |
| Reviewer (different provider) | Codex, or a fresh Claude context (D-020) |

## Goal
The PRODUCT slice room: bed with two anchors, lamp, curtains, toy box, wardrobe, shelf and six toys, with surfaces, anchors, containers and seeds, on a 2560x1440 background.

## Owns (exclusive write)
- `content/core/sets/bedroom.tres`, `content/core/rooms/bedroom.tres`, `assets/core/{rooms,furniture,toys}/**`, `art-src/bedroom/**`, `tests/unit/test_bedroom_content.gd`
- Shared rows appended: `ASSET_LICENSES.md` (15 rows), `PROGRESS.md`, `HANDOFF.md`

## How it is made
`art-src/bedroom/gen_art.py` writes every SVG (deterministic, no seed) and `geometry.json` (size and pivot per asset). `gen_content.py` reads `geometry.json` and writes both `.tres` files, so pivots and defs cannot drift apart. Re-run both from the repo root after any art change, then `tools/check.sh` (it reimports).

## Acceptance criteria
- [x] Inventory: bed (surface + sit and lie anchors), lamp (off/on), curtains (closed/open), toy box (container 8, toy tag), wardrobe (container 8, clothing tag), shelf (surface), 6 toys (teddy, book, blocks, beach ball, toy car, rubber duck).
- [x] Background 2560x1440, floor line y=1060, 180 px bleed; validator 0 findings; license row per asset.
- [x] `test_bedroom_content.gd` (12 tests): defs resolve, every seed parent exists, world seeds with clean invariants, every surface child rests exactly on its parent's surface, floor items stand on `floor_y`, states valid, licenses present. 7 mutations each caught.
- [x] Rendered through the real `RoomView` (Godot Movie Maker): left, middle and right camera edges, plus lamp on and curtains closed.

## Not done / out of scope
- Clothing items (T11) and characters (T10); wardrobe starts empty.
- Physical-device look and feel; hitbox feel with fingers.
