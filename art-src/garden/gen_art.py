#!/usr/bin/env python3
"""Generates the Garden art (background and props). Deterministic, no dependencies.

Run from the repo root:  python3 art-src/garden/gen_art.py
Writes assets/core/garden/{rooms,furniture,toys,plants}/*.svg and art-src/garden/geometry.json (size + pivot per asset),
which gen_content.py reads, so art and defs cannot drift. Pivots are on the outer edge of the outline (bottom centre),
so a resting object touches its surface exactly. Same style as the bedroom: flat, rounded, cocoa outlines.
"""
import math, os, sys
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "shared"))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from svgkit import *

S = Sheet("garden")
HERE = os.path.dirname(os.path.abspath(__file__))
FLOOR = 1060


# ------------------------------------------------------------------ furniture
def bench():
    w, h = 400, 240   # pivot (200, 234.5); seat top outer edge at y=104.5
    b = [rect(30, 20, 340, 28, WOOD_L, 10), rect(30, 56, 340, 28, WOOD_L, 10),            # back slats
         rect(46, 20, 22, 150, WOOD_D, 8), rect(332, 20, 22, 150, WOOD_D, 8),             # back posts
         rect(14, 106, 372, 34, WOOD, 12), hl(30, 112, 150, 6),                           # seat
         rect(40, 138, 26, 94, WOOD_D, 8), rect(334, 138, 26, 94, WOOD_D, 8)]            # legs
    S.put("furniture", "bench", w, h, 200, 234.5, "\n".join(b))


def picnic_table():
    w, h = 480, 300   # pivot (240, 294.5); tabletop outer edge at y=64.5
    b = [rect(30, 190, 420, 24, WOOD_L, 10),                                              # near bench
         rect(60, 210, 26, 82, WOOD_D, 8), rect(394, 210, 26, 82, WOOD_D, 8),
         path("M110 70 L70 290 M370 70 L410 290", "none", 14, WOOD_D), path("M110 70 L70 290 M370 70 L410 290", "none", 5, COCOA),
         rect(8, 64, 464, 40, WOOD, 14), rect(8, 64, 464, 14, "#E3B58A", 8, 0), hl(30, 70, 180, 6),
         rect(120, 150, 240, 20, WOOD_D, 8),
         path("M60 100 q180 24 360 0", "none", 3, WOOD_D)]
    S.put("furniture", "picnic_table", w, h, 240, 294.5, "\n".join(b))


def planter_box():
    w, h = 380, 170   # pivot (190, 162.5); soil/top outer edge at y=26.5
    b = [rect(10, 36, 360, 124, WOOD, 14), rect(10, 36, 360, 34, WOOD_L, 12), hl(26, 42, 130, 6),
         rect(30, 90, 320, 12, WOOD_D, 5, 4), rect(30, 122, 320, 12, WOOD_D, 5, 4),
         rect(18, 24, 344, 22, "#8A5A3C", 10),                                           # soil
         path("M54 26 q4 -14 10 0 M170 26 q4 -16 10 0 M290 26 q4 -14 10 0", "none", 4, LEAF_D)]
    S.put("furniture", "planter_box", w, h, 190, 162.5, "\n".join(b))


def bird_bath(on):
    w, h = 190, 300   # pivot (95, 294.5); basin rim outer top edge at y=96.5 -> not a surface, decor + toggle
    # Moving water is drawn at runtime by FountainWater (C13); the on texture only brightens and ripples the basin.
    b = [path("M30 292 L160 292 Q150 250 118 236 L72 236 Q40 250 30 292 Z", STONE), rect(78, 150, 34, 96, "#EDE1CE", 10),
         path("M10 100 Q10 150 95 154 Q180 150 180 100 Z", STONE), ell(95, 100, 85, 16, "#EDE1CE"),
         ell(95, 102, 70, 10, "#A8DAF5" if on else "#8FCDF0", 3)]
    if on:
        b += [ell(95, 102, 44, 6, "none", 2.5, "#E3F3FC"), ell(95, 102, 20, 3, "none", 2.5, "#FFFFFF")]
    b += [hl(40, 106, 60, 5, 0.6), hl(48, 262, 50, 5, 0.5)]
    S.put("furniture", "bird_bath_" + ("on" if on else "off"), w, h, 95, 294.5, "\n".join(b))


