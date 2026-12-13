# Decisions

Lightweight ADRs. Append only. To change a decision, add a new entry that supersedes the old one. Use the template in `.agents/templates/decision.md`.

Status values: `Proposed` (awaiting review), `Reviewed` (historical: passed T00 review), `Accepted`, `Superseded by D-NNN`, `Open` (needs owner input).

| ID | Title | Status |
|---|---|---|
| D-001 | Pin Godot 4.7.2-stable, statically typed GDScript | Accepted |
| D-002 | Compatibility renderer | Accepted |
| D-003 | Landscape 1920×1080, canvas_items / expand | Accepted |
| D-004 | Content as typed Resources in explicit pack manifests | Accepted |
| D-005 | One entity model with a parent+slot relation | Accepted |
| D-006 | Model/view separation; commands are the only mutation path | Accepted |
| D-007 | Versioned JSON saves, atomic write, orphan preservation | Accepted |
| D-008 | In-house headless test runner | Accepted |
| D-009 | Vector (SVG) art sources and procedurally synthesized SFX | Accepted |
| D-010 | Zero network, zero third-party SDKs | Accepted |
| D-011 | One drag per finger (multi-touch) | Accepted |
| D-012 | Geometric "gravity" to surfaces, no physics engine | Proposed |
| D-013 | Agent workflow: review gate, ownership, delegation limits | Accepted (merge policy updated by D-025) |
| D-014 | Repository visibility: public | Accepted |
| D-015 | No CI until slice; `tools/check.sh` is the gate | Superseded by D-022 |
| D-016 | App identity; supported API 26+, APK declares minSdk 24 (amended) | Accepted |
| D-017 | Distribution: sideloaded APKs on GitHub Releases; no monetization | Accepted |
| D-018 | Android release signing: one permanent key; separate dev package | Accepted |
| D-019 | Reproducible user-local toolchain with checksum verification | Accepted |
| D-020 | Same-provider review while Codex was unavailable | Superseded by D-025 |
| D-021 | Drags never touch the model | Accepted |
| D-022 | CI from T01 | Accepted |
| D-023 | Parent gate requires adult skills; reset never deletes | Accepted |
| D-024 | Seeded entities carry `seed_room` | Accepted |
| D-025 | Check-driven integration and optional review | Accepted |

---
| D-026 | Sandbox roadmap and deferred Adventure | Accepted |
| D-027 | Room-keyed navigation and compatible dev updates | Accepted |
| D-028 | Segmented rooms and layout migration | Accepted |
| D-029 | A Living World interaction depth | Accepted |


### D-001: Pin Godot 4.7.2-stable, statically typed GDScript
- **Status:** Accepted 2026-12-09 by the owner. Availability was verified on the official `godotengine/godot` GitHub release `4.7.2-stable` (published 2026-08-18, not a prerelease; build `4.7.2.stable.official.ed1daf0bf`).
- **Context:** The engine must be reproducible across agents and machines. 4.7.2 is the latest stable maintenance release as of 2026-12 (4.8 is in beta).
- **Decision:** Use 4.7.2-stable exactly, with matching export templates. Upgrade only in a dedicated task after a 4.x.y maintenance release, re-running the full test matrix. `untyped_declaration` is treated as an error.
- **Consequences:** `tools/check.sh` refuses other versions. Contributors install the official binary rather than a rolling distro package.

### D-002: Compatibility renderer
- **Context:** The game is 2D, and low-end Android GPUs are the primary target.
- **Decision:** Use `rendering/renderer/rendering_method = "gl_compatibility"` on every platform.
- **Consequences:** No Forward+ features, and none are needed. The palette-swap shader must stay GLES3-compatible.

### D-003: Landscape 1920×1080, canvas_items / expand
- **Decision:** 1920×1080 base, `canvas_items` stretch, `expand` aspect, `sensor_landscape`. The interactive safe area is the 1920×1080 rectangle. Rooms can be wider and pan horizontally.
- **Consequences:** Art is authored at base resolution (SVG scales cleanly). It's tested at 4:3, 16:10, 16:9 and 20:9.

