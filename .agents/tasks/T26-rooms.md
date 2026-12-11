# T26 · Expanded rooms and safe migration

Provider: Claude subagent A. Branch `task/T26-rooms`, worktree `~/Projects/lw-wt/T26`. Owns the room files in `dev-0.0.4-decisions.md` section 10.

Both rooms become continuous 7680 x 1440 redesigns (owner-approved), height, scale, floor line and camera zoom unchanged. Segmented backgrounds (three 2560 x 1440 panels or similar), camera bounds, exits, arrivals, surfaces and navigation indicators updated together. Calm, uncrowded composition: bedroom areas for sleeping, play, storage, creative activity and open floor; garden areas for planting, lawn, picnic/relaxation, nature and reserved pet space. Keep ids, mechanics and the world map. No pond, pets, new locations or mechanics.

Migration is a schema step: entities still at their old default seed position move to the new seed position, others keep their place through a per-room remap; uids, seeds, crops and states are untouched; a pre-migration backup is written; it runs once. Regression tests from v0.0.3-style saves (populated garden, stored objects, customized placements, characters). Render previews along the full length of both rooms.

**Status:** claimed.