def lantern(on):
    w, h = 120, 340   # pivot (60, 334.5); a garden post lantern
    glow = SUN if on else "#F5E9C8"
    b = []
    if on:
        b += [circ(60, 80, 56, SUN, 0, op=0.22), circ(60, 80, 40, SUN, 0, op=0.25)]
    b += [rect(52, 130, 16, 190, WOOD_D, 7), rect(24, 318, 72, 16, WOOD, 8),
          path("M30 40 L90 40 L98 124 L22 124 Z", glow), path("M24 40 L60 10 L96 40 Z", CORAL),
          rect(40, 124, 40, 12, WOOD_D, 5), path("M60 46 L60 120", "none", 4, COCOA), path("M30 82 L90 82", "none", 4, COCOA),
          hl(34, 52, 12, 5, 0.7)]
    S.put("furniture", "garden_lantern_" + ("on" if on else "off"), w, h, 60, 334.5, "\n".join(b))


# ------------------------------------------------------------------ toys and pickups
def watering_can():
    w, h = 170, 130   # pivot (85, 122.5)
    b = [path("M112 84 L150 22 L166 32 L122 108 Z", MINT, 4), rect(10, 50, 110, 70, MINT, 18), rect(10, 50, 110, 16, "#B5E6CF", 10, 0),
         path("M20 52 Q60 8 100 52", "none", 8, WOOD_D), path("M20 52 Q60 8 100 52", "none", 3, COCOA), hl(24, 72, 40, 6, 0.6)]
    S.put("toys", "watering_can", w, h, 78, 122.5, "\n".join(b))


def bucket():
    w, h = 130, 130   # pivot (65, 122.5); toy-bucket container
    b = [path("M18 42 L112 42 L102 120 L28 120 Z", SKY), ell(65, 42, 47, 10, "#B8DEF6"), ell(65, 44, 38, 6, "#4FA0D6", 3),
         path("M18 42 Q65 -22 112 42", "none", 7, WOOD_D), path("M18 42 Q65 -22 112 42", "none", 3, COCOA),
         rect(22, 70, 86, 12, SUN, 0, 3), hl(28, 50, 24, 5, 0.6)]
    S.put("toys", "bucket", w, h, 65, 122.5, "\n".join(b))


def flower_pot(name, petal, centre):
    w, h = 100, 140   # pivot (50, 132.5)
    b = [path("M50 74 L50 40", "none", 5, LEAF_D), path("M50 66 q-24 -6 -26 -24 q22 2 26 24", LEAF, 3), path("M50 58 q22 -4 26 -22 q-20 0 -26 22", LEAF, 3),
         flower(50, 30, 15, petal, centre),
         path("M16 72 L84 72 L74 130 L26 130 Z", "#E0875F"), rect(10, 66, 80, 16, "#EC9A74", 6), hl(22, 70, 30, 5, 0.6)]
    S.put("toys", name, w, h, 50, 132.5, "\n".join(b))


def gnome():
    w, h = 110, 170   # pivot (55, 162.5)
    b = [path("M55 6 Q82 40 90 78 L20 78 Q30 40 55 6 Z", CORAL), circ(55, 7, 6, "#FFFFFF", 3),
         ell(55, 100, 30, 26, "#FFD8B8"), ell(55, 80, 36, 8, CORAL, 4),
         path("M24 104 Q55 168 86 104 Q55 118 24 104 Z", "#FFFFFF", 4), circ(55, 92, 6, "#F5A89A", 3, "#5B3B2E"),
         ell(42, 88, 3.5, 3.5, COCOA, 0), ell(68, 88, 3.5, 3.5, COCOA, 0),
         rect(30, 118, 50, 42, SKY, 14), rect(28, 150, 22, 12, WOOD_D, 5), rect(60, 150, 22, 12, WOOD_D, 5)]
    S.put("toys", "gnome", w, h, 55, 162.5, "\n".join(b))