### D-004: Content as typed Resources in explicit pack manifests
- **Context:** Data-driven content is needed, with editor support and type safety. Runtime directory scanning is fragile in Android exports.
- **Decision:** Use `.tres` Resources with `class_name` scripts. `content/index.tres` lists packs; a pack's manifest lists **`DefSet` files** (one per owning task), each with per-kind typed arrays. No untyped nested dictionaries. Defs share an `EntityDef` base (characters and items). IDs are namespaced `pack:name`; packs add but never override. T00 amendments: a Godot-serialized array is one line and can't be merged by two tasks; a wrongly-typed element silently empties a typed array, so loading runs under an error-capturing Logger.
- **Alternatives:** JSON content (no editor tooling, manual typing), or directory scanning (export remap issues).
- **Consequences:** The validator must detect unlisted defs. User-installed or modded packs aren't supported (and aren't a goal).

### D-005: One entity model with a parent+slot relation
- **Decision:** Furniture, toys, clothing and characters are all `EntityState`. Containment, wearing, holding, sitting **and resting on a surface** (`&"surface"`, added at T00 so a teddy on the bed travels with it) are all `(parent_uid, slot)`. There are no separate inventory or equipment stores. Characters can't be put in containers. Seeds are per `seed_id`, not per room.
- **Consequences:** One serializer, one set of invariants, and "carry the bed with the kid on it" for free. Invariant checks live in one place (`WorldCommands`).

### D-006: Model/view separation; commands are the only mutation path
- **Decision:** `WorldState` is plain RefCounted data. `WorldCommands` validates, mutates and emits `WorldEvent`. Views are rebuilt or refreshed from events.
- **Consequences:** World logic is fully unit-testable headlessly. Interaction code can't corrupt state.

### D-007: Versioned JSON saves, atomic write, orphan preservation
- **Decision:** Single-slot JSON at `user://saves/world.json`. Write: tmp, check results, re-parse the tmp, rename primary to `.bak`, rename tmp into place (renames not copies; GDScript has no fsync). Load order primary, `.bak`, `.tmp`; if none parse (or the schema is newer), **quarantine** files as `.corrupt-<unix>` before starting fresh. A repair pass after decode handles content drift. Integer schema with sequential migrations. Unknown defs are kept and hidden.
- **Alternatives:** Godot binary `ResourceSaver` (opaque, version-fragile) or `ConfigFile` (awkward for nested data).
- **Consequences:** Slightly larger files (irrelevant at this scale). Vector types are encoded as arrays.

### D-008: In-house headless test runner
- **Context:** Pure-logic and light scene tests are needed under `--headless`. GUT and gdUnit4 are good but add an addon to pin and update.
- **Decision:** `tests/run_tests.gd` plus `tests/test_case.gd`, discovering `tests/**/test_*.gd`. The T00 review verified the engine behaviours the runner must handle, now specified in CONTRACTS C9: `--import` first; load every script; a `Logger` makes any logged error fail the test (a runtime error otherwise silently passes, or hangs without `quit`); per-test timeout and `timeout 300` around Godot; exit code `min(failures,1)` (it wraps at 256); fixed-size `SubViewport` for input tests (the headless window is 64×64); no wall-clock dependence.
- **Revisit if:** we need mocking, parameterized tests, or the runner passes 300 lines.

### D-009: Vector (SVG) art sources and procedurally synthesized SFX
- **Decision:** Visual assets are authored as SVG (hand- or agent-written, or generated by scripts in `art-src/`) and imported by Godot. SFX are synthesized by `tools/gen_sfx.py` (Python standard library only) and committed as WAV or OGG. Third-party assets are allowed only under the licenses in `ASSET_LICENSES.md`.
- **Consequences:** The license trail is simple (mostly `Original-Project`), and agents can produce art as text. The visual style must suit flat vector shapes (see `ART_GUIDE.md`).

### D-010: Zero network, zero third-party SDKs (Accepted, a product non-negotiable)
- **Decision:** Remove the `INTERNET` permission from the Android export. No SDKs, analytics or crash reporting. The validator checks `export_presets.cfg` for forbidden permissions.

