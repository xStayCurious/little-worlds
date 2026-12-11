# T25 · Character identity, tray and appearance editor

Provider: Claude (lead). Branch `task/T25-characters-tray`, worktree `~/Projects/lw-wt/T25`. Starts from `.agents/tasks/character-management-feasibility.md`; owner decisions in `dev-0.0.4-decisions.md` win.

Scope: slot identity and repair, atomic summon command, floating character button and collapsible tray with five portraits, tap to manage, drag a portrait into the room to summon, drag a room character to reposition, cancelled or rejected drops change nothing and keep the tray open, random generation on empty slots, four-option editor with live preview and confirmed reset. Integration of T24 and T26, version 0.0.4 (code 4), Dev APK from the main checkout so the signing key matches.

**Status:** done in review; device checks pending.

## Shipped

- `AppearanceOptions` (allowed skin, hair, eye colours and hairstyles; random looks keep hair visible against skin) and `CharacterSlots` (idempotent `ensure`: unique slots 1–5, Juniper 1, Theo 2, lowest uid keeps a contested slot, extras stay unmanaged rather than deleted; `appearance_origin` written once; `create_in_slot`, `set_appearance`, `reset_appearance`). Data lives in entity props, so there is no roster and no new save key.
- `WorldCommands.summon_character` (`CharacterCommands`): validates first, detaches a seated or lying character, then moves the whole subtree, so held and worn items follow and nothing is duplicated.
- `CharacterTray` (top-right button on its own canvas layer, consumes its own touches so the camera never pans; hidden while the map is open), `CharacterPortrait` (renders the real rig), `AppearanceMenu` (four picture rows, live preview, reset behind a current→original confirmation), `TrayDraw` icons. A successful drop closes the tray; dropping on the tray, the button, off screen or an OS-cancelled touch changes nothing and keeps it open. New characters stand clear of others in view.
- Integration fixes: `CharacterView` compared a stored Dictionary look against a String sentinel (script error on a character loaded with a look); `AppearanceOptions.from_def` reads the authored hairstyle from the def textures.
- Version Dev 0.0.4, code 4.

## Tests

`test_character_slots`, `test_character_summon`, `test_character_slots_saves` (T26 v0.0.3 fixtures), `tests/scene/test_character_tray`, `tests/scene/test_character_view_look` (fails on the pre-fix view). Previews: `.agents/previews/T25/tray_flow.jpg` (main scene: button, tray, new character, editor, change, reset confirmation, after reset). Rendered before the clear-floor fix, so the new character still overlaps Juniper there.

## Limits

Adults, naming, dress-up and pets are out of scope. A character dragged from the tray onto furniture follows the normal drop rules and may sit. Device behaviour is unverified.
