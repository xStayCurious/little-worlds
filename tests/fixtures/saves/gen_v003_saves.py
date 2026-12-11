#!/usr/bin/env python3
"""Writes the schema 1 (Dev 0.0.3) save fixtures used by tests/unit/test_room_migration.gd.

Rows have the exact shape SaveCodec encoded in 0.0.3. Default positions are the v0.0.3 seed positions (content at
e1ac427). Run from this directory:  python3 gen_v003_saves.py   (output is committed; keep it deterministic).
"""
import json

BED, GAR = "core:bedroom", "core:garden"
# seed id -> (def, pos, parent seed, slot, props) in spawn order (parents first), exactly as in 0.0.3
BEDROOM = [
    ("curtains", "core:curtains", (1570, 782), "", "", {"state": "open"}),
    ("shelf", "core:shelf", (1985, 720), "", "", {}),
    ("wardrobe", "core:wardrobe", (2370, 1060), "", "", {}),
    ("bed", "core:bed", (560, 1060), "", "", {}),
    ("lamp", "core:bedside_lamp", (985, 1060), "", "", {"state": "off"}),
    ("toy_box", "core:toy_box", (1260, 1060), "", "", {}),
    ("teddy", "core:teddy", (-115, -275), "bed", "surface", {}),
    ("car", "core:toy_car", (130, -237), "bed", "surface", {}),
    ("book", "core:book", (-80, -53), "shelf", "surface", {}),
    ("duck", "core:rubber_duck", (90, -53), "shelf", "surface", {}),
    ("blocks", "core:blocks", (1560, 1060), "", "", {}),
    ("ball", "core:beach_ball", (1780, 1060), "", "", {}),
    ("juniper", "core:juniper", (1900, 1060), "", "", {}),
    ("theo", "core:theo", (2060, 1060), "", "", {}),
    ("train", "core:toy_train", (150, 1060), "", "", {}),
    ("rings", "core:stacking_rings", (1685, 1060), "", "", {}),
]
GARDEN = [
    ("sunflowers", "core:sunflowers", (900, 1060), "", "", {}),
    ("bird_bath", "core:bird_bath", (350, 1060), "", "", {"state": "on"}),
    ("bench", "core:bench", (680, 1060), "", "", {}),
    ("lantern", "core:garden_lantern", (1000, 1060), "", "", {"state": "off"}),
    ("planter", "core:planter_box", (1220, 1060), "", "", {}),
    ("picnic_table", "core:picnic_table", (2090, 1060), "", "", {}),
    ("pot_red", "core:pot_red", (-70, -141), "planter", "surface", {}),
    ("pot_yellow", "core:pot_yellow", (60, -141), "planter", "surface", {}),
    ("gnome", "core:gnome", (110, -131), "bench", "surface", {}),
    ("watering_can", "core:watering_can", (-100, -233), "picnic_table", "surface", {}),
    ("garden_ball", "core:garden_ball", (80, -233), "picnic_table", "surface", {}),
    ("bucket", "core:bucket", (1480, 1060), "", "", {}),
    ("wheelbarrow", "core:wheelbarrow", (1740, 1060), "", "", {}),
    ("bowl_food", "core:bowl_food", (520, 1060), "", "", {}),
    ("bowl_water", "core:bowl_water", (410, 1060), "", "", {}),
    ("plot_a", "core:garden_plot", (1240, 1250), "", "", {}),
    ("plot_b", "core:garden_plot", (1490, 1250), "", "", {}),
    ("plot_c", "core:garden_plot", (1740, 1250), "", "", {}),
    ("carrot_packet", "core:carrot_seed_packet", (670, 1215), "", "", {}),
    ("tomato_packet", "core:tomato_seed_packet", (835, 1215), "", "", {}),
    ("sunflower_packet", "core:sunflower_seed_packet", (1000, 1215), "", "", {}),
]


