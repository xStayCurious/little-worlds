#!/usr/bin/env python3
"""Generates the Garden art (background and props). Deterministic, no dependencies.

Run from the repo root:  python3 art-src/garden/gen_art.py
Writes assets/core/garden/{rooms,furniture,toys,plants}/*.svg and art-src/garden/geometry.json (size + pivot per asset),
which gen_content.py reads, so art and defs cannot drift. Pivots are on the outer edge of the outline (bottom centre),
so a resting object touches its surface exactly. Same style as the bedroom: flat, rounded, cocoa outlines.
"""
import math, os, sys
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "shared"))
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
    b = []
    if on:   # fountain: three soft arcs of water
        b += [path("M95 96 q-4 -52 -34 -62", "none", 9, "#BFE3F7"), path("M95 96 q4 -60 0 -78", "none", 9, "#BFE3F7"),
              path("M95 96 q4 -52 34 -62", "none", 9, "#BFE3F7"), circ(61, 36, 6, "#E3F3FC", 0), circ(95, 16, 6, "#E3F3FC", 0), circ(129, 36, 6, "#E3F3FC", 0)]
    b += [path("M30 292 L160 292 Q150 250 118 236 L72 236 Q40 250 30 292 Z", STONE), rect(78, 150, 34, 96, "#EDE1CE", 10),
          path("M10 100 Q10 150 95 154 Q180 150 180 100 Z", STONE), ell(95, 100, 85, 16, "#EDE1CE"),
          ell(95, 102, 70, 10, "#8FCDF0", 3), hl(40, 106, 60, 5, 0.6), hl(48, 262, 50, 5, 0.5)]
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
    b = [path("M200 60 L270 40 L276 52 L210 80", WOOD_D, 5), path("M40 56 L228 56 L204 112 L68 112 Z", SUN), path("M40 56 L228 56", "none", 8, "#F0B93A"),
         path("M50 70 L220 70", "none", 4, "#F0B93A"), hl(56, 62, 90, 5, 0.7),
         path("M120 112 L160 148 M170 112 L186 148", "none", 7, WOOD_D), circ(92, 134, 28, "#5B3B2E", 4), circ(92, 134, 12, STONE, 3)]
    S.put("toys", "wheelbarrow", w, h, 150, 164.5, "\n".join(b))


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


# ------------------------------------------------------------------ background 2560 x 1440 (bleed top and bottom)
# Camera shows 1920x1080 of it; the centre safe band is x 320..2240, y 180..1260. The ground line (floor_y) is 1060; the
# fence foot and house base are at 900, so objects stand on the lawn in front of them. The left exit pad Rect2(35, 575, 180, 180)
# is the upper half of the door home and stays free of other art.
BASE = 900


def ball():
    w, h = 96, 96   # pivot (48, 90.5)
    S.put("toys", "garden_ball", w, h, 48, 90.5, "\n".join([
        circ(48, 48, 42, SKY), path("M48 6 Q18 48 48 90 Q78 48 48 6 Z", SUN), path("M48 6 Q18 48 48 90 M48 6 Q78 48 48 90", "none", 4, COCOA),
        path("M8 40 Q48 56 88 40", "none", 4, COCOA), hl(22, 20, 22, 6, 0.8)]))


