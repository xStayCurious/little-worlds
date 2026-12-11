# Gardening content and room enrichment (Claude)

**Status:** claimed, in progress. Worktree `~/Projects/lw-wt/gardening`, branch `task/gardening-assets` (from main 6a85028). Codex integrates; no gardening integration contract was published at claim time (none on main or in a branch), so gameplay-dependent definitions wait for it.

## Claimed ownership
- New: `assets/core/gardening/**`, `art-src/gardening/**`, `content/core/sets/gardening.tres` (only once the contract exists), `tests/unit/test_gardening_*.gd`.
- Edited (art and seeds only): `art-src/garden/*` and the garden background, `art-src/bedroom/*` and new bedroom items, `content/core/rooms/{garden,bedroom}.tres` via their generators. Existing def ids, pivots, seed ids and positions stay; additions only.
- Not touched: navigation, persistence, `main.gd`, mechanics, `pack.tres`, `bedroom.tres` exits, Codex branches.

## Plan
Plants: daisy, sunflower, carrot, tomato, strawberry. Per plant: seed, packet, sprout, growing, mature, harvest. Plus pot, garden bed, soil, basket (watering can reused). A generator-written manifest (`art-src/gardening/plants.json`: plant id, stage names, texture, pivot) is offered so art and gameplay data share one source; Codex decides whether to consume it.
