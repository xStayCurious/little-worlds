#!/usr/bin/env python3
"""Generates the character rig art (T10). Deterministic, no dependencies.

Run from the repo root:  python3 art-src/characters/gen_art.py
Writes SVGs to assets/core/characters/{body,hair,face}/ and layout.json (canvas sizes) for gen_content.py.

Colour model (see shaders/palette_swap.gdshader): GREY pixels are recoloured from the def's palette
(0.5 = the base colour, darker = shade, lighter = highlight; pure white stays white); COLOURED pixels (cocoa
outlines, shorts, shoes, mouth) pass through unchanged. So skin and hair are drawn in greys + cocoa outline.
Every face layer (head, hair_back, hair_front, eyes, mouth) shares ONE canvas and pivot, so they register exactly.
"""
import json, os

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets", "core", "characters")
COCOA, CREAM, CORAL, SUN, MINT, SKY = "#5B3B2E", "#FFF4E0", "#F27C6B", "#FFD15C", "#8FD6B4", "#7CC3F0"
G_BASE, G_SHADE, G_LIGHT = "#808080", "#626262", "#B2B2B2"   # greys: the recolour ramp
SW = 4
LAYOUT = {}


def svg(w, h, body):
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">\n{body}\n</svg>\n'


def put(folder, name, w, h, body):
    d = os.path.join(OUT, folder)
    os.makedirs(d, exist_ok=True)
    open(os.path.join(d, name + ".svg"), "w").write(svg(w, h, body))
    LAYOUT[name] = [folder, w, h]


def sk(shape_attrs, fill=G_BASE, sw=SW):
    return f'<{shape_attrs} fill="{fill}" stroke="{COCOA}" stroke-width="{sw}" stroke-linejoin="round" stroke-linecap="round"/>'


def p(d, fill="none", sw=SW, stroke=COCOA, op=None):
    o = f' fill-opacity="{op}"' if op is not None else ""
    return f'<path d="{d}" fill="{fill}"{o} stroke="{stroke}" stroke-width="{sw}" stroke-linejoin="round" stroke-linecap="round"/>' if sw else f'<path d="{d}" fill="{fill}"{o}/>'


def ell(cx, cy, rx, ry, fill, sw=SW, op=None):
    o = f' fill-opacity="{op}"' if op is not None else ""
    s = f' stroke="{COCOA}" stroke-width="{sw}"' if sw else ""
    return f'<ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}" fill="{fill}"{o}{s}/>'


def rr(x, y, w, h, r, fill, sw=SW):
    s = f' stroke="{COCOA}" stroke-width="{sw}"' if sw else ""
    return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{fill}"{s}/>'


# ------------------------------------------------------------------ body (canvas sizes are the rig's contract;
# pivots live in scripts/character/part_layout.gd)
def body():
    # hip: pelvis with mint shorts (coloured, not recoloured)
    put("body", "hip", 96, 56, rr(6, 6, 84, 44, 18, MINT) + rr(6, 6, 84, 12, 6, SUN, 3) + p("M48 22 L48 50", "none", 3))
    # torso: skin shoulders, cream undershirt with a sky stripe
    put("body", "torso", 92, 96,
        p("M10 92 L8 28 Q8 6 30 6 L62 6 Q84 6 84 28 L82 92 Z", CREAM) +
        p("M8 30 Q8 6 30 6 L36 6 Q46 22 56 6 L62 6 Q84 6 84 30 Q70 22 46 28 Q22 22 8 30 Z", G_BASE) +
        rr(9, 58, 74, 12, 0, SKY, 3) + p("M10 92 L82 92", "none", SW))
    put("body", "neck", 34, 30, rr(5, 2, 24, 26, 8, G_SHADE))
    put("body", "arm_upper", 30, 54, rr(4, 4, 22, 46, 11, G_BASE))
    put("body", "arm_lower", 26, 46, rr(4, 4, 18, 38, 9, G_BASE))
    put("body", "hand", 30, 30, ell(15, 14, 11, 11, G_BASE) + p("M10 8 Q15 4 20 8", "none", 3, G_LIGHT))
    put("body", "leg_upper", 30, 58, rr(4, 4, 22, 50, 11, G_BASE))
    put("body", "leg_lower", 26, 40, rr(4, 4, 18, 32, 9, G_BASE) + rr(4, 20, 18, 12, 0, CREAM, 0) + p("M4 20 L22 20", "none", 3))
    put("body", "foot", 48, 20, p("M6 4 L42 4 Q46 4 46 10 Q46 16 40 16 L10 16 Q4 16 4 10 Q4 4 6 4 Z", CORAL) + p("M6 14 L42 14", "none", 3, CREAM))


# ------------------------------------------------------------------ head layers: canvas 160x140, pivot (80,132)
HW, HH = 160, 140
CX, CY = 80, 76     # head centre


def head():
    b = [ell(30, 84, 9, 12, G_BASE), ell(130, 84, 9, 12, G_BASE),        # ears
         ell(CX, CY, 52, 54, G_BASE),
         p("M44 100 Q80 128 116 100", "none", 5, G_SHADE),                  # chin shade
         ell(58, 99, 10, 6, "#F59A8C", 0), ell(102, 99, 10, 6, "#F59A8C", 0),   # cheeks (opaque: no alpha blending in recoloured parts)
         p("M52 46 Q62 36 74 36", "none", 6, G_LIGHT)]                      # highlight
    put("face", "head", HW, HH, "\n".join(b))