def background():
    W_, H_ = 2560, 1440
    b = ['<defs><linearGradient id="sky" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#BFE3F7"/><stop offset="1" stop-color="#FFF4E0"/></linearGradient></defs>',
         f'<rect width="{W_}" height="{BASE}" fill="url(#sky)"/>']
    b.append(circ(1960, 210, 90, "#FFF1B8", 0, op=0.95) + circ(1960, 210, 128, "#FFF1B8", 0, op=0.3))
    for cx, cy, s in ((620, 200, 1.0), (1180, 120, 0.8), (1500, 330, 0.9), (2300, 420, 0.7)):
        b.append(f'<g transform="translate({cx},{cy}) scale({s})" fill="#FFFFFF" fill-opacity="0.9">' +
                 '<ellipse cx="0" cy="0" rx="120" ry="34"/><circle cx="-40" cy="-22" r="36"/><circle cx="20" cy="-34" r="44"/><circle cx="70" cy="-10" r="30"/></g>')
    b.append(path("M0 640 Q300 540 640 630 T1300 620 T1960 640 T2560 590 L2560 920 L0 920 Z", "#D5EBC9", 0))
    b.append(path("M0 740 Q420 660 860 740 T1700 730 T2560 720 L2560 920 L0 920 Z", "#C3E6B5", 0))
    for x, y, r in ((620, 660, 44), (760, 690, 34), (1420, 664, 40), (1860, 690, 36), (2040, 664, 46)):
        b.append(circ(x, y, r, "#A8D9A0", 0) + rect(x - 5, y + r - 6, 10, 40, "#B9C99A", 0, 0))
    # house wall (left): the door is the way home
    b.append(rect(-20, 170, 560, BASE - 170, "#FFD9BF", 0, 0) + rect(-20, 170, 560, 30, "#F2B79B", 0, 0))
    for y in range(240, BASE, 70):
        b.append(f'<rect x="-20" y="{y}" width="560" height="4" fill="#F2B79B" fill-opacity="0.6"/>')
    b.append(path(f"M-20 170 L540 170 L540 130 L-20 130 Z", CORAL, 5))
    b.append(rect(540, 170, 18, BASE - 170, "#E8A98B", 0, 0))
    b.append(rect(28, 520, 194, 392, "#F5E6C8", 12, 7, WOOD) + rect(48, 540, 154, 372, CORAL, 10, 5) +
             rect(66, 560, 118, 160, "#F4A090", 8, 3) + rect(66, 740, 118, 150, "#F4A090", 8, 3) + circ(180, 700, 11, SUN, 4) + hl(74, 572, 56, 6, 0.5))
    b.append(rect(300, 470, 170, 200, "#BFE3F7", 12, 6, WOOD) + path("M385 470 L385 670 M300 570 L470 570", "none", 6, WOOD) +
             rect(290, 670, 190, 20, WOOD_L, 8, 5) + path("M300 470 q30 90 0 200 L314 670 L314 480 Z", CORAL, 3) + path("M470 470 q-30 90 0 200 L456 670 L456 480 Z", CORAL, 3))
    b.append(rect(14, BASE - 26, 230, 26, STONE, 8, 5) + rect(-6, BASE - 6, 270, 22, "#D4C4AC", 8, 5))
    # back fence with flowers (rails run the whole width)
    for x in range(580, W_ + 60, 74):
        b.append(path(f"M{x} {BASE} L{x} 740 Q{x+34} 706 {x+68} 740 L{x+68} {BASE} Z", CREAM, 4))
    b.append(rect(560, 780, 2040, 14, "#F2E2BE", 0, 4) + rect(560, 850, 2040, 14, "#F2E2BE", 0, 4))
    for x, c in ((640, CORAL), (700, SUN), (790, LAV), (900, SKY), (1010, CORAL), (1150, SUN), (1240, LAV), (1360, SKY), (1500, CORAL),
                 (1590, SUN), (1720, LAV), (1850, CORAL), (1960, SUN), (2100, SKY), (2210, CORAL), (2320, LAV), (2450, SUN)):
        y = BASE - 22 - (x * 7 % 30)
        b.append(path(f"M{x} {BASE+6} L{x} {y+14}", "none", 4, LEAF_D) + flower(x, y, 13, c, CREAM, 5, 2.5) + path(f"M{x} {BASE-12} q-16 -6 -18 -20 q16 2 18 20", LEAF, 2.5))
    # lawn
    b.append(rect(0, BASE, W_, H_ - BASE, GRASS, 0, 0))
    for i in range(0, 15):
        b.append(rect(0, BASE + i * 38, W_, 19, GRASS_D, 0, 0, op=0.55))
    b.append(path(f"M0 {BASE} Q120 {BASE-12} 260 {BASE} T520 {BASE} T780 {BASE} T1040 {BASE} T1300 {BASE} T1560 {BASE} T1820 {BASE} T2080 {BASE} T2340 {BASE} T2600 {BASE} L2600 {BASE+20} L0 {BASE+20} Z", GRASS_L, 0, op=0.9))
    # soft ground shadows under the (fixed) furniture and the tree, then clover and dandelions for lawn texture
    for cx, rx in ((350, 100), (680, 200), (900, 150), (1000, 60), (1220, 195), (2090, 245), (2400, 150)):
        b.append(ell(cx, 1064 if cx != 2400 else 918, rx, 13 if cx != 2400 else 20, "#4F8F5E", 0, op=0.22))
    for i in range(70):
        x, y = (i * 389) % 2480 + 40, 930 + (i * 211) % 480
        if y > 1000 and i % 3 == 0:
            b.append(circ(x, y, 6, "#A6D88F", 0) + circ(x + 9, y + 3, 5, "#A6D88F", 0) + circ(x + 3, y - 7, 5, "#A6D88F", 0))
        elif i % 7 == 0:
            b.append(path(f"M{x} {y+10} L{x} {y-2}", "none", 3, LEAF_D) + circ(x, y - 6, 6, "#FFFFFF", 2.5) + circ(x, y - 6, 2.4, SUN, 0))
    # planting beds at the fence foot
    for x0, x1 in ((660, 900), (1300, 1560), (1900, 2160)):
        b.append(ell((x0 + x1) / 2, BASE + 16, (x1 - x0) / 2, 26, "#8A5A3C", 4))
        for x in range(x0 + 20, x1 - 10, 46):
            c = (CORAL, SUN, LAV, SKY)[(x // 46) % 4]
            b.append(path(f"M{x} {BASE+18} L{x} {BASE-4}", "none", 4, LEAF_D) + flower(x, BASE - 14, 10, c, CREAM, 5, 2.5))
    # stepping-stone walkway in front of everything, winding from the door
    pts = [(160, 1020), (300, 1090), (470, 1160), (660, 1210), (880, 1240), (1100, 1256), (1320, 1262), (1540, 1252), (1760, 1236), (1980, 1214), (2200, 1190), (2420, 1170)]
    for i, (x, y) in enumerate(pts):
        y += 150
        rx, ry = 62 - (i % 3) * 4, 30
        b.append(ell(x, y + 6, rx, ry, "#D4C4AC", 0) + ell(x, y, rx, ry, STONE, 4) + hl(x - rx * 0.5, y - ry * 0.45, rx * 0.6, 5, 0.6))
    for x, y in ((120, 1360), (360, 1400), (620, 1340), (860, 1390), (1180, 1380), (1500, 1400), (1760, 1350), (2060, 1380), (2300, 1350), (2480, 1410),
                 (200, 1250), (1000, 1120), (1880, 1110), (2260, 1100), (700, 1100), (1400, 1100)):
        b.append(tuft(x, y))
    for x, y, c in ((260, 1330, CREAM), (790, 1300, SUN), (1300, 1360, CORAL), (1640, 1330, CREAM), (2160, 1300, LAV), (2400, 1250, CREAM), (500, 1060, SUN), (1100, 1080, LAV)):
        b.append(flower(x, y, 7, c, SUN, 5, 2))
    # shrubs hugging the fence foot (kept behind the play line), a hedge by the house and a berry bush
    def shrub(x, y, sc, berries=False):
        out = [ell(x, y + 6 * sc, 74 * sc, 12 * sc, "#4F8F5E", 0, op=0.25), circ(x - 38 * sc, y - 22 * sc, 34 * sc, LEAF), circ(x + 38 * sc, y - 20 * sc, 32 * sc, LEAF),
               circ(x, y - 38 * sc, 42 * sc, LEAF), ell(x, y - 8 * sc, 76 * sc, 22 * sc, LEAF, 0), circ(x - 14 * sc, y - 50 * sc, 9 * sc, "#9ADAB0", 0), circ(x + 26 * sc, y - 30 * sc, 7 * sc, "#9ADAB0", 0)]
        for dx, dy in ((-30, -26), (6, -52), (34, -34), (-6, -14), (46, -12)):
            out.append(circ(x + dx * sc, y + dy * sc, 6 * sc, CORAL if berries else (SUN, LAV, CORAL)[int(dx) % 3], 2.5))
        return "".join(out)
    for x, sc, ber in ((600, 0.9, False), (1560, 1.0, True), (1790, 0.8, False), (2250, 1.0, False), (2520, 0.8, True)):
        b.append(shrub(x, BASE + 4, sc, ber))
    b.append(path("M1480 872 Q1500 800 1540 790 T1620 770 T1700 790 T1760 850", "none", 9, LEAF_D) + path("M1480 872 Q1500 800 1540 790 T1620 770 T1700 790 T1760 850", "none", 4, LEAF))
    for x, y, c in ((1520, 800, CORAL), (1590, 776, SUN), (1660, 778, LAV), (1730, 818, CORAL)):
        b.append(leaf(x, y, 26, 9, -140, LEAF, 3) + flower(x + 4, y - 4, 9, c, CREAM, 5, 2.5))
    b.append(rect(290, 690, 190, 34, WOOD_L, 8, 5) + rect(290, 690, 190, 10, "#E3B58A", 6, 0))                  # window flower box
    for i, c in enumerate((CORAL, SUN, LAV, CORAL, SKY)):
        b.append(path(f"M{312 + i * 38} 692 L{312 + i * 38} 670", "none", 4, LEAF_D) + flower(312 + i * 38, 660, 11, c, CREAM, 5, 2.5))
    b.append(rect(30, 930, 190, 26, CORAL, 10, 5) + path("M46 943 L204 943", "none", 4, "#FFF4E0", op=None) + rect(30, 930, 190, 8, "#F4A090", 6, 0))    # welcome mat
    for x, y in ((2500, 945), (2540, 953), (2470, 957)):                                                          # mushrooms by the tree
        b.append(rect(x - 4, y - 4, 8, 16, CREAM, 3, 3) + path(f"M{x-15} {y-2} Q{x} {y-24} {x+15} {y-2} Z", CORAL, 3.5) + circ(x - 5, y - 10, 2.5, CREAM, 0) + circ(x + 6, y - 8, 2.2, CREAM, 0))
    b.append(path("M2210 440 L2210 520", "none", 4, COCOA) + rect(2178, 520, 64, 56, "#F5C58E", 6, 5) + path("M2170 524 L2210 492 L2250 524 Z", CORAL, 5) + circ(2210, 552, 9, "#5B3B2E", 0) + hl(2188, 530, 26, 5, 0.6))  # birdhouse
    # tree at the right edge (canopy runs off the top)
    b.append(path("M2340 910 Q2360 700 2330 480 L2430 480 Q2410 720 2460 910 Z", "#B87A4B", 5) + path("M2380 910 Q2392 760 2380 560", "none", 3, "#8A5A3C"))
    for cx, cy, r in ((2220, 380, 150), (2400, 300, 190), (2560, 410, 170), (2340, 190, 170), (2150, 220, 120)):
        b.append(circ(cx, cy, r, LEAF, 5))
    for cx, cy, r in ((2300, 340, 22), (2460, 270, 26), (2180, 270, 20), (2520, 420, 24), (2340, 460, 18)):
        b.append(circ(cx, cy, r, "#9ADAB0", 0))
    b.append(circ(2300, 500, 16, CORAL, 3) + circ(2440, 460, 16, CORAL, 3) + circ(2200, 440, 16, CORAL, 3))
    d = os.path.join(ROOT, "assets", "core", "garden", "rooms")
    os.makedirs(d, exist_ok=True)
    open(os.path.join(d, "garden_bg.svg"), "w").write(svg(W_, H_, "\n".join(b)))
    S.geo["garden_bg"] = ["garden/rooms", W_, H_, 0, 0]


if __name__ == "__main__":
    bench(); picnic_table(); planter_box(); bird_bath(False); bird_bath(True); lantern(False); lantern(True)
    watering_can(); bucket(); ball(); flower_pot("pot_red", CORAL, SUN); flower_pot("pot_yellow", SUN, CORAL); gnome(); wheelbarrow()
    pet_bowl("bowl_food", CORAL, "#C98B5B"); pet_bowl("bowl_water", SKY, "#8FCDF0")
    sunflowers(); background()
    S.save(os.path.join(HERE, "geometry.json"))
    print("wrote", len(S.geo), "svgs")
