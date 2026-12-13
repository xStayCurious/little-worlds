# Asset Licenses

Every file under `assets/` must have exactly one row in the registry below. `tools/validate_assets.gd` parses this table (contract C8) and fails the gate on missing, extra or invalid rows.

## Policy

Allowed `license` values:

| Value | Use | Obligation |
|---|---|---|
| `Original-Project` | Made for this project (by hand, by an agent, or by a generator script in this repo) | None. Record the generator and seed in notes. |
| `CC0-1.0` | Public-domain dedication | Record the source URL. |
| `CC-BY-4.0` | Attribution required | Record the author and source. It appears in the parent-gate credits. |
| `OFL-1.1` | Fonts only | Ship the license text alongside. |
| `MIT` | Code-like assets (shaders) only | Keep the notice. |

**Not allowed:** NC (non-commercial), ND, SA/copyleft art licenses, "free for personal use", unknown or unclear provenance, AI output from tools whose terms restrict commercial use, and anything derived from existing games, characters or franchises.

Godot engine itself is MIT-licensed. Its notice is shown in the credits (parent gate) as Godot requires.

## Registry

| path | license | author | source | notes |
|---|---|---|---|---|
| assets/core/_placeholder/ball.svg | Original-Project | Claude (generated) | hand-written SVG | placeholder for T02/T03 content tests |
| assets/core/_placeholder/box.svg | Original-Project | Claude (generated) | hand-written SVG | placeholder for T02/T03 content tests |
| assets/core/_placeholder/chest.svg | Original-Project | Claude (generated) | hand-written SVG | placeholder for T02/T03 content tests |
| assets/core/_placeholder/kid_eyes.svg | Original-Project | Claude (generated) | hand-written SVG | placeholder for T02/T03 content tests |
| assets/core/_placeholder/kid_mouth.svg | Original-Project | Claude (generated) | hand-written SVG | placeholder for T02/T03 content tests |
| assets/core/_placeholder/kid_part.svg | Original-Project | Claude (generated) | hand-written SVG | placeholder for T02/T03 content tests |
| assets/core/_placeholder/lamp_off.svg | Original-Project | Claude (generated) | hand-written SVG | placeholder for T02/T03 content tests |
| assets/core/_placeholder/lamp_on.svg | Original-Project | Claude (generated) | hand-written SVG | placeholder for T02/T03 content tests |
| assets/core/_placeholder/room_bg.svg | Original-Project | Claude (generated) | hand-written SVG | placeholder for T02/T03 content tests |
| assets/core/_placeholder/table.svg | Original-Project | Claude (generated) | hand-written SVG | placeholder for T02/T03 content tests |
| assets/core/characters/body/arm_lower.svg | Original-Project | Claude (generated) | art-src/characters/gen_art.py | generated SVG, deterministic, no seed; greyscale regions are recoloured by shaders/palette_swap.gdshader |
| assets/core/characters/body/arm_upper.svg | Original-Project | Claude (generated) | art-src/characters/gen_art.py | generated SVG, deterministic, no seed; greyscale regions are recoloured by shaders/palette_swap.gdshader |
| assets/core/characters/body/foot.svg | Original-Project | Claude (generated) | art-src/characters/gen_art.py | generated SVG, deterministic, no seed; greyscale regions are recoloured by shaders/palette_swap.gdshader |
| assets/core/characters/body/hand.svg | Original-Project | Claude (generated) | art-src/characters/gen_art.py | generated SVG, deterministic, no seed; greyscale regions are recoloured by shaders/palette_swap.gdshader |
| assets/core/characters/body/hip.svg | Original-Project | Claude (generated) | art-src/characters/gen_art.py | generated SVG, deterministic, no seed; greyscale regions are recoloured by shaders/palette_swap.gdshader |
| assets/core/characters/body/leg_lower.svg | Original-Project | Claude (generated) | art-src/characters/gen_art.py | generated SVG, deterministic, no seed; greyscale regions are recoloured by shaders/palette_swap.gdshader |
| assets/core/characters/body/leg_upper.svg | Original-Project | Claude (generated) | art-src/characters/gen_art.py | generated SVG, deterministic, no seed; greyscale regions are recoloured by shaders/palette_swap.gdshader |
| assets/core/characters/body/neck.svg | Original-Project | Claude (generated) | art-src/characters/gen_art.py | generated SVG, deterministic, no seed; greyscale regions are recoloured by shaders/palette_swap.gdshader |
| assets/core/characters/body/torso.svg | Original-Project | Claude (generated) | art-src/characters/gen_art.py | generated SVG, deterministic, no seed; greyscale regions are recoloured by shaders/palette_swap.gdshader |
| assets/core/characters/face/eyes_blink.svg | Original-Project | Claude (generated) | art-src/characters/gen_art.py | generated SVG, deterministic, no seed; greyscale regions are recoloured by shaders/palette_swap.gdshader |
| assets/core/characters/face/eyes_happy.svg | Original-Project | Claude (generated) | art-src/characters/gen_art.py | generated SVG, deterministic, no seed; greyscale regions are recoloured by shaders/palette_swap.gdshader |
| assets/core/characters/face/eyes_neutral.svg | Original-Project | Claude (generated) | art-src/characters/gen_art.py | generated SVG, deterministic, no seed; greyscale regions are recoloured by shaders/palette_swap.gdshader |
| assets/core/characters/face/eyes_sleepy.svg | Original-Project | Claude (generated) | art-src/characters/gen_art.py | generated SVG, deterministic, no seed; greyscale regions are recoloured by shaders/palette_swap.gdshader |
| assets/core/characters/face/eyes_surprised.svg | Original-Project | Claude (generated) | art-src/characters/gen_art.py | generated SVG, deterministic, no seed; greyscale regions are recoloured by shaders/palette_swap.gdshader |
| assets/core/characters/face/head.svg | Original-Project | Claude (generated) | art-src/characters/gen_art.py | generated SVG, deterministic, no seed; greyscale regions are recoloured by shaders/palette_swap.gdshader |
| assets/core/characters/face/mouth_happy.svg | Original-Project | Claude (generated) | art-src/characters/gen_art.py | generated SVG, deterministic, no seed; greyscale regions are recoloured by shaders/palette_swap.gdshader |
| assets/core/characters/face/mouth_neutral.svg | Original-Project | Claude (generated) | art-src/characters/gen_art.py | generated SVG, deterministic, no seed; greyscale regions are recoloured by shaders/palette_swap.gdshader |
| assets/core/characters/face/mouth_sleepy.svg | Original-Project | Claude (generated) | art-src/characters/gen_art.py | generated SVG, deterministic, no seed; greyscale regions are recoloured by shaders/palette_swap.gdshader |
| assets/core/characters/face/mouth_surprised.svg | Original-Project | Claude (generated) | art-src/characters/gen_art.py | generated SVG, deterministic, no seed; greyscale regions are recoloured by shaders/palette_swap.gdshader |
| assets/core/characters/hair/hair_bob_back.svg | Original-Project | Claude (generated) | art-src/characters/gen_art.py | generated SVG, deterministic, no seed; greyscale regions are recoloured by shaders/palette_swap.gdshader |
| assets/core/characters/hair/hair_bob_front.svg | Original-Project | Claude (generated) | art-src/characters/gen_art.py | generated SVG, deterministic, no seed; greyscale regions are recoloured by shaders/palette_swap.gdshader |
| assets/core/characters/hair/hair_puffs_back.svg | Original-Project | Claude (generated) | art-src/characters/gen_art.py | generated SVG, deterministic, no seed; greyscale regions are recoloured by shaders/palette_swap.gdshader |
| assets/core/characters/hair/hair_puffs_front.svg | Original-Project | Claude (generated) | art-src/characters/gen_art.py | generated SVG, deterministic, no seed; greyscale regions are recoloured by shaders/palette_swap.gdshader |
| assets/core/characters/hair/hair_swoop_back.svg | Original-Project | Claude (generated) | art-src/characters/gen_art.py | generated SVG, deterministic, no seed; greyscale regions are recoloured by shaders/palette_swap.gdshader |
| assets/core/characters/hair/hair_swoop_front.svg | Original-Project | Claude (generated) | art-src/characters/gen_art.py | generated SVG, deterministic, no seed; greyscale regions are recoloured by shaders/palette_swap.gdshader |
| assets/core/characters/hair/hair_topknot_back.svg | Original-Project | Claude (generated) | art-src/characters/gen_art.py | generated SVG, deterministic, no seed; greyscale regions are recoloured by shaders/palette_swap.gdshader |
| assets/core/characters/hair/hair_topknot_front.svg | Original-Project | Claude (generated) | art-src/characters/gen_art.py | generated SVG, deterministic, no seed; greyscale regions are recoloured by shaders/palette_swap.gdshader |
| assets/core/furniture/bed.svg | Original-Project | Claude (generated) | art-src/bedroom/gen_art.py | generated SVG, deterministic, no seed; pivot per ART_GUIDE |
| assets/core/furniture/craft_table.svg | Original-Project | Claude (generated) | art-src/bedroom/gen_art.py | generated SVG, deterministic, no seed; T26 bedroom furniture, pivot per ART_GUIDE |
| assets/core/furniture/curtains_closed.svg | Original-Project | Claude (generated) | art-src/bedroom/gen_art.py | generated SVG, deterministic, no seed; pivot per ART_GUIDE |
| assets/core/furniture/curtains_open.svg | Original-Project | Claude (generated) | art-src/bedroom/gen_art.py | generated SVG, deterministic, no seed; pivot per ART_GUIDE |
| assets/core/furniture/lamp_off.svg | Original-Project | Claude (generated) | art-src/bedroom/gen_art.py | generated SVG, deterministic, no seed; pivot per ART_GUIDE |
| assets/core/furniture/lamp_on.svg | Original-Project | Claude (generated) | art-src/bedroom/gen_art.py | generated SVG, deterministic, no seed; pivot per ART_GUIDE |
| assets/core/furniture/shelf.svg | Original-Project | Claude (generated) | art-src/bedroom/gen_art.py | generated SVG, deterministic, no seed; pivot per ART_GUIDE |
| assets/core/furniture/toy_box.svg | Original-Project | Claude (generated) | art-src/bedroom/gen_art.py | generated SVG, deterministic, no seed; pivot per ART_GUIDE |
| assets/core/furniture/wardrobe.svg | Original-Project | Claude (generated) | art-src/bedroom/gen_art.py | generated SVG, deterministic, no seed; pivot per ART_GUIDE |
| assets/core/garden/furniture/bench.svg | Original-Project | Claude (generated) | art-src/garden/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/garden/furniture/bird_bath_off.svg | Original-Project | Claude (generated) | art-src/garden/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/garden/furniture/bird_bath_on.svg | Original-Project | Claude (generated) | art-src/garden/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/garden/furniture/garden_lantern_off.svg | Original-Project | Claude (generated) | art-src/garden/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/garden/furniture/garden_lantern_on.svg | Original-Project | Claude (generated) | art-src/garden/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/garden/furniture/picnic_table.svg | Original-Project | Claude (generated) | art-src/garden/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/garden/furniture/planter_box.svg | Original-Project | Claude (generated) | art-src/garden/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/garden/plants/sunflowers.svg | Original-Project | Claude (generated) | art-src/garden/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/garden/rooms/garden_bed_a.svg | Original-Project | Claude (generated) | art-src/garden/gen_room.py | T26 garden backdrop panel (full resolution); generated SVG, deterministic, no seed |
| assets/core/garden/rooms/garden_bed_b.svg | Original-Project | Claude (generated) | art-src/garden/gen_room.py | T26 garden backdrop panel (full resolution); generated SVG, deterministic, no seed |
| assets/core/garden/rooms/garden_birdhouse.svg | Original-Project | Claude (generated) | art-src/garden/gen_room.py | T26 garden backdrop panel (full resolution); generated SVG, deterministic, no seed |
| assets/core/garden/rooms/garden_blanket.svg | Original-Project | Claude (generated) | art-src/garden/gen_room.py | T26 garden backdrop panel (full resolution); generated SVG, deterministic, no seed |
| assets/core/garden/rooms/garden_bush.svg | Original-Project | Claude (generated) | art-src/garden/gen_room.py | T26 garden backdrop panel (full resolution); generated SVG, deterministic, no seed |
| assets/core/garden/rooms/garden_butterfly_0.svg | Original-Project | Claude (generated) | art-src/garden/gen_room.py | T26 garden backdrop panel (full resolution); generated SVG, deterministic, no seed |
| assets/core/garden/rooms/garden_butterfly_1.svg | Original-Project | Claude (generated) | art-src/garden/gen_room.py | T26 garden backdrop panel (full resolution); generated SVG, deterministic, no seed |
| assets/core/garden/rooms/garden_butterfly_2.svg | Original-Project | Claude (generated) | art-src/garden/gen_room.py | T26 garden backdrop panel (full resolution); generated SVG, deterministic, no seed |
| assets/core/garden/rooms/garden_door.svg | Original-Project | Claude (generated) | art-src/garden/gen_room.py | T26 garden backdrop panel (full resolution); generated SVG, deterministic, no seed |
| assets/core/garden/rooms/garden_far_1.svg | Original-Project | Claude (generated) | art-src/garden/gen_room.py | T26 garden backdrop panel (half-resolution far layer, flat fills); generated SVG, deterministic, no seed |
| assets/core/garden/rooms/garden_far_2.svg | Original-Project | Claude (generated) | art-src/garden/gen_room.py | T26 garden backdrop panel (half-resolution far layer, flat fills); generated SVG, deterministic, no seed |
| assets/core/garden/rooms/garden_far_3.svg | Original-Project | Claude (generated) | art-src/garden/gen_room.py | T26 garden backdrop panel (half-resolution far layer, flat fills); generated SVG, deterministic, no seed |
| assets/core/garden/rooms/garden_fence_a.svg | Original-Project | Claude (generated) | art-src/garden/gen_room.py | T26 garden backdrop panel (full resolution); generated SVG, deterministic, no seed |
| assets/core/garden/rooms/garden_fence_b.svg | Original-Project | Claude (generated) | art-src/garden/gen_room.py | T26 garden backdrop panel (full resolution); generated SVG, deterministic, no seed |
| assets/core/garden/rooms/garden_lawn.svg | Original-Project | Claude (generated) | art-src/garden/gen_room.py | T26 garden backdrop panel (full resolution); generated SVG, deterministic, no seed |
| assets/core/garden/rooms/garden_mushrooms.svg | Original-Project | Claude (generated) | art-src/garden/gen_room.py | T26 garden backdrop panel (full resolution); generated SVG, deterministic, no seed |
| assets/core/garden/rooms/garden_patch.svg | Original-Project | Claude (generated) | art-src/garden/gen_room.py | T26 garden backdrop panel (full resolution); generated SVG, deterministic, no seed |
| assets/core/garden/rooms/garden_rocks.svg | Original-Project | Claude (generated) | art-src/garden/gen_room.py | T26 garden backdrop panel (full resolution); generated SVG, deterministic, no seed |
| assets/core/garden/rooms/garden_roof.svg | Original-Project | Claude (generated) | art-src/garden/gen_room.py | T26 garden backdrop panel (full resolution); generated SVG, deterministic, no seed |
| assets/core/garden/rooms/garden_stone_a.svg | Original-Project | Claude (generated) | art-src/garden/gen_room.py | T26 garden backdrop panel (full resolution); generated SVG, deterministic, no seed |
| assets/core/garden/rooms/garden_tree_big.svg | Original-Project | Claude (generated) | art-src/garden/gen_room.py | T26 garden backdrop panel (full resolution); generated SVG, deterministic, no seed |
| assets/core/garden/rooms/garden_tree_small.svg | Original-Project | Claude (generated) | art-src/garden/gen_room.py | T26 garden backdrop panel (full resolution); generated SVG, deterministic, no seed |
| assets/core/garden/rooms/garden_window.svg | Original-Project | Claude (generated) | art-src/garden/gen_room.py | T26 garden backdrop panel (full resolution); generated SVG, deterministic, no seed |
| assets/core/garden/toys/bowl_food.svg | Original-Project | Claude (generated) | art-src/garden/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/garden/toys/bowl_water.svg | Original-Project | Claude (generated) | art-src/garden/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/garden/toys/bucket.svg | Original-Project | Claude (generated) | art-src/garden/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/garden/toys/garden_ball.svg | Original-Project | Claude (generated) | art-src/garden/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/garden/toys/gnome.svg | Original-Project | Claude (generated) | art-src/garden/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/garden/toys/pot_red.svg | Original-Project | Claude (generated) | art-src/garden/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/garden/toys/pot_yellow.svg | Original-Project | Claude (generated) | art-src/garden/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/garden/toys/watering_can.svg | Original-Project | Claude (generated) | art-src/garden/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/garden/toys/wheelbarrow.svg | Original-Project | Claude (generated) | art-src/garden/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/navigation/bedroom.svg | Original-Project | Claude (generated) | art-src/navigation/gen_art.py | generated SVG, deterministic, no text |
| assets/core/navigation/garden.svg | Original-Project | Claude (generated) | art-src/navigation/gen_art.py | generated SVG, deterministic, no text |
| assets/core/navigation/map_button.svg | Original-Project | Claude (generated) | art-src/navigation/gen_art.py | generated SVG, deterministic, no text |
| assets/core/navigation/scenery/bush_round.svg | Original-Project | Claude (generated) | art-src/navigation/gen_art.py | generated SVG, deterministic, no text |
| assets/core/navigation/scenery/flower_patch.svg | Original-Project | Claude (generated) | art-src/navigation/gen_art.py | generated SVG, deterministic, no text |
| assets/core/navigation/scenery/rock.svg | Original-Project | Claude (generated) | art-src/navigation/gen_art.py | generated SVG, deterministic, no text |
| assets/core/navigation/scenery/tree_pine.svg | Original-Project | Claude (generated) | art-src/navigation/gen_art.py | generated SVG, deterministic, no text |
| assets/core/navigation/scenery/tree_round.svg | Original-Project | Claude (generated) | art-src/navigation/gen_art.py | generated SVG, deterministic, no text |
| assets/core/navigation/world_map.svg | Original-Project | Claude (generated) | art-src/navigation/gen_art.py | generated SVG, deterministic, no text |
| assets/core/rooms/bedroom/bedroom_castle.svg | Original-Project | Claude (generated) | art-src/bedroom/gen_room.py | T26 bedroom backdrop panel (full resolution); generated SVG, deterministic, no seed |
| assets/core/rooms/bedroom/bedroom_chart.svg | Original-Project | Claude (generated) | art-src/bedroom/gen_room.py | T26 bedroom backdrop panel (full resolution); generated SVG, deterministic, no seed |
| assets/core/rooms/bedroom/bedroom_door.svg | Original-Project | Claude (generated) | art-src/bedroom/gen_room.py | T26 bedroom backdrop panel (full resolution); generated SVG, deterministic, no seed |
| assets/core/rooms/bedroom/bedroom_easel.svg | Original-Project | Claude (generated) | art-src/bedroom/gen_room.py | T26 bedroom backdrop panel (full resolution); generated SVG, deterministic, no seed |
| assets/core/rooms/bedroom/bedroom_far_1.svg | Original-Project | Claude (generated) | art-src/bedroom/gen_room.py | T26 bedroom backdrop panel (half-resolution far layer, flat fills); generated SVG, deterministic, no seed |
| assets/core/rooms/bedroom/bedroom_far_2.svg | Original-Project | Claude (generated) | art-src/bedroom/gen_room.py | T26 bedroom backdrop panel (half-resolution far layer, flat fills); generated SVG, deterministic, no seed |
| assets/core/rooms/bedroom/bedroom_far_3.svg | Original-Project | Claude (generated) | art-src/bedroom/gen_room.py | T26 bedroom backdrop panel (half-resolution far layer, flat fills); generated SVG, deterministic, no seed |
| assets/core/rooms/bedroom/bedroom_gallery.svg | Original-Project | Claude (generated) | art-src/bedroom/gen_room.py | T26 bedroom backdrop panel (full resolution); generated SVG, deterministic, no seed |
| assets/core/rooms/bedroom/bedroom_garland.svg | Original-Project | Claude (generated) | art-src/bedroom/gen_room.py | T26 bedroom backdrop panel (full resolution); generated SVG, deterministic, no seed |
| assets/core/rooms/bedroom/bedroom_mat.svg | Original-Project | Claude (generated) | art-src/bedroom/gen_room.py | T26 bedroom backdrop panel (full resolution); generated SVG, deterministic, no seed |
| assets/core/rooms/bedroom/bedroom_mirror.svg | Original-Project | Claude (generated) | art-src/bedroom/gen_room.py | T26 bedroom backdrop panel (full resolution); generated SVG, deterministic, no seed |
| assets/core/rooms/bedroom/bedroom_pic_moon.svg | Original-Project | Claude (generated) | art-src/bedroom/gen_room.py | T26 bedroom backdrop panel (full resolution); generated SVG, deterministic, no seed |
| assets/core/rooms/bedroom/bedroom_pic_sun.svg | Original-Project | Claude (generated) | art-src/bedroom/gen_room.py | T26 bedroom backdrop panel (full resolution); generated SVG, deterministic, no seed |
| assets/core/rooms/bedroom/bedroom_rainbow.svg | Original-Project | Claude (generated) | art-src/bedroom/gen_room.py | T26 bedroom backdrop panel (full resolution); generated SVG, deterministic, no seed |
| assets/core/rooms/bedroom/bedroom_rug_play.svg | Original-Project | Claude (generated) | art-src/bedroom/gen_room.py | T26 bedroom backdrop panel (full resolution); generated SVG, deterministic, no seed |
| assets/core/rooms/bedroom/bedroom_rug_sleep.svg | Original-Project | Claude (generated) | art-src/bedroom/gen_room.py | T26 bedroom backdrop panel (full resolution); generated SVG, deterministic, no seed |
| assets/core/rooms/bedroom/bedroom_window.svg | Original-Project | Claude (generated) | art-src/bedroom/gen_room.py | T26 bedroom backdrop panel (full resolution); generated SVG, deterministic, no seed |
| assets/core/toys/blocks.svg | Original-Project | Claude (generated) | art-src/bedroom/gen_art.py | generated SVG, deterministic, no seed; pivot per ART_GUIDE |
| assets/core/toys/book.svg | Original-Project | Claude (generated) | art-src/bedroom/gen_art.py | generated SVG, deterministic, no seed; pivot per ART_GUIDE |
| assets/core/toys/duck.svg | Original-Project | Claude (generated) | art-src/bedroom/gen_art.py | generated SVG, deterministic, no seed; pivot per ART_GUIDE |
| assets/core/toys/teddy.svg | Original-Project | Claude (generated) | art-src/bedroom/gen_art.py | generated SVG, deterministic, no seed; pivot per ART_GUIDE |
| assets/core/toys/toy_ball.svg | Original-Project | Claude (generated) | art-src/bedroom/gen_art.py | generated SVG, deterministic, no seed; pivot per ART_GUIDE |
| assets/core/toys/toy_car.svg | Original-Project | Claude (generated) | art-src/bedroom/gen_art.py | generated SVG, deterministic, no seed; pivot per ART_GUIDE |
| assets/core/garden/crops/carrot_seed_packet.svg | Original-Project | Claude (generated) | art-src/garden/gen_art.py | generated SVG, deterministic, no text; C11 crop art, shared plot canvas and pivot |
| assets/core/garden/crops/harvest_carrot.svg | Original-Project | Claude (generated) | art-src/garden/gen_art.py | generated SVG, deterministic, no text; C11 crop art, shared plot canvas and pivot |
| assets/core/garden/crops/harvest_sunflower.svg | Original-Project | Claude (generated) | art-src/garden/gen_art.py | generated SVG, deterministic, no text; C11 crop art, shared plot canvas and pivot |
| assets/core/garden/crops/harvest_tomato.svg | Original-Project | Claude (generated) | art-src/garden/gen_art.py | generated SVG, deterministic, no text; C11 crop art, shared plot canvas and pivot |
| assets/core/garden/crops/plot_carrot_mature.svg | Original-Project | Claude (generated) | art-src/garden/gen_art.py | generated SVG, deterministic, no text; C11 crop art, shared plot canvas and pivot |
| assets/core/garden/crops/plot_carrot_planted.svg | Original-Project | Claude (generated) | art-src/garden/gen_art.py | generated SVG, deterministic, no text; C11 crop art, shared plot canvas and pivot |
| assets/core/garden/crops/plot_carrot_sprout.svg | Original-Project | Claude (generated) | art-src/garden/gen_art.py | generated SVG, deterministic, no text; C11 crop art, shared plot canvas and pivot |
| assets/core/garden/crops/plot_empty.svg | Original-Project | Claude (generated) | art-src/garden/gen_art.py | generated SVG, deterministic, no text; C11 crop art, shared plot canvas and pivot |
| assets/core/garden/crops/plot_sunflower_mature.svg | Original-Project | Claude (generated) | art-src/garden/gen_art.py | generated SVG, deterministic, no text; C11 crop art, shared plot canvas and pivot |
| assets/core/garden/crops/plot_sunflower_planted.svg | Original-Project | Claude (generated) | art-src/garden/gen_art.py | generated SVG, deterministic, no text; C11 crop art, shared plot canvas and pivot |
| assets/core/garden/crops/plot_sunflower_sprout.svg | Original-Project | Claude (generated) | art-src/garden/gen_art.py | generated SVG, deterministic, no text; C11 crop art, shared plot canvas and pivot |
| assets/core/garden/crops/plot_tomato_mature.svg | Original-Project | Claude (generated) | art-src/garden/gen_art.py | generated SVG, deterministic, no text; C11 crop art, shared plot canvas and pivot |
| assets/core/garden/crops/plot_tomato_planted.svg | Original-Project | Claude (generated) | art-src/garden/gen_art.py | generated SVG, deterministic, no text; C11 crop art, shared plot canvas and pivot |
| assets/core/garden/crops/plot_tomato_sprout.svg | Original-Project | Claude (generated) | art-src/garden/gen_art.py | generated SVG, deterministic, no text; C11 crop art, shared plot canvas and pivot |
| assets/core/garden/crops/sunflower_seed_packet.svg | Original-Project | Claude (generated) | art-src/garden/gen_art.py | generated SVG, deterministic, no text; C11 crop art, shared plot canvas and pivot |
| assets/core/garden/crops/tomato_seed_packet.svg | Original-Project | Claude (generated) | art-src/garden/gen_art.py | generated SVG, deterministic, no text; C11 crop art, shared plot canvas and pivot |
| assets/core/toys/toy_train.svg | Original-Project | Claude (generated) | art-src/bedroom/gen_art.py | generated SVG, deterministic, no seed; T23 bedroom toy, pivot per ART_GUIDE |
| assets/core/toys/stacking_rings.svg | Original-Project | Claude (generated) | art-src/bedroom/gen_art.py | generated SVG, deterministic, no seed; T23 bedroom toy, pivot per ART_GUIDE |
| assets/core/garden/toys/apple.svg | Original-Project | Claude (generated) | art-src/garden/gen_art.py | generated SVG, deterministic, no seed; T28 apple, 72 x 72, pivot (36, 66) per C13 |
| assets/core/toys/toy_car_on.svg | Original-Project | Claude (generated) | art-src/bedroom/gen_art.py | generated SVG, deterministic, no seed; T28 lit toy car, same canvas and pivot as toy_car.svg per C13 |
| assets/core/garden/toys/wheelbarrow_front.svg | Original-Project | Claude (generated) | art-src/garden/gen_art.py | generated SVG, deterministic, no seed; T28 wheelbarrow tub face drawn over stored-item previews, same canvas and pivot as wheelbarrow.svg |
