# T07: Room view and entity views

| Field | Value |
|---|---|
| Status | in-review |
| Role / provider | implementer / Claude |
| Branch | task/T07-room-view |
| Depends | T04 (done) |
| Reviewer (different provider) | fresh Claude reviewer (D-020) |

## Goal
Render the active room from the model: background, entities in `z` order with children above parents, refreshed by `WorldEvent`s without rebuilding; camera clamped to the room rect.

## Owns (exclusive write)
- `scripts/view/room_view.gd`, `entity_view.gd`, `item_view.gd`, `entity_factory.gd`, `scenes/rooms/room_view.tscn`, `tests/scene/test_room_view.gd`
- Added (same folders, new): `scripts/view/room_camera.gd` (camera clamp, keeps `room_view.gd` small), `scenes/dev/room_preview.tscn`, `scripts/dev/room_preview.gd`, `tests/helpers/view_rig.gd`

## Shared append-only files touched
- [x] PROGRESS.md  - [x] HANDOFF.md  - [ ] FEATURES.md  - [ ] ASSET_LICENSES.md (no new assets)  - [x] CONTRACTS.md section C6 only (additions)

## Interfaces
- **Provides:** CONTRACTS C6 except CharacterRig.
- **Consumes:** C1 `z`, C3 events and `RoomGeometry.room_position`, C2 defs.
- **Contract changes needed:** none (clarifications appended to C6).

## Acceptance criteria
- [x] Background and entities in `z` order, children above parent.
- [x] Events patch the views (same instances survive); RESET and active-room change rebuild.
- [x] Camera clamps to the room (horizontal pan, vertical bleed) and re-clamps on `size_changed`.
- [x] Orphans and other-room entities not drawn; surface children follow parents.

## Tests
- `tests/scene/test_room_view.gd` (38 cases, headless, 1920x1080 SubViewport).

## Notes
- Drawing is in `_draw` (no sprite child nodes), so parent art always precedes child views.
- Wear/hand/anchor/contents children are hidden stubs (T10/T11/T12 render them).
