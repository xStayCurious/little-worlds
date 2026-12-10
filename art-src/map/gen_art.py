#!/usr/bin/env python3
"""Generates the World Map art (assets only, no map logic). Deterministic, no dependencies.

Run from the repo root:  python3 art-src/map/gen_art.py
Writes assets/core/map/{terrain,landmarks,paths,scenery,markers}/*.svg and art-src/map/geometry.json (size + pivot).
The map is a gentle top-down-ish miniature in the same flat/cocoa-outline style as the rooms. The terrain is a
1920x1080 landscape with a big empty meadow/hill area on the right and a sea edge at the top-right left unpainted by
destinations, so later regions (forest, bakery, aquarium...) can be added as new landmark and scenery files without
touching existing art. Landmarks have their pivot at the bottom centre (where they meet the ground).
"""
import math, os, sys
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "shared"))
from svgkit import *

S = Sheet("map")
HERE = os.path.dirname(os.path.abspath(__file__))
WATER, WATER_D, HILL, HILL_D = "#9AD3F0", "#7CC3F0", "#CFEAB8", "#B5DE9E"


def terrain():
    W_, H_ = 1920, 1080
    b = [rect(0, 0, W_, H_, GRASS, 0, 0)]
    # soft rolling meadow bands
    b.append(path("M0 150 Q420 70 900 140 T1920 110 L1920 0 L0 0 Z", "#D9EFC6", 0))
    for i in range(7):
        b.append(f'<rect x="0" y="{300 + i*110}" width="{W_}" height="48" fill="{GRASS_D}" fill-opacity="0.35"/>')
    # lake in the lower right, with a sandy shore
    b.append(path("M1180 700 Q1180 560 1380 560 Q1640 540 1760 660 Q1880 780 1760 900 Q1640 1020 1420 990 Q1180 960 1180 700 Z", SAND, 5))
    b.append(path("M1220 710 Q1220 600 1390 600 Q1620 585 1720 680 Q1820 780 1720 880 Q1620 970 1430 950 Q1220 925 1220 710 Z", WATER, 5))
    b.append(path("M1300 700 q40 -20 90 0 M1480 640 q50 -16 100 4 M1420 840 q60 -20 120 0 M1600 760 q30 -14 70 0", "none", 4, "#FFFFFF", op=None))
    # a stream joins the lake from the top
    b.append(path("M1420 -10 Q1380 180 1460 330 Q1520 440 1400 590", "none", 66, WATER_D) + path("M1420 -10 Q1380 180 1460 330 Q1520 440 1400 590", "none", 52, WATER))
    b.append(path("M1388 -10 Q1348 180 1428 330 Q1488 440 1368 590 M1452 -10 Q1412 180 1492 330 Q1552 440 1432 590", "none", 4, COCOA))
    # little bridge over the stream
    b.append(rect(1360, 300, 190, 70, WOOD_L, 14) + path("M1372 318 L1540 318 M1372 350 L1540 350", "none", 4, WOOD_D))
    # meadow flowers and tufts (kept off the central route)
    for x, y, c in ((120, 140, CORAL), (260, 90, SUN), (760, 100, LAV), (1000, 160, SKY), (1100, 80, CORAL), (180, 960, SUN), (420, 1020, LAV), (1020, 1010, CORAL),
                    (60, 520, SKY), (820, 960, SUN), (1640, 140, LAV), (1780, 300, SUN)):
        b.append(flower(x, y, 11, c, CREAM, 5, 3))
    for x, y in ((90, 330), (330, 160), (1040, 260), (700, 1030), (560, 980), (1260, 470), (1860, 540), (60, 760), (880, 80)):
        b.append(tuft(x, y))
    d = os.path.join(ROOT, "assets", "core", "map", "terrain"); os.makedirs(d, exist_ok=True)
    open(os.path.join(d, "map_terrain.svg"), "w").write(svg(W_, H_, "\n".join(b)))
    S.geo["map_terrain"] = ["map/terrain", W_, H_, 0, 0]


