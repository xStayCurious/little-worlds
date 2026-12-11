#!/usr/bin/env python3
"""Generates content/core/sets/garden.tres, sets/gardening.tres (C11 crops) and content/core/rooms/garden.tres.

Run after gen_art.py, from the repo root:  python3 art-src/garden/gen_content.py
Pivots come from geometry.json (written by gen_art.py). Surface/anchor geometry below is relative to each def's pivot,
which sits on the outer edge of the outline, so a resting object touches its surface exactly.
"""
import json, os

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
GEO = json.load(open(os.path.join(HERE, "geometry.json")))
ROOM_ID, FLOOR_Y = "core:garden", 1060.0
ROOM_SIZE = (2560, 1440)
EXIT_PAD = (35, 575, 180, 180)   # CONTRACTS C10: the door home; arrival frames the bedroom at (2350, 720)
BEDROOM_ARRIVE = (2350, 720)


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
        return self.res("Texture2D", "res://assets/core/garden/%s/%s.svg" % (cat, name))

    def add(self, script, **fields):
        self.n += 1
        rid = "R%d" % self.n
        body = '[sub_resource type="Resource" id="%s"]\nscript = %s\n' % (rid, self.script(script))
        for k, v in fields.items():
            body += "%s = %s\n" % (k, v)
        self.sub.append(body)
        return 'SubResource("%s")' % rid

    def add_script(self, path, **fields):
        self.n += 1
        rid = "R%d" % self.n
        body = '[sub_resource type="Resource" id="%s"]\nscript = %s\n' % (rid, self.res("Script", path))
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

    def item(name, cat, tags, material, caps, tex=None, geo=None):
        _, _w, _h, px, py = GEO[geo or tex or name]
        items.append(d.add("item_def", texture=d.tex(cat, tex or name), id='&"core:%s"' % name,
                           tags="PackedStringArray(%s)" % ", ".join('"%s"' % t for t in tags), material='&"%s"' % material,
                           pivot=vec((px, py)), capabilities=arr(d, "capability", caps)))

    drag = lambda heavy=False: d.add("draggable_cap", **({"heavy": "true"} if heavy else {}))
    surf = lambda *seg: d.add("surface_cap", segments="PackedVector2Array(%s)" % ", ".join(num(v) for v in seg))
    stateful = lambda a, b, cat: d.add("stateful_cap", states=arr(d, "state_spec", [
        d.add("state_spec", id='&"%s"' % a[0], texture=d.tex(cat, a[1])), d.add("state_spec", id='&"%s"' % b[0], texture=d.tex(cat, b[1]))]))
    container = lambda cap: d.add("container_cap", capacity=str(cap), accepts_tags='PackedStringArray("toy")', peek_columns="3")
    anchors = lambda *specs: d.add("anchor_cap", anchors=arr(d, "anchor_spec", [
        d.add("anchor_spec", id='&"%s"' % i, pos=vec(p), pose='&"sit"') for i, p in specs]))

    # Furniture (not draggable). Surface y values are the outer top edge relative to the pivot.
    item("bench", "furniture", ["furniture"], "wood", [surf(-170, -131, 170, -131), anchors(("seat_left", (-90, -131)), ("seat_right", (90, -131)))])
    item("picnic_table", "furniture", ["furniture"], "wood", [surf(-210, -233, 210, -233)])
    item("planter_box", "furniture", ["furniture"], "wood", [surf(-160, -141, 160, -141)])
    item("bird_bath", "furniture", ["furniture"], "soft", [stateful(("off", "bird_bath_off"), ("on", "bird_bath_on"), "furniture")], tex="bird_bath_off")
    item("garden_lantern", "furniture", ["furniture"], "wood", [stateful(("off", "garden_lantern_off"), ("on", "garden_lantern_on"), "furniture")], tex="garden_lantern_off")
    # Scenery (no capabilities: it only decorates)
    item("sunflowers", "plants", ["plant"], "soft", [])
    # Play objects
    item("watering_can", "toys", ["toy", "garden_water"], "plastic", [drag()])
    item("bucket", "toys", ["toy"], "plastic", [drag(), container(6)])
    item("pot_red", "toys", ["toy", "plant"], "plastic", [drag()])
    item("pot_yellow", "toys", ["toy", "plant"], "plastic", [drag()])
    item("garden_ball", "toys", ["toy"], "plastic", [drag()])
    item("gnome", "toys", ["toy"], "plastic", [drag()])
    item("wheelbarrow", "toys", ["toy"], "metal", [drag(True), container(6)])
    item("bowl_food", "toys", ["toy", "pet"], "plastic", [drag()])
    item("bowl_water", "toys", ["toy", "pet"], "plastic", [drag()])
    return d.render("def_set", {"items": arr(d, "item_def", items), "rooms": arr(d, "room_def", [d.res("Resource", "res://content/core/rooms/garden.tres")])})


