# Character management feasibility

**Status: ADOPTED as the starting point for T25 (2026-12-10). Where the owner's Dev 0.0.4 decisions differ, the decisions win. Originally PROPOSED. Read-only investigation by Claude (2026-12-10). No code changed. The authorized milestone is unchanged.

Scope: five editable character slots, a global tray, summon any character into the current room, persistent identity without duplication, edit any time, child and adult, future body, age and face editing, dress-up from a character, unlimited clothing copies. Focus: the tray and identity.

## 1. What already helps
- **Identity is already an entity.** A character is an `EntityState` with a `uid`, `def_id` and JSON-native `props`, saved as-is. Clothing, held items and seats are `(parent_uid, slot)` children, so they follow the character's `uid`.
- **`move_to_room(uid, room, pos)` is the transport.** It moves a top-level entity with its whole subtree, keeps the `uid`, and emits `ROOM_CHANGED` with the carried uids. `RoomView` already creates, re-parents or frees views on that event. C10 already names it the identity-preserving path for future trays.
- **Characters live in a room, always.** The world has no off-stage state, and the tray does not need one.
- **Seeding already avoids duplicates** (`seeded` keys, characters reused or recalled by `WorldSeeder`), and T10 has precedent for upgrading old saves.
- **The rig is data-driven.** `CharacterRig.setup(def)` takes parts, joints and palette from data, with one shared palette shader. `register_tap_handler` and the shared drag controller exist for tray input.
- **Save** keeps unknown props and top-level keys, and has a sequential migration chain (schema 1 today).

## 2. Conflicts with fixed character definitions
1. **Appearance lives in a static `CharacterDef`** (palette, parts). Editing needs per-entity appearance. `CharacterView` caches by def (`_rigged != character`), so it will not refresh on an edit.
2. **Uniqueness is per `def_id`** (seeder, repair, rules). Several characters from one body template would collide, so the rule must become per character slot.
3. **No command changes appearance or `def_id`.** Age change (child to adult) needs a different rig, so a retemplate path is needed.
4. **One body shape exists.** Child and adult rigs need different parts and joints; clothing art must fit both (a T11 decision).
5. **`reset_room` recalls a seeded character to its seed room.** That is fine for a reset, but it is an exception to "stays where summoned".

## 3. Proposed model
- **Identity = entity `uid`, labelled by `props.slot` (1 to 5).** No new top-level save key and no off-stage roster. Tray cells are derived from state: character entities ordered by slot, plus empty cells.
- **`def_id` becomes the body template** (later `core:body_child`, `core:body_adult`). Per-character look is `props.appearance`, a small JSON dictionary (palette colours first, later features and body parameters).
- Juniper and Theo keep their `uid`s and get slots 1 and 2 through a repair or upgrade step, as T10 did. Props-only data needs no schema bump; a bump is needed only if a top-level key is added later.

## 4. Transport
- Tray tap calls a thin `summon_character(uid, room, pos)` command: detach if seated, then `move_to_room`, choosing a free floor spot near the camera centre. Same room: just reposition or wave. Reject on unknown entity, bad room, or if the entity is not a character.
- Seated characters stand up (detach first), because `move_to_room` rejects non-top-level entities with `bad_slot`.
- Clothes and held items travel with the character. No duplication is possible, since the same `uid` is moved.
- Empty slot tap spawns a default character into the current room.
- Tray is a screen overlay mounted beside the map button, not a world entity. It cancels active drags first. Navigation code is Codex's, so coordinate the mount point.

## 5. Smallest practical sequence
1. **Identity.** `props.slot` plus per-slot uniqueness in invariants and repair, and slots on the Juniper and Theo seeds. Upgrade old saves and test them (no reset, no duplicate).
2. **Summon command.** Tests: repeated travel, seated character, outfit carried, `reset_room` recall, rejections.
3. **Tray shell.** Overlay, five cells (two filled, three empty), tap to summon or create. No new art; thumbnails use the existing rig.
4. **Appearance data path.** Palette-only `props.appearance`, an edit command, a refreshing `CharacterView` and a minimal colour editor. This proves edit and persistence before new art.
5. **Later, separately scoped.** Child and adult templates and retemplate, face and body variants, dress-up entry from a character. Clothing copies need no stock: equip spawns a clothing entity, unequip despawns it.

Steps 1 to 3 meet the tray and identity requirement with no new art.

## 6. Open questions (not new requirements)
- Where a summoned character appears, and what a tap on a character already present does.
- Whether `reset_room` recall is acceptable for summoned characters.
- Whether editing an age changes the rig in place or creates a new slot (affects retemplate).
