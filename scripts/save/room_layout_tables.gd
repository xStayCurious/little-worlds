class_name RoomLayoutTables
extends RefCounted
## Data for the schema 1 -> 2 room layout migration (T26). OLD is the Dev 0.0.3 default seed position of every
## top-level seed (2560 px rooms, content at e1ac427); NEW is the default of the 7680 px rooms and is checked
## against the shipped RoomDefs by a test. Never edit OLD: it describes saves that already exist.

const ROOM_BEDROOM: StringName = &"core:bedroom"
const ROOM_GARDEN: StringName = &"core:garden"
const NEW_WIDTH: float = 7680.0
## Remapped items keep this distance from the room's ends.
const EDGE_MARGIN: float = 60.0
## Extra clearance around furniture when pushing a remapped item out of it.
const CLEARANCE: float = 70.0

const OLD: Dictionary = {
	&"core:bedroom": {
		&"curtains": Vector2(1570, 782), &"shelf": Vector2(1985, 720), &"wardrobe": Vector2(2370, 1060),
		&"bed": Vector2(560, 1060), &"lamp": Vector2(985, 1060), &"toy_box": Vector2(1260, 1060),
		&"blocks": Vector2(1560, 1060), &"ball": Vector2(1780, 1060), &"juniper": Vector2(1900, 1060),
		&"theo": Vector2(2060, 1060), &"train": Vector2(150, 1060), &"rings": Vector2(1685, 1060),
	},
	&"core:garden": {
		&"sunflowers": Vector2(900, 1060), &"bird_bath": Vector2(350, 1060), &"bench": Vector2(680, 1060),
		&"lantern": Vector2(1000, 1060), &"planter": Vector2(1220, 1060), &"picnic_table": Vector2(2090, 1060),
		&"bucket": Vector2(1480, 1060), &"wheelbarrow": Vector2(1740, 1060), &"bowl_food": Vector2(520, 1060),
		&"bowl_water": Vector2(410, 1060), &"plot_a": Vector2(1240, 1250), &"plot_b": Vector2(1490, 1250),
		&"plot_c": Vector2(1740, 1250), &"carrot_packet": Vector2(670, 1215), &"tomato_packet": Vector2(835, 1215),
		&"sunflower_packet": Vector2(1000, 1215),
	},
}

const NEW: Dictionary = {
	&"core:bedroom": {
		&"curtains": Vector2(1560, 782), &"shelf": Vector2(2330, 720), &"wardrobe": Vector2(4600, 1060),
		&"bed": Vector2(620, 1060), &"lamp": Vector2(1090, 1060), &"toy_box": Vector2(2700, 1060),
		&"blocks": Vector2(3000, 1060), &"ball": Vector2(3640, 1060), &"juniper": Vector2(3860, 1060),
		&"theo": Vector2(4040, 1060), &"train": Vector2(3400, 1060), &"rings": Vector2(3190, 1060),
		&"craft_table": Vector2(5700, 1060),
	},
	&"core:garden": {
		&"sunflowers": Vector2(1230, 1060), &"bird_bath": Vector2(850, 1060), &"bench": Vector2(5700, 1060),
		&"lantern": Vector2(1960, 1060), &"planter": Vector2(1620, 1060), &"picnic_table": Vector2(4850, 1060),
		&"bucket": Vector2(4330, 1060), &"wheelbarrow": Vector2(2270, 1060), &"bowl_food": Vector2(6970, 1060),
		&"bowl_water": Vector2(6850, 1060), &"plot_a": Vector2(3300, 1200), &"plot_b": Vector2(3650, 1200),
		&"plot_c": Vector2(4000, 1200), &"carrot_packet": Vector2(2650, 1165), &"tomato_packet": Vector2(2810, 1165),
		&"sunflower_packet": Vector2(2970, 1165),
	},
}

## Player-moved items keep their relative place: x is mapped piecewise-linearly through these (old x, new x)
## pairs, which pair each old landmark with the area that replaced it. Both columns increase strictly.
## Bedroom: bed, the sleeping area's far edge, toy box, ball, the two children, wardrobe, then the old far
## right end becomes the open floor. Garden: door and house, bird bath, end of the yard, old planting row,
## old plot row end, picnic table, then the far right becomes the open lawn.
const ANCHORS: Dictionary = {
	&"core:bedroom": [
		Vector2(0, 0), Vector2(560, 620), Vector2(1000, 1900), Vector2(1260, 2700), Vector2(1780, 3640),
		Vector2(2060, 4040), Vector2(2370, 4600), Vector2(2560, 7350),
	],
	&"core:garden": [
		Vector2(0, 0), Vector2(350, 850), Vector2(1000, 1960), Vector2(1220, 2650), Vector2(1740, 4000),
		Vector2(2090, 4850), Vector2(2560, 7300),
	],
}

## Furniture that a remapped item must not end up inside: [seed id, half width, y min, y max]. Positions come from NEW.
const FOOTPRINTS: Dictionary = {
	&"core:bedroom": [
		[&"bed", 280.0, 940.0, 1110.0], [&"wardrobe", 180.0, 940.0, 1110.0], [&"toy_box", 150.0, 940.0, 1110.0],
		[&"lamp", 100.0, 940.0, 1110.0], [&"craft_table", 240.0, 940.0, 1110.0],
	],
	&"core:garden": [
		[&"bench", 200.0, 940.0, 1110.0], [&"picnic_table", 240.0, 940.0, 1110.0], [&"planter", 190.0, 940.0, 1110.0],
		[&"bird_bath", 95.0, 940.0, 1110.0], [&"lantern", 60.0, 940.0, 1110.0], [&"sunflowers", 140.0, 940.0, 1110.0],
		[&"plot_a", 110.0, 1090.0, 1290.0], [&"plot_b", 110.0, 1090.0, 1290.0], [&"plot_c", 110.0, 1090.0, 1290.0],
	],
}

## Last resort for an item that cannot be pushed clear: the open floor / open lawn.
const OPEN_SPOT: Dictionary = {&"core:bedroom": 6800.0, &"core:garden": 7000.0}
