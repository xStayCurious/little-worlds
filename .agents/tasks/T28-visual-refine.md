# T28 follow-up · visual refinements and hand-back

Claude, branch `task/T28-visual-refine` from main `d41ec33` (PR #27 already merged the first T28 art). Only C13 T28 files plus one new art layer, its license row and previews. No C13 geometry or method signatures changed.

**Changed**
- Trees: a scalloped canopy with a single outer outline, shaded lobes, leaf marks and two limbs. The four original lobes, panel rects, tree origins and all nine fruit offsets are unchanged. Trunks stay connected at every placement.
- Butterflies: `ButterflyPanel` folds each wing half towards an unscaled body strip instead of squashing the whole sprite. It flies a bounded loop of ±110 × 38 px (plus 4 px bob) around its placement and glides now and then. Rhythm and path vary by placement. Art gains hindwings and spots; antennae now stay within ±9 px of the body. Same 120 × 90 canvas.
- Fountain: `FountainWater` adds a swaying jet column, outlined teardrop drops aimed to land inside the basin, steady ripples while running, smooth elliptical rings kept inside the rim, and a taller 16-drop splash. API, `MAX_DROPS`, `MAX_RIPPLES`, `_ripple_age` and "quiet within 2 s after an off splash" (about 1.85 s worst case) are kept.
- Car: the lit texture gets a brighter halo and three short rays inside the shared 170 × 100 canvas. `toy_car.svg` is regenerated, because the merged file had drifted 2 px from its own generator.
- Wheelbarrow: `wheelbarrow.svg` shows a darker back wall above the rim. The new `wheelbarrow_front.svg` (same canvas and pivot) is the tub face alone.

**T27 integration requirements**
1. In `WheelbarrowDisplay.draw`, after the previews and before the overflow dots: `view.draw_texture(FRONT, -view.def().pivot)` with `const FRONT: Texture2D = preload(".../wheelbarrow_front.svg")`. Preload it; a `load()` inside `_draw` rendered the whole view white under the compatibility renderer here.
2. Recommended: raise the preview centres from y = -107 to y = -124 so about 80 % of each item shows above the rim. Rendered comparison: `.agents/previews/T28/wheelbarrow_layering.jpg` (current, front layer at -107, front layer at -124).
3. Re-run content generators after merging (no def or pivot changes; `geometry.json` gains `wheelbarrow_front`).
4. Optional duck feel: `play_squash(0.24)` is a single 0.2 s back-ease pop. For a rubberier squeeze, squash in about 60 ms, then elastic out over about 350 ms. That code is in `entity_view.gd` (T27), so it is untouched here.

**Verification:** described in the PR. Desktop renders only (llvmpipe). Android and touch feel are not verified.
