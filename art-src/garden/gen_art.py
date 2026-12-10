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
FLOOR = 1180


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


def doghouse():
    w, h = 340, 280   # pivot (170, 274.5); flat roof deck outer top edge at y=44.5, ridge cap below it
    b = [rect(30, 96, 280, 176, "#F5C58E", 14), rect(30, 96, 280, 30, "#E9B074", 10, 0),
         path("M10 100 L58 62 L282 62 L330 100 Z", CORAL), rect(30, 44, 280, 18, WOOD_L, 8), hl(46, 48, 120, 5, 0.6),
         path("M130 272 L130 196 Q170 160 210 196 L210 272 Z", "#5B3B2E"), path("M142 272 L142 204 Q170 178 198 204 L198 272 Z", "#3E281F", 0),
         rect(70, 130, 36, 36, SUN, 8), circ(88, 148, 7, "#FFFFFF", 0),
         path("M236 140 q10 -16 20 0 q10 -16 20 0 q-10 18 -20 30 q-10 -12 -20 -30 Z", "#FFFFFF", 4),
         rect(24, 262, 292, 12, WOOD_D, 5)]
    S.put("furniture", "doghouse", w, h, 170, 274.5, "\n".join(b))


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


def spade():
    w, h = 170, 70    # lying flat; pivot (85, 62.5)
    b = [rect(8, 22, 100, 14, WOOD, 7), path("M104 8 L160 10 Q168 28 160 46 L104 48 Q92 28 104 8 Z", "#E3E6EA", 5), hl(112, 16, 34, 5, 0.8),
         path("M2 30 q-1 -18 18 -18 l4 0 l0 36 l-4 0 q-19 0 -18 -18 Z", WOOD_D, 4)]
    S.put("toys", "spade", w, h, 85, 62.5, "\n".join(b))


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


def bush():
    w, h = 330, 220   # pivot (165, 212.5)
    b = [ell(165, 150, 150, 62, LEAF), circ(80, 120, 62, LEAF), circ(165, 96, 78, LEAF), circ(250, 124, 60, LEAF), ell(165, 150, 150, 62, LEAF, 0),
         circ(120, 104, 14, "#9ADAB0", 0), circ(200, 84, 12, "#9ADAB0", 0), circ(60, 124, 10, "#9ADAB0", 0)]
    for x, y, c in ((100, 100, CORAL), (150, 70, SUN), (215, 100, LAV), (265, 140, CORAL), (70, 150, SUN), (180, 150, SKY)):
        b.append(flower(x, y, 9, c, CREAM, 5, 2.5))
    S.put("plants", "bush", w, h, 165, 212.5, "\n".join(b))


def tulips():
    w, h = 230, 170   # pivot (115, 162.5)
    b = []
    for x, y, c in ((40, 70, CORAL), (80, 40, SUN), (120, 60, LAV), (160, 36, CORAL), (196, 74, SUN)):
        b.append(path(f"M{x} {y+20} Q{x} 120 {115 + (x-115)//3} 160", "none", 6, LEAF_D))
        b.append(path(f"M{x-14} {y} Q{x-14} {y+26} {x} {y+28} Q{x+14} {y+26} {x+14} {y} L{x+7} {y-12} L{x} {y} L{x-7} {y-12} Z", c, 4))
    b.append(path("M60 160 q20 -50 40 -20 M130 160 q30 -50 50 -20", LEAF, 4))
    S.put("plants", "tulips", w, h, 115, 162.5, "\n".join(b))