CROP_ORDER = ("carrot", "tomato", "sunflower")
STAGES = ("planted", "sprout", "mature")


def build_gardening_set():
    """content/core/sets/gardening.tres: soil plot with nine stages, three seed packets, three harvests (CONTRACTS C11)."""
    d = Doc("DefSet")
    items = []

    def item(name, cat, tex, tags, material, caps, geo=None):
        _, _w, _h, px, py = GEO[geo or tex]
        items.append(d.add("item_def", texture=d.tex(cat, tex), id='&"core:%s"' % name,
                           tags="PackedStringArray(%s)" % ", ".join('"%s"' % t for t in tags), material='&"%s"' % material,
                           pivot=vec((px, py)), capabilities=arr(d, "capability", caps)))

    states = [d.add("state_spec", id='&"empty"', texture=d.tex("crops", "plot_empty"))]
    for crop in CROP_ORDER:
        for stage in STAGES:
            states.append(d.add("state_spec", id='&"%s_%s"' % (crop, stage), texture=d.tex("crops", "plot_%s_%s" % (crop, stage))))
    plot_cap = d.add("stateful_cap", states=arr(d, "state_spec", states), tap_cycles="false")
    item("garden_plot", "crops", "plot_empty", ["garden_soil"], "soft", [plot_cap])
    for crop in CROP_ORDER:
        crop_cap = d.add_script("res://scripts/gardening/garden_crop_cap.gd", produce_id='&"core:harvest_%s"' % crop,
                                stages="Array[StringName]([%s])" % ", ".join('&"%s_%s"' % (crop, st) for st in STAGES))
        item("%s_seed_packet" % crop, "crops", "%s_seed_packet" % crop, ["seed_packet"], "paper", [d.add("draggable_cap"), crop_cap])
    for crop in CROP_ORDER:
        item("harvest_%s" % crop, "crops", "harvest_%s" % crop, ["toy", "produce"], "soft", [d.add("draggable_cap")])
    return d.render("def_set", {"items": arr(d, "item_def", items)})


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

    # Back to front (later seeds draw on top). Centre x of each item; floor items stand on floor_y.
    seed("sunflowers", "sunflowers", (900, FLOOR_Y))
    seed("bird_bath", "bird_bath", (350, FLOOR_Y), props={"state": "on"})
    seed("bench", "bench", (680, FLOOR_Y))
    seed("lantern", "garden_lantern", (1000, FLOOR_Y), props={"state": "off"})
    seed("planter", "planter_box", (1220, FLOOR_Y))
    seed("picnic_table", "picnic_table", (2090, FLOOR_Y))
    seed("pot_red", "pot_red", (-70, -141), "planter", "surface")
    seed("pot_yellow", "pot_yellow", (60, -141), "planter", "surface")
    seed("gnome", "gnome", (110, -131), "bench", "surface")
    seed("watering_can", "watering_can", (-100, -233), "picnic_table", "surface")
    seed("garden_ball", "garden_ball", (80, -233), "picnic_table", "surface")
    seed("bucket", "bucket", (1480, FLOOR_Y))
    seed("wheelbarrow", "wheelbarrow", (1740, FLOOR_Y))
    seed("bowl_food", "bowl_food", (520, FLOOR_Y))
    seed("bowl_water", "bowl_water", (410, FLOOR_Y))
    # T23 (C11): three soil plots, one packet of each variety; new seed ids only. Plots sit on the lawn in front of the
    # fence-foot items, packets to their left within easy reach of the middle of the garden.
    for sid, x in (("plot_a", 1240), ("plot_b", 1440), ("plot_c", 1640)):
        seed(sid, "garden_plot", (x, 1250))
    for crop, x in (("carrot", 860), ("tomato", 980), ("sunflower", 1100)):
        seed("%s_packet" % crop, "%s_seed_packet" % crop, (x, 1215))
    # The way home (CONTRACTS C10): the door pad at the left; arrive frames the bedroom's far right.
    door = d.add("room_exit", rect="Rect2(%d, %d, %d, %d)" % EXIT_PAD, to='&"core:bedroom"', arrive=vec(BEDROOM_ARRIVE))
    return d.render("room_def", {"id": '&"%s"' % ROOM_ID, "size": vec(ROOM_SIZE), "background": d.tex("rooms", "garden_bg"),
                                 "floor_y": "%.1f" % FLOOR_Y, "seeds": arr(d, "entity_seed", seeds), "exits": arr(d, "room_exit", [door])})


for rel, text in (("content/core/sets/garden.tres", build_set()), ("content/core/sets/gardening.tres", build_gardening_set()), ("content/core/rooms/garden.tres", build_room())):
    os.makedirs(os.path.dirname(os.path.join(ROOT, rel)), exist_ok=True)
    open(os.path.join(ROOT, rel), "w").write(text)
print("wrote garden set, gardening set and room")
