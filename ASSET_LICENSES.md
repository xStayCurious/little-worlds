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
| assets/core/garden/rooms/garden_bg.svg | Original-Project | Claude (generated) | art-src/garden/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/garden/toys/bowl_food.svg | Original-Project | Claude (generated) | art-src/garden/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/garden/toys/bowl_water.svg | Original-Project | Claude (generated) | art-src/garden/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/garden/toys/bucket.svg | Original-Project | Claude (generated) | art-src/garden/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/garden/toys/garden_ball.svg | Original-Project | Claude (generated) | art-src/garden/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/garden/toys/gnome.svg | Original-Project | Claude (generated) | art-src/garden/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/garden/toys/pot_red.svg | Original-Project | Claude (generated) | art-src/garden/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/garden/toys/pot_yellow.svg | Original-Project | Claude (generated) | art-src/garden/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/garden/toys/watering_can.svg | Original-Project | Claude (generated) | art-src/garden/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/garden/toys/wheelbarrow.svg | Original-Project | Claude (generated) | art-src/garden/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/gardening/containers/garden_bed.svg | Original-Project | Claude (generated) | art-src/gardening/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/gardening/containers/garden_bed_wet.svg | Original-Project | Claude (generated) | art-src/gardening/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/gardening/containers/harvest_basket.svg | Original-Project | Claude (generated) | art-src/gardening/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/gardening/containers/plant_pot.svg | Original-Project | Claude (generated) | art-src/gardening/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/gardening/containers/plant_pot_wet.svg | Original-Project | Claude (generated) | art-src/gardening/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/gardening/containers/soil_patch.svg | Original-Project | Claude (generated) | art-src/gardening/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/gardening/containers/soil_patch_wet.svg | Original-Project | Claude (generated) | art-src/gardening/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/gardening/harvest/harvest_carrot.svg | Original-Project | Claude (generated) | art-src/gardening/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/gardening/harvest/harvest_daisy.svg | Original-Project | Claude (generated) | art-src/gardening/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/gardening/harvest/harvest_strawberry.svg | Original-Project | Claude (generated) | art-src/gardening/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/gardening/harvest/harvest_sunflower.svg | Original-Project | Claude (generated) | art-src/gardening/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/gardening/harvest/harvest_tomato.svg | Original-Project | Claude (generated) | art-src/gardening/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/gardening/packets/packet_carrot.svg | Original-Project | Claude (generated) | art-src/gardening/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/gardening/packets/packet_daisy.svg | Original-Project | Claude (generated) | art-src/gardening/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/gardening/packets/packet_strawberry.svg | Original-Project | Claude (generated) | art-src/gardening/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/gardening/packets/packet_sunflower.svg | Original-Project | Claude (generated) | art-src/gardening/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/gardening/packets/packet_tomato.svg | Original-Project | Claude (generated) | art-src/gardening/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/gardening/plants/carrot_growing.svg | Original-Project | Claude (generated) | art-src/gardening/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/gardening/plants/carrot_mature.svg | Original-Project | Claude (generated) | art-src/gardening/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/gardening/plants/carrot_sprout.svg | Original-Project | Claude (generated) | art-src/gardening/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/gardening/plants/daisy_growing.svg | Original-Project | Claude (generated) | art-src/gardening/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/gardening/plants/daisy_mature.svg | Original-Project | Claude (generated) | art-src/gardening/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/gardening/plants/daisy_sprout.svg | Original-Project | Claude (generated) | art-src/gardening/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/gardening/plants/strawberry_growing.svg | Original-Project | Claude (generated) | art-src/gardening/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/gardening/plants/strawberry_mature.svg | Original-Project | Claude (generated) | art-src/gardening/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/gardening/plants/strawberry_sprout.svg | Original-Project | Claude (generated) | art-src/gardening/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/gardening/plants/sunflower_growing.svg | Original-Project | Claude (generated) | art-src/gardening/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/gardening/plants/sunflower_mature.svg | Original-Project | Claude (generated) | art-src/gardening/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/gardening/plants/sunflower_sprout.svg | Original-Project | Claude (generated) | art-src/gardening/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/gardening/plants/tomato_growing.svg | Original-Project | Claude (generated) | art-src/gardening/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/gardening/plants/tomato_mature.svg | Original-Project | Claude (generated) | art-src/gardening/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/gardening/plants/tomato_sprout.svg | Original-Project | Claude (generated) | art-src/gardening/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/gardening/seeds/seed_carrot.svg | Original-Project | Claude (generated) | art-src/gardening/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/gardening/seeds/seed_daisy.svg | Original-Project | Claude (generated) | art-src/gardening/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/gardening/seeds/seed_strawberry.svg | Original-Project | Claude (generated) | art-src/gardening/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/gardening/seeds/seed_sunflower.svg | Original-Project | Claude (generated) | art-src/gardening/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/gardening/seeds/seed_tomato.svg | Original-Project | Claude (generated) | art-src/gardening/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/navigation/bedroom.svg | Original-Project | Claude (generated) | art-src/navigation/gen_art.py | generated SVG, deterministic, no text |
| assets/core/navigation/garden.svg | Original-Project | Claude (generated) | art-src/navigation/gen_art.py | generated SVG, deterministic, no text |
| assets/core/navigation/map_button.svg | Original-Project | Claude (generated) | art-src/navigation/gen_art.py | generated SVG, deterministic, no text |
| assets/core/navigation/scenery/bush_round.svg | Original-Project | Claude (generated) | art-src/navigation/gen_art.py | generated SVG, deterministic, no text |
| assets/core/navigation/scenery/flower_patch.svg | Original-Project | Claude (generated) | art-src/navigation/gen_art.py | generated SVG, deterministic, no text |
| assets/core/navigation/scenery/rock.svg | Original-Project | Claude (generated) | art-src/navigation/gen_art.py | generated SVG, deterministic, no text |
| assets/core/navigation/scenery/tree_pine.svg | Original-Project | Claude (generated) | art-src/navigation/gen_art.py | generated SVG, deterministic, no text |
| assets/core/navigation/scenery/tree_round.svg | Original-Project | Claude (generated) | art-src/navigation/gen_art.py | generated SVG, deterministic, no text |
| assets/core/navigation/world_map.svg | Original-Project | Claude (generated) | art-src/navigation/gen_art.py | generated SVG, deterministic, no text |
| assets/core/rooms/bedroom_bg.svg | Original-Project | Claude (generated) | art-src/bedroom/gen_art.py | background 2560x1440 with 180 px bleed; generated by art-src/bedroom/gen_art.py (deterministic, no seed) |
| assets/core/toys/blocks.svg | Original-Project | Claude (generated) | art-src/bedroom/gen_art.py | generated SVG, deterministic, no seed; pivot per ART_GUIDE |
| assets/core/toys/book.svg | Original-Project | Claude (generated) | art-src/bedroom/gen_art.py | generated SVG, deterministic, no seed; pivot per ART_GUIDE |
| assets/core/toys/book_stack.svg | Original-Project | Claude (generated) | art-src/bedroom/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/toys/duck.svg | Original-Project | Claude (generated) | art-src/bedroom/gen_art.py | generated SVG, deterministic, no seed; pivot per ART_GUIDE |
| assets/core/toys/pillow_star.svg | Original-Project | Claude (generated) | art-src/bedroom/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/toys/plush_bunny.svg | Original-Project | Claude (generated) | art-src/bedroom/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/toys/plush_elephant.svg | Original-Project | Claude (generated) | art-src/bedroom/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/toys/plush_penguin.svg | Original-Project | Claude (generated) | art-src/bedroom/gen_art.py | generated SVG, deterministic; pivot per ART_GUIDE |
| assets/core/toys/teddy.svg | Original-Project | Claude (generated) | art-src/bedroom/gen_art.py | generated SVG, deterministic, no seed; pivot per ART_GUIDE |
| assets/core/toys/toy_ball.svg | Original-Project | Claude (generated) | art-src/bedroom/gen_art.py | generated SVG, deterministic, no seed; pivot per ART_GUIDE |
| assets/core/toys/toy_car.svg | Original-Project | Claude (generated) | art-src/bedroom/gen_art.py | generated SVG, deterministic, no seed; pivot per ART_GUIDE |
