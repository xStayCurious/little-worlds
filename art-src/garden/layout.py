"""Garden layout (T26): one continuous 7680 x 1440 lawn. Shared by gen_room.py (backdrop) and gen_content.py (seeds).

Areas, left to right (x ranges in room units): the house and its door 0-760, the yard (bird bath, sunflowers, tools)
760-2500, the planting area 2500-4200 (seed packets, then three plots on a baked vegetable patch), picnic and
relaxation 4450-6000 (table, blanket, bench under the big tree), open lawn reserved for future pets 6050-7500.
"""
ROOM_W, ROOM_H, FLOOR_Y, BASE = 7680, 1440, 1060, 900
LAWN_Y = 1200      # plots stand on the front lawn, inside the 16:9 view (y up to 1260)
PACKET_Y = 1165
SEEDS = {   # seed id -> (def, x, y) for top-level seeds
    "apple_tree_big": ("apple_tree", 5980, 200),
    "apple_tree_small": ("apple_tree", 1930, 380),
    "apple_tree_far": ("apple_tree", 7370, 380),
    "sunflowers": ("sunflowers", 1230, FLOOR_Y),
    "bird_bath": ("bird_bath", 850, FLOOR_Y),
    "bench": ("bench", 5700, FLOOR_Y),
    "lantern": ("garden_lantern", 1960, FLOOR_Y),
    "planter": ("planter_box", 1620, FLOOR_Y),
    "picnic_table": ("picnic_table", 4850, FLOOR_Y),
    "bucket": ("bucket", 4330, FLOOR_Y),
    "wheelbarrow": ("wheelbarrow", 2270, FLOOR_Y),
    "bowl_food": ("bowl_food", 6970, FLOOR_Y),
    "bowl_water": ("bowl_water", 6850, FLOOR_Y),
    "plot_a": ("garden_plot", 3300, LAWN_Y),
    "plot_b": ("garden_plot", 3650, LAWN_Y),
    "plot_c": ("garden_plot", 4000, LAWN_Y),
    "carrot_packet": ("carrot_seed_packet", 2650, PACKET_Y),
    "tomato_packet": ("tomato_seed_packet", 2810, PACKET_Y),
    "sunflower_packet": ("sunflower_seed_packet", 2970, PACKET_Y),
}
EXIT_PAD = (35, 575, 180, 180)        # the door home (unchanged)
BEDROOM_ARRIVE = (7470, 720)
ARRIVE_HERE = (210, 720)
