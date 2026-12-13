# Product: Little Worlds

Little Worlds is an offline, Android-first digital dollhouse for ages 3–10. Children can explore, dress characters, play with objects and return to worlds they recognise. Keep the existing visual aesthetic, make play wordless and forgiving, and develop each feature deeply before adding breadth.

## Modes

- **Sandbox** gives free access to all available locations, characters, clothing, pets, objects, activities and future minigames. Play has no unlock requirements. Rooms keep their object positions, contents and state indefinitely across travel and app restarts.
- **Adventure** is deferred in full. It may eventually link simple activities to unlocks. Its progression, rewards, economy, quests, interface and architecture are outside the current plan.

## Approved Sandbox scope

- An expandable illustrated world map with themed regions, plus direct navigation between interconnected rooms. Desired locations are bedroom, garden, bakery, aquarium and fantasy forest.
- Five editable character slots initially, with child and adult ages, body shape and facial features. (Dev 0.0.4 starts with a floating tray, random creation and editing of skin, eyes, hair colour and hairstyle only; see `.agents/tasks/dev-0.0.4-decisions.md`.) Players can edit any character at any time and summon any character to the current room through a global tray.
- A dedicated, character-centered dress-up interface with unlimited copies of every available clothing design.
- A full pet creator and separate pet tray. Develop dogs deeply before adding species. Include feeding, sleeping and grooming, with visible hunger and cleanliness indicators. Needs never cause harm or punitive consequences.
- Simple stacking and bouncing. Basic interactions needed for the features above stay in scope.

## Priorities

| Priority | Areas |
|---|---|
| High | Dress-up, multiple locations, pets |
| Medium | Character creator, cooking and food, creative activities, world building |
| Low | Advanced character interaction, furniture customization, complex object interactions, family creation, day/night and weather, audio and haptics |

There is no separate Little Worlds Studio or content editor. The appearance-editor and dress-up layout, later age categories, pet transportation and specific location activities remain undecided.

## Play and room backlog

Deliver small, polished APKs. Keep improving the bedroom and garden, and favor interactions over decoration. Navigation is satisfactory. Objects should keep finger momentum when thrown, and suitable objects should support each other. Furniture should generally become movable. Characters should fall gently when released and eventually carry objects and pets. The future character tray opens management on tap and summons by drag. General object gravity is undecided.

- **Bedroom:** building blocks, stuffed animals, art supplies, musical toys, interactive wardrobe, decorative lights, toy train, pillows and blankets, opening drawers, books, toy cars and tracks.
- **Garden:** planting seeds, growing flowers, watering plants, harvesting vegetables, sandbox play area, butterflies, bird feeders, garden decorations, picnic food, pond and fish.

Dev 0.0.5 deepens play in the existing bedroom and garden. Children can pick and replenish individual apples, see what the wheelbarrow carries and tap to retrieve the latest item. The fountain, butterflies, duck and toy car respond with small visual effects. Keep the expanded rooms and their established style.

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

- Android 8.0+ (API 26+) phones and tablets, **landscape only** (sensor landscape). The APK declares minSdk 24 (template default, no Gradle build) and is supported from API 26. 64-bit and 32-bit ARM.
- Minimum target device: 2 GB RAM, Mali-G52-class GPU, 720p screen.
- Desktop (Linux/Windows/macOS) builds are for development only and are not shipped.
