"""Garden backdrop (T26): flat far layer plus outlined decor panels, composed in room coordinates from layout.py."""
import math, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "shared"))
from svgkit import *
from roomkit import Backdrop, ROOM_W, ROOM_H
import layout as L

BASE = L.BASE
HOUSE_W = 760


def hills(y0, amp, seed, col):
    pts = []
    for x in range(-80, ROOM_W + 161, 80):
        y = y0 + amp * math.sin(x / 640 + seed) + amp * 0.5 * math.sin(x / 233 + seed * 2.3)
        pts.append(f"{x} {y:.0f}")
    return f'<path d="M{pts[0]} L' + " L".join(pts[1:]) + f' L{ROOM_W + 80} 960 L-80 960 Z" fill="{col}"/>'


def far_layer(bd):
    f = bd.add_far
    f('<defs><linearGradient id="sky" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#BFE3F7"/><stop offset="1" stop-color="#FFF4E0"/></linearGradient></defs>')
    f(f'<rect width="{ROOM_W}" height="{BASE + 40}" fill="url(#sky)"/>')
    f(circ(6900, 230, 90, "#FFF1B8", 0, op=0.95) + circ(6900, 230, 130, "#FFF1B8", 0, op=0.3))
    for cx, cy, s in ((500, 220, 1.0), (1500, 130, 0.8), (2700, 300, 0.9), (3600, 150, 1.0), (4700, 280, 0.8), (5600, 120, 0.9), (6400, 340, 0.8), (7300, 480, 0.7)):
        f(f'<g transform="translate({cx},{cy}) scale({s})" fill="#FFFFFF" fill-opacity="0.9"><ellipse cx="0" cy="0" rx="120" ry="34"/>'
          '<circle cx="-40" cy="-22" r="36"/><circle cx="20" cy="-34" r="44"/><circle cx="70" cy="-10" r="30"/></g>')
    f(hills(640, 46, 0.4, "#D5EBC9"))
    f(hills(740, 34, 2.1, "#C3E6B5"))
    for x in range(900, ROOM_W, 520):                                        # soft far trees on the nearer hill
        y = 730 + 34 * math.sin(x / 640 + 2.1) + 17 * math.sin(x / 233 + 4.8)
        r = 34 + (x // 7) % 14
        f(circ(x + (x % 90), y - r * 0.6, r, "#A8D9A0", 0) + rect(x + (x % 90) - 5, y - r * 0.6, 10, r + 30, "#B9C99A", 0, 0))
    f(rect(-20, 170, HOUSE_W + 20, BASE - 170, "#FFD9BF", 0, 0))              # house wall
    for y in range(240, BASE, 70):
        f(f'<rect x="-20" y="{y}" width="{HOUSE_W + 20}" height="4" fill="#F2B79B" fill-opacity="0.6"/>')
    f(rect(HOUSE_W - 20, 170, 18, BASE - 170, "#E8A98B", 0, 0))
    f(rect(0, BASE, ROOM_W, ROOM_H - BASE, GRASS, 0, 0))                      # lawn
    for i in range(0, 15):
        f(rect(0, BASE + i * 38, ROOM_W, 19, GRASS_D, 0, 0, op=0.55))
    f(f'<rect y="{BASE - 12}" width="{ROOM_W}" height="24" fill="{GRASS_L}" fill-opacity="0.9"/>')


def house(bd):
    bd.decor("roof", 0, 100, HOUSE_W + 20, 130, [path("M-20 170 L740 170 L740 130 L-20 130 Z", CORAL, 5), rect(-20, 170, 760, 30, "#F2B79B", 0, 0)])
    door = [rect(28, 500, 194, 392, "#F5E6C8", 12, 7, WOOD), rect(48, 520, 154, 372, CORAL, 10, 5), rect(66, 540, 118, 160, "#F4A090", 8, 3),
            rect(66, 720, 118, 150, "#F4A090", 8, 3), circ(180, 700, 11, SUN, 4), hl(74, 552, 56, 6, 0.5),
            rect(14, 892, 230, 26, STONE, 8, 5), rect(-6, 912, 270, 22, "#D4C4AC", 8, 5)]
    bd.decor("door", 0, 480, 270, 470, door)
    win = [rect(300, 470, 170, 200, "#BFE3F7", 12, 6, WOOD), path("M385 470 L385 670 M300 570 L470 570", "none", 6, WOOD),
           rect(290, 670, 190, 20, WOOD_L, 8, 5), path("M300 470 q30 90 0 200 L314 670 L314 480 Z", CORAL, 3), path("M470 470 q-30 90 0 200 L456 670 L456 480 Z", CORAL, 3)]
    bd.decor("window", 280, 450, 220, 260, win)


def fence(bd):
    pitch = 74

    def tile(n, x0):
        out = []
        for i in range(n):
            x = x0 + i * pitch
            out.append(path(f"M{x} {BASE} L{x} 740 Q{x+34} 706 {x+68} 740 L{x+68} {BASE} Z", CREAM, 4))
        out.append(rect(x0, 780, n * pitch, 14, "#F2E2BE", 0, 4) + rect(x0, 850, n * pitch, 14, "#F2E2BE", 0, 4))
        return out
    start = HOUSE_W - 4
    xs, x = [], start
    for _ in range(7):
        xs.append(x); x += pitch * 12
    bd.decor("fence_a", xs[0], 690, pitch * 12 + 4, 230, tile(12, xs[0]))
    first = xs[0]
    for k in range(1, 7):
        bd.panels.append({"file": "garden_fence_a", "x": xs[k], "y": 690, "w": pitch * 12 + 4, "h": 230, "tw": pitch * 12 + 4, "th": 230})
    n_last = 9
    assert x + n_last * pitch <= ROOM_W, (x, n_last)
    bd.decor("fence_b", x, 690, n_last * pitch + 4, 230, tile(n_last, x))


def trees(bd):
    # Apples are runtime entities (C13), so canopies carry no painted fruit. The trunk scales with the canopy and tucks
    # well inside it, so the small trees no longer show a gap or a flat trunk top under their leaves.
    def tree(name, x, scale, top):
        s, foot = scale, 930
        join = top + 300 * s
        mid = foot - (foot - join) * 0.55
        n = lambda v: round(v, 1)
        trunk = [ell(x, foot + 4, n(96 * s), 9, GRASS_D, 0, op=0.9),
                 path(f"M{n(x-74*s)} {foot} C{n(x-40*s)} {foot-8} {n(x-30*s)} {n(foot-60*s)} {n(x-32*s)} {n(mid)} "
                      f"L{n(x-46*s)} {n(join)} L{n(x+46*s)} {n(join)} L{n(x+34*s)} {n(mid)} "
                      f"C{n(x+32*s)} {n(foot-60*s)} {n(x+42*s)} {foot-8} {n(x+76*s)} {foot} Z", WOOD, 5),
                 path(f"M{n(x+4*s)} {foot-6} Q{n(x+16*s)} {n(foot-90*s)} {n(x+6*s)} {n(join+60*s)}", "none", 3, WOOD_D),
                 path(f"M{n(x-40*s)} {foot-4} q{n(14*s)} {n(-6*s)} {n(22*s)} {n(-22*s)} M{n(x+44*s)} {foot-4} q{n(-14*s)} {n(-6*s)} {n(-22*s)} {n(-22*s)}",
                      "none", 3, WOOD_D),
                 ell(n(x - 14 * s), n(mid + 30 * s), n(8 * s), n(12 * s), WOOD_D, 3)]
        # T28 refinement: a short trunk that forks into two limbs under a broad, scalloped dome reads as an orchard
        # apple tree rather than a generic round tree. The four original lobes keep the composition and fruit spots.
        limbs = [path(f"M{n(x-30*s)} {n(join+70*s)} Q{n(x-60*s)} {n(top+330*s)} {n(x-128*s)} {n(top+290*s)} "
                      f"L{n(x-112*s)} {n(top+268*s)} Q{n(x-40*s)} {n(top+300*s)} {n(x-6*s)} {n(join+20*s)} Z", WOOD, 5),
                 path(f"M{n(x+24*s)} {n(join+70*s)} Q{n(x+70*s)} {n(top+330*s)} {n(x+136*s)} {n(top+282*s)} "
                      f"L{n(x+122*s)} {n(top+262*s)} Q{n(x+50*s)} {n(top+300*s)} {n(x+6*s)} {n(join+20*s)} Z", WOOD, 5)]
        lobes = ((-80, 10, 95), (150, 0, 105), (-215, 95, 85), (285, 110, 90), (40, 80, 190), (-150, 160, 150), (190, 180, 170),
                 (-250, 230, 80), (300, 240, 70), (-120, 310, 95), (200, 320, 95), (20, 270, 150))
        at = lambda dx, dy: (n(x + dx * s), n(top + dy * s))
        outline = [circ(*at(dx, dy), n(r * s), COCOA, 10) for dx, dy, r in lobes]           # silhouette only, no inner arcs
        shade = [circ(*at(dx, dy), n(r * s), LEAF_D, 0) for dx, dy, r in lobes]
        body = [circ(*at(dx - 0.1 * r, dy - 0.12 * r), n(r * 0.86 * s), LEAF, 0) for dx, dy, r in lobes]
        light = [circ(*at(dx, dy), n(r * s), "#9ADAB0", 0) for dx, dy, r in ((-100, 120, 24), (70, 50, 28), (210, 140, 22), (30, 250, 18),
                                                                             (-70, -30, 16), (160, -40, 18))]
        leaf = lambda lx, ly, a: (f'<path transform="translate({lx},{ly}) rotate({a}) scale({n(max(s, 0.8))})" '
                                  f'd="M0 0 q6 -11 16 -9 q-3 10 -16 9 Z" fill="{LEAF_D}"/>')
        leaves = [leaf(*at(dx, dy), a) for dx, dy, a in ((-190, 60, -30), (-20, 40, 20), (110, 110, -10), (240, 70, 30), (-210, 190, 10),
                                                         (60, 200, -40), (250, 200, 15), (-60, 330, -20), (140, 290, 40), (-130, -10, 25))]
        return trunk + limbs + outline + shade + body + light + leaves
    bd.decor("tree_big", 5620, 60, 740, 890, tree("big", 5980, 1.0, 200))
    bd.decor("tree_small", 1680, 260, 540, 690, tree("small", 1930, 0.7, 380))
    bd.panels.append({"file": "garden_tree_small", "x": 7120, "y": 260, "w": 540, "h": 690, "tw": 540, "th": 690})


def bushes_and_beds(bd):
    def bush(w):
        return [circ(w * 0.28, 112, 44, LEAF, 5), circ(w * 0.7, 108, 48, LEAF, 5), circ(w * 0.5, 80, 56, LEAF, 5),
                circ(w * 0.4, 70, 12, "#9ADAB0", 0), circ(w * 0.7, 90, 10, "#9ADAB0", 0), circ(w * 0.5, 112, 8, CORAL, 3), circ(w * 0.3, 96, 8, CORAL, 3)]
    bd.decor("bush", 2400, 770, 240, 170, [f'<g transform="translate(2400,770)">' + "".join(bush(240)) + "</g>"])
    for x in (4180, 6180, 7060):
        bd.panels.append({"file": "garden_bush", "x": x, "y": 770, "w": 240, "h": 170, "tw": 240, "th": 170})

    def bed(x0, w, tag):
        out = [ell(x0 + w / 2, BASE + 26, w / 2, 28, "#8A5A3C", 4)]
        for x in range(int(x0 + 28), int(x0 + w - 14), 46):
            c = (CORAL, SUN, LAV, SKY)[(x // 46 + tag) % 4]
            out.append(path(f"M{x} {BASE+28} L{x} {BASE+4}", "none", 4, LEAF_D) + flower(x, BASE - 8, 10, c, CREAM, 5, 2.5))
        return out
    bd.decor("bed_a", 2800, 850, 300, 90, bed(2800, 300, 0))
    bd.panels.append({"file": "garden_bed_a", "x": 5240, "y": 850, "w": 300, "h": 90, "tw": 300, "th": 90})
    bd.decor("bed_b", 2060, 850, 400, 90, bed(2060, 400, 2))
    bd.panels.append({"file": "garden_bed_b", "x": 6560, "y": 850, "w": 400, "h": 90, "tw": 400, "th": 90})
    patch = [rect(3140, 1140, 1020, 96, "#9C6A47", 32, 5), rect(3158, 1150, 984, 24, "#B07A52", 12, 0, op=0.7)]
    for x in range(3190, 4120, 56):
        patch.append(path(f"M{x} 1212 q14 -10 28 0", "none", 4, "#7B4F36"))
    for x in (3160, 4140):
        patch.append(rect(x - 8, 1120, 16, 118, WOOD_D, 6, 4) + circ(x, 1120, 11, WOOD_L, 4))
    patch.append(path("M3180 1128 Q3650 1106 4120 1128", "none", 4, CREAM))
    bd.decor("patch", 3120, 1100, 1060, 150, patch)
    hang = [rect(2548, 700, 18, 140, WOOD_D, 6) + rect(2520, 620, 74, 80, SKY, 12) + path("M2508 626 L2557 576 L2606 626 Z", CORAL, 5) +
            circ(2557, 662, 15, COCOA, 0) + rect(2542, 700, 30, 8, WOOD_L, 4, 3) + hl(2528, 632, 20, 5, 0.7)]
    bd.decor("birdhouse", 2490, 560, 140, 290, hang)


def picnic(bd):
    cols = (CORAL, CREAM)
    b = ['<path d="M5110 1120 L5590 1120 L5640 1250 L5060 1250 Z" fill="#FFFFFF" stroke="#5B3B2E" stroke-width="5" stroke-linejoin="round"/>']
    for i in range(9):
        x = 5110 + i * 60
        b.append(f'<path d="M{x} 1120 L{x+30} 1120 L{x+30 + (i-4)*3} 1250 L{x + (i-4)*3} 1250 Z" fill="{CORAL}" fill-opacity="0.35"/>')
    b.append('<path d="M5110 1120 L5590 1120 L5640 1250 L5060 1250 Z" fill="none" stroke="#5B3B2E" stroke-width="5" stroke-linejoin="round"/>')
    b.append(rect(5170, 1072, 120, 64, WOOD_L, 14, 5) + path("M5180 1074 Q5230 1020 5280 1074", "none", 6) + rect(5180, 1096, 100, 10, CREAM, 4, 3))
    b.append(circ(5400, 1170, 26, SUN, 4) + circ(5470, 1184, 22, CORAL, 4) + hl(5390, 1156, 16, 5, 0.7))
    bd.decor("blanket", 5040, 1000, 620, 270, b)


def lawn_detail(bd):
    b = []
    for x, y in ((90, 1090), (260, 1210), (430, 1020), (600, 1290), (760, 1100), (930, 1230), (1100, 1040), (1190, 1330)):
        b.append(tuft(x, y))
    for x, y, c in ((170, 1150, CREAM), (500, 1100, SUN), (690, 1230, LAV), (1030, 1300, CORAL), (860, 1020, CREAM)):
        b.append(flower(x, y, 8, c, SUN, 5, 2))
    bd.decor("lawn", 0, 1000, 1280, 360, [f'<g transform="translate(0,0)">{"".join(b)}</g>'])
    for x in (2560, 4480, 5760, 6400):
        bd.panels.append({"file": "garden_lawn", "x": x, "y": 1000, "w": 1280, "h": 360, "tw": 1280, "th": 360})


def stones(bd):
    def stone(rx, ry):
        return [ell(rx + 4, ry + 8, rx, ry, "#D4C4AC", 0), ell(rx + 4, ry + 2, rx, ry, STONE, 4), hl(rx * 0.55, ry * 0.45, rx * 0.6, 5, 0.6)]
    bd.decor("stone_a", 0, 1000, 140, 74, [f'<g transform="translate(0,1000)">{"".join(stone(60, 30))}</g>'])
    pts = [(250, 1000), (330, 1080), (460, 1150), (640, 1185), (860, 1200), (1090, 1195), (1330, 1205), (1580, 1190), (1830, 1200), (2090, 1185), (2330, 1195),
           (4560, 1195), (4770, 1180), (4980, 1200)]
    for x, y in pts:
        bd.panels.append({"file": "garden_stone_a", "x": x - 60, "y": y - 30, "w": 140, "h": 74, "tw": 140, "th": 74})


def nature(bd):
    rock = lambda x, y, rx: path(f"M{x-rx} {y} Q{x-rx} {y-rx*0.9} {x} {y-rx*0.9} Q{x+rx} {y-rx*0.9} {x+rx} {y} Z", "#D4C4AC", 4) + hl(x - rx * 0.5, y - rx * 0.7, rx * 0.5, 5, 0.6)
    bd.decor("rocks", 6300, 960, 300, 100, [rock(6360, 1040, 42) + rock(6470, 1050, 30)])
    mush = []
    for x, y, c in ((6700, 1000, CORAL), (6770, 1012, SUN)):
        mush.append(rect(x - 5, y, 10, 22, CREAM, 4, 3) + ell(x, y, 24, 15, c, 4) + circ(x - 9, y - 3, 3.5, CREAM, 0) + circ(x + 8, y - 5, 3, CREAM, 0))
    bd.decor("mushrooms", 6660, 970, 160, 80, mush)
    fly = []
    for x, y, c in ((4300, 640, CORAL), (3000, 740, LAV), (6200, 600, SUN)):
        # ButterflyPanel folds each wing half towards the body; antennae stay within the unscaled body strip (|x| <= 9).
        fly.append(f'<g transform="translate({x},{y})">' + path("M0 4 q-26 2 -26 22 q16 6 26 -18 Z", c, 3.5) + path("M0 4 q26 2 26 22 q-16 6 -26 -18 Z", c, 3.5) +
                   path("M0 0 q-34 -40 -40 -4 q4 30 40 4 Z", c, 3.5) + path("M0 0 q34 -40 40 -4 q-4 30 -40 4 Z", c, 3.5) +
                   circ(-24, -8, 5, CREAM, 0) + circ(24, -8, 5, CREAM, 0) +
                   rect(-3, -10, 6, 30, COCOA, 3, 0) + path("M-2 -10 q-2 -10 -8 -14 M2 -10 q2 -10 8 -14", "none", 3) + "</g>")
    for i, (x, y) in enumerate(((4300, 640), (3000, 740), (6200, 600))):
        bd.decor("butterfly_%d" % i, x - 60, y - 50, 120, 90, [fly[i]])


def build(geo):
    bd = Backdrop("garden/rooms", "garden")
    far_layer(bd)
    bd.write_far()
    house(bd); fence(bd); trees(bd); bushes_and_beds(bd); picnic(bd); stones(bd); lawn_detail(bd); nature(bd)
    bd.save(os.path.join(HERE, "panels.json"))
    for p in bd.panels:
        geo[p["file"]] = ["garden/rooms", p["tw"], p["th"], 0, 0]
