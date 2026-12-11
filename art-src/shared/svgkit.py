"""Tiny SVG helpers and the project palette shared by the art generators (ART_GUIDE style: flat, rounded, cocoa outline)."""
import json, math, os

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
COCOA, CREAM, PEACH, CORAL, SUN, MINT, SKY, LAV, WOOD, WOOD_D, WOOD_L = (
    "#5B3B2E", "#FFF4E0", "#FFC9A8", "#F27C6B", "#FFD15C", "#8FD6B4", "#7CC3F0", "#B9A3E3", "#C98B5B", "#B87A4B", "#D9A070")
GRASS, GRASS_D, GRASS_L, LEAF, LEAF_D, SAND, STONE = "#BDE5A4", "#A6D88F", "#D3EEB9", "#6FBF8E", "#4FA374", "#F2D9A8", "#E3D5C0"
W = 5


def svg(w, h, body):
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">\n{body}\n</svg>\n'


def _stroke(sw, stroke):
    return f' stroke="{stroke}" stroke-width="{sw}" stroke-linejoin="round" stroke-linecap="round"' if sw else ""


def rect(x, y, w, h, fill, r=0, sw=W, stroke=COCOA, op=None):
    o = f' fill-opacity="{op}"' if op is not None else ""
    return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{fill}"{o}{_stroke(sw, stroke)}/>'


def circ(cx, cy, r, fill, sw=W, stroke=COCOA, op=None):
    o = f' fill-opacity="{op}"' if op is not None else ""
    return f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="{fill}"{o}{_stroke(sw, stroke)}/>'


def ell(cx, cy, rx, ry, fill, sw=W, stroke=COCOA, op=None):
    o = f' fill-opacity="{op}"' if op is not None else ""
    return f'<ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}" fill="{fill}"{o}{_stroke(sw, stroke)}/>'


def path(d, fill="none", sw=W, stroke=COCOA, op=None):
    o = f' fill-opacity="{op}"' if op is not None else ""
    return f'<path d="{d}" fill="{fill}"{o}{_stroke(sw, stroke)}/>'


def hl(x, y, w, h=6, op=0.55):
    return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{h/2}" fill="#FFFFFF" fill-opacity="{op}"/>'


def flower(cx, cy, r, petal, centre=SUN, n=5, sw=3):
    out = []
    for i in range(n):
        a = 2 * math.pi * i / n - math.pi / 2
        out.append(circ(round(cx + math.cos(a) * r, 1), round(cy + math.sin(a) * r, 1), r * 0.62, petal, sw))
    out.append(circ(cx, cy, r * 0.55, centre, sw))
    return "".join(out)


def tuft(x, y, h=22, col=LEAF_D):
    return path(f"M{x-8} {y} q2 {-h} 8 {-h} q4 {h*0.5} 0 {h} M{x} {y} q4 {-h*1.2} 10 {-h*1.1} q0 {h*0.6} -4 {h*1.1}", "none", 3, col)


class Sheet:
    """Collects (folder, name) -> [w, h, pivot_x, pivot_y] and writes SVG files under assets/core/<pack folder>/."""
    def __init__(self, out_root):
        self.out_root, self.geo = out_root, {}

    def put(self, folder, name, w, h, px, py, body):
        d = os.path.join(ROOT, "assets", "core", self.out_root, folder)
        os.makedirs(d, exist_ok=True)
        open(os.path.join(d, name + ".svg"), "w").write(svg(w, h, body))
        self.geo[name] = [self.out_root + "/" + folder, w, h, px, py]

    def save(self, path_):
        json.dump(self.geo, open(path_, "w"), indent=1, sort_keys=True)


def leaf(cx, cy, ln, wd, ang, fill=LEAF, sw=4):
    """A pointed leaf whose base is at (cx, cy), pointing along `ang` degrees (0 = right, -90 = up)."""
    d = f"M0 0 Q{ln*0.45} {-wd} {ln} 0 Q{ln*0.45} {wd} 0 0 Z"
    mid = f'<path d="M{ln*0.12} 0 L{ln*0.8} 0" stroke="#FFFFFF" stroke-opacity="0.35" stroke-width="3" stroke-linecap="round" fill="none"/>'
    return f'<g transform="translate({cx},{cy}) rotate({ang})">{path(d, fill, sw)}{mid}</g>'


def stem(d, w=9, col=LEAF_D):
    """Stem with a cocoa outline."""
    return path(d, "none", w + 6, COCOA) + path(d, "none", w, col)
