#!/usr/bin/env python3
"""Generates the Bedroom SVG art (T13). Deterministic, no randomness, no dependencies.

Run from the repo root:  python3 art-src/bedroom/gen_art.py
Writes SVGs to assets/core/{rooms,furniture,toys}/. Style: ART_GUIDE (flat, rounded, one cocoa outline tone,
one highlight, one shadow shape). Every object canvas is cropped with 8 px padding and its pivot is bottom-centre
of the ground contact; PIVOTS below is read by gen_content.py so art and defs cannot drift apart.
"""
import json, math, os, sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
COCOA, CREAM, PEACH, CORAL, SUN, MINT, SKY, LAV, WOOD, WOOD_D, NIGHT = (
    "#5B3B2E", "#FFF4E0", "#FFC9A8", "#F27C6B", "#FFD15C", "#8FD6B4", "#7CC3F0", "#B9A3E3", "#C98B5B", "#B87A4B", "#2E3559")
W = 5  # outline width
PIVOTS: dict = {}  # name -> [w, h, pivot_x, pivot_y]


def svg(w: int, h: int, body: str) -> str:
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">\n{body}\n</svg>\n'


def rect(x, y, w, h, fill, r=0, sw=W, stroke=COCOA, extra=""):
    s = f' stroke="{stroke}" stroke-width="{sw}"' if sw else ""
    return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{fill}"{s}{extra}/>'


def circ(cx, cy, r, fill, sw=W, stroke=COCOA):
    s = f' stroke="{stroke}" stroke-width="{sw}"' if sw else ""
    return f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="{fill}"{s}/>'


def path(d, fill="none", sw=W, stroke=COCOA, cap="round"):
    s = f' stroke="{stroke}" stroke-width="{sw}" stroke-linecap="{cap}" stroke-linejoin="round"' if sw else ""
    return f'<path d="{d}" fill="{fill}"{s}/>'


def hl(x, y, w, h=6, op=0.55):  # soft highlight bar
    return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{h/2}" fill="#FFFFFF" fill-opacity="{op}"/>'


def write(cat: str, name: str, w: int, h: int, px: int, py: int, body: str) -> None:
    d = os.path.join(ROOT, "assets", "core", cat)
    os.makedirs(d, exist_ok=True)
    with open(os.path.join(d, name + ".svg"), "w") as f:
        f.write(svg(w, h, body))
    PIVOTS[name] = [cat, w, h, px, py]


# ---------------------------------------------------------------- furniture
def bed():
    w, h = 560, 400  # pivot bottom-centre (280, 392); mattress top at y=192 (200 above floor)
    b = []
    b.append(rect(14, 24, 56, 368, WOOD, 20))                         # headboard post
    b.append(rect(22, 40, 40, 200, WOOD_D, 14, 0))
    b.append(rect(14, 24, 56, 36, "#D9A070", 18))                      # head cap
    b.append(rect(488, 150, 56, 242, WOOD, 20))                        # footboard post
    b.append(rect(70, 238, 420, 40, WOOD_D, 8))                        # side rail
    b.append(rect(66, 160, 430, 78, CREAM, 26))                        # mattress
    b.append(rect(66, 190, 430, 48, MINT, 22))                         # blanket
    b.append(path("M96 190 q22 -16 44 0 t44 0 t44 0 t44 0 t44 0 t44 0 t44 0", "none", 5))  # blanket scallop
    b.append(hl(86, 168, 120, 7))
    b.append(rect(78, 122, 150, 62, "#FFFFFF", 28))                    # pillow
    b.append(hl(100, 134, 80, 7, 0.8))
    for x in (270, 340, 410):                                          # blanket dots
        b.append(circ(x, 214, 9, SUN, 4))
    b.append(rect(34, 360, 40, 32, WOOD_D, 8))                         # feet
    b.append(rect(488, 360, 56, 32, WOOD_D, 8))
    write("furniture", "bed", w, h, 280, 394.5, "\n".join(b))