def wheelbarrow():
    w, h = 290, 170   # pivot (145, 164.5); container
    # T28: the open tub shows a darker back wall above the rim, and the tub face is also written alone as
    # wheelbarrow_front.svg (same canvas and pivot). Draw: wheelbarrow, previews centred on the rim (C13 y = -107), front.
    back = [path("M46 56 Q60 40 134 40 Q208 40 222 56 Z", "#E0A63A", 4)]
    front = [path("M40 56 L228 56 L204 112 L68 112 Z", SUN), path("M40 56 L228 56", "none", 8, "#F0B93A"),
             path("M50 70 L220 70", "none", 4, "#F0B93A"), hl(56, 62, 90, 5, 0.7)]
    b = [path("M200 60 L270 40 L276 52 L210 80", WOOD_D, 5)] + back + front + \
        [path("M120 112 L160 148 M170 112 L186 148", "none", 7, WOOD_D), circ(92, 134, 28, "#5B3B2E", 4), circ(92, 134, 12, STONE, 3)]
    S.put("toys", "wheelbarrow", w, h, 150, 164.5, "\n".join(b))
    S.put("toys", "wheelbarrow_front", w, h, 150, 164.5, "\n".join(front))


def apple():
    w, h = 72, 72     # pivot (36, 66); also drawn at 56 x 56 on the tree branches (C13)
    b = [path("M36 25 C26 15 9 20 9 40 C9 55 20 63.5 29 63.5 C32 63.5 34 62 36 62 C38 62 40 63.5 43 63.5 "
              "C52 63.5 63 55 63 40 C63 20 46 15 36 25 Z", CORAL),
         path("M50 30 C58 36 58 50 50 57 C55 49 55 38 50 30 Z", "#D9604F", 0),
         path("M36 26 Q36 16 40 9", "none", 5, WOOD_D),
         path("M40 15 C44 6 55 6 59 10 C55 17 45 19 40 15 Z", LEAF, 3.5), path("M42 14 Q50 11 56 11", "none", 2, LEAF_D),
         hl(18, 33, 12, 6, 0.7), circ(21, 45, 2.5, "#FFFFFF", 0, op=0.5)]
    S.put("toys", "apple", w, h, 36, 66, "\n".join(b))


def pet_bowl(name, fill, content):
    w, h = 110, 56    # pivot (55, 51.5)
    b = [path("M10 20 L100 20 Q96 50 80 50 L30 50 Q14 50 10 20 Z", fill), ell(55, 20, 45, 9, "#FFF4E0"), ell(55, 21, 36, 6, content, 3),
         hl(22, 30, 24, 5, 0.55)]
    S.put("toys", name, w, h, 55, 51.5, "\n".join(b))


# ------------------------------------------------------------------ plants (non-interactive scenery in front of the fence)
def sunflowers():
    w, h = 280, 400   # pivot (140, 394)
    b = []
    for x, y, r in ((70, 120, 46), (190, 190, 40), (130, 70, 38)):
        b.append(path(f"M{x} {y+r} Q{x+6} 300 {140 + (x-140)//4} 392", "none", 9, LEAF_D))
        b.append(path(f"M{x} {y+r+70} q-30 -10 -38 -34 q30 4 38 34", LEAF, 4))
        b.append(path(f"M{x} {y+r+110} q30 -10 38 -34 q-30 4 -38 34", LEAF, 4))
        petals = "".join(circ(round(x + math.cos(a * math.pi / 6) * r * 0.85, 1), round(y + math.sin(a * math.pi / 6) * r * 0.85, 1), r * 0.3, SUN, 3) for a in range(12))
        b.append(petals + circ(x, y, r * 0.58, "#8A5A3C", 4) + circ(x - r * 0.15, y - r * 0.15, r * 0.14, "#B07A52", 0))
    S.put("plants", "sunflowers", w, h, 140, 394.5, "\n".join(b))