# ------------------------------------------------------------------ background 2560 x 1440 (bleed top and bottom)
def background():
    W_, H_ = 3200, 1440
    DX = W_ - 2560   # the right-hand scenery (tree) moves with the edge
    b = ['<defs><linearGradient id="sky" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#BFE3F7"/><stop offset="1" stop-color="#FFF4E0"/></linearGradient></defs>',
         f'<rect width="{W_}" height="{FLOOR-60}" fill="url(#sky)"/>']
    b.append(circ(2300, 190, 90, "#FFF1B8", 0, op=0.95) + circ(2300, 190, 128, "#FFF1B8", 0, op=0.3))
    for cx, cy, s in ((420, 190, 1.0), (1180, 120, 0.8), (1560, 300, 0.9), (2300, 380, 0.7), (2760, 170, 0.9)):   # flat clouds
        b.append(f'<g transform="translate({cx},{cy}) scale({s})" fill="#FFFFFF" fill-opacity="0.9">' +
                 '<ellipse cx="0" cy="0" rx="120" ry="34"/><circle cx="-40" cy="-22" r="36"/><circle cx="20" cy="-34" r="44"/><circle cx="70" cy="-10" r="30"/></g>')
    b.append(path("M0 700 Q300 600 640 690 T1300 680 T1960 700 T2600 650 T3200 690 L3200 900 L0 900 Z", "#D5EBC9", 0))     # far hills
    b.append(path("M0 780 Q420 700 860 780 T1700 770 T2500 760 T3200 770 L3200 900 L0 900 Z", "#C3E6B5", 0))                # near hills
    for x, y, r in ((520, 700, 44), (640, 720, 34), (1420, 700, 40), (1900, 720, 36), (2040, 700, 46), (2600, 710, 38), (2780, 724, 34)):      # distant round trees
        b.append(circ(x, y, r, "#A8D9A0", 0) + rect(x - 5, y + r - 6, 10, 40, "#B9C99A", 0, 0))
    # house wall (left)
    b.append(rect(-20, 230, 560, 800, "#FFD9BF", 0, 0) + rect(-20, 230, 560, 30, "#F2B79B", 0, 0))
    for y in range(300, 1000, 70):
        b.append(f'<rect x="-20" y="{y}" width="560" height="4" fill="#F2B79B" fill-opacity="0.6"/>')
    b.append(path("M-20 230 L540 230 L540 190 L-20 190 Z", CORAL, 5))                                          # eave
    b.append(rect(560, 230, 18, 800, "#E8A98B", 0, 0))                                                          # corner shade
    b.append(rect(70, 460, 150, 180, "#BFE3F7", 12, 6, WOOD) + path("M145 460 L145 640 M70 550 L220 550", "none", 6, WOOD) +
             rect(60, 640, 170, 20, WOOD_L, 8, 5) + path("M70 460 q30 80 0 180 L84 640 L84 470 Z", CORAL, 3) + path("M220 460 q-30 80 0 180 L206 640 L206 470 Z", CORAL, 3))   # window with the bedroom's curtains
    b.append(rect(300, 520, 170, 510, "#F5E6C8", 12, 7, WOOD) + rect(318, 540, 134, 490, CORAL, 10, 5) +
             rect(334, 560, 102, 170, "#F4A090", 8, 3) + rect(334, 760, 102, 220, "#F4A090", 8, 3) + circ(432, 780, 10, SUN, 4) + hl(342, 572, 50, 6, 0.5))   # the door home
    b.append(path("M600 560 q-30 -10 -40 20 q30 6 40 -20 M1000 100 z", "none", 0))
    b.append(rect(280, 1030, 210, 26, STONE, 8, 5) + rect(250, 1050, 270, 22, "#D4C4AC", 8, 5))               # steps
    b.append(path("M330 1002 q-10 -60 6 -100 M440 1002 q8 -52 -4 -92", "none", 0))
    # back fence with flowers
    for x in range(560, W_ + 60, 74):
        b.append(path(f"M{x} 1000 L{x} 840 Q{x+34} 806 {x+68} 840 L{x+68} 1000 Z", CREAM, 4))
    b.append(rect(540, 880, 2700, 14, "#F2E2BE", 0, 4) + rect(540, 950, 2700, 14, "#F2E2BE", 0, 4))
    for x, c in ((640, CORAL), (700, SUN), (790, LAV), (900, SKY), (1010, CORAL), (1150, SUN), (1240, LAV), (1360, SKY), (1500, CORAL),
                 (1590, SUN), (1720, LAV), (1850, CORAL), (1960, SUN), (2100, SKY), (2210, CORAL), (2320, LAV), (2450, SUN), (2580, CORAL), (2700, LAV), (2810, SKY), (2930, SUN), (3060, CORAL), (3150, LAV)):
        y = 1000 - 22 - (x * 7 % 30)
        b.append(path(f"M{x} 1006 L{x} {y+14}", "none", 4, LEAF_D) + flower(x, y, 13, c, CREAM, 5, 2.5) +
                 path(f"M{x} 988 q-16 -6 -18 -20 q16 2 18 20", LEAF, 2.5))
    # lawn
    b.append(rect(0, 1000, W_, H_ - 1000, GRASS, 0, 0))
    for i in range(0, 12):
        b.append(rect(0 + (i % 2) * 0, 1000 + i * 38, W_, 19, GRASS_D, 0, 0, op=0.55))
    b.append(path("M0 1000 Q120 988 260 1000 T520 1000 T780 1000 T1040 1000 T1300 1000 T1560 1000 T1820 1000 T2080 1000 T2340 1000 T2600 1000 L2600 1020 L0 1020 Z", GRASS_L, 0, op=0.9))
    # stepping-stone path from the door across the lawn
    pts = [(420, 1230), (560, 1280), (720, 1330), (900, 1366), (1100, 1384), (1320, 1392), (1540, 1382), (1760, 1366), (1980, 1344), (2200, 1320), (2420, 1290), (2640, 1300), (2860, 1320), (3080, 1300)]
    for i, (x, y) in enumerate(pts):
        rx, ry = 62 - (i % 3) * 4, 30
        b.append(ell(x, y + 6, rx, ry, "#D4C4AC", 0) + ell(x, y, rx, ry, STONE, 4) + hl(x - rx * 0.5, y - ry * 0.45, rx * 0.6, 5, 0.6))
    # planting beds at the fence foot and grass tufts
    for x0, x1 in ((660, 900), (1360, 1640), (2040, 2300), (2680, 2900)):
        b.append(ell((x0 + x1) / 2, 1016, (x1 - x0) / 2, 26, "#8A5A3C", 4))
        for x in range(x0 + 20, x1 - 10, 46):
            c = (CORAL, SUN, LAV, SKY)[(x // 46) % 4]
            b.append(path(f"M{x} 1018 L{x} 996", "none", 4, LEAF_D) + flower(x, 986, 10, c, CREAM, 5, 2.5))
    for x, y in ((120, 1360), (360, 1400), (620, 1330), (860, 1390), (1180, 1380), (1500, 1400), (1760, 1340), (2060, 1380), (2300, 1340), (2480, 1410), (2700, 1330), (2920, 1390), (3120, 1340),
                 (200, 1260), (1000, 1120), (1880, 1100), (2260, 1090), (2700, 1100), (3000, 1110)):
        b.append(tuft(x, y))
    for x, y, c in ((260, 1330, CREAM), (790, 1300, SUN), (1300, 1360, CORAL), (1640, 1330, CREAM), (2160, 1300, LAV), (2400, 1250, CREAM)):
        b.append(flower(x, y, 7, c, SUN, 5, 2))
    # big tree on the right edge (trunk in front of the fence, canopy runs into the top bleed)
    b.append(path(f"M{2340+DX} 1010 Q{2360+DX} 760 {2330+DX} 560 L{2430+DX} 560 Q{2410+DX} 780 {2460+DX} 1010 Z", "#B87A4B", 5) + path(f"M{2380+DX} 1010 Q{2392+DX} 840 {2380+DX} 640", "none", 3, "#8A5A3C"))
    for cx, cy, r in ((2220, 440, 150), (2400, 360, 190), (2560, 470, 170), (2340, 250, 170), (2150, 280, 120)):
        b.append(circ(cx + DX, cy, r, LEAF, 5))
    for cx, cy, r in ((2300, 400, 22), (2460, 330, 26), (2180, 330, 20), (2520, 480, 24), (2340, 520, 18)):
        b.append(circ(cx + DX, cy, r, "#9ADAB0", 0))
    b.append(circ(2300 + DX, 560, 16, CORAL, 3) + circ(2440 + DX, 520, 16, CORAL, 3) + circ(2200 + DX, 500, 16, CORAL, 3))   # apples
    d = os.path.join(ROOT, "assets", "core", "garden", "rooms")
    os.makedirs(d, exist_ok=True)
    open(os.path.join(d, "garden_bg.svg"), "w").write(svg(W_, H_, "\n".join(b)))
    S.geo["garden_bg"] = ["garden/rooms", W_, H_, 0, 0]


if __name__ == "__main__":
    bench(); picnic_table(); planter_box(); bird_bath(False); bird_bath(True); lantern(False); lantern(True); doghouse()
    watering_can(); bucket(); spade(); flower_pot("pot_red", CORAL, SUN); flower_pot("pot_yellow", SUN, CORAL); gnome(); wheelbarrow()
    pet_bowl("bowl_food", CORAL, "#C98B5B"); pet_bowl("bowl_water", SKY, "#8FCDF0")
    sunflowers(); bush(); tulips(); background()
    S.save(os.path.join(HERE, "geometry.json"))
    print("wrote", len(S.geo), "svgs")