def wardrobe():
    w, h = 360, 600  # pivot (180, 592)
    b = [rect(8, 40, 344, 520, WOOD, 22),
         rect(8, 8, 344, 56, "#D9A070", 22),
         rect(26, 84, 150, 456, WOOD_D, 12), rect(184, 84, 150, 456, WOOD_D, 12),
         rect(40, 100, 122, 190, "#D9A070", 10, 4), rect(198, 100, 122, 190, "#D9A070", 10, 4),
         rect(40, 310, 122, 210, "#D9A070", 10, 4), rect(198, 310, 122, 210, "#D9A070", 10, 4),
         circ(160, 300, 11, SUN, 4), circ(200, 300, 11, SUN, 4),
         hl(52, 112, 70, 7, 0.5), hl(210, 112, 70, 7, 0.5),
         rect(30, 556, 56, 36, WOOD_D, 8), rect(274, 556, 56, 36, WOOD_D, 8)]
    write("furniture", "wardrobe", w, h, 180, 594.5, "\n".join(b))


def toy_box():
    w, h = 300, 220  # pivot (150, 212); container
    b = [rect(8, 60, 284, 152, CORAL, 20),
         rect(8, 24, 284, 52, "#F59A8C", 20),
         rect(8, 100, 284, 14, SUN, 0, 4), rect(8, 150, 284, 14, SUN, 0, 4),
         path("M120 24 l30 -14 l30 14", "none", 5), circ(150, 66, 14, CREAM, 4),
         hl(24, 34, 90, 7, 0.6), rect(22, 196, 44, 16, WOOD_D, 6), rect(234, 196, 44, 16, WOOD_D, 6)]
    # star decal
    b.append(path("M150 118 l7 14 l16 2 l-12 11 l3 16 l-14 -8 l-14 8 l3 -16 l-12 -11 l16 -2 z", SUN, 4))
    write("furniture", "toy_box", w, h, 150, 214.5, "\n".join(b))


def shelf():
    w, h = 400, 64  # wall shelf; pivot (200, 56) = bottom-centre; top edge at y=10
    b = [rect(8, 10, 384, 28, WOOD, 12), rect(8, 34, 384, 8, WOOD_D, 3, 4),
         rect(40, 42, 22, 16, WOOD_D, 5), rect(338, 42, 22, 16, WOOD_D, 5), hl(24, 16, 120, 6, 0.55)]
    write("furniture", "shelf", w, h, 200, 60.5, "\n".join(b))


def lamp(on: bool):
    w, h = 200, 360  # pivot (100, 352); a table-style floor lamp
    shade = SUN if on else LAV
    b = []
    if on:
        b.append('<circle cx="100" cy="130" r="92" fill="#FFD15C" fill-opacity="0.22"/>')
        b.append('<circle cx="100" cy="130" r="64" fill="#FFD15C" fill-opacity="0.22"/>')
    b += [rect(96, 150, 10, 150, WOOD_D, 5, 4), rect(46, 308, 108, 36, WOOD, 16),
          path("M62 150 L78 40 L122 40 L138 150 Z", shade, 5), hl(84, 52, 28, 6, 0.6)]
    if on:
        b.append(circ(100, 96, 18, "#FFF4E0", 4))
    write("furniture", "lamp_" + ("on" if on else "off"), w, h, 100, 346.5, "\n".join(b))


