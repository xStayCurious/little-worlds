#!/usr/bin/env python3
"""Generates the gardening art: five plants (seed, packet, sprout, growing, mature, harvest) plus pots, beds, soil and a basket.

Run from the repo root:  python3 art-src/gardening/gen_art.py
Writes assets/core/gardening/{seeds,packets,plants,harvest,containers}/*.svg, art-src/gardening/geometry.json (size + pivot
per asset) and art-src/gardening/plants.json (the plant/stage manifest: one source of truth for art and gameplay data).
All stages of one plant share one canvas and one pivot (bottom centre, on the soil line), so swapping stages never shifts it.
Style: ART_GUIDE (flat, rounded, cocoa outlines, no text).
"""
import json, math, os, sys
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "shared"))
from svgkit import *

S = Sheet("gardening")
HERE = os.path.dirname(os.path.abspath(__file__))
PLANTS: dict = {}
SOIL, SOIL_D, SOIL_WET, SOIL_WET_D = "#9A6A48", "#8A5A3C", "#6B4530", "#5A3A29"
RED, ORANGE, STRAW, PETAL = "#E8534A", "#F59A3C", "#E8434F", "#FFFFFF"


def reg(plant, stage_key, name):
    PLANTS.setdefault(plant, {"stages": []})
    if stage_key == "stage":
        PLANTS[plant]["stages"].append(name)
    else:
        PLANTS[plant][stage_key] = name


def put(plant, kind, folder, name, w, h, px, py, body):
    S.put(folder, name, w, h, px, py, body)
    reg(plant, kind, name)


def seed_dot(x, y, rot=0, fill="#C98B5B", rx=9, ry=5.5):
    return f'<g transform="translate({x},{y}) rotate({rot})">{ell(0, 0, rx, ry, fill, 3)}{hl(-rx*0.5, -ry*0.5, rx*0.7, 2.5, 0.6)}</g>'


# ------------------------------------------------------------------ seeds and packets
def seeds_and_packets():
    spec = {  # plant: (seed fill, seed shape, packet band colour, icon painter)
        "daisy": ("#3A2A24", (6, 4), "#B5E6F7"), "sunflower": ("#5B3B2E", (11, 6.5), SUN), "carrot": ("#D9A96B", (6, 3.5), "#FFC48A"),
        "tomato": ("#F3DDA0", (8, 5.5), "#F7A097"), "strawberry": ("#F3DDA0", (4.5, 3), "#F7A0B0")}
    for plant, (fill, (rx, ry), band) in spec.items():
        pts = ((26, 40, -20), (44, 30, 25), (34, 22, 70), (52, 46, 5))
        body = ell(40, 52, 30, 7, COCOA, 0, op=0.12) + "".join(seed_dot(x, y, r, fill, rx, ry) for x, y, r in pts)
        put(plant, "seed", "seeds", f"seed_{plant}", 80, 64, 40, 58.5, body)
    # packet: a standing card with a coloured header band and the plant's picture, no text
    icons = {
        "daisy": lambda: flower(75, 118, 22, PETAL, SUN, 8, 3),
        "sunflower": lambda: flower(75, 118, 24, SUN, "#8A5A3C", 10, 3),
        "carrot": lambda: path("M75 90 q-6 -14 -14 -22 M75 90 q2 -16 6 -24 M75 90 q8 -10 18 -16", "none", 5, LEAF_D) + path("M58 92 Q75 90 92 92 L78 150 Q75 156 72 150 Z", ORANGE, 4),
        "tomato": lambda: circ(75, 122, 28, RED, 4) + path("M60 100 q15 -8 30 0 q-10 8 -15 4 q-5 4 -15 -4", LEAF, 3) + hl(60, 108, 16, 5, 0.6),
        "strawberry": lambda: path("M48 104 Q75 92 102 104 Q96 140 75 154 Q54 140 48 104 Z", STRAW, 4) + path("M56 100 q19 -12 38 0 l-8 8 l-11 -6 l-11 6 Z", LEAF, 3) + "".join(circ(x, y, 2.6, "#FFE9A8", 0) for x, y in ((64, 118), (82, 114), (74, 130), (90, 126), (66, 138), (80, 142))),
    }
    for plant, (_, _, band) in spec.items():
        body = [path("M12 12 L138 12 L138 192 L12 192 Z", "#FFF4E0", 5), rect(12, 12, 126, 44, band, 0, 5), path("M12 30 q16 -14 32 0 t32 0 t32 0 t26 0", "none", 4, "#FFFFFF"),
                ell(75, 124, 44, 40, "#FFFFFF", 0, op=0.55), icons[plant](), hl(24, 20, 40, 6, 0.7), rect(30, 176, 90, 6, "#E8DCC0", 3, 0)]
        put(plant, "packet", "packets", f"packet_{plant}", 150, 204, 75, 198.5, "\n".join(body))


