"""Backdrop composer shared by the bedroom and garden generators (T26).

A room backdrop is a list of panels drawn back to front. The far layer is three half-resolution SVGs (flat fills only,
2564 x 1440 room units each, 4 units of overlap so no seam can show) and the decor layer is small full-resolution SVGs that
carry every outlined shape. All elements are authored once in room coordinates; each file is a window (viewBox) onto them.
panels.json records the draw order for gen_content.py.
"""
import json, os

from svgkit import ROOT, svg

SEGMENT, ROOM_W, ROOM_H, OVERLAP = 2560, 7680, 1440, 4


class Backdrop:
    def __init__(self, out_dir, name):
        self.dir, self.name = out_dir, name           # out_dir relative to assets/core, e.g. "rooms/bedroom"
        self.far, self.panels, self.sheet_dir = [], [], os.path.join(ROOT, "assets", "core", out_dir)
        os.makedirs(self.sheet_dir, exist_ok=True)

    def add_far(self, elem):
        self.far.append(elem)

    def _write(self, file, x, y, w, h, tw, th, elems):
        body = "\n".join(elems)
        text = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{tw}" height="{th}" viewBox="{x} {y} {w} {h}">\n'
                f'<g>{body}</g>\n</svg>\n')
        open(os.path.join(self.sheet_dir, file + ".svg"), "w").write(text)
        self.panels.append({"file": file, "x": x, "y": y, "w": w, "h": h, "tw": tw, "th": th})

    def write_far(self):
        for k in range(ROOM_W // SEGMENT):
            w = SEGMENT + (OVERLAP if k < ROOM_W // SEGMENT - 1 else 0)
            self._write("%s_far_%d" % (self.name, k + 1), k * SEGMENT, 0, w, ROOM_H, w // 2, ROOM_H // 2, self.far)

    def decor(self, name, x, y, w, h, elems):
        """A full-resolution panel covering (x, y, w, h); elems use room coordinates."""
        self._write("%s_%s" % (self.name, name), x, y, w, h, w, h, elems)

    def save(self, path):
        json.dump({"dir": self.dir, "panels": self.panels}, open(path, "w"), indent=1)