def curtains(open_: bool):
    # Wall decor over the window: 420 wide x 560 tall; pivot (210, 552) bottom-centre. Closed = both panels drawn
    # together over the window; open = panels pulled to the sides, window visible between them.
    w, h = 460, 560
    b = [rect(10, 8, 440, 26, WOOD, 12)]                                # rod
    b += [circ(14, 21, 13, SUN, 4), circ(446, 21, 13, SUN, 4)]
    def panel(x0, x1, fill):
        out = [rect(x0, 30, x1 - x0, 520, fill, 16)]
        n = max(2, int((x1 - x0) // 44))
        step = (x1 - x0) / n
        for i in range(1, n):
            out.append(path(f"M{x0 + i*step:.0f} 46 L{x0 + i*step:.0f} 536", "none", 3))
        out.append(hl(x0 + 12, 44, 40, 6, 0.45))
        return out
    if open_:
        b += panel(20, 130, CORAL) + panel(330, 440, CORAL)
        b += [path("M20 330 q55 -22 110 0", "none", 5), path("M330 330 q55 -22 110 0", "none", 5)]  # tie-backs
        b += [rect(20, 322, 110, 22, SUN, 11, 4), rect(330, 322, 110, 22, SUN, 11, 4)]
    else:
        b += panel(20, 232, CORAL) + panel(228, 440, "#F59A8C")
    write("furniture", "curtains_" + ("open" if open_ else "closed"), w, h, 230, 552, "\n".join(b))


# ---------------------------------------------------------------- toys
def teddy():
    w, h = 140, 160  # pivot (70, 152)
    f, dk = "#D9A070", "#B87A4B"
    b = [circ(30, 40, 20, f), circ(110, 40, 20, f), circ(30, 40, 9, dk, 0), circ(110, 40, 9, dk, 0),
         rect(24, 88, 92, 62, f, 30),
         circ(70, 62, 40, f), circ(70, 78, 18, CREAM, 4),
         circ(55, 56, 5, COCOA, 0), circ(85, 56, 5, COCOA, 0), circ(70, 72, 6, COCOA, 0),
         path("M62 84 q8 7 16 0", "none", 4),
         circ(30, 128, 17, f), circ(110, 128, 17, f),
         path("M54 98 l32 0 l-16 14 z", CORAL, 4)]  # bow tie
    write("toys", "teddy", w, h, 70, 152.5, "\n".join(b))


def book():
    w, h = 130, 100  # lying flat; pivot (65, 92)
    b = [rect(8, 14, 114, 78, SKY, 10), rect(8, 70, 114, 22, CREAM, 6, 4), rect(8, 14, 20, 78, "#5FA9DB", 8, 4),
         path("M44 36 l8 -14 l8 14 z", SUN, 4), rect(44, 40, 60, 12, "#FFFFFF", 6, 0), hl(60, 20, 50, 5, 0.6)]
    write("toys", "book", w, h, 65, 94.5, "\n".join(b))


def blocks():
    w, h = 196, 176  # three stacked blocks pyramid; pivot (98, 168)
    b = [rect(8, 96, 84, 72, SUN, 10), rect(104, 96, 84, 72, MINT, 10), rect(56, 24, 84, 72, CORAL, 10),
         circ(50, 132, 18, "#FFFFFF", 0), circ(146, 132, 18, "#FFFFFF", 0), path("M98 46 l12 20 l-24 0 z", CREAM, 4),
         hl(18, 104, 40, 6, 0.6), hl(114, 104, 40, 6, 0.6), hl(66, 32, 40, 6, 0.6)]
    write("toys", "blocks", w, h, 98, 170.5, "\n".join(b))


def toy_ball():
    w, h = 96, 96  # beach ball: circle r=40 at (48,48), outer bottom at 90.5 = pivot
    wedge = lambda d, c: path(d, c, 0)
    b = [circ(48, 48, 40, CREAM, 0),
         wedge("M48 48 L48 8 A40 40 0 0 1 82.6 28 Z", CORAL), wedge("M48 48 L82.6 68 A40 40 0 0 1 48 88 Z", CORAL),
         wedge("M48 48 L13.4 68 A40 40 0 0 1 13.4 28 Z", CORAL),
         wedge("M48 48 L82.6 28 A40 40 0 0 1 82.6 68 Z", SUN), wedge("M48 48 L48 88 A40 40 0 0 1 13.4 68 Z", SUN),
         wedge("M48 48 L13.4 28 A40 40 0 0 1 48 8 Z", SKY),
         circ(48, 48, 40, "none", W), circ(48, 48, 7, CREAM, 4),
         '<ellipse cx="32" cy="26" rx="9" ry="5" fill="#FFFFFF" fill-opacity="0.65"/>']
    write("toys", "toy_ball", w, h, 48, 90.5, "\n".join(b))


def toy_car():
    w, h = 170, 100  # pivot (85, 92); wheels touch the bottom
    b = [rect(8, 40, 154, 38, MINT, 16), path("M44 40 q10 -30 40 -30 q26 0 36 30 z", "#8FD6B4", 5),
         path("M56 40 q6 -20 26 -20 l0 20 z", SKY, 4), path("M90 40 l0 -20 q18 0 26 20 z", SKY, 4),
         circ(48, 76, 14, COCOA, 0), circ(48, 76, 6, SUN, 0), circ(122, 76, 14, COCOA, 0), circ(122, 76, 6, SUN, 0),
         hl(22, 48, 50, 5, 0.6)]
    write("toys", "toy_car", w, h, 85, 90, "\n".join(b))


def duck():
    w, h = 130, 120  # rubber duck; body ellipse bottom outer edge = 112.5 = pivot
    b = [path("M92 56 q18 -2 28 -12 q-2 24 -18 36 z", SUN, 5),                  # tail
         '<ellipse cx="62" cy="80" rx="48" ry="32" fill="#FFD15C" stroke="#5B3B2E" stroke-width="5"/>',
         circ(78, 40, 26, SUN), path("M98 40 q22 -2 22 8 q-12 8 -24 0 z", CORAL, 4),
         circ(84, 34, 4, COCOA, 0), path("M24 78 q16 -22 40 -2 q-12 22 -40 2 z", "#F5B93F", 4), hl(60, 20, 18, 5, 0.6)]
    write("toys", "duck", w, h, 62, 112.5, "\n".join(b))


# ---------------------------------------------------------------- enrichment pass: plush toys, pillow, books
def bunny():
    w, h = 130, 190  # pivot (65, 182.5)
    f, ear = "#F7E4EE", "#F4B6C8"
    b = [rect(30, 6, 26, 78, f, 13), rect(74, 6, 26, 78, f, 13), rect(37, 16, 12, 56, ear, 6, 0), rect(81, 16, 12, 56, ear, 6, 0),
         rect(22, 116, 86, 66, f, 32), circ(65, 98, 40, f), ell_(65, 112, 18, 12, "#FFFFFF"),
         circ(51, 92, 5, COCOA, 0), circ(79, 92, 5, COCOA, 0), circ(65, 106, 6, CORAL, 0), path("M58 114 q7 7 14 0", "none", 4),
         circ(40, 108, 7, "#F9C4D2", 0), circ(90, 108, 7, "#F9C4D2", 0),
         circ(28, 160, 16, f), circ(102, 160, 16, f), hl(50, 70, 30, 6, 0.7)]
    write("toys", "plush_bunny", w, h, 65, 182.5, "\n".join(b))


def ell_(cx, cy, rx, ry, fill, sw=W):
    return f'<ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}" fill="{fill}" stroke="{COCOA}" stroke-width="{sw}"/>'


def elephant():
    w, h = 190, 170  # pivot (95, 162.5)
    f, dk = "#C7D3F0", "#A9B9E3"
    b = [circ(40, 70, 36, dk), circ(150, 70, 36, dk), circ(40, 70, 20, "#F4B6C8", 0), circ(150, 70, 20, "#F4B6C8", 0),
         rect(30, 90, 130, 70, f, 34), circ(95, 70, 46, f),
         path("M80 86 Q70 140 96 144 Q116 146 112 126", "none", 22, COCOA), path("M80 86 Q70 140 96 144 Q116 146 112 126", "none", 14, f),
         circ(78, 64, 5.5, COCOA, 0), circ(112, 64, 5.5, COCOA, 0), circ(66, 80, 7, "#F9C4D2", 0), circ(124, 80, 7, "#F9C4D2", 0),
         rect(38, 140, 34, 22, dk, 10), rect(118, 140, 34, 22, dk, 10), hl(76, 36, 30, 6, 0.7)]
    write("toys", "plush_elephant", w, h, 95, 162.5, "\n".join(b))


def penguin():
    w, h = 110, 150  # pivot (55, 142.5)
    b = [ell_(55, 88, 40, 54, "#4B5B8C"), ell_(55, 98, 26, 40, "#FFF4E0", 4), circ(55, 44, 30, "#4B5B8C"),
         circ(44, 40, 5, "#FFFFFF", 3), circ(66, 40, 5, "#FFFFFF", 3), circ(44, 40, 2.4, COCOA, 0), circ(66, 40, 2.4, COCOA, 0),
         path("M45 52 L65 52 L55 66 Z", "#F5A53C", 4), ell_(30, 132, 16, 8, "#F5A53C", 4), ell_(80, 132, 16, 8, "#F5A53C", 4),
         path("M18 82 q-14 20 -4 40 q14 -8 14 -34", "#3E4A78", 4), path("M92 82 q14 20 4 40 q-14 -8 -14 -34", "#3E4A78", 4), hl(40, 20, 20, 5, 0.5)]
    write("toys", "plush_penguin", w, h, 55, 142.5, "\n".join(b))


def pillow():
    w, h = 140, 80  # pivot (70, 72.5)
    b = [path("M14 40 Q10 14 40 12 Q70 8 100 12 Q130 14 126 40 Q130 66 100 70 Q70 74 40 70 Q10 66 14 40 Z", "#D6C8F0"),
         path("M70 24 l7 15 l16 2 l-12 11 l4 16 l-15 -9 l-15 9 l4 -16 l-12 -11 l16 -2 z", SUN, 4), hl(26, 18, 40, 6, 0.6)]
    write("toys", "pillow_star", w, h, 70, 72.5, "\n".join(b))


def book_stack():
    w, h = 150, 110  # pivot (75, 102.5)
    b = []
    for (x, y, ww, c, band) in ((10, 66, 126, CORAL, SUN), (22, 38, 112, MINT, CREAM), (4, 10, 120, SKY, CORAL)):
        b += [rect(x, y, ww, 30, c, 8), rect(x + ww - 24, y + 2, 22, 26, CREAM, 5, 3), rect(x + 8, y + 8, 22, 14, band, 4, 0), hl(x + 36, y + 6, 40, 5, 0.6)]
    write("toys", "book_stack", w, h, 75, 102.5, "\n".join(b))


# ---------------------------------------------------------------- room background
def room():
    W_, H_ = 2560, 1440
    FLOOR = 1060
    b = []
    # wall: soft cream with a pale-peach wainscot; kept low contrast so props stand out
    b.append(f'<rect width="{W_}" height="{FLOOR}" fill="#FDEFD8"/>')
    b.append(f'<rect y="{FLOOR-280}" width="{W_}" height="280" fill="#F9E0C4"/>')
    b.append(f'<rect y="{FLOOR-284}" width="{W_}" height="8" fill="#E8C7A0"/>')
    for x in range(40, W_, 160):                                          # tiny wallpaper stars above the wainscot
        for y, dx in ((140, 0), (300, 80), (480, 0), (640, 80)):
            cx = x + dx
            b.append(f'<path d="M{cx} {y-10} l3 7 l8 1 l-6 5 l2 8 l-7 -4 l-7 4 l2 -8 l-6 -5 l8 -1 z" fill="#F4D9B0"/>')
    # window (bay) behind the curtains: x 1350..1790 (curtains item is centred at 1570)
    b.append(rect(1350, 250, 440, 520, "#BFE3F7", 18, 8, "#C98B5B"))
    b.append(circ(1470, 410, 54, "#FFF1B8", 0))                            # sun
    b.append('<path d="M1360 700 q60 -80 130 -30 t140 -20 t150 10 l0 100 l-420 0 z" fill="#CFE9C8"/>')
    b.append(rect(1350, 250, 440, 520, "none", 18, 8, "#C98B5B"))
    b.append(f'<rect x="1566" y="250" width="8" height="520" fill="#C98B5B"/><rect x="1350" y="500" width="440" height="8" fill="#C98B5B"/>')
    b.append(rect(1330, 772, 480, 26, "#D9A070", 10, 5))                    # sill
    # pictures
    b.append(rect(330, 300, 200, 150, "#FFF4E0", 12, 6, "#C98B5B"))
    b.append('<circle cx="430" cy="372" r="30" fill="#FFD15C"/><path d="M340 440 l50 -50 l40 36 l40 -46 l50 60 z" fill="#8FD6B4"/>')
    b.append(rect(2020, 250, 130, 170, "#FFF4E0", 12, 6, "#C98B5B"))
    b.append('<path d="M2085 290 q-34 40 0 96 q-50 -10 -50 -48 q0 -36 50 -48 z" fill="#B9A3E3"/>')
    # enrichment: a wall clock and a little rainbow frame (static decoration)
    b.append(circ(1060, 360, 62, "#FFF4E0", 7, "#C98B5B") + circ(1060, 360, 52, "#FFFFFF", 0))
    for a in range(12):
        ang = a * math.pi / 6
        b.append(f'<circle cx="{1060 + math.sin(ang) * 42:.1f}" cy="{360 - math.cos(ang) * 42:.1f}" r="4" fill="#C98B5B"/>')
    b.append('<path d="M1060 360 L1060 326 M1060 360 L1086 372" stroke="#5B3B2E" stroke-width="7" stroke-linecap="round" fill="none"/><circle cx="1060" cy="360" r="6" fill="#F27C6B"/>')
    b.append(rect(720, 300, 150, 120, "#FFF4E0", 12, 6, "#C98B5B"))
    for i, c in enumerate((CORAL, SUN, MINT, SKY)):                       # four concentric arcs
        r = 52 - i * 9
        b.append(f'<path d="M{795 - r} 404 A{r} {r} 0 0 1 {795 + r} 404" fill="none" stroke="{c}" stroke-width="8" stroke-linecap="round"/>')
    # pennant garland across the top
    b.append('<path d="M0 90 Q640 288 1280 90 Q1920 288 2560 90" fill="none" stroke="#C98B5B" stroke-width="5"/>')
    cols = [CORAL, SUN, MINT, SKY, LAV]
    for i in range(32):                                                   # two sagging arcs, 16 pennants each
        x = (i + 0.5) * 80
        u = (x % 1280) / 1280
        y = 90 + 110 * math.sin(math.pi * u) * 0.9
        b.append(f'<path d="M{x-24:.0f} {y:.0f} l48 0 l-24 52 z" fill="{cols[i % 5]}" stroke="{COCOA}" stroke-width="4" stroke-linejoin="round"/>')
    # floor: warm wood planks with a long soft rug under the play area
    b.append(f'<rect y="{FLOOR}" width="{W_}" height="{H_-FLOOR}" fill="#F2BF8F"/>')
    for y in (1150, 1250, 1350):
        b.append(f'<rect y="{y}" width="{W_}" height="4" fill="#E2A874"/>')
    for x in range(0, W_, 320):
        for y0 in (FLOOR, 1150, 1250, 1350):
            off = 160 if (y0 // 100) % 2 else 0
            b.append(f'<rect x="{x+off}" y="{y0}" width="4" height="100" fill="#E2A874"/>')
    b.append(f'<rect y="{FLOOR-14}" width="{W_}" height="18" fill="#C98B5B"/>')        # baseboard
    b.append(f'<rect y="{FLOOR+4}" width="{W_}" height="6" fill="#B87A4B" fill-opacity="0.45"/>')  # floor shadow line
    b.append('<ellipse cx="1280" cy="1250" rx="680" ry="96" fill="#B9A3E3" fill-opacity="0.55" stroke="#5B3B2E" stroke-opacity="0.35" stroke-width="5"/>')
    b.append('<ellipse cx="1280" cy="1250" rx="540" ry="70" fill="none" stroke="#FFF4E0" stroke-opacity="0.8" stroke-width="8" stroke-dasharray="26 18"/>')
    b.append('<ellipse cx="1280" cy="1250" rx="360" ry="44" fill="#F27C6B" fill-opacity="0.35"/>')
    d = os.path.join(ROOT, "assets", "core", "rooms")
    os.makedirs(d, exist_ok=True)
    with open(os.path.join(d, "bedroom_bg.svg"), "w") as f:
        f.write(svg(W_, H_, "\n".join(b)))
    PIVOTS["bedroom_bg"] = ["rooms", W_, H_, 0, 0]


if __name__ == "__main__":
    bunny(); elephant(); penguin(); pillow(); book_stack()
    bed(); wardrobe(); toy_box(); shelf(); lamp(False); lamp(True); curtains(False); curtains(True)
    teddy(); book(); blocks(); toy_ball(); toy_car(); duck(); room()
    with open(os.path.join(os.path.dirname(__file__), "geometry.json"), "w") as f:
        json.dump(PIVOTS, f, indent=1, sort_keys=True)
    print("wrote", len(PIVOTS), "svgs")
