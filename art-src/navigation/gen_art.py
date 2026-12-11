#!/usr/bin/env python3
"""Generates the navigation art (CONTRACTS C10): the illustrated world map, the two destination icons and the map button.

Run from the repo root:  python3 art-src/navigation/gen_art.py
Writes assets/core/navigation/{world_map,bedroom,garden,map_button}.svg plus a small reusable scenery kit in
assets/core/navigation/scenery/, and art-src/navigation/geometry.json. No text, no UI logic.
Destination centres are at (0.30, 0.57) and (0.70, 0.57) of the 1920x1080 map = (576, 616) and (1344, 616); the icons are 320 px
squares with transparent padding. The map leaves open meadow around the edges so later regions can be added as new art.
"""
import math, os, sys
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "shared"))
from svgkit import *

S = Sheet("navigation")
HERE = os.path.dirname(os.path.abspath(__file__))
WATER, WATER_D = "#9AD3F0", "#7CC3F0"
LEFT, RIGHT, CY = 576, 1344, 616
ICON = 320


def world_map():
    W_, H_ = 1920, 1080
    b = [rect(0, 0, W_, H_, GRASS, 0, 0), path("M0 160 Q420 80 900 150 T1920 120 L1920 0 L0 0 Z", "#D9EFC6", 0)]
    for i in range(7):
        b.append(f'<rect x="0" y="{300 + i*110}" width="{W_}" height="48" fill="{GRASS_D}" fill-opacity="0.35"/>')
    # a stream runs top to bottom between the two places, crossed by the path on a bridge
    stream = "M966 -10 Q930 180 990 340 Q1040 470 960 640 Q900 780 970 900 Q1010 990 960 1090"
    b.append(path(stream, "none", 78, WATER_D) + path(stream, "none", 64, WATER))
    b.append(path("M924 -10 Q888 180 948 340 Q998 470 918 640 Q858 780 928 900 Q968 990 918 1090 M1008 -10 Q972 180 1032 340 Q1082 470 1002 640 Q942 780 1012 900 Q1052 990 1002 1090", "none", 4, COCOA))
    # the dirt path from home to the garden (under the icons), with a bridge
    route = f"M{LEFT+40} {CY+120} Q{LEFT+220} {CY+250} 900 {CY+170} T{RIGHT-40} {CY+120}"
    b.append(path(route, "none", 56, "#D4C4AC") + path(route, "none", 44, STONE))
    b.append(rect(904, CY + 112, 120, 110, WOOD_L, 14) + path("M912 " + str(CY + 132) + " L1016 " + str(CY + 132) + " M912 " + str(CY + 168) + " L1016 " + str(CY + 168) + " M912 " + str(CY + 200) + " L1016 " + str(CY + 200), "none", 4, WOOD_D))
    # a pond with a sandy shore in the lower right, clear of the garden icon
    b.append(path("M1400 870 Q1400 800 1500 800 Q1640 790 1720 850 Q1800 920 1730 990 Q1640 1060 1520 1040 Q1400 1020 1400 870 Z", SAND, 5))
    b.append(path("M1430 880 Q1430 826 1510 826 Q1620 818 1688 868 Q1744 920 1690 972 Q1620 1026 1524 1010 Q1430 996 1430 880 Z", WATER, 5))
    b.append(path("M1500 900 q40 -16 90 0 M1570 960 q40 -14 80 2", "none", 4, "#FFFFFF"))
    # meadow flowers and tufts, kept off the central band
    for x, y, c in ((120, 150, CORAL), (260, 100, SUN), (700, 100, LAV), (1180, 90, SKY), (1300, 150, CORAL), (180, 900, SUN), (440, 1000, LAV), (1080, 1010, CORAL),
                    (80, 480, SKY), (780, 960, SUN), (1700, 160, LAV), (1820, 420, SUN), (1840, 700, CORAL), (260, 700, LAV)):
        b.append(flower(x, y, 11, c, CREAM, 5, 3))
    for x, y in ((90, 330), (360, 170), (1140, 240), (700, 1030), (560, 940), (1560, 470), (1860, 560), (60, 760), (840, 80), (1240, 980), (1780, 220)):
        b.append(tuft(x, y))
    # framing trees at the edges (breathing room around the two icons)
    for (kind, x, y) in (("pine", 90, 240), ("pine", 220, 200), ("round", 380, 130), ("round", 1560, 140), ("pine", 1760, 250), ("pine", 1840, 330),
                         ("round", 130, 850), ("round", 270, 960), ("pine", 1130, 1050), ("round", 1840, 880)):
        b.append(f'<g transform="translate({x},{y})">{tree_body(kind)[0]}</g>')
    d = os.path.join(ROOT, "assets", "core", "navigation"); os.makedirs(d, exist_ok=True)
    open(os.path.join(d, "world_map.svg"), "w").write(svg(W_, H_, "\n".join(b)))
    S.geo["world_map"] = ["navigation", W_, H_, 0, 0]


