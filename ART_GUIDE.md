# Art Guide

Little Worlds has its **own** look. Never imitate the characters, shapes, palettes or UI of any existing game or franchise. If a reference is needed, describe qualities ("chunky, soft, warm") rather than a product.

## Style in one breath

Flat, rounded vector shapes with soft warm colours, a single darker outline tone per object (not black), and gentle shading with one highlight and one shadow shape. Things look chunky, friendly and graspable.

## Format and pipeline

- Source: **SVG** in `art-src/<category>/`, or a generator script there that emits SVG. The imported copy lives in `assets/<pack>/<category>/`.
- Godot imports SVG to a texture at an import `scale` chosen so on-screen size matches base resolution 1:1 (usually 1.0). Don't use SVG filters, masks or text. Use plain paths, fills and gradients (no blur), because Godot's SVG importer (ThorVG) supports these reliably.
- Raster is allowed only where vector can't work (rare textures). Use PNG, at most 2048 px, at base resolution.
- One object per file. The canvas is cropped tightly with 8 px padding.
- The validator rejects SVGs under `assets/` and `art-src/` that contain `inkscape:export-filename`, `sodipodi:docname` or `<script`, or whose `href`, `xlink:href`, `sodipodi:absref` or `inkscape:export-filename` attribute values hold a machine path (`/home/`, `/Users/`, `C:\`, `file://`). `<metadata>` blocks and plain text are fine. Animations must live in `.tres` files under `assets/`, `content/` or `animations/`, or inside scenes (`.tscn` under those folders or `scenes/`); both are scanned, and only the `hip` node may key `position` or `global_position`.

## Pivot and geometry conventions

- **Pivot is bottom-centre** of the object's contact with the ground. The def's `pivot` is in texture pixels.
- Surfaces (`SurfaceCap.segments`) are horizontal lines at the visual top of the object's resting area, relative to the pivot.
- Room backgrounds: **2560×1440** (pan width × height), with **180 px of bleed** above and below the 1080-tall safe band, because `expand` shows extra height on 16:10 and 4:3 tablets. The floor line is at y = 1060; the 1920×1080 safe area is centred horizontally and sits at y 180–1260. Nothing critical goes in the bleed.

## Proportions and sizes (base resolution, 1080 px tall)

| Thing | Approx. on-screen height |
|---|---|
| Child character | 300–340 px (head about 40% of height: friendly, readable) |
| Adult character (Phase 3) | 420–460 px |
| Small toy | 70–110 px (hitbox padded to at least 96 px) |
| Clothing piece (loose, on floor) | 80–140 px |
| Furniture (bed, wardrobe) | 300–600 px |

The minimum interactable hit area is **96×96 px** at base resolution, which is about 9 mm on a typical phone. The hitbox can be larger than the art.

## Characters

- Rig part names (required, exact): `hip torso neck head hair_back hair_front eyes mouth arm_upper_l arm_lower_l hand_l arm_upper_r arm_lower_r hand_r leg_upper_l leg_lower_l foot_l leg_upper_r leg_lower_r foot_r`.
- Recolourable parts (skin, hair, eyes) are painted in **greyscale** with mid-grey = base colour. The palette shader maps grey to a ramp from the def's colours. Keep highlights in a separate non-recoloured overlay if needed.
- Represent a wide, respectful range of skin tones, hair textures, body shapes and mobility aids (e.g. a wheelchair as furniture with an anchor). Avoid stereotyped features, and give no character gendered colour coding by default.
- Eyes and mouth expressions are separate small sprites (`neutral happy surprised sleepy`).
- Joints overlap generously (round ends) so rotation never shows gaps.

## Clothing

- A worn piece is a set of `WearPiece`s, each attached to a **named rig part** (a shirt: `torso`, both upper arms and lower arms), so sleeves rotate with the limbs. `z_rel` places a piece behind (-1) or in front (+1) of its part. Draw against `art-src/characters/template.svg`. The slice has **one body shape**; clothing is authored for it.
- The loose version (on the floor) is `ItemDef.texture`. Worn pieces live in `WearableCap.pieces`.
- Import characters, clothing and toys as **Lossless** (no VRAM compression): the recolour ramp and flat vector edges break under block compression.

## Palette

Warm base palette. Agents should pick from it before inventing colours:

| Role | Hex |
|---|---|
| Cream (light bg) | `#FFF4E0` |
| Peach | `#FFC9A8` |
| Coral | `#F27C6B` |
| Sunflower | `#FFD15C` |
| Mint | `#8FD6B4` |
| Sky | `#7CC3F0` |
| Lavender | `#B9A3E3` |
| Cocoa (outline/dark) | `#5B3B2E` |
| Wood | `#C98B5B` |
| Night (lamp-off tint) | `#2E3559` |

- Outlines are 4–6 px, in a darker shade of the fill or cocoa. Never pure black.
- Contrast: interactables should stand out from backgrounds. Backgrounds are lower in saturation and contrast than props.
- Never use red/green alone to signal anything.

## Motion and feedback (visual)

- Squash and stretch on pickup (1.08 / 0.94) and on landing. Easing is `back`/`elastic`, kept short (≤ 250 ms).
- Particles are small and soft (stars, puffs), with no flashing or strobing (photosensitivity). At most 3 flashes per second, ever.

## Audio style

- Soft, rounded and toy-like: wooden clicks, cloth swishes, gentle boings, bells. No harsh highs or sudden loud transients. Normalize to −16 LUFS-ish integrated, with peaks ≤ −3 dBFS.
- Synthesized by `tools/gen_sfx.py`, with the seed recorded in the license notes column.

## Asset intake checklist

Use `.agents/templates/asset-intake.md`. In short: original or allowed license, row added to `ASSET_LICENSES.md`, naming correct, pivot set, validator clean, and viewed on the darkest and lightest room backgrounds.
