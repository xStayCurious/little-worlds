#!/usr/bin/env python3
"""Generates content/core/sets/bedroom.tres and content/core/rooms/bedroom.tres (T13).

Run after gen_art.py, from the repo root:  python3 art-src/bedroom/gen_content.py
Pivots come from geometry.json (written by gen_art.py), so art and defs cannot drift. Geometry in the tables below
is relative to each def's pivot, which sits on the outer edge of the object's outline (ART_GUIDE).
"""
import json, os

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
GEO = json.load(open(os.path.join(HERE, "geometry.json")))

SCRIPTS = ["item_def", "capability", "draggable_cap", "surface_cap", "container_cap", "stateful_cap", "state_spec",
           "anchor_cap", "anchor_spec", "def_set", "room_def", "entity_seed"]

ROOM_ID, FLOOR_Y = "core:bedroom", 1060.0
SHELF_POS = (1985.0, 720.0)


def vec(p):
    return "Vector2(%s, %s)" % (num(p[0]), num(p[1]))


def num(v):
    return ("%g" % v)


class Doc:
    def __init__(self, script_class):
        self.head = '[gd_resource type="Resource" script_class="%s" format=3]\n\n' % script_class
        self.ext, self.sub, self.n = {}, [], 0

    def res(self, kind, path):
        key = (kind, path)
        if key not in self.ext:
            self.ext[key] = "%d_%s" % (len(self.ext) + 1, path.rsplit("/", 1)[-1].split(".")[0])
        return 'ExtResource("%s")' % self.ext[key]

    def script(self, name):
        return self.res("Script", "res://scripts/content/%s.gd" % name)

    def tex(self, cat, name):
        return self.res("Texture2D", "res://assets/core/%s/%s.svg" % (cat, name))

    def add(self, script, **fields):
        self.n += 1
        rid = "R%d" % self.n
        body = '[sub_resource type="Resource" id="%s"]\nscript = %s\n' % (rid, self.script(script))
        for k, v in fields.items():
            body += "%s = %s\n" % (k, v)
        self.sub.append(body)
        return 'SubResource("%s")' % rid

    def render(self, final_script, final):
        final_ref = self.script(final_script)  # register before the header is written
        out = self.head
        for (kind, path), rid in self.ext.items():
            out += '[ext_resource type="%s" path="%s" id="%s"]\n' % (kind, path, rid)
        out += "\n" + "\n".join(self.sub) + "\n[resource]\nscript = %s\n" % final_ref
        for k, v in final.items():
            out += "%s = %s\n" % (k, v)
        return out


def arr(script_doc, script, items):
    return "Array[%s]([%s])" % (script_doc.script(script), ", ".join(items))


def build_set():
    d = Doc("DefSet")
    items = []

    def item(name, id_, cat, tex, tags, material, caps, geo=None):
        _, _w, _h, px, py = GEO[geo or name]
        items.append(d.add("item_def", texture=d.tex(cat, tex), id='&"core:%s"' % id_, tags="PackedStringArray(%s)" % ", ".join('"%s"' % t for t in tags),
                           material='&"%s"' % material, pivot=vec((px, py)),
                           capabilities=arr(d, "capability", caps)))

    drag = lambda: d.add("draggable_cap")
    surf = lambda *seg: d.add("surface_cap", segments="PackedVector2Array(%s)" % ", ".join(num(v) for v in seg))
    stateful = lambda a, b: d.add("stateful_cap", states=arr(d, "state_spec", [
        d.add("state_spec", id='&"%s"' % a[0], texture=d.tex("furniture", a[1])),
        d.add("state_spec", id='&"%s"' % b[0], texture=d.tex("furniture", b[1]))]))
    container = lambda cap, tag: d.add("container_cap", capacity=str(cap), accepts_tags='PackedStringArray("%s")' % tag, peek_columns="4")
    anchors = lambda *specs: d.add("anchor_cap", anchors=arr(d, "anchor_spec", [
        d.add("anchor_spec", id='&"%s"' % i, pos=vec(p), pose='&"%s"' % pose) for i, p, pose in specs]))

    # Furniture (not draggable: it stays where the room puts it).
    # Mattress top outer edge is 237 px above the pivot; the pillow top 275 px.
    item("bed", "bed", "furniture", "bed", ["furniture"], "wood", [
        surf(-40, -237, 200, -237, -170, -275, -60, -275),
        anchors(("sit", (150, -237), "sit"), ("lie", (-40, -237), "lie"))])
    item("wardrobe", "wardrobe", "furniture", "wardrobe", ["furniture"], "wood", [container(8, "clothing")])
    item("toy_box", "toy_box", "furniture", "toy_box", ["furniture"], "wood", [container(8, "toy")])
    item("shelf", "shelf", "furniture", "shelf", ["furniture"], "wood", [surf(-176, -53, 176, -53)])
    item("bedside_lamp", "bedside_lamp", "furniture", "lamp_off", ["furniture"], "wood", [stateful(("off", "lamp_off"), ("on", "lamp_on"))], geo="lamp_off")
    item("curtains", "curtains", "furniture", "curtains_closed", ["furniture"], "cloth", [stateful(("closed", "curtains_closed"), ("open", "curtains_open"))], geo="curtains_closed")
    # Toys
    item("teddy", "teddy", "toys", "teddy", ["toy", "soft"], "soft", [drag()])
    item("book", "book", "toys", "book", ["toy"], "paper", [drag()])
    item("blocks", "blocks", "toys", "blocks", ["toy"], "wood", [drag()])
    item("toy_ball", "beach_ball", "toys", "toy_ball", ["toy"], "plastic", [drag()])
    item("toy_car", "toy_car", "toys", "toy_car", ["toy"], "plastic", [drag()])
    item("duck", "rubber_duck", "toys", "duck", ["toy"], "plastic", [drag()])
    # Enrichment pass: more soft toys, a pillow and a book stack (new ids only; nothing above changes)
    item("plush_bunny", "plush_bunny", "toys", "plush_bunny", ["toy", "soft"], "soft", [drag()])
    item("plush_elephant", "plush_elephant", "toys", "plush_elephant", ["toy", "soft"], "soft", [drag()])
    item("plush_penguin", "plush_penguin", "toys", "plush_penguin", ["toy", "soft"], "soft", [drag()])
    item("pillow_star", "pillow_star", "toys", "pillow_star", ["toy", "soft"], "soft", [drag()])
    item("book_stack", "book_stack", "toys", "book_stack", ["toy"], "paper", [drag()])
    return d.render("def_set", {"items": arr(d, "item_def", items), "rooms": arr(d, "room_def", [d.res("Resource", "res://content/core/rooms/bedroom.tres")])})


