#!/usr/bin/env python3
"""Generates the Bedroom SVG art (T13). Deterministic, no randomness, no dependencies.

Run from the repo root:  python3 art-src/bedroom/gen_art.py
Writes SVGs to assets/core/{rooms,furniture,toys}/. Style: ART_GUIDE (flat, rounded, one cocoa outline tone,
one highlight, one shadow shape). Every object canvas is cropped with 8 px padding and its pivot is bottom-centre
of the ground contact; PIVOTS below is read by gen_content.py so art and defs cannot drift apart.
"""
import json, math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "shared"))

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


def craft_table():
    w, h = 480, 300  # T26: low table for drawing; pivot (240, 294.5); the clear middle of the top is the surface
    b = [rect(30, 96, 30, 196, WOOD_D, 10), rect(420, 96, 30, 196, WOOD_D, 10),
         rect(8, 62, 464, 40, WOOD, 14), rect(8, 94, 464, 10, WOOD_D, 4, 4), hl(24, 70, 150, 6, 0.55),
         rect(36, 20, 70, 44, "#F5B93F", 10), rect(44, 4, 8, 22, CORAL, 3, 3), rect(60, 8, 8, 20, SKY, 3, 3), rect(76, 2, 8, 24, MINT, 3, 3),
         rect(92, 10, 8, 18, LAV, 3, 3), hl(42, 28, 40, 5, 0.6),
         rect(340, 40, 110, 22, CREAM, 5, 4), path("M356 52 q14 -10 28 0 t28 0", "none", 4, CORAL), circ(436, 51, 5, SKY, 0),
         rect(20, 292, 40, 4, WOOD_D, 2, 0), rect(420, 292, 40, 4, WOOD_D, 2, 0)]
    write("furniture", "craft_table", w, h, 240, 294.5, "\n".join(b))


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


def toy_car(on: bool):
    # Both states share one canvas and pivot (C13): the lit car turns on its headlight, tail light and a warm cabin.
    w, h = 170, 100  # pivot (85, 90); wheels touch the bottom
    glass = "#FFE7A3" if on else SKY
    b = []
    if on:
        # T28: a brighter halo and three short rays keep "lights on" readable without leaving the shared canvas.
        b += ['<circle cx="152" cy="54" r="17" fill="#FFD15C" fill-opacity="0.35"/>', '<circle cx="152" cy="54" r="11" fill="#FFE79A" fill-opacity="0.6"/>',
              '<circle cx="17" cy="56" r="11" fill="#F27C6B" fill-opacity="0.3"/>',
              path("M162 41 L167 36 M164 54 L168 54 M162 67 L167 72", "none", 3.5, "#F0B93A")]
    b += [rect(8, 40, 154, 38, MINT, 16), path("M44 40 q10 -30 40 -30 q26 0 36 30 z", "#8FD6B4", 5),
          path("M56 40 q6 -20 26 -20 l0 20 z", glass, 4), path("M90 40 l0 -20 q18 0 26 20 z", glass, 4),
          rect(144, 48, 12, 12, SUN if on else CREAM, 6, 3), rect(12, 50, 10, 12, CORAL if on else "#F5B3A8", 5, 3),
          circ(48, 76, 14, COCOA, 0), circ(48, 76, 6, SUN, 0), circ(122, 76, 14, COCOA, 0), circ(122, 76, 6, SUN, 0),
          hl(22, 48, 50, 5, 0.6)]
    if on:
        b += [circ(148, 52, 2.5, "#FFFFFF", 0), hl(62, 26, 12, 4, 0.8), hl(96, 26, 10, 4, 0.8)]
    write("toys", "toy_car_on" if on else "toy_car", w, h, 85, 90, "\n".join(b))


def duck():
    w, h = 130, 120  # rubber duck; body ellipse bottom outer edge = 112.5 = pivot
    b = [path("M92 56 q18 -2 28 -12 q-2 24 -18 36 z", SUN, 5),                  # tail
         '<ellipse cx="62" cy="80" rx="48" ry="32" fill="#FFD15C" stroke="#5B3B2E" stroke-width="5"/>',
         circ(78, 40, 26, SUN), path("M98 40 q22 -2 22 8 q-12 8 -24 0 z", CORAL, 4),
         circ(84, 34, 4, COCOA, 0), path("M24 78 q16 -22 40 -2 q-12 22 -40 2 z", "#F5B93F", 4), hl(60, 20, 18, 5, 0.6)]
    write("toys", "duck", w, h, 62, 112.5, "\n".join(b))


def toy_train():
    w, h = 250, 120  # engine plus two wagons; wheels touch the bottom, pivot on the outer edge (bottom 112.5)
    b = [path("M92 70 L108 70 M170 70 L186 70", "none", 6, WOOD_D)]
    b += [rect(8, 46, 84, 50, SKY, 12), rect(8, 46, 84, 14, "#B8DEF6", 8, 0), circ(34, 100, 12, COCOA, 0), circ(34, 100, 5, SUN, 0), circ(68, 100, 12, COCOA, 0), circ(68, 100, 5, SUN, 0),
          rect(106, 46, 72, 50, SUN, 12), rect(106, 46, 72, 14, "#FFE79A", 8, 0), circ(126, 100, 12, COCOA, 0), circ(126, 100, 5, CORAL, 0), circ(160, 100, 12, COCOA, 0), circ(160, 100, 5, CORAL, 0)]
    b += [rect(186, 34, 56, 62, CORAL, 14), rect(184, 52, 60, 14, "#F7A395", 6, 0), rect(204, 12, 22, 26, WOOD_D, 7), rect(198, 8, 34, 10, COCOA, 5, 0),
          rect(188, 40, 26, 22, CREAM, 6, 4), circ(200, 100, 12, COCOA, 0), circ(200, 100, 5, SUN, 0), circ(228, 100, 12, COCOA, 0), circ(228, 100, 5, SUN, 0),
          hl(14, 52, 50, 5, 0.6), hl(112, 52, 36, 5, 0.6)]
    write("toys", "toy_train", w, h, 125, 112.5, "\n".join(b))


def stacking_rings():
    w, h = 110, 190  # a post with five soft rings, tallest ring at the bottom; pivot at the base (outer edge 182.5)
    b = [rect(48, 20, 14, 150, WOOD, 6), rect(14, 164, 82, 18, WOOD_D, 8)]
    for y, wd, col in ((140, 90, CORAL), (114, 78, SUN), (90, 66, MINT), (68, 54, SKY)):
        b.append(rect(55 - wd / 2, y, wd, 26, col, 13) + hl(55 - wd / 2 + 10, y + 5, wd * 0.3, 5, 0.6))
    b.append(circ(55, 28, 20, LAV) + hl(44, 16, 12, 5, 0.7))
    write("toys", "stacking_rings", w, h, 55, 184.5, "\n".join(b))


if __name__ == "__main__":
    bed(); wardrobe(); toy_box(); shelf(); lamp(False); lamp(True); curtains(False); curtains(True)
    craft_table(); teddy(); book(); blocks(); toy_ball(); toy_car(False); toy_car(True); duck(); toy_train(); stacking_rings()
    import gen_room; gen_room.build(PIVOTS)
    with open(os.path.join(os.path.dirname(__file__), "geometry.json"), "w") as f:
        json.dump(PIVOTS, f, indent=1, sort_keys=True)
    print("wrote", len(PIVOTS), "svgs")