### D-011: One drag per finger (multi-touch)
- **Decision:** Track drags per touch index, capped at 5. A second finger on an already-dragged entity is ignored. Tap = release under the slop at any duration; slop 5 mm from DPI (min 24 px); first background touch pans, suppressed above 2 fingers; edge auto-pan; cancelled/backgrounded drags restore items. Drops resolve from the item's pivot to the visually topmost eligible target. All values are playtest-tunable in `touch_config.tres`.
- **Consequences:** Commands must tolerate interleaving. They're synchronous and single-threaded, so this is safe.

### D-012: Geometric "gravity" to surfaces, no physics engine
- **Decision:** On drop, an item tweens straight down to the highest surface segment under it, or else the floor. There are no rigid bodies.
- **Consequences:** Behaviour is deterministic, cheap and testable. There's no stacking-physics fun, which can be revisited later with a capability if playtests ask for it.

### D-013: Agent workflow (Accepted; merge policy updated by D-025)
- **Decision:** Keep exclusive file ownership and separate worktrees for concurrent implementation. An agent may delegate to at most two subagents at once. Subagents do not delegate further. D-025 defines merge checks and optional reviews.

### D-014: Repository visibility: public (Accepted 2026-12-09, owner decision)
- **Context:** The original brief said private. The owner chose to keep `xStayCurious/little-worlds` public.
- **Decision:** The repository and its full history are public.
- **Consequences:**
  - Nothing secret or personal is ever committed: no keystores, passwords, tokens, personal email addresses, absolute home paths, or machine-specific editor settings.
  - Commits use the owner's GitHub no-reply address (`107499201+xStayCurious@users.noreply.github.com`), set in the repo-local git config.
  - Before any push that adds new kinds of files, run the audit in `RELEASING.md` § Never and check `git log --format='%ae %ce'`.
  - Because the code is public, anyone can build it. Only the release key (D-018) makes an APK official.

### D-015: No CI until slice (Superseded by D-022)
- **Decision (superseded):** No GitHub Actions in Phase 0–1. Agents run `tools/check.sh` locally and paste the summary into the PR. Add a headless CI workflow in Phase 2 (task T16).

### D-016: App identity (Accepted 2026-12-09, owner decision)
- **Decision:** The display name is **Little Worlds**. The Android package ID is **`com.xstaycurious.littleworlds`**, permanent and never changed (changing it orphans every installed save). The minimum SDK is **API 26 (Android 8.0)**. **Amended at T00 (verified):** a non-Gradle export cannot set the min SDK. The 4.7.2 templates declare `minSdk 24` and `targetSdk 36`, so the APK declares **minSdk 24**; the game is **supported and tested on API 26+**. Enforcing 26 would require a Gradle build (full JDK, an `android/` template, Maven downloads at build time), which is rejected for offline reproducibility. Target SDK 36.
- **Consequences:** The dev build uses the distinct ID `com.xstaycurious.littleworlds.dev` (D-018). TEST_MATRIX DV-1 covers Android 8–10.

### D-017: Distribution and monetization (Accepted 2026-12-09, owner decision)
- **Decision:** Ship release-signed, sideloadable **APKs attached to GitHub Releases**. No app store for now. **No monetization** of any kind (no price, IAP, ads, donations prompt in the child UI, or subscriptions). **No network dependencies, accounts or analytics** (reaffirms D-010).
- **Consequences:** There's no in-app update mechanism (the app has no network). Updates are manual install-over. Release notes must warn never to uninstall first. APK only; no AAB is produced. Process: `RELEASING.md`.

