# T17 · Garden content and map art

Claude owns the garden DefSet, room, original garden and map artwork, generators and garden-specific tests. Branch `task/T17-garden-map`, separate checkout. Use CONTRACTS C10 for IDs, paths, exit and composition. Append license rows. Codex owns shared registration and scene integration.

## Delivery (Claude)
Status: in-review, PR not merged. Worktree `~/Projects/lw-wt/map-garden`, branch `task/T17-garden-map`.

- **Garden** `core:garden`: 2560x1440, floor 1060, door home at the left with the C10 exit (`Rect2(35,575,180,180)` -> `core:bedroom`, arrive `(2350,720)`), pad clear, fence base at 900 so objects stand on the lawn. Defs: bench (2 `sit` anchors, surface), picnic table and planter (surfaces), bird bath and lantern (on/off), sunflowers (scenery), nine draggable play objects (watering can, bucket and wheelbarrow as containers, two pots, ball, gnome, two pet bowls). Seeds put pots on the planter, gnome on the bench, can and ball on the table. Open lawn and bowls are the pet-ready space; no behaviour.
- **Navigation art** `assets/core/navigation/`: `world_map.svg` 1920x1080 (home left and garden right at the C10 centres, stream with a bridge, pond, open meadow edges), `bedroom.svg` and `garden.svg` 320x320, `map_button.svg` 256x256, plus `scenery/` (2 trees, bush, flower patch, rock). No text.
- **Generators:** `art-src/shared/svgkit.py`, `art-src/garden/{gen_art,gen_content}.py`, `art-src/navigation/gen_art.py`. Run gen_art then gen_content.
- **Tests:** `test_garden_content.gd` (builds its own registry, so it passes before and after registration), `test_navigation_assets.gd`.

**Gate:** with the garden set temporarily registered in `pack.tres`: `tools/check.sh` 345 passed, validator 0 findings. Manifest restored before commit, as C10 says, so the committed state fails one check: `test_real_repository_is_clean` reports `garden.tres: DefSet is not listed by pack.tres`. Public audit clean. Render-verified through the real `RoomView` at left and right camera positions (`.agents/previews/T17/`), and the map composite with icons at the C10 centres.

**For Codex:** register the set (add `ExtResource` in `pack.tres`; set count 5 -> 6 in `test_content_registry.gd`), add the bedroom's reciprocal exit, own input areas and close/back treatment. Garden art keeps the middle 1920x1080 band readable; scroll covers the rest.

**Unverified / limits:** device touch and performance; drag play in the garden by hand; characters in the garden (T10 unmerged); static scene, no day/night. The earlier unmerged PR #16 on `task/map-garden-assets` used the wrong layout and is superseded.