class World:
    def __init__(self):
        self.rows, self.uid, self.seeded, self.byseed = [], 1, [], {}
        self.z = {}

    def add(self, def_, room, pos, seed="", seed_room="", parent=0, slot="", props=None, flip=False):
        key = ("p", parent) if parent else ("r", room)
        z = self.z.get(key, 0)
        self.z[key] = z + 1
        row = {"uid": self.uid, "def": def_, "seed": seed, "seed_room": seed_room, "room": room, "parent": parent, "slot": slot,
               "pos": [float(pos[0]), float(pos[1])], "z": z, "flip": flip, "props": props or {}}
        self.rows.append(row)
        self.uid += 1
        return row

    def seed_room(self, room, seeds):
        for sid, def_, pos, parent, slot, props in seeds:
            p = self.byseed[(room, parent)]["uid"] if parent else 0
            self.byseed[(room, sid)] = self.add(def_, room, pos, sid, room, p, slot, dict(props))
            self.seeded.append("%s/%s" % (room, sid))

    def get(self, room, sid):
        return self.byseed[(room, sid)]

    def dump(self, name, active, saved_at):
        groups = {}
        for row in self.rows:                                         # keep z unique among siblings after the edits above
            key = (row["parent"], row["room"] if not row["parent"] else "")
            row["z"] = groups.get(key, 0)
            groups[key] = row["z"] + 1
        out = {"active_room": active, "entities": self.rows, "game_version": "0.0.3", "next_uid": self.uid, "saved_at": saved_at, "schema": 1, "seeded": self.seeded}
        json.dump(out, open(name, "w"), indent=1, sort_keys=True)


def garden_world():
    w = World()
    w.seed_room(BED, BEDROOM)
    w.seed_room(GAR, GARDEN)
    w.get(GAR, "plot_a")["props"] = {"state": "carrot_sprout"}
    w.get(GAR, "plot_b")["props"] = {"state": "tomato_mature"}
    w.get(GAR, "plot_c")["props"] = {"state": "sunflower_planted"}
    w.get(GAR, "bird_bath")["props"] = {"state": "off"}
    w.get(GAR, "carrot_packet")["pos"] = [900.0, 1100.0]            # dragged by the player
    w.get(GAR, "wheelbarrow")["pos"] = [1900.0, 1060.0]
    ball = w.get(GAR, "garden_ball")                                  # off the table, onto the lawn
    ball.update({"parent": 0, "slot": "", "pos": [2300.0, 1100.0]})
    w.add("core:harvest_carrot", GAR, (1390, 1060))                   # harvested items: loose, moved, stored
    w.add("core:harvest_carrot", GAR, (1430, 1060))
    w.add("core:harvest_tomato", GAR, (0, 0), parent=w.get(GAR, "bucket")["uid"], slot="contents")
    w.add("core:harvest_sunflower", GAR, (200, 1180))
    w.dump("v003_garden_populated.json", GAR, 1_765_000_000)


def bedroom_world():
    w = World()
    w.seed_room(BED, BEDROOM)
    w.seed_room(GAR, GARDEN)
    box = w.get(BED, "toy_box")["uid"]
    w.get(BED, "blocks").update({"parent": box, "slot": "contents", "pos": [0.0, 0.0]})
    w.get(BED, "ball").update({"parent": box, "slot": "contents", "pos": [0.0, 0.0]})
    w.get(BED, "lamp")["props"] = {"state": "on"}
    w.get(BED, "curtains")["props"] = {"state": "closed"}
    w.get(BED, "juniper").update({"parent": w.get(BED, "bed")["uid"], "slot": "sit", "pos": [0.0, 0.0]})     # seated on the bed
    teddy = w.get(BED, "teddy")
    teddy.update({"parent": w.get(BED, "theo")["uid"], "slot": "hand", "pos": [0.0, 0.0]})                     # held by Theo
    w.get(BED, "car").update({"parent": 0, "slot": "", "pos": [700.0, 1120.0]})
    w.get(BED, "duck").update({"parent": 0, "slot": "", "pos": [1800.0, 1180.0]})
    w.get(BED, "rings")["pos"] = [1300.0, 1060.0]                    # would land inside the toy box after a plain remap
    w.add("core:beach_ball", BED, (2500, 1150))                       # a second ball beyond the wardrobe, unseeded
    w.add("core:toy_car", GAR, (2200, 1150))                          # a toy carried to the garden
    w.dump("v003_bedroom_customized.json", BED, 1_765_100_000)


garden_world()
bedroom_world()
