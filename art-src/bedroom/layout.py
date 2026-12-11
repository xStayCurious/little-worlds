"""Bedroom layout (T26): one continuous 7680 x 1440 room. Shared by gen_room.py (backdrop) and gen_content.py (seeds).

Areas, left to right (x ranges in room units): sleep and relax 0-1900, toys and imaginative play 1900-3700,
meeting space 3700-4250 (new games start the two children here, the room's centre), wardrobe and storage 4250-5100,
creative corner 5100-6300, wide open floor for physical play 6300-7350, then the door to the garden.
"""
ROOM_W, ROOM_H, FLOOR_Y = 7680, 1440, 1060
SEEDS = {   # seed id -> (def, x, y) for top-level seeds; y is FLOOR_Y unless it hangs on the wall
    "curtains": ("curtains", 1560, 782),
    "shelf": ("shelf", 2330, 720),
    "wardrobe": ("wardrobe", 4600, FLOOR_Y),
    "bed": ("bed", 620, FLOOR_Y),
    "lamp": ("bedside_lamp", 1090, FLOOR_Y),
    "toy_box": ("toy_box", 2700, FLOOR_Y),
    "blocks": ("blocks", 3000, FLOOR_Y),
    "ball": ("beach_ball", 3640, FLOOR_Y),
    "juniper": ("juniper", 3860, FLOOR_Y),
    "theo": ("theo", 4040, FLOOR_Y),
    "train": ("toy_train", 3400, FLOOR_Y),
    "rings": ("stacking_rings", 3190, FLOOR_Y),
    "craft_table": ("craft_table", 5700, FLOOR_Y),
}
EXIT_RECT = (7446, 530, 180, 180)    # the garden door, far right
GARDEN_ARRIVE = (210, 720)           # where the garden camera frames after the door
ARRIVE_HERE = (7470, 720)            # where the bedroom camera frames when coming from the garden