def tree_body(kind):
    """(svg body, (w, h, px, py)) with the origin at the trunk base (0,0)."""
    if kind == "round":
        return "\n".join([ell(0, -4, 60, 10, "#A6D88F", 0, op=0.7), rect(-17, -92, 34, 88, "#B87A4B", 8), circ(0, -130, 72, LEAF), circ(-35, -108, 38, LEAF), circ(37, -106, 38, LEAF),
                          circ(0, -130, 72, LEAF, 0), circ(-23, -150, 14, "#9ADAB0", 0), circ(25, -120, 10, "#9ADAB0", 0), circ(-15, -112, 9, CORAL, 3)]), (170, 230, 85, 222.5)
    return "\n".join([ell(0, -4, 52, 9, "#A6D88F", 0, op=0.7), rect(-13, -58, 26, 56, "#B87A4B", 6),
                      path("M0 -240 L55 -160 L25 -160 L65 -100 L33 -100 L71 -36 L-71 -36 L-33 -100 L-65 -100 L-25 -160 L-55 -160 Z", LEAF_D), hl(-17, -150, 16, 5, 0.4)]), (150, 260, 75, 252.5)


def home_body():
    """The bedroom icon: a cosy house whose window shows a tiny bed. Returns (body, w, h), ground line at y=h."""
    h = 400
    b = [ell(230, 380, 214, 20, "#A6D88F", 0, op=0.8),
         rect(60, 170, 340, 214, "#FFD9BF", 12), rect(60, 170, 340, 30, "#F2B79B", 8, 0),
         path("M30 176 L230 36 L430 176 Z", CORAL), path("M30 176 L430 176", "none", 6, COCOA),
         rect(320, 56, 46, 84, "#E8A98B", 6), rect(312, 44, 62, 20, "#F2B79B", 8),
         path("M330 36 q-20 -26 6 -44 M352 28 q18 -22 -4 -40", "none", 6, "#FFFFFF"),
         rect(84, 218, 150, 110, "#BFE3F7", 12, 5, WOOD),
         rect(100, 282, 118, 26, "#FFF4E0", 8, 4), rect(100, 262, 34, 26, "#FFFFFF", 8, 4), rect(132, 276, 86, 32, CORAL, 8, 4),   # a bed seen through the window
         path("M96 222 q22 44 0 100 L110 322 L110 228 Z", LAV, 3), path("M222 222 q-22 44 0 100 L208 322 L208 228 Z", LAV, 3),
         rect(268, 236, 100, 148, "#F5E6C8", 10, 6, WOOD) + rect(280, 248, 76, 136, CORAL, 8, 4) + circ(342, 316, 7, SUN, 3),
         rect(250, 382, 130, 12, STONE, 5, 4), flower(70, 372, 12, SUN, CREAM, 5, 3), flower(110, 378, 11, LAV, CREAM, 5, 3), flower(404, 372, 12, CORAL, CREAM, 5, 3),
         circ(226, 96, 14, SUN, 4)]
    return "\n".join(b), 460, 400