def build_room():
    d = Doc("RoomDef")
    seeds = []

    def seed(sid, def_, pos, parent="", slot="", props=None):
        f = dict(seed_id='&"%s"' % sid, **{"def": '&"core:%s"' % def_}, pos=vec(pos))
        if parent:
            f.update(parent_seed='&"%s"' % parent, slot='&"%s"' % slot)
        if props:
            f["props"] = "{\n%s\n}" % ",\n".join('"%s": "%s"' % kv for kv in props.items())
        seeds.append(d.add("entity_seed", **f))

    # Back to front: wall pieces, big furniture, then loose things (later seeds draw on top).
    seed("curtains", "curtains", (1570, 782), props={"state": "open"})
    seed("shelf", "shelf", SHELF_POS)
    seed("wardrobe", "wardrobe", (2370, FLOOR_Y))
    seed("bed", "bed", (560, FLOOR_Y))
    seed("lamp", "bedside_lamp", (985, FLOOR_Y), props={"state": "off"})
    seed("toy_box", "toy_box", (1260, FLOOR_Y))
    seed("teddy", "teddy", (-115, -275), "bed", "surface")
    seed("car", "toy_car", (130, -237), "bed", "surface")
    seed("book", "book", (-80, -53), "shelf", "surface")
    seed("duck", "rubber_duck", (90, -53), "shelf", "surface")
    seed("blocks", "blocks", (1560, FLOOR_Y))
    seed("ball", "beach_ball", (1780, FLOOR_Y))
    seed("juniper", "juniper", (1900, FLOOR_Y))   # characters (T10), standing between the blocks and the wardrobe
    seed("theo", "theo", (2060, FLOOR_Y))
    # Enrichment pass (appended: existing seeds keep their ids and positions). A second wall shelf carries books.
    seed("pillow", "pillow_star", (-5, -237), "bed", "surface")
    seed("plush_elephant", "plush_elephant", (115, FLOOR_Y))
    seed("plush_bunny", "plush_bunny", (258, FLOOR_Y))
    seed("plush_penguin", "plush_penguin", (1695, FLOOR_Y))
    seed("shelf_books", "shelf", (1000, 580))
    seed("book_stack", "book_stack", (-70, -53), "shelf_books", "surface")
    seed("book_blue", "book", (80, -53), "shelf_books", "surface")
    garden_exit = d.add("room_exit", rect="Rect2(2365, 530, 180, 180)", to='&"core:garden"', arrive=vec((210, 720)))
    return d.render("room_def", {"id": '&"%s"' % ROOM_ID, "size": "Vector2(2560, 1440)", "background": d.tex("rooms", "bedroom_bg"),
                                 "floor_y": "%.1f" % FLOOR_Y, "seeds": arr(d, "entity_seed", seeds),
                                 "exits": arr(d, "room_exit", [garden_exit])})


for rel, text in (("content/core/sets/bedroom.tres", build_set()), ("content/core/rooms/bedroom.tres", build_room())):
    os.makedirs(os.path.dirname(os.path.join(ROOT, rel)), exist_ok=True)
    open(os.path.join(ROOT, rel), "w").write(text)
print("wrote bedroom set and room")