def home():
    w, h = 460, 400   # pivot (230, 392): the house's ground line
    b = [ell(230, 380, 214, 20, "#A6D88F", 0, op=0.8),
         rect(60, 170, 340, 214, "#FFD9BF", 12), rect(60, 170, 340, 30, "#F2B79B", 8, 0),
         path("M30 176 L230 36 L430 176 Z", CORAL), path("M30 176 L430 176", "none", 6, COCOA),
         rect(320, 56, 46, 84, "#E8A98B", 6), rect(312, 44, 62, 20, "#F2B79B", 8),
         path("M330 36 q-20 -26 6 -44 M352 28 q18 -22 -4 -40", "none", 6, "#FFFFFF", op=None),
         rect(96, 226, 100, 90, "#BFE3F7", 10, 5, WOOD) + path("M146 226 L146 316 M96 271 L196 271", "none", 5, WOOD),
         path("M96 226 q22 44 0 90 L108 316 L108 232 Z", CORAL, 3) + path("M196 226 q-22 44 0 90 L184 316 L184 232 Z", CORAL, 3),
         rect(250, 236, 100, 148, "#F5E6C8", 10, 6, WOOD) + rect(262, 248, 76, 136, CORAL, 8, 4) + circ(324, 316, 7, SUN, 3),
         path("M236 120 L236 140", "none", 0),
         rect(240, 382, 120, 12, STONE, 5, 4),
         flower(80, 372, 12, SUN, CREAM, 5, 3), flower(120, 378, 11, LAV, CREAM, 5, 3), flower(380, 372, 12, CORAL, CREAM, 5, 3),
         circ(226, 54, 12, SUN, 4)]   # round attic window / sun-catcher: the "home" tell
    S.put("landmarks", "home_landmark", w, h, 230, 392.5, "\n".join(b))


def garden():
    w, h = 460, 340   # pivot (230, 332): the gate in the ground line
    b = [ell(230, 322, 214, 20, "#A6D88F", 0, op=0.8),
         circ(110, 110, 62, LEAF), circ(176, 84, 52, LEAF), rect(98, 150, 24, 60, "#B87A4B", 6),     # the apple tree peeking over the fence
         circ(150, 96, 12, CORAL, 3), circ(96, 118, 12, CORAL, 3)]
    for x, c in ((330, SUN), (366, SUN), (402, SUN)):                                                  # sunflowers
        b.append(path(f"M{x} 230 L{x} 180", "none", 5, LEAF_D) + flower(x, 168, 17, c, "#8A5A3C", 12, 3))
    for x in range(30, 420, 52):                                                                        # picket fence with a gate gap
        if 190 < x < 262:
            continue
        b.append(path(f"M{x} 320 L{x} 200 Q{x+22} 176 {x+44} 200 L{x+44} 320 Z", CREAM, 4))
    b += [rect(14, 232, 190, 12, "#F2E2BE", 0, 4), rect(260, 232, 190, 12, "#F2E2BE", 0, 4), rect(14, 280, 190, 12, "#F2E2BE", 0, 4), rect(260, 280, 190, 12, "#F2E2BE", 0, 4),
          rect(184, 190, 18, 132, WOOD, 6), rect(262, 190, 18, 132, WOOD, 6),
          path("M184 196 Q232 150 280 196", "none", 9, WOOD_D), path("M184 196 Q232 150 280 196", "none", 3, COCOA),
          flower(200, 186, 11, CORAL, SUN, 5, 3), flower(232, 166, 11, SUN, CORAL, 5, 3), flower(264, 186, 11, LAV, SUN, 5, 3),
          rect(212, 316, 40, 14, STONE, 6, 4)]
    S.put("landmarks", "garden_landmark", w, h, 230, 332.5, "\n".join(b))