def garden_body():
    """The garden icon: fence with a gate, a tree and sunflowers. Returns (body, w, h)."""
    b = [ell(230, 322, 214, 20, "#A6D88F", 0, op=0.8), circ(110, 110, 62, LEAF), circ(176, 84, 52, LEAF), rect(98, 150, 24, 60, "#B87A4B", 6), circ(150, 96, 12, CORAL, 3), circ(96, 118, 12, CORAL, 3)]
    for x in (330, 366, 402):
        b.append(path(f"M{x} 230 L{x} 180", "none", 5, LEAF_D) + flower(x, 168, 17, SUN, "#8A5A3C", 12, 3))
    for x in range(30, 420, 52):
        if 190 < x < 262:
            continue
        b.append(path(f"M{x} 320 L{x} 200 Q{x+22} 176 {x+44} 200 L{x+44} 320 Z", CREAM, 4))
    b += [rect(14, 232, 190, 12, "#F2E2BE", 0, 4), rect(260, 232, 190, 12, "#F2E2BE", 0, 4), rect(14, 280, 190, 12, "#F2E2BE", 0, 4), rect(260, 280, 190, 12, "#F2E2BE", 0, 4),
          rect(184, 190, 18, 132, WOOD, 6), rect(262, 190, 18, 132, WOOD, 6), path("M184 196 Q232 150 280 196", "none", 9, WOOD_D), path("M184 196 Q232 150 280 196", "none", 3, COCOA),
          flower(200, 186, 11, CORAL, SUN, 5, 3), flower(232, 166, 11, SUN, CORAL, 5, 3), flower(264, 186, 11, LAV, SUN, 5, 3), rect(212, 316, 40, 14, STONE, 6, 4)]
    return "\n".join(b), 460, 340


def icon(name, body, w, h):
    s = min(268 / w, 268 / h)
    ox, oy = (ICON - w * s) / 2, (ICON - h * s) / 2 + 6
    d = os.path.join(ROOT, "assets", "core", "navigation"); os.makedirs(d, exist_ok=True)
    open(os.path.join(d, name + ".svg"), "w").write(svg(ICON, ICON, f'<g transform="translate({ox:.1f},{oy:.1f}) scale({s:.4f})">\n{body}\n</g>'))
    S.geo[name] = ["navigation", ICON, ICON, ICON / 2, ICON / 2]


def map_button():
    b = [rect(14, 14, 228, 228, CREAM, 44),
         path("M44 70 L96 52 L160 72 L212 54 L212 190 L160 208 L96 188 L44 206 Z", "#D9EFC6", 5),
         path("M96 52 L96 188 M160 72 L160 208", "none", 4, COCOA),
         path("M62 170 Q96 128 128 146 T196 100", "none", 7, "#D4C4AC"), path("M62 170 Q96 128 128 146 T196 100", "none", 3, "#FFFFFF"),
         path("M176 56 Q148 100 148 118 A28 28 0 1 0 204 118 Q204 100 176 56 Z", CORAL), circ(176, 118, 10, CREAM, 4)]
    d = os.path.join(ROOT, "assets", "core", "navigation"); os.makedirs(d, exist_ok=True)
    open(os.path.join(d, "map_button.svg"), "w").write(svg(256, 256, "\n".join(b)))
    S.geo["map_button"] = ["navigation", 256, 256, 128, 128]


def scenery_kit():
    for kind, name in (("round", "tree_round"), ("pine", "tree_pine")):
        body, (w, h, px, py) = tree_body(kind)
        S.put("scenery", name, w, h, px, py, f'<g transform="translate({px},{h-8})">{body}</g>')
    S.put("scenery", "bush_round", 150, 100, 75, 92.5, "\n".join([ell(75, 80, 64, 14, LEAF, 5), circ(46, 56, 32, LEAF), circ(104, 56, 32, LEAF), circ(75, 44, 38, LEAF), ell(75, 80, 64, 14, LEAF, 0), circ(62, 36, 8, "#9ADAB0", 0), circ(96, 62, 6, CORAL, 2.5)]))
    S.put("scenery", "flower_patch", 150, 70, 75, 62.5, "\n".join([ell(75, 48, 66, 14, "#8A5A3C", 4), flower(32, 36, 11, CORAL, CREAM, 5, 3), flower(64, 24, 11, SUN, CORAL, 5, 3), flower(96, 36, 11, LAV, SUN, 5, 3), flower(124, 26, 10, SKY, SUN, 5, 3)]))
    S.put("scenery", "rock", 100, 64, 50, 58.5, "\n".join([path("M8 56 Q4 24 34 14 Q62 6 84 24 Q98 38 92 56 Z", "#D9D2C4"), hl(30, 22, 26, 5, 0.6), path("M52 34 q8 6 4 16", "none", 3, "#B5AB9A")]))


if __name__ == "__main__":
    world_map()
    b, w, h = home_body(); icon("bedroom", b, w, h)
    b, w, h = garden_body(); icon("garden", b, w, h)
    map_button(); scenery_kit()
    S.save(os.path.join(HERE, "geometry.json"))
    print("wrote", len(S.geo), "svgs")
