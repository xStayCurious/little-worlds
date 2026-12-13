# T27 · A Living World runtime and delivery

Codex lead implementer. Integration branch `task/T27-living-world-integration`, rebased from checkpoint `72e35d4` onto the final T28 merge `a1ffc6b`. The original draft remains in `task/T27-living-world`.

Owns `PRODUCT.md`, `ROADMAP.md`, `DECISIONS.md`, `CONTRACTS.md`, T27 and milestone records, the recovered QA paths listed in the QA record, `scripts/{main.gd,navigation/world_navigator.gd,ui/character_tray.gd,interaction/drag_controller.gd,view/{room_view,entity_view,item_view,orchard_view,wheelbarrow_display}.gd,world/world_commands.gd,gardening/apple_orchard.gd}`, garden and bedroom content generators, `art-src/garden/layout.py`, their generated room resources and DefSets, `tests/scene/test_living_world.gd`, specific related content tests, Android Dev version in `export_presets.cfg` and shared status records. T28 provides the approved art and visual-only effects under C13.

Acceptance is the owner-approved Dev 0.0.5 scope in ROADMAP, strict recovered QA, runtime touch verification, local gate, audit, exact-head CI and verified signed Android Dev APK. Device findings require hardware evidence.

- Final scope includes the T28 orchard, butterflies and fountain, the raised and layered wheelbarrow contents, a 60 ms duck squeeze with a 350 ms elastic rebound, and persistent car headlights. All six bedroom and garden generators reproduced the committed resources without changes.
- The strict combined gate passed 458 tests with zero validator findings. The recovered Dev 0.0.4 checks passed all five cases. Fresh and legacy normal-main launches produced no engine diagnostics. The populated old save loaded without repairs and the named pre-migration backup matched the original bytes.
- Desktop rendering verified the wheelbarrow with four stored objects, mirrored contents, overflow dots and a tap returning the last item. T28’s rendered art evidence is in the refinement PR. The Android checklist covers touch feel, rendering and upgrade on hardware.
- The integration PR records exact-head CI. Deliverable is the local Android Dev 0.0.5 code 5 APK, verified against the original Dev signing certificate. See HANDOFF for the artifact path.
