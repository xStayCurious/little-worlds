"""Bedroom backdrop (T26): far layer plus outlined decor panels, composed in room coordinates from layout.py."""
import math, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "shared"))
from svgkit import *
from roomkit import Backdrop, ROOM_W, ROOM_H
import layout as L

FLOOR = L.FLOOR_Y
ZONES = [(0, 1900, LAV), (1900, 3700, SUN), (3700, 5100, MINT), (5100, 6300, CORAL), (6300, 7680, "#BFE3F7")]   # soft wall tints


def far_layer(bd):
    f = bd.add_far
    f('<defs>' + "".join(
        f'<linearGradient id="z{i}" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="{c}" stop-opacity="0"/>'
        f'<stop offset="0.18" stop-color="{c}" stop-opacity="0.11"/><stop offset="0.82" stop-color="{c}" stop-opacity="0.11"/>'
        f'<stop offset="1" stop-color="{c}" stop-opacity="0"/></linearGradient>' for i, (_, _, c) in enumerate(ZONES)) + '</defs>')
    f(f'<rect width="{ROOM_W}" height="{FLOOR}" fill="#FDEFD8"/>')
    for i, (x0, x1, _) in enumerate(ZONES):
        f(f'<rect x="{x0 - 150}" width="{x1 - x0 + 300}" height="{FLOOR}" fill="url(#z{i})"/>')
    f(f'<rect y="{FLOOR - 280}" width="{ROOM_W}" height="280" fill="#F9E0C4"/>')
    f(f'<rect y="{FLOOR - 284}" width="{ROOM_W}" height="8" fill="#E8C7A0"/>')
    for x in range(60, ROOM_W, 240):                                         # sparse wallpaper stars
        for y, dx in ((170, 0), (400, 120), (630, 0)):
            cx = x + dx
            f(f'<path d="M{cx} {y-10} l3 7 l8 1 l-6 5 l2 8 l-7 -4 l-7 4 l2 -8 l-6 -5 l8 -1 z" fill="#F4D9B0"/>')
    f(f'<rect y="{FLOOR}" width="{ROOM_W}" height="{ROOM_H - FLOOR}" fill="#F2BF8F"/>')
    for y in (1150, 1250, 1350):
        f(f'<rect y="{y}" width="{ROOM_W}" height="4" fill="#E2A874"/>')
    for x in range(0, ROOM_W, 320):
        for y0 in (FLOOR, 1150, 1250, 1350):
            off = 160 if (y0 // 100) % 2 else 0
            f(f'<rect x="{x + off}" y="{y0}" width="4" height="100" fill="#E2A874"/>')
    f(f'<rect y="{FLOOR - 14}" width="{ROOM_W}" height="18" fill="#C98B5B"/>')
    f(f'<rect y="{FLOOR + 4}" width="{ROOM_W}" height="6" fill="#B87A4B" fill-opacity="0.45"/>')


def garland_tile(bd):
    """One 1280 wide strip, reused by several panels (identical texture, different rects)."""
    out = [path("M0 90 Q640 288 1280 90", "none", 5, WOOD)]
    cols = [CORAL, SUN, MINT, SKY, LAV]
    for i in range(16):
        x = (i + 0.5) * 80
        y = 90 + 110 * math.sin(math.pi * x / 1280) * 0.9
        out.append(f'<path d="M{x-24:.0f} {y:.0f} l48 0 l-24 52 z" fill="{cols[i % 5]}" stroke="{COCOA}" stroke-width="4" stroke-linejoin="round"/>')
    bd.decor("garland", 0, 0, 1280, 240, out)
    return {"file": "bedroom_garland", "w": 1280, "h": 240}


def window(bd):
    x0, y0 = 1340, 250
    b = [rect(x0, y0, 440, 520, "#BFE3F7", 18, 8, WOOD), circ(x0 + 120, y0 + 160, 54, "#FFF1B8", 0),
         path(f"M{x0+10} {y0+450} q60 -80 130 -30 t140 -20 t150 10 l0 100 l-420 0 z", "#CFE9C8", 0),
         rect(x0, y0, 440, 520, "none", 18, 8, WOOD), f'<rect x="{x0+216}" y="{y0}" width="8" height="520" fill="{WOOD}"/>',
         f'<rect x="{x0}" y="{y0+250}" width="440" height="8" fill="{WOOD}"/>', rect(x0 - 20, 772, 480, 26, WOOD_L, 10, 5)]
    bd.decor("window", x0 - 40, y0 - 30, 520, 600, b)


def pictures(bd):
    sun = [rect(480, 300, 200, 150, CREAM, 12, 6, WOOD), circ(580, 372, 30, SUN, 0), path("M490 440 l50 -50 l40 36 l40 -46 l50 60 z", MINT, 0)]
    bd.decor("pic_sun", 470, 290, 220, 170, sun)
    moon = [rect(1900, 250, 130, 170, CREAM, 12, 6, WOOD), path("M1965 290 q-34 40 0 96 q-50 -10 -50 -48 q0 -36 50 -48 z", LAV, 0)]
    bd.decor("pic_moon", 1890, 240, 150, 190, moon)
    rain = []
    for i, c in enumerate((CORAL, SUN, MINT, SKY, LAV)):
        r = 190 - i * 28
        rain.append(f'<path d="M{2330-r} 640 A{r} {r} 0 0 1 {2330+r} 640" fill="none" stroke="{c}" stroke-width="22" stroke-linecap="round"/>')
    bd.decor("rainbow", 2110, 410, 440, 250, rain)
    castle = [rect(3010, 300, 480, 340, CREAM, 14, 6, WOOD), rect(3090, 440, 320, 150, LAV, 6, 5), rect(3070, 380, 60, 210, "#CDBBEF", 8, 5),
              rect(3370, 380, 60, 210, "#CDBBEF", 8, 5), path("M3060 380 l40 -50 l40 50 z M3360 380 l40 -50 l40 50 z", CORAL, 4),
              path("M3190 590 l0 -70 q40 -40 80 0 l0 70 z", WOOD, 4), circ(3330, 360, 22, "#FFF1B8", 0),
              path("M3150 360 l6 12 l13 2 l-10 9 l2 13 l-11 -7 l-11 7 l2 -13 l-10 -9 l13 -2 z", SUN, 0)]
    bd.decor("castle", 3000, 290, 500, 360, castle)


def rugs(bd):
    def rug(name, cx, cy, rx, ry, base, ring, dash, x_pad=20):
        b = [ell(cx, cy, rx, ry, base, 5, COCOA, 0.95),
             f'<ellipse cx="{cx}" cy="{cy}" rx="{rx*0.8}" ry="{ry*0.72}" fill="none" stroke="{CREAM}" stroke-width="8" stroke-dasharray="26 18"/>',
             ell(cx, cy, rx * 0.5, ry * 0.4, dash, 0, COCOA, 0.45)]
        bd.decor(name, int(cx - rx - x_pad), int(cy - ry - 12), int(rx * 2 + x_pad * 2), int(ry * 2 + 24), b)
    rug("rug_sleep", 1000, 1190, 700, 66, "#CDBBEF", LAV, CORAL)
    rug("rug_play", 3150, 1190, 700, 66, "#FFE08A", SUN, SKY)
    mat = []                                                                 # open floor: foam tiles in perspective
    cols = [CORAL, SUN, MINT, SKY]
    for r in range(3):
        for c in range(6):
            y0, y1 = 1096 + r * 52, 1148 + r * 52
            inset0, inset1 = (1 - r / 3) * 36, (1 - (r + 1) / 3) * 36
            xa, xb = 6330 + c * 160 + (1 - r / 3) * 0, 6330 + (c + 1) * 160
            mat.append(f'<path d="M{xa + 0:.0f} {y0} L{xb:.0f} {y0} L{xb + 4:.0f} {y1} L{xa - 4:.0f} {y1} Z" fill="{cols[(r + c) % 4]}" stroke="{COCOA}" stroke-width="4" stroke-linejoin="round" fill-opacity="0.9"/>')
    bd.decor("mat", 6310, 1080, 1000, 200, mat)


def creative(bd):
    easel = [path("M5200 1050 L5250 600 M5380 1050 L5330 600 M5290 1052 L5290 640", "none", 14, WOOD_D),
             rect(5170, 700, 240, 24, WOOD, 8), rect(5190, 380, 200, 310, "#FFFFFF", 10, 6, WOOD),
             path("M5220 640 q30 -120 70 -60 q30 -90 60 0 l0 40 z", MINT, 0), circ(5250, 440, 28, SUN, 0), path("M5215 660 l160 0", "none", 8, SKY),
             rect(5190, 690, 200, 10, WOOD_D, 4, 4)]
    bd.decor("easel", 5150, 360, 280, 700, easel)
    gal = [path("M5560 270 Q5960 350 6360 270", "none", 4, WOOD)]
    for i, (x, c, sh) in enumerate(((5640, SKY, 0), (5800, CORAL, 1), (5960, SUN, 2), (6120, MINT, 3), (6260, LAV, 4))):
        y = 270 + 80 * math.sin(math.pi * (x - 5560) / 800)
        gal.append(rect(x - 55, y + 10, 110, 130, CREAM, 6, 5, WOOD) + circ(x, y + 55, 22, c, 0) + path(f"M{x-40} {y+120} l30 -36 l24 22 l26 -30 l26 44 z", c, 0))
        gal.append(circ(x, y + 8, 6, COCOA, 0))
    bd.decor("gallery", 5500, 250, 900, 340, gal)
    mirror = [rect(4930, 360, 150, 620, "#D6EEF8", 70, 7, WOOD), path("M4960 440 l60 -50 M4960 560 l90 -80", "none", 6, "#FFFFFF"), rect(4950, 975, 110, 16, WOOD_D, 6, 4)]
    bd.decor("mirror", 4915, 345, 180, 660, mirror)
    chart = [rect(6500, 330, 110, 640, CREAM, 14, 6, WOOD)]
    for i in range(9):
        y = 930 - i * 70
        chart.append(path(f"M6500 {y} l{36 if i % 2 else 52} 0", "none", 5, COCOA) + circ(6575, y - 20, 6, (CORAL, SUN, MINT)[i % 3], 0))
    bd.decor("chart", 6490, 320, 130, 660, chart)


def door(bd):
    x, y = 7440, 330
    b = [rect(x - 24, y - 24, 240, 770, "#F5E6C8", 14, 7, WOOD), rect(x, y, 192, 722, CORAL, 12, 5), rect(x + 20, y + 24, 152, 300, "#F4A090", 10, 3),
         rect(x + 20, y + 350, 152, 340, "#F4A090", 10, 3), circ(x + 160, y + 400, 12, SUN, 4), hl(x + 32, y + 36, 70, 6, 0.5),
         rect(x - 24, y + 722, 240, 18, STONE, 6, 5)]
    bd.decor("door", x - 40, y - 40, 272, 800, b)


def build(pivots):
    import json
    bd = Backdrop("rooms/bedroom", "bedroom")
    far_layer(bd)
    bd.write_far()
    tile = garland_tile(bd)
    window(bd); pictures(bd); rugs(bd); creative(bd); door(bd)
    for x in (1280, 2560, 6400):                                          # reuse of one texture: more panels, no extra memory
        bd.panels.append({"file": tile["file"], "x": x, "y": 0, "w": 1280, "h": 240, "tw": 1280, "th": 240})
    bd.save(os.path.join(HERE, "panels.json"))
    for p in bd.panels:
        pivots[p["file"]] = ["rooms/bedroom", p["tw"], p["th"], 0, 0]
