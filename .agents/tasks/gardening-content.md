# Gardening content and room enrichment (Claude)

**Status:** in-review (PR open, not merged). Worktree `~/Projects/lw-wt/gardening`, branch `task/gardening-assets` (from main 6a85028). Codex integrates; no gardening integration contract was published at claim time (none on main or in a branch), so gameplay-dependent definitions wait for it.

## Claimed ownership
- New: `assets/core/gardening/**`, `art-src/gardening/**`, `content/core/sets/gardening.tres` (only once the contract exists), `tests/unit/test_gardening_*.gd`.
- Edited (art and seeds only): `art-src/garden/*` and the garden background, `art-src/bedroom/*` and new bedroom items, `content/core/rooms/{garden,bedroom}.tres` via their generators. Existing def ids, pivots, seed ids and positions stay; additions only.
- Not touched: navigation, persistence, `main.gd`, mechanics, `pack.tres`, `bedroom.tres` exits, Codex branches.

## Plan
Plants: daisy, sunflower, carrot, tomato, strawberry. Per plant: seed, packet, sprout, growing, mature, harvest. Plus pot, garden bed, soil, basket (watering can reused). A generator-written manifest (`art-src/gardening/plants.json`: plant id, stage names, texture, pivot) is offered so art and gameplay data share one source; Codex decides whether to consume it.

## Delivered
- **Plants** (`assets/core/gardening/`): daisy, sunflower, carrot, tomato, strawberry. Each has a seed, a packet (no text), sprout, growing and mature stages, and a harvest item. Stages of one plant share one canvas and a bottom-centre pivot on the soil line. Also: `plant_pot`, `garden_bed`, `soil_patch` (each dry and wet, same canvas) and `harvest_basket`. The existing watering can is reused unchanged.
- **Manifest:** `art-src/gardening/plants.json` (plant, stage order, files, canvas, pivot, soil-line heights) and `geometry.json`, written by `art-src/gardening/gen_art.py`. `test_gardening_assets.gd` ties manifest, files, pivots and license rows together. Codex may read the manifest so plant-state data cannot drift from the art.
- **Garden enrichment** (background only; layout, exit pad and floor 1060 unchanged): ground shadows under the furniture and tree, shrubs and a berry bush at the fence foot, a climbing vine, window flower box, welcome mat, birdhouse, mushrooms, clover and dandelions.
- **Bedroom enrichment** (appended seeds; existing ids, pivots and positions unchanged): plush bunny, elephant and penguin, a star pillow on the bed, a second wall shelf with a book stack and a second book, a wall clock and a rainbow frame in the background. New seeds appear for existing saves through the normal seeding rule.

## Not done, by design
- No gameplay definitions (plant states, seed or packet items, planting targets, basket container). The gardening integration contract was not published at delivery time, so none were invented. The art is ready for those defs.
- No new garden props seeded: planting spots depend on the contract.

## Checks
`tools/check.sh`: 375 passed, validator 0 findings. Public audit clean. Rendered through the real `RoomView` at left and right camera positions in both rooms (`.agents/previews/gardening/`). Tests changed because bedroom counts legitimately grew: `test_bedroom_content.gd` (inventory counts, resting items, floor rule for the second shelf) and `test_character_save_upgrade.gd` (now compares against the seed count instead of the literal 12). Unverified: device performance, hand-played drag of the new toys, plants in play.