def ball():
    w, h = 96, 96   # pivot (48, 90.5)
    S.put("toys", "garden_ball", w, h, 48, 90.5, "\n".join([
        circ(48, 48, 42, SKY), path("M48 6 Q18 48 48 90 Q78 48 48 6 Z", SUN), path("M48 6 Q18 48 48 90 M48 6 Q78 48 48 90", "none", 4, COCOA),
        path("M8 40 Q48 56 88 40", "none", 4, COCOA), hl(22, 20, 22, 6, 0.8)]))


BASE = 900   # house base and fence foot; see layout.py


# ------------------------------------------------------------------ gardening (C11): plot stages, seed packets, harvest
# Every plot stage shares one canvas and pivot so the touch area covers soil and the tallest mature plant.
PLOT_W, PLOT_H, PLOT_PX, PLOT_PY = 200, 250, 100, 244.5
CARROT, CARROT_D, TOMATO, TOMATO_D, SOIL, SOIL_D = "#F6A04D", "#E58A2F", "#EF5B4B", "#D44636", "#8A5A3C", "#6E4631"
CROPS = {"carrot": CARROT, "tomato": TOMATO, "sunflower": SUN}


def _soil():
    return [ell(100, 214, 88, 28, SOIL), ell(100, 206, 70, 16, SOIL_D, 0), path("M42 214 q22 8 40 0 M118 214 q22 8 40 0", "none", 4, SOIL_D),
            hl(52, 200, 36, 5, 0.35)]


def _stake(col):
    """A little marker stake with a mini packet in the crop colour (no text)."""
    return path("M150 214 L150 150", "none", 6, WOOD_D) + rect(134, 120, 32, 40, CREAM, 6, 4) + rect(134, 120, 32, 14, col, 6, 4) + circ(150, 148, 6, col, 2.5)


