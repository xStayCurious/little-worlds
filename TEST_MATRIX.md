# Test Matrix

Automated tests run in `tools/check.sh`. This file defines **manual and device** checks, plus the gates each phase must pass. IDs are referenced from tasks and PRs.

## Devices and form factors

| ID | Device class | Example | Aspect | Role |
|---|---|---|---|---|
| DV-1 | Minimum phone (2 GB, Mali-G52 class, Android 8–10) | any budget 2020 phone | 18:9/20:9 | Performance floor |
| DV-2 | Mid phone (Android 13+) | — | 19.5:9 | Typical use |
| DV-3 | Tablet 10" | — | 16:10 | Primary kid device |
| DV-4 | Tablet 4:3 (a 4:3 emulator AVD is acceptable) | — | 4:3 | Safe-area and bleed check |
| DV-5 | Desktop editor (Linux) | dev machine | 16:9 | Dev/mouse emulation |

## Automated coverage (must exist; enforced in review)

| Area | Test files | Kind |
|---|---|---|
| Content defs and registry | `tests/unit/test_content_*.gd` | unit |
| World commands and invariants (incl. 1,000-step random) | `tests/unit/test_world_*.gd` | unit/property |
| Save round-trip, corruption, migration, orphans | `tests/unit/test_save_*.gd` | unit |
| Validator rules | `tests/unit/test_validator.gd` + fixtures | unit |
| Drop resolver geometry | `tests/unit/test_drop_resolver.gd` | unit |
| Drag controller with synthetic touches | `tests/scene/test_drag_controller.gd` | headless scene |
| Room, character, outfit, peek, gate | `tests/scene/test_*.gd` | headless scene |
| Feedback resolution and polyphony | `tests/unit/test_feedback.gd` | unit |

## Manual checks

| ID | Check | Devices | Pass condition |
|---|---|---|---|
| TM-INT-01 | Drag each toy across the room and drop it in the air | DV-2, DV-3 | Falls onto shelf or floor; never lost off-screen |
| TM-INT-02 | Two fingers drag two items at once | DV-3 | Both follow their own fingers; no swaps |
| TM-INT-03 | Five fingers mash the screen for 30 s | DV-1 | No crash; feedback doesn't distort |
| TM-INT-04 | Tap the lamp and curtains repeatedly | DV-2 | State toggles each tap; sound plays |
| TM-INT-05 | Pan the room by dragging the background | DV-2, DV-4 | Smooth; clamps at edges |
| TM-INT-06 | Carry an item across the whole room with one finger (edge auto-pan) | DV-2 | Reaches the far side without lifting |
| TM-INT-07 | Long-press (about 1 s, no movement) on the lamp; rest a palm on the screen | DV-3 | Lamp toggles on release; palm doesn't pan or drag |
| TM-CHR-01 | Pick up a character; drop it on the bed | DV-2 | Held pose while dragged; snaps to sit/lie |
| TM-CHR-02 | Drag the bed with a character on it | DV-2 | Character moves with the bed |
| TM-CHR-03 | Both character presets look correct at all poses | DV-3 | No gaps at joints; palette correct |
| TM-CLO-01 | Dress, swap and undress each slot on both characters | DV-3 | Layers correct; swapped piece falls nearby |
| TM-CON-01 | Fill the toy box to capacity, then try one more | DV-2 | Ninth rejected with wobble and sound |
| TM-CON-02 | Peek and drag items out | DV-2 | Items leave the tray and land in the room |
| TM-PER-01 | Arrange the room, force-stop the app, relaunch | DV-1, DV-3 | Identical arrangement, outfits and states |
| TM-PER-02 | Kill the app *during* a drag | DV-2 | Item restored to its pre-drag position |
| TM-PER-03 | Corrupt `world.json` via adb, relaunch | DV-5/DV-2 | Restores from `.bak` |
| TM-PER-04 | Install the previous release, build a world, install the new release APK over it (`adb install -r`) | DV-1, DV-3 | Installs without uninstalling; world, outfits and settings intact |
| TM-UI-03 | A child of about 4 tries the parent gate for 2 minutes | DV-3 | Child does not get in; no distress |
| TM-UI-01 | Child taps the parent-gate button briefly | DV-3 | Nothing opens |
| TM-UI-02 | Parent completes the gate; changes volume; relaunch | DV-3 | Setting persists |
| TM-SAF-01 | Inspect the merged manifest from the APK (`aapt dump permissions`) | build | No INTERNET or other network permission |
| TM-SAF-03 | `apksigner verify --print-certs` on the release APK | build | Certificate SHA-256 equals the fingerprint in RELEASING.md |
| TM-SAF-02 | Airplane mode on, full play session | DV-2 | Identical behaviour; no errors logged |
| TM-PRF-01 | 10 min of play in the slice room with the profiler | DV-1 | ≥ 58 fps avg, no frame over 50 ms after warm-up, `dumpsys meminfo` TOTAL PSS ≤ 200 MB |
| TM-PRF-02 | Cold start to interactive | DV-1 | < 5 s |
| TM-A11Y-01 | Play with no reading at all (observer notes any confusion) | DV-3 + child tester | No text needed; no dead ends |
| TM-MNK-01 | 30-min monkey test: `adb shell monkey -p com.xstaycurious.littleworlds.dev --pct-touch 70 --pct-syskeys 0 --pct-appswitch 0 --pct-anyevent 0 …` | DV-1 | No crash, ANR or save corruption |
| TM-SAF-04 | `unzip -l` on the release APK; `aapt dump badging \| grep native-code` | build | No `tests/`, `tools/` or `art-src/`; both `arm64-v8a` and `armeabi-v7a` present |

## Phase gates

- **Slice gate (T15):** CI green; all automated tests green; validator clean; TM-INT-01..07, TM-CHR-01..03, TM-CLO-01, TM-CON-01..02, TM-PER-01..03, TM-UI-01..03, TM-SAF-01..04, TM-PRF-01..02 and TM-MNK-01 pass on the listed devices.
- **Every release:** TM-PER-04 (from the second release on), TM-SAF-01, TM-SAF-03.
- **Phase 2 gate:** slice gate plus navigation checks (to be added with T17).

## Results (filled by T15)

| ID | Device | Date | Result | Notes |
|---|---|---|---|---|