### D-018: Android release signing (Accepted 2026-12-09)
- **Context:** Android preserves app data on update only with the same package ID, the same signing certificate and a higher versionCode. A key change or ID change forces uninstalling, which deletes the child's world.
- **Decision:**
  - **One permanent release key** (PKCS12, RSA-4096, 50-year validity, alias `littleworlds`), created once with `tools/make_release_keystore.sh` and stored outside the repo at `~/.local/share/little-worlds/signing/`. Two offline backups plus the password in a password manager.
  - Credentials are supplied only through Godot's `GODOT_ANDROID_KEYSTORE_RELEASE_{PATH,USER,PASSWORD}` environment variables, never in `export_presets.cfg`.
  - The `Android Dev` preset uses package `com.xstaycurious.littleworlds.dev` and the per-machine debug key, so it can never collide with or overwrite release installs.
  - `versionCode = MAJOR*10000 + MINOR*100 + PATCH`, strictly increasing.
  - Android auto-backup stays off (privacy).
  - The compromise plan is v3 key rotation with a lineage.
  - The certificate SHA-256 is published in `RELEASING.md` and in every release's notes.
- **Alternatives:** Play App Signing (requires the Play Store, which D-017 rules out). Per-machine or CI-held keys (risk of divergent keys; CI isn't in place yet, D-015). When CI arrives, it must use this same key via encrypted secrets, or releases must stay local.
- **Consequences:** Losing the key ends save-preserving updates for existing players. The backups are mandatory before v0.1.0. A new test, TM-PER-04 (upgrade over the previous release keeps the world), is part of every release.

### D-019: Reproducible user-local toolchain (Accepted 2026-12-09)
- **Decision:** `tools/setup_godot.sh` installs the official 4.7.2-stable editor and export templates into `~/.local/opt/godot/`, `~/.local/bin/` and `~/.local/share/godot/export_templates/`. It downloads only from the official GitHub release and verifies against its `SHA512-SUMS.txt`. `tools/verify_env.sh` checks the editor, templates, Java 17 and the Android SDK (and signing env vars with `--release`). See `DEVELOPMENT.md`.
- **Consequences:** No root and no distro Godot package. Upgrading the pin is a dedicated task touching the three scripts and `DEVELOPMENT.md`.

### D-020: Same-provider review while Codex was unavailable (historical, superseded by D-025)
- **Context:** D-013 required a different provider to review all work, and T00 required Codex. Codex is temporarily unavailable, which would deadlock every PR.
- **Decision:** Until Codex returns, review is done by **fresh-context Claude reviewer subagents** (`.claude/agents/reviewer.md`: `Read, Grep, Glob, Bash` only, no Edit or Write). A reviewer receives the diff, the task file and the docs, never the author's transcript, **re-runs `tools/check.sh` itself** and writes findings under `.agents/reviews/`. CI (D-022) is the independent mechanical gate. Architecture and contract changes, and every phase gate, additionally need **owner approval**. PRs record `Reviewer: Claude (fresh context)`. Codex roles and templates stay in place; **T00b** is a standing task to re-review the architecture with Codex when available, non-blocking.
- **Limits of same-provider review (recorded honestly):** reviewers share the author's model family, training biases and blind spots, so they tend to agree on the same wrong assumptions and may under-challenge shared framing. They were also briefed by the author. Mitigations: fresh contexts with no cross-visibility, instructions to challenge, requiring **empirical verification** (reviewers ran Godot experiments and the coordinator re-verified key claims), CI, and owner approval. Treat a same-provider "approve" as weaker evidence than a cross-provider one.
- **Consequences:** Delegation limits unchanged: at most 2 concurrent subagents, no recursion. Implementers and their reviewers never share a context.

### D-021: Drags never touch the model (Accepted 2026-12-09, owner approved PR #1)
- **Context:** Both T00 auditors found that mid-drag model writes (flagged `transient`) get persisted by any save triggered by another finger, a debounce, or a pause, contradicting "never save mid-drag" and TM-PER-02.
- **Decision:** `DragController` holds per-finger drag state and moves only the view (in a `DragLayer`). One command is issued at drop. `WorldEvent.transient` is removed. The "held" pose reads `DragController.is_dragging`.
- **Consequences:** Saves at any time are consistent by construction. Cancelled drags need no model rollback.

### D-022: CI from T01 (Accepted 2026-12-09, owner approved PR #1)
- **Context:** CI is free for a public repo, and with Codex absent it is the only independent gate that doesn't run in the agent's own environment (`.godot/` cache and path assumptions hide real failures).
- **Decision:** T01 adds `.github/workflows/check.yml` on GitHub-hosted runners with no secrets or paid services: checkout with full history, pinned Godot via `tools/setup_godot.sh` (editor only, SHA-512 pinned in the script), `tools/audit_public.sh`, `tools/check.sh`. Actions are pinned by commit SHA. A `main`-only job builds the `Android Dev` debug APK and mechanizes TM-SAF-01. Release signing never runs in CI (D-018).
- **Consequences:** Supersedes D-015. CI must pass against the exact PR head before merge.

### D-023: Parent gate requires adult skills; reset never deletes (Accepted 2026-12-09, owner approved PR #1)
- **Context:** A shape-matching challenge is a toddler skill and a resting palm satisfies a 2 s hold. "Delete the save" contradicts "no wrong answers; everything is reversible".
- **Decision:** One touch held 2 s with no other touches, then arithmetic with the numbers spelled as words and three numeric choices, re-randomized each time (text is permitted behind the gate). "Reset world" renames the save to `world.reset.json` (one generation of undo). New check TM-UI-03: a child of 4 tries the gate for 2 minutes and must fail.

### D-024: Seeded entities carry `seed_room` (Accepted 2026-12-09, architect, T04 review)
- **Decision:** `EntityState.seed_room` (save key `seed_room`) is set with `seed_id` when a seed spawns; seeds are matched on `(seed_room, seed_id)` only, so `reset_room` touches exactly its own room's seeded entities and never an other room's seed that was carried in. Replaces the `(seed_id, def_id)` heuristic.


### D-025: Check-driven integration and optional review (Accepted 2026-12-09, owner decision)

- **Decision:** Implementers may merge their own PR after the local gate, public audit, and exact-head CI pass. Seek independent review for particularly complex or high-risk changes. Use mutation testing when it materially validates critical behavior.
- **Rationale:** Little Worlds is a personal offline game. Small changes, specific regressions and concise handoffs help get playable features to the owner sooner.
- **Boundaries:** Keep ownership and worktree isolation, child privacy, offline operation and recovery of existing saves. Additional gates require a concrete risk they address. This supersedes D-020 and updates D-013.


### D-026: Sandbox roadmap and deferred Adventure (owner decision)

Depth, multiple locations, dress-up and dog-first pets set the Sandbox direction in PRODUCT.md. Navigation is the active milestone. The prior single-room slice and numeric rollout order no longer set delivery priorities. Adventure is entirely deferred.

### D-027: Room-keyed navigation and compatible dev updates

Use RoomDef IDs as destination keys and RoomExit for direct connections. Keep navigation data independent of saves. Travel activates a room through WorldCommands and leaves entities in their rooms. Add new seeds through existing room/seed keys. Shared core registration can grow under the integration task's ownership. Reuse the existing local Android Dev signer for install-over updates, and advance only the Dev version code.

### D-028: Segmented 7680 px rooms and schema 2 layout migration (T26, owner decision)

- **Decision:** Rooms are 7680×1440, drawn from `RoomDef.background_panels` (`RoomPanel` = texture + rect, back to front, must cover the room; the single `background` stays optional). `SaveCodec.SCHEMA` is 2; `_migrate_1_to_2` re-lays out saved entities as described in CONTRACTS C4 "Schema 2" and a copy of the loaded v1 file is kept as `world.pre-migration-s1.json`. C10 exits and arrivals changed (see CONTRACTS C10).
- **Consequences:** A new seed id (`craft_table`) appears in existing saves through the normal seeding rule. The v0.0.3 default positions live in `RoomLayoutTables.OLD` and must never change.


### D-029 · Dev 0.0.5 deepens interactions in the existing rooms

Accepted by the owner on 2026-12-12. Preserve the approved room layouts and add the C13 interactions. Use existing world props and seeding with schema 2. Effects run on views. Codex integrates the runtime and Claude owns artwork and visual effects.