def _crop_art(crop, stage):
    col = CROPS[crop]
    b = _soil()
    if stage == "empty":
        b += [circ(70, 208, 5, SOIL_D, 0), circ(130, 210, 5, SOIL_D, 0), circ(100, 220, 5, SOIL_D, 0), path("M60 196 q40 -14 80 0", "none", 4, "#A87450")]
    elif stage == "planted":
        b += [circ(86, 204, 6, "#F2D9A8", 3), circ(112, 208, 6, "#F2D9A8", 3), circ(98, 196, 6, "#F2D9A8", 3), _stake(col)]
    elif stage == "sprout":
        if crop == "carrot":
            b += [path("M100 204 q-6 -34 -26 -52 M100 204 q0 -44 0 -64 M100 204 q6 -34 26 -52", "none", 6, LEAF_D),
                  path("M74 152 q-14 -8 -10 -22 q16 4 10 22 M100 140 q-10 -12 0 -26 q10 14 0 26 M126 152 q14 -8 10 -22 q-16 4 -10 22", LEAF, 3.5)]
        elif crop == "tomato":
            b += [path("M100 204 L100 150", "none", 7, LEAF_D), path("M100 160 q-36 -4 -42 -34 q36 -4 42 34", LEAF, 4), path("M100 160 q36 -4 42 -34 q-36 -4 -42 34", LEAF, 4),
                  path("M100 150 q-8 -20 0 -34 q10 14 0 34", "#9ADAB0", 3)]
        else:
            b += [path("M100 204 L100 140", "none", 8, LEAF_D), path("M100 168 q-48 -4 -52 -42 q44 0 52 42", LEAF, 4), path("M100 150 q48 -4 52 -42 q-44 0 -52 42", LEAF, 4),
                  circ(100, 130, 10, SUN, 3)]
        b.append(_stake(col))
    else:  # mature
        if crop == "carrot":
            b += [path("M100 204 q-20 -70 -62 -100 M100 204 q-8 -90 -24 -146 M100 204 q4 -100 4 -150 M100 204 q14 -90 36 -140 M100 204 q22 -64 62 -96", "none", 6, LEAF_D)]
            for x, y in ((38, 104), (76, 58), (104, 54), (136, 64), (162, 108)):
                b.append(path(f"M{x} {y+8} q-18 -14 -8 -34 q14 6 8 34 M{x} {y+8} q18 -14 8 -34 q-14 6 -8 34", LEAF, 3.5))
            b.append(path("M70 202 q30 -26 60 0 q-30 -34 -60 0 Z", CARROT, 4) + path("M78 198 q22 -14 44 0", "none", 4, CARROT_D) + hl(80, 192, 20, 5, 0.6))
            b.append(path("M86 190 q14 -16 28 0 q-14 -10 -28 0 Z", CARROT, 3))
        elif crop == "tomato":
            b += [path("M100 210 L100 40", "none", 8, WOOD_D), path("M100 210 L100 40", "none", 3, COCOA),
                  path("M100 150 q-70 -10 -78 -60 q66 -6 78 60", LEAF, 4), path("M100 110 q70 -10 78 -60 q-66 -6 -78 60", LEAF, 4), path("M100 70 q-40 -6 -44 -40 q40 0 44 40", LEAF, 4)]
            for x, y, r in ((60, 160, 24), (140, 150, 26), (96, 116, 22), (126, 84, 20), (68, 100, 18)):
                b.append(circ(x, y, r, TOMATO, 4) + hl(x - r * 0.5, y - r * 0.55, r * 0.5, 5, 0.7) + path(f"M{x-8} {y-r+2} l8 -8 l8 8 l-8 4 z", LEAF_D, 2.5))
        else:
            b += [path("M100 210 L100 70", "none", 11, LEAF_D), path("M100 190 q-56 -10 -64 -52 q50 0 64 52", LEAF, 4), path("M100 160 q58 -10 66 -52 q-52 0 -66 52", LEAF, 4)]
            for a in range(12):
                ang = a * math.pi / 6
                b.append(ell(round(100 + math.cos(ang) * 50, 1), round(60 + math.sin(ang) * 50, 1), 20, 13, SUN, 3.5).replace("<ellipse", f'<ellipse transform="rotate({a*30} {round(100 + math.cos(ang) * 50, 1)} {round(60 + math.sin(ang) * 50, 1)})"'))
            b += [circ(100, 60, 34, SOIL, 4.5), circ(100, 60, 20, "#B07A52", 0), circ(88, 50, 6, "#CFA07A", 0), circ(112, 70, 5, "#6E4631", 0)]
    return "\n".join(x for x in b if x)


def plot_art():
    for crop in CROPS:
        for stage in ("planted", "sprout", "mature"):
            S.put("crops", f"plot_{crop}_{stage}", PLOT_W, PLOT_H, PLOT_PX, PLOT_PY, _crop_art(crop, stage))
    S.put("crops", "plot_empty", PLOT_W, PLOT_H, PLOT_PX, PLOT_PY, _crop_art("carrot", "empty"))