def hair_styles():
    # each style: (back, front); all in grey so the palette recolours them
    # 1 puffs: two cloud puffs and a curly fringe
    puffs_b = ell(CX, 66, 58, 58, G_SHADE) + ell(30, 30, 26, 26, G_BASE) + ell(130, 30, 26, 26, G_BASE)
    puffs_f = (p("M30 74 Q26 40 54 28 Q80 18 106 28 Q134 40 130 74 Q118 52 100 56 Q90 46 80 58 Q70 46 60 56 Q42 52 30 74 Z", G_BASE) +
               ell(54, 36, 12, 12, G_BASE) + ell(80, 26, 13, 13, G_BASE) + ell(106, 36, 12, 12, G_BASE) +
               p("M60 36 Q70 28 80 28", "none", 5, G_LIGHT))
    # 2 swoop: short with a side-swept fringe
    swoop_b = ell(CX, 62, 56, 52, G_SHADE)
    swoop_f = (p("M28 76 Q22 34 62 22 Q106 14 130 50 Q134 64 132 78 Q120 56 98 52 Q78 66 52 56 Q40 60 28 76 Z", G_BASE) +
               p("M52 34 Q74 24 96 30", "none", 6, G_LIGHT))
    # 3 bob: chin-length panels, straight bangs
    bob_b = p("M24 70 Q24 20 80 18 Q136 20 136 70 L138 116 Q138 128 124 128 L36 128 Q22 128 22 116 Z", G_SHADE)
    bob_f = (p("M26 74 Q24 28 80 22 Q136 28 134 74 Q120 52 80 54 Q40 52 26 74 Z", G_BASE) +
             p("M44 36 Q66 26 88 30", "none", 6, G_LIGHT))
    # 4 topknot: bun on top, centre part
    knot_b = ell(CX, 22, 22, 20, G_BASE) + ell(CX, 66, 55, 55, G_SHADE)
    knot_f = (p("M28 74 Q24 34 80 28 Q136 34 132 74 Q112 50 80 50 Q48 50 28 74 Z", G_BASE) + p("M80 30 L80 50", "none", 4) +
              p("M44 40 Q60 30 72 32", "none", 6, G_LIGHT))
    for name, back, front in (("puffs", puffs_b, puffs_f), ("swoop", swoop_b, swoop_f), ("bob", bob_b, bob_f), ("topknot", knot_b, knot_f)):
        put("hair", "hair_%s_back" % name, HW, HH, back)
        put("hair", "hair_%s_front" % name, HW, HH, front)


def face_layers():
    def eye(cx, kind):
        if kind == "neutral":
            return ell(cx, 82, 11, 13, "#FFFFFF", 3) + ell(cx, 84, 8, 9, "#808080", 0) + ell(cx, 85, 4.5, 5, COCOA, 0) + ell(cx - 3, 80, 2.6, 2.6, "#FFFFFF", 0)
        if kind == "blink":  # a texture swap, never a scale: scaled eyes can leave the head
            return p(f"M{cx-11} 83 Q{cx} 90 {cx+11} 83", "none", 5)
        if kind == "happy":
            return p(f"M{cx-11} 86 Q{cx} 68 {cx+11} 86", "none", 5)
        if kind == "surprised":
            return ell(cx, 82, 13, 16, "#FFFFFF", 3) + ell(cx, 83, 8, 9, "#808080", 0) + ell(cx, 84, 4, 4.5, COCOA, 0) + ell(cx - 3, 78, 2.6, 2.6, "#FFFFFF", 0)
        return p(f"M{cx-11} 80 Q{cx} 92 {cx+11} 80", "none", 5) + p(f"M{cx-11} 80 l-4 5 M{cx+11} 80 l4 5", "none", 3)  # sleepy
    def brows(kind):
        y = {"blink": 62, "neutral": 62, "happy": 56, "surprised": 50, "sleepy": 66}[kind]
        tilt = {"blink": 0, "neutral": 0, "happy": -3, "surprised": -2, "sleepy": 4}[kind]
        return p(f"M50 {y+tilt} Q60 {y-5} 70 {y}", "none", 4) + p(f"M90 {y} Q100 {y-5} 110 {y+tilt}", "none", 4)
    def mouth(kind):
        if kind == "neutral":
            return p("M68 108 Q80 118 92 108", "none", 4)
        if kind == "happy":
            return p("M62 104 Q80 128 98 104 Z", "#D95F5F", 4) + p("M66 105 L94 105", "none", 3, "#FFFFFF") + p("M70 116 Q80 122 90 116", "none", 3, "#F8A5A0")
        if kind == "surprised":
            return ell(80, 112, 8, 10, "#8E3B3B", 4)
        return p("M72 110 L88 110", "none", 4)
    for kind in ("neutral", "happy", "surprised", "sleepy", "blink"):
        put("face", "eyes_" + kind, HW, HH, eye(60, kind) + eye(100, kind) + brows(kind))
        if kind != "blink":
            put("face", "mouth_" + kind, HW, HH, mouth(kind))


if __name__ == "__main__":
    body(); head(); hair_styles(); face_layers()
    json.dump(LAYOUT, open(os.path.join(os.path.dirname(__file__), "layout.json"), "w"), indent=1, sort_keys=True)
    print("wrote", len(LAYOUT), "svgs")