# ------------------------------------------------------------------ plants
def daisy():
    w, h, cx, gy = 160, 240, 80, 234.5
    def head(r):
        return flower(cx, 64, r, PETAL, SUN, 10, 3)
    put("daisy", "stage", "plants", "daisy_sprout", w, h, cx, gy,
        stem(f"M{cx} {gy} Q{cx+3} {gy-30} {cx} {gy-48}", 7) + leaf(cx, gy - 40, 34, 11, -150) + leaf(cx, gy - 40, 34, 11, -30))
    put("daisy", "stage", "plants", "daisy_growing", w, h, cx, gy,
        stem(f"M{cx} {gy} Q{cx-8} {gy-80} {cx} {gy-130}", 8) + leaf(cx, gy - 30, 46, 14, -160) + leaf(cx, gy - 50, 46, 14, -20) + leaf(cx, gy - 90, 38, 12, -150)
        + circ(cx, gy - 138, 17, LEAF) + path(f"M{cx-12} {gy-148} q12 -14 24 0", "none", 3, "#FFFFFF", op=0.6))
    put("daisy", "stage", "plants", "daisy_mature", w, h, cx, gy,
        stem(f"M{cx} {gy} Q{cx-8} {gy-100} {cx} {gy-160}", 8) + leaf(cx, gy - 30, 50, 15, -160) + leaf(cx, gy - 52, 50, 15, -20) + leaf(cx, gy - 100, 40, 12, -155) + head(26).replace(f'cy="64"', 'cy="64"'))
    put("daisy", "harvest", "harvest", "harvest_daisy", 120, 190, 60, 184.5,
        stem("M60 184 Q62 130 60 80", 7) + leaf(60, 150, 36, 11, -155) + flower(60, 52, 26, PETAL, SUN, 10, 3))


def sunflower():
    w, h, cx, gy = 220, 340, 110, 334.5
    def big(cy, r):
        petals = "".join(circ(round(cx + math.cos(a * math.pi / 8) * r * 0.86, 1), round(cy + math.sin(a * math.pi / 8) * r * 0.86, 1), r * 0.3, SUN, 3) for a in range(16))
        return petals + circ(cx, cy, r * 0.6, "#8A5A3C", 4) + circ(cx - r * 0.15, cy - r * 0.15, r * 0.14, "#B07A52", 0)
    put("sunflower", "stage", "plants", "sunflower_sprout", w, h, cx, gy,
        stem(f"M{cx} {gy} Q{cx+4} {gy-36} {cx} {gy-56}", 8) + leaf(cx, gy - 48, 40, 13, -150) + leaf(cx, gy - 48, 40, 13, -30))
    put("sunflower", "stage", "plants", "sunflower_growing", w, h, cx, gy,
        stem(f"M{cx} {gy} Q{cx-6} {gy-110} {cx} {gy-190}", 11) + leaf(cx, gy - 40, 58, 18, -165) + leaf(cx, gy - 70, 58, 18, -15) + leaf(cx, gy - 130, 50, 16, -155)
        + circ(cx, gy - 200, 24, LEAF) + circ(cx, gy - 200, 24, LEAF, 0) + path(f"M{cx-14} {gy-212} q14 -12 28 0", "none", 3, "#FFFFFF", op=0.55))
    put("sunflower", "stage", "plants", "sunflower_mature", w, h, cx, gy,
        stem(f"M{cx} {gy} Q{cx-6} {gy-130} {cx} {gy-232}", 12) + leaf(cx, gy - 40, 60, 19, -165) + leaf(cx, gy - 80, 60, 19, -15) + leaf(cx, gy - 140, 52, 16, -155) + big(gy - 250, 58))
    put("sunflower", "harvest", "harvest", "harvest_sunflower", 150, 260, 75, 254.5,
        stem("M75 254 Q78 200 75 130", 10) + leaf(75, 210, 44, 14, -160) + "".join(circ(round(75 + math.cos(a * math.pi / 8) * 38, 1), round(70 + math.sin(a * math.pi / 8) * 38, 1), 12, SUN, 3) for a in range(16))
        + circ(75, 70, 26, "#8A5A3C", 4) + circ(68, 63, 5, "#B07A52", 0))


