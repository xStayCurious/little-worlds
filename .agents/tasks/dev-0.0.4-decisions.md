# Dev 0.0.4 · Owner-approved design decisions

Recorded 2026-12-10 from the owner's confirmed-decisions message. These supersede the provisional defaults of the initial v0.0.4 assignment. Task numbers are not assigned yet; Codex leads integration. Sections 1 to 5 are **owner-approved requirements**. Section 7 lists **routine implementation choices**, which are provisional and not owner-approved.

## 1. Expanded environments (approved)
- Bedroom and garden are each **7680 x 1440** world units, exactly three times their original length. Keep character proportions, object scale, camera zoom and floor height. Keep finger-drag panning; no momentum, no zoom controls.
- Redesign both rooms from scratch in the existing visual style. Each is one continuous room, not separate screens.
- **Bedroom areas** (suggested): sleeping and relaxation, toys and imaginative play, wardrobe and storage, creative activities, open floor for future physical play.
- **Garden areas** (suggested): planting and harvesting, open lawn and outdoor play, picnic and relaxation, decorative nature, space for future pets.
- Prioritize breathing room and composition. Do not fill every area. Preserve existing gardening mechanics. Reserve space for approved backlog features without implementing them.
- Investigate segmented backgrounds or another efficient approach for low-end Android; do not require one oversized texture. Render previews along the whole length of both rooms and check continuity, scale and interaction geometry.

## 2. Safe room migration (approved)
A full layout redesign is authorized only with safe migration of existing saves:
- Preserve character identities and customization, planted crops and growth stages, harvests and movable objects, container contents, held items and relationships, toggle and interaction states.
- Keep room and entity ids stable where possible. New default furniture arrangements must not duplicate existing entities. Remap positions safely; preserve player-customized arrangements where reasonably possible.
- Keep a recoverable backup of the previous save. Migration is idempotent: repeated launches never reposition objects again, regenerate characters or duplicate content.
- Regression tests use representative older saves: a populated garden, stored objects, customized placements.

## 3. Character tray (approved)
- A floating character button, reachable in both rooms at any camera position, opens a collapsible tray.
- Five slots with recognizable portraits of the current appearance. Tapping an occupied slot opens its management menu. Dragging a character from the tray into the current room summons or repositions it. A successful drop closes the tray; a cancelled or rejected drop keeps it open.
- Never duplicate a character in transport; identity, appearance and attached items survive. Primary controls must not require reading.

## 4. Character creation (approved)
- Tapping an empty slot generates a random character from valid combinations of skin tone, eye colour, hair colour and hairstyle. It becomes the slot's persistent occupant and is never regenerated on reopen. Characters may share a body template without conflict.

## 5. Character-management menu (approved)
- Editor limited to skin tone, eye colour, hair colour and hairstyle, with visual choices, generous touch targets and a live preview. Edits apply per character.
- Characters may be reset, never deleted. Reset restores the appearance recorded when the slot was initialized (Juniper and Theo: their predefined looks), keeps UID, slot, location and attached items, and needs confirmation.
- Out of scope now: body customization, more age categories, wardrobe systems, naming.

## 6. Unchanged requirements (approved)
The eye-enlargement defect stays a critical bug to correct as specified in the original assignment. Save compatibility, offline operation, child-friendly interaction, original art and licensing, automated tests, public audit, exact-head CI, compatible signed Android Dev APK, and concise task records all remain in force.

## 7. Implementation choices (routine, provisional, not owner-approved)
Claude's notes from reading the code; Codex may change any of them.
- **Backgrounds:** the validator allows a room background up to 4096 px per side, so 7680 px needs segments. Proposed: three 2560x1440 segments laid side by side. `RoomDef.background` is a single texture, so a `background_segments` array (or an ordered list of segment textures) is a shared-contract change owned by Codex.
- **Room size rules:** exits, arrival points and seed positions use room pixels. Existing C10 values (garden pad `Rect2(35,575,180,180)`, arrivals `(2350,720)` and `(210,720)`) change with the new layout; record the new ones in the contract.
- **Migration:** bump the save schema (migration chain exists) and write a pre-migration copy beside the existing `.bak` rotation. Entities still at their old default seed position move to the new seed position; others keep their relative place via a per-room remap of x. Stable `uid`s and seed ids; a layout-version marker makes it run once.
- **Identity:** per the feasibility note (`.agents/tasks/character-management-feasibility.md`, still Proposed): identity is the entity `uid` with `props.slot`, appearance in `props.appearance`, original look in `props.appearance_origin`; uniqueness moves from per `def_id` to per slot; a summon command detaches then calls `move_to_room`.
- **Tray drop** is a drag from a screen-space overlay into the room; the shared drag controller needs an external-source entry point (Codex).

## 8. Status
Claude has no implementation for v0.0.4 in a worktree: the initial v0.0.4 assignment text and its eye-enlargement specification were not available to this session. See HANDOFF.md.