def paths_():
    # Winding dirt path from the home to the garden gate. Cropped to its own bounds; pivot is the top-left, and the
    # piece is meant to be placed at map position (490, 530) in the terrain's 1920x1080 space.
    d = "M30 70 Q150 170 310 120 T590 30"
    body = [path(d, "none", 50, "#D4C4AC"), path(d, "none", 38, STONE)]
    for x, y in ((90, 120), (210, 150), (330, 112), (450, 64)):
        body.append(circ(x, y, 5, "#D4C4AC", 0))
    S.put("paths", "path_home_garden", 620, 200, 0, 0, "\n".join(body))


def trees():
    # reusable round tree, pine, bush, flower patch, rock; pivot at the base
    S.put("scenery", "tree_round", 170, 230, 85, 222.5, "\n".join([
        ell(85, 216, 60, 10, "#A6D88F", 0, op=0.7), rect(68, 130, 34, 88, "#B87A4B", 8), circ(85, 90, 72, LEAF), circ(50, 112, 38, LEAF), circ(122, 114, 38, LEAF), circ(85, 90, 72, LEAF, 0),
        circ(62, 70, 14, "#9ADAB0", 0), circ(110, 100, 10, "#9ADAB0", 0), circ(70, 108, 9, CORAL, 3)]))
    S.put("scenery", "tree_pine", 150, 260, 75, 252.5, "\n".join([
        ell(75, 246, 52, 9, "#A6D88F", 0, op=0.7), rect(62, 190, 26, 58, "#B87A4B", 6),
        path("M75 10 L130 90 L100 90 L140 150 L108 150 L146 214 L4 214 L42 150 L10 150 L50 90 L20 90 Z", LEAF_D), hl(58, 100, 16, 5, 0.4)]))
    S.put("scenery", "bush_round", 150, 100, 75, 92.5, "\n".join([
        ell(75, 80, 64, 14, LEAF, 5), circ(46, 56, 32, LEAF), circ(104, 56, 32, LEAF), circ(75, 44, 38, LEAF), ell(75, 80, 64, 14, LEAF, 0), circ(62, 36, 8, "#9ADAB0", 0), circ(96, 62, 6, CORAL, 2.5)]))
    S.put("scenery", "flower_patch", 150, 70, 75, 62.5, "\n".join([
        ell(75, 48, 66, 14, "#8A5A3C", 4), flower(32, 36, 11, CORAL, CREAM, 5, 3), flower(64, 24, 11, SUN, CORAL, 5, 3), flower(96, 36, 11, LAV, SUN, 5, 3), flower(124, 26, 10, SKY, SUN, 5, 3)]))
    S.put("scenery", "rock", 100, 64, 50, 58.5, "\n".join([
        path("M8 56 Q4 24 34 14 Q62 6 84 24 Q98 38 92 56 Z", "#D9D2C4"), hl(30, 22, 26, 5, 0.6), path("M52 34 q8 6 4 16", "none", 3, "#B5AB9A")]))


def markers():
    # destination highlight (state visual only if the shared contract needs it): a soft glowing ring + bouncing chevron hint
    S.put("markers", "destination_glow", 560, 140, 280, 70, "\n".join([
        ell(280, 70, 262, 56, SUN, 0, op=0.32), ell(280, 70, 200, 40, "#FFF1B8", 0, op=0.5)]))
    S.put("markers", "pin_here", 120, 160, 60, 154, "\n".join([
        ell(60, 148, 26, 7, COCOA, 0, op=0.2), path("M60 146 Q16 90 16 56 A44 44 0 1 1 104 56 Q104 90 60 146 Z", CORAL), circ(60, 56, 17, CREAM), hl(34, 30, 20, 7, 0.55)]))


if __name__ == "__main__":
    terrain(); home(); garden(); paths_(); trees(); markers()
    S.save(os.path.join(HERE, "geometry.json"))
    print("wrote", len(S.geo), "svgs")