def carrot():
    w, h, cx, gy = 170, 180, 85, 174.5
    def fronds(n, ln):
        out = []
        for i, a in enumerate(range(-120, -59, 60 // max(n - 1, 1)) if n > 1 else [-90]):
            out.append(stem(f"M{cx} {gy-8} Q{cx+math.cos(math.radians(a))*ln*0.5} {gy-ln*0.55} {cx+math.cos(math.radians(a))*ln} {gy-ln*abs(math.sin(math.radians(a)))}", 5, LEAF))
            ex, ey = cx + math.cos(math.radians(a)) * ln, gy - ln * abs(math.sin(math.radians(a)))
            out.append(leaf(ex, ey, 22, 9, a - 25, LEAF) + leaf(ex, ey, 22, 9, a + 25, LEAF_D) + leaf(ex, ey, 24, 9, a, LEAF))
        return "".join(out)
    put("carrot", "stage", "plants", "carrot_sprout", w, h, cx, gy, fronds(2, 36))
    put("carrot", "stage", "plants", "carrot_growing", w, h, cx, gy, fronds(3, 68))
    put("carrot", "stage", "plants", "carrot_mature", w, h, cx, gy, fronds(5, 100) + path(f"M{cx-24} {gy} Q{cx-24} {gy-26} {cx} {gy-28} Q{cx+24} {gy-26} {cx+24} {gy} Z", ORANGE, 5) + hl(cx - 14, gy - 22, 14, 5, 0.6))
    put("carrot", "harvest", "harvest", "harvest_carrot", 120, 200, 60, 194.5,
        path("M60 50 Q60 20 40 6 M60 50 Q62 14 62 2 M60 50 Q70 26 90 14", "none", 6, LEAF_D) + path("M28 48 Q60 38 92 48 L72 186 Q60 198 48 186 Z", ORANGE, 5)
        + path("M40 78 q12 4 22 0 M50 112 q10 4 18 0 M54 146 q6 3 12 0", "none", 3.5, "#D57A22") + hl(38, 54, 18, 5, 0.6))


def tomato():
    w, h, cx, gy = 200, 300, 100, 294.5
    pole = rect(cx + 34, gy - 250, 10, 252, WOOD, 4, 4) + hl(cx + 36, gy - 244, 3, 200, 0.4)
    def tom(x, y, r, col):
        return circ(x, y, r, col, 4) + path(f"M{x-r*0.55} {y-r*0.7} q{r*0.55} {-r*0.45} {r*1.1} 0 q{-r*0.5} {r*0.3} {-r*0.55} {r*0.15} q{-r*0.05} {-r*0.1} {-r*0.55} {-r*0.15}", LEAF, 2.5) + hl(x - r * 0.5, y - r * 0.15, r * 0.5, 4, 0.55)
    put("tomato", "stage", "plants", "tomato_sprout", w, h, cx, gy,
        stem(f"M{cx} {gy} Q{cx+2} {gy-30} {cx} {gy-50}", 7) + leaf(cx, gy - 44, 36, 11, -155) + leaf(cx, gy - 44, 36, 11, -25) + leaf(cx, gy - 50, 18, 8, -90))
    put("tomato", "stage", "plants", "tomato_growing", w, h, cx, gy,
        pole + stem(f"M{cx} {gy} Q{cx+8} {gy-90} {cx+10} {gy-170}", 9) + leaf(cx + 2, gy - 40, 48, 16, -165) + leaf(cx + 4, gy - 80, 50, 16, -15) + leaf(cx + 8, gy - 120, 44, 14, -160)
        + leaf(cx + 10, gy - 160, 40, 13, -20) + flower(cx - 22, gy - 96, 8, SUN, "#FFFFFF", 5, 2.5) + tom(cx + 26, gy - 70, 14, "#9ADAB0"))
    put("tomato", "stage", "plants", "tomato_mature", w, h, cx, gy,
        pole + stem(f"M{cx} {gy} Q{cx+8} {gy-110} {cx+10} {gy-210}", 10) + leaf(cx - 6, gy - 50, 56, 17, -165) + leaf(cx + 4, gy - 120, 54, 17, -160) + leaf(cx + 10, gy - 190, 48, 15, -20)
        + leaf(cx + 6, gy - 150, 50, 16, -15) + tom(cx - 34, gy - 76, 24, RED) + tom(cx + 36, gy - 100, 22, RED) + tom(cx - 30, gy - 146, 20, RED) + tom(cx + 40, gy - 170, 17, "#F5C04A"))
    put("tomato", "harvest", "harvest", "harvest_tomato", 110, 110, 55, 104.5,
        circ(55, 60, 42, RED, 5) + path("M30 28 q25 -20 50 0 q-18 10 -25 6 q-7 4 -25 -6", LEAF, 3.5) + path("M55 24 L55 8", "none", 5, LEAF_D) + hl(30, 50, 22, 6, 0.6))


def strawberry():
    w, h, cx, gy = 200, 190, 100, 184.5
    def leaves(sc):
        return leaf(cx, gy - 4, 60 * sc, 20 * sc, -160, LEAF) + leaf(cx, gy - 4, 60 * sc, 20 * sc, -20, LEAF) + leaf(cx, gy - 4, 60 * sc, 20 * sc, -90, LEAF_D)
    def berry(x, y, s):
        pts = "".join(circ(x + dx * s, y + dy * s, 1.7 * s, "#FFE9A8", 0) for dx, dy in ((-7, -4), (5, -6), (-2, 5), (8, 4), (-9, 8), (2, 14)))
        return path(f"M{x-14*s} {y-8*s} Q{x} {y-18*s} {x+14*s} {y-8*s} Q{x+10*s} {y+16*s} {x} {y+22*s} Q{x-10*s} {y+16*s} {x-14*s} {y-8*s} Z", STRAW, 4) + \
               path(f"M{x-11*s} {y-9*s} q{11*s} {-9*s} {22*s} 0 l{-5*s} {5*s} l{-6*s} {-3*s} l{-6*s} {3*s} Z", LEAF, 3) + pts
    put("strawberry", "stage", "plants", "strawberry_sprout", w, h, cx, gy, leaves(0.55))
    put("strawberry", "stage", "plants", "strawberry_growing", w, h, cx, gy,
        leaves(1.0) + stem(f"M{cx+10} {gy-10} Q{cx+34} {gy-50} {cx+40} {gy-74}", 4) + flower(cx + 42, gy - 80, 11, PETAL, SUN, 5, 3))
    put("strawberry", "stage", "plants", "strawberry_mature", w, h, cx, gy,
        leaves(1.15) + stem(f"M{cx-10} {gy-10} Q{cx-44} {gy-30} {cx-52} {gy-34}", 4) + stem(f"M{cx+10} {gy-10} Q{cx+40} {gy-40} {cx+50} {gy-48}", 4)
        + berry(cx - 52, gy - 22, 1.1) + berry(cx + 50, gy - 36, 1.1) + berry(cx + 6, gy - 30, 1.2))
    put("strawberry", "harvest", "harvest", "harvest_strawberry", 100, 110, 50, 104.5, berry(50, 58, 2.1))


# ------------------------------------------------------------------ pots, beds, soil, basket
def pot(wet):
    w, h = 150, 160   # pivot (75, 154.5): bottom of the pot. The soil line is at y=44 (documented in plants.json)
    soil, soil_d = (SOIL_WET, SOIL_WET_D) if wet else (SOIL, SOIL_D)
    b = [path("M24 62 L126 62 L112 152 L38 152 Z", "#E0875F"), rect(14, 40, 122, 28, "#EC9A74", 10), ell(75, 44, 56, 10, soil, 4), ell(75, 46, 40, 5, soil_d, 0),
         hl(30, 74, 34, 6, 0.55), path("M36 100 L114 100", "none", 3, "#C96F4A")]
    if wet:
        b += [circ(52, 42, 3.5, "#BFE3F7", 0), circ(88, 46, 3, "#BFE3F7", 0), circ(70, 40, 3, "#BFE3F7", 0)]
    S.put("containers", "plant_pot_wet" if wet else "plant_pot", w, h, 75, 154.5, "\n".join(b))


def bed(wet):
    w, h = 440, 150   # pivot (220, 144.5): bottom edge of the frame. The soil top surface is at y=20
    soil, soil_d = (SOIL_WET, SOIL_WET_D) if wet else (SOIL, SOIL_D)
    b = [rect(10, 40, 420, 100, WOOD, 14), rect(10, 40, 420, 28, "#D9A070", 10), hl(28, 46, 160, 6, 0.55),
         rect(30, 86, 380, 11, WOOD_D, 5, 4), rect(30, 112, 380, 11, WOOD_D, 5, 4),
         rect(22, 14, 396, 40, soil, 14), rect(36, 24, 368, 22, soil_d, 10, 0)]
    for x in (70, 150, 230, 310, 380):
        b.append(circ(x, 32, 3.2, soil_d if not wet else "#7A5440", 0))
    if wet:
        b += [circ(110, 28, 3.5, "#BFE3F7", 0), circ(200, 36, 3, "#BFE3F7", 0), circ(290, 26, 3.5, "#BFE3F7", 0), circ(360, 34, 3, "#BFE3F7", 0)]
    S.put("containers", "garden_bed_wet" if wet else "garden_bed", w, h, 220, 144.5, "\n".join(b))


def soil_patch(wet):
    w, h = 170, 56   # a loose mound of soil for planting directly into the ground; pivot (85, 50.5) on the ground line
    soil, soil_d = (SOIL_WET, SOIL_WET_D) if wet else (SOIL, SOIL_D)
    b = [path("M8 48 Q10 14 48 10 Q85 2 124 10 Q160 16 162 48 Z", soil, 5), ell(85, 24, 50, 8, soil_d, 0, op=0.8), hl(34, 16, 40, 5, 0.3)]
    if wet:
        b += [circ(50, 30, 3.2, "#BFE3F7", 0), circ(110, 26, 3, "#BFE3F7", 0)]
    S.put("containers", "soil_patch_wet" if wet else "soil_patch", w, h, 85, 50.5, "\n".join(b))


def basket():
    w, h = 240, 190   # pivot (120, 184.5); a wicker harvest basket with a handle
    b = [path("M40 70 Q120 -30 200 70", "none", 12, WOOD_D), path("M40 70 Q120 -30 200 70", "none", 5, COCOA),
         path("M20 82 L220 82 L196 180 Q120 192 44 180 Z", "#E3B77A"), rect(12, 72, 216, 24, "#EFC98F", 10)]
    for x in range(36, 210, 36):
        b.append(path(f"M{x} 100 L{x-6} 176", "none", 4, "#B98A4E"))
    for y in (118, 144, 168):
        inset = (y - 82) * 24 / 98 + 6   # the sides taper, so the weave stops just inside them
        b.append(path(f"M{20 + inset} {y} Q120 {y+8} {220 - inset} {y}", "none", 4, "#B98A4E"))
    b.append(hl(34, 78, 70, 6, 0.55))
    S.put("containers", "harvest_basket", w, h, 120, 184.5, "\n".join(b))


if __name__ == "__main__":
    seeds_and_packets(); daisy(); sunflower(); carrot(); tomato(); strawberry()
    pot(False); pot(True); bed(False); bed(True); soil_patch(False); soil_patch(True); basket()
    S.save(os.path.join(HERE, "geometry.json"))
    for plant, data in PLANTS.items():
        geo = S.geo[data["stages"][0]]
        data["canvas"], data["pivot"] = [geo[1], geo[2]], [geo[3], geo[4]]
    json.dump({"note": "Generated by gen_art.py. Stage order is growth order; all stages share canvas and pivot.", "plants": PLANTS,
               "soil_line": {"plant_pot": 44, "garden_bed": 20}}, open(os.path.join(HERE, "plants.json"), "w"), indent=1)
    print("wrote", len(S.geo), "svgs")