def seed_packet(crop):
    w, h = 110, 154   # pivot (55, 146.5)
    col = CROPS[crop]
    pic = {"carrot": path("M30 80 q25 -22 50 0 q-25 38 -50 0 Z", CARROT) + path("M44 70 q-6 -16 -16 -12 M55 66 q0 -20 0 -24 M66 70 q6 -16 16 -12", "none", 5, LEAF_D),
           "tomato": circ(55, 82, 26, TOMATO) + path("M44 62 l11 -9 l11 9 l-11 5 z", LEAF_D, 3) + hl(40, 70, 14, 5, 0.7),
           "sunflower": "".join(circ(round(55 + math.cos(a * math.pi / 4) * 24, 1), round(82 + math.sin(a * math.pi / 4) * 24, 1), 11, SUN, 3) for a in range(8)) + circ(55, 82, 15, SOIL, 3.5)}[crop]
    b = [path("M10 144 L10 20 L100 20 L100 144 Z", CREAM, 5), path("M10 20 l11 -12 l11 12 l11 -12 l11 12 l11 -12 l11 12 l11 -12 l11 12 Z", "#F2E2BE", 4),
         rect(10, 108, 90, 36, col, 0, 5), path("M10 20 L100 20", "none", 5), pic,
         circ(30, 126, 4, CREAM, 0) + circ(55, 130, 4, CREAM, 0) + circ(80, 126, 4, CREAM, 0), hl(18, 28, 30, 5, 0.8)]
    S.put("crops", f"{crop}_seed_packet", w, h, 55, 146.5, "\n".join(b))


def harvest(crop):
    if crop == "carrot":   # lies on its side, leafy top to the left
        w, h = 160, 84
        b = [path("M52 40 q-18 -22 -40 -22 M52 44 q-26 0 -42 8 M52 48 q-18 18 -40 20", "none", 6, LEAF_D), circ(14, 20, 8, LEAF, 3), circ(12, 54, 8, LEAF, 3), circ(14, 68, 8, LEAF, 3),
             path("M48 28 Q120 20 152 44 Q120 68 48 62 Q36 46 48 28 Z", CARROT), path("M70 38 q14 -4 26 0 M96 52 q14 -4 26 0", "none", 4, CARROT_D), hl(62, 32, 40, 5, 0.6)]
        S.put("crops", "harvest_carrot", w, h, 80, 66, "\n".join(b))
    elif crop == "tomato":
        w, h = 100, 100
        b = [circ(50, 56, 40, TOMATO), hl(26, 36, 24, 6, 0.7), path("M30 24 l12 -4 l8 -10 l8 10 l12 4 l-10 8 l4 10 l-14 -4 l-14 4 l4 -10 z", LEAF, 3.5), path("M50 12 q4 -6 8 -6", "none", 4, LEAF_D)]
        S.put("crops", "harvest_tomato", w, h, 50, 98.5, "\n".join(b))
    else:
        w, h = 140, 158
        b = [path("M70 104 L70 144", "none", 12, LEAF_D), path("M70 128 q-34 -2 -48 -22 q32 -4 48 22", LEAF, 3.5)]
        for a in range(10):
            ang = a * math.pi / 5
            cx, cy = round(70 + math.cos(ang) * 40, 1), round(66 + math.sin(ang) * 40, 1)
            b.append(ell(cx, cy, 18, 12, SUN, 3.5).replace("<ellipse", f'<ellipse transform="rotate({a*36} {cx} {cy})"'))
        b += [circ(70, 66, 28, SOIL, 4), circ(70, 66, 16, "#B07A52", 0), circ(60, 58, 5, "#CFA07A", 0)]
        S.put("crops", "harvest_sunflower", w, h, 70, 150.5, "\n".join(b))


# ------------------------------------------------------------------ main
if __name__ == "__main__":
    for c in CROPS:
        seed_packet(c); harvest(c)
    plot_art()
    bench(); picnic_table(); planter_box(); bird_bath(False); bird_bath(True); lantern(False); lantern(True)
    watering_can(); bucket(); ball(); flower_pot("pot_red", CORAL, SUN); flower_pot("pot_yellow", SUN, CORAL); gnome(); wheelbarrow(); apple()
    pet_bowl("bowl_food", CORAL, "#C98B5B"); pet_bowl("bowl_water", SKY, "#8FCDF0")
    sunflowers()
    import gen_room; gen_room.build(S.geo)
    S.save(os.path.join(HERE, "geometry.json"))
    print("wrote", len(S.geo), "svgs")
