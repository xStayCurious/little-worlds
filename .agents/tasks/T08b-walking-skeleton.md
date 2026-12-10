# T08b: First playable Android build

- **Branch** `task/T08b-walking-skeleton`. T01 and T08 are merged.
- **Owns** `scenes/main.tscn` and `scripts/main.gd`.
- **Scope** Open the bedroom on a new world, load committed saves, and wire the existing RoomView and DragController. Both fixtures toggle. Tapping a container returns its newest toy until T12 adds peek.
- **Verification** Run the full gate and a two-launch desktop input/save smoke. Export `Android Dev`, verify the APK signature, manifest and both ARM ABIs, then verify exact-head CI.
- **Device playtest** TM-INT-01 through TM-INT-06, plus reopen after an autosave. Record when a device is available.
