# T27 · A Living World runtime and delivery

Codex lead implementer. Integration branch `task/T27-living-world-integration`, based on `d41ec33`. The original draft remains in `task/T27-living-world`.

Owns `PRODUCT.md`, `ROADMAP.md`, `DECISIONS.md`, `CONTRACTS.md`, T27 and milestone records, the recovered QA paths listed in the QA record, `scripts/{main.gd,navigation/world_navigator.gd,ui/character_tray.gd,interaction/drag_controller.gd,view/{room_view,entity_view,item_view,orchard_view,wheelbarrow_display}.gd,world/world_commands.gd,gardening/apple_orchard.gd}`, garden and bedroom content generators, `art-src/garden/layout.py`, their generated room resources and DefSets, `tests/scene/test_living_world.gd`, specific related content tests, Android Dev version in `export_presets.cfg` and shared status records. T28 provides the approved art and visual-only effects under C13.

Acceptance is the owner-approved Dev 0.0.5 scope in ROADMAP, strict recovered QA, runtime touch verification, local gate, audit, exact-head CI and verified signed Android Dev APK. Device findings require hardware evidence.


The runtime and QA candidate is locally complete. It fixes map travel cancelling portrait gestures, adds persistent orchard picking and replenishment, derives wheelbarrow previews from actual storage and wires up the fountain, butterflies, duck squash and persistent car headlights. The combined gate passed 458 tests with strict prior QA and zero validator findings. The signed Dev 0.0.5 candidate export matches the previous Dev certificate and requests no permissions. T28 is under exclusive Claude ownership. Final integration, exact-head CI and rebuild from the integrated commit await the formal art handback. Android playtesting is pending.
