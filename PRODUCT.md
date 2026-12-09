# Product: Little Worlds

## One line

A calm, open-ended digital dollhouse. Children pick up anything, put it anywhere, dress characters, and come back to find the world exactly as they left it.

## Audience

- **Players:** children ages 3–10. Many can't read yet. Motor control varies widely (ages 3–4 are imprecise and use several fingers at once).
- **Buyers/guardians:** parents who want a one-time-purchase or free app with no manipulation, ads or data collection.

## Pillars

1. **Everything is a toy.** If you can see it, you can touch it, and touching it does something.
2. **No wrong answers.** There are no goals, scores, timers, failure or loss. Mistakes are always reversible by dragging things back.
3. **The world remembers.** Every placement, outfit and state persists across sessions without a save button.
4. **Wordless.** Play never requires reading. Text appears only behind the parent gate.
5. **Grows forever.** New rooms, characters and items are added as data packs without rewriting systems.

## Non-negotiables (child safety and trust)

- No network access. The Android build declares **no** `INTERNET` permission.
- No ads, analytics, crash reporters, attribution SDKs, accounts, or third-party SDKs of any kind.
- No in-app purchases, subscriptions, loot mechanics, energy or timers, streaks, or notifications.
- No external links or social features in the child-facing UI.
- Settings, reset and credits sit behind a **parent gate**: a single 2 s hold with no other touches, then an adult-skill challenge (arithmetic with numbers in words; text is allowed behind the gate). "Reset world" never deletes: it moves the save aside for one generation of undo.
- A child must never be able to quit the app with the Android back gesture, and the app is full-screen (immersive).
- All assets are original or carry a license recorded in `ASSET_LICENSES.md`.
- No user-generated text, voice recording or camera use.

## Identity and distribution (owner decisions, 2026-12-09)

- Name **Little Worlds**. Android package `com.xstaycurious.littleworlds` (permanent).
- Distributed as free, release-signed, sideloadable APKs on the public GitHub repository's Releases page. There's no store listing for now. See `RELEASING.md`.
- **No monetization.** No accounts, analytics or network dependencies. The source repository is public.

## Platform targets

- Android 8.0+ (API 26+) phones and tablets, **landscape only** (sensor landscape). The APK declares minSdk 24 (template default, no Gradle build) and is supported and tested from API 26. 64-bit and 32-bit ARM.
- Minimum target device: 2 GB RAM, Mali-G52-class GPU, 720p screen.
- Desktop (Linux/Windows/macOS) builds are for development only and are not shipped.

## Vertical slice: "The Bedroom"

One interactive room that proves every core system end to end:

| Element | Proves |
|---|---|
| 2 characters (different body/skin/hair presets) | Character composition, poses, expressions, held animation |
| Bed with 2 sit/lie anchors | Anchors and pose changes |
| Lamp (on/off) and curtains (open/closed) | Object state, tap interactions, feedback |
| Toy box (container, capacity 8) | Containers: put in, peek, take out |
| Wardrobe (container) with 6 clothing pieces | Clothing and equipment across 3 slots |
| 6 loose toys (ball, teddy, book, blocks…) | Drag and drop, gravity onto surfaces, multi-touch |
| Shelf surface and floor | Surface resolution |
| Wider-than-screen room (pan) | Touch camera pan |
| Kill and relaunch the app | Persistence |

The slice is "done" when a 4-year-old tester can play for 10 minutes unaided without getting stuck, and the build meets the `TEST_MATRIX.md` slice gates.

## Explicitly out of scope (for now)

Multiplayer, cloud saves, user-created characters beyond preset mixing, story modes, mini-games, voice-over, localisation of play (play has no text to translate), and an in-game store.

## Success measures (local and qualitative only, with no telemetry)

- Playtest: children explore unprompted; there are zero dead ends or confusing taps.
- No crashes in a 30-minute monkey test on the minimum device.
- Cold start under 5 s on the minimum device; a steady 60 fps in the slice room.
