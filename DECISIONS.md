# Decisions

Lightweight ADRs. Append only. To change a decision, add a new entry that supersedes the old one. Use the template in `.agents/templates/decision.md`.

Status values: `Proposed` (awaiting review), `Accepted`, `Superseded by D-NNN`, `Open` (needs owner input).

| ID | Title | Status |
|---|---|---|
| D-001 | Pin Godot 4.7.2-stable, statically typed GDScript | Accepted |
| D-002 | Compatibility renderer | Proposed |
| D-003 | Landscape 1920×1080, canvas_items / expand | Proposed |
| D-004 | Content as typed Resources in explicit pack manifests | Proposed |
| D-005 | One entity model with a parent+slot relation | Proposed |
| D-006 | Model/view separation; commands are the only mutation path | Proposed |
| D-007 | Versioned JSON saves, atomic write, orphan preservation | Proposed |
| D-008 | In-house headless test runner | Proposed |
| D-009 | Vector (SVG) art sources and procedurally synthesized SFX | Proposed |
| D-010 | Zero network, zero third-party SDKs | Accepted |
| D-011 | One drag per finger (multi-touch) | Proposed |
| D-012 | Geometric "gravity" to surfaces, no physics engine | Proposed |
| D-013 | Agent workflow: review gate, ownership, delegation limits | Accepted |
| D-014 | Repository visibility: public | Accepted |
| D-015 | No CI until slice; `tools/check.sh` is the gate | Proposed |
| D-016 | App identity: "Little Worlds", `com.xstaycurious.littleworlds`, min API 26 | Accepted |
| D-017 | Distribution: sideloaded APKs on GitHub Releases; no monetization | Accepted |
| D-018 | Android release signing: one permanent key; separate dev package | Accepted |
| D-019 | Reproducible user-local toolchain with checksum verification | Accepted |

---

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
- **Decision:** Use `.tres` Resources with `class_name` scripts, listed explicitly in `PackManifest.defs`, with packs listed in `content/index.tres`. IDs are namespaced `pack:name`. Packs may add but never override another pack's IDs. Renames use aliases.
- **Alternatives:** JSON content (no editor tooling, manual typing), or directory scanning (export remap issues).
- **Consequences:** The validator must detect unlisted defs. User-installed or modded packs aren't supported (and aren't a goal).

### D-005: One entity model with a parent+slot relation
- **Decision:** Furniture, toys, clothing and characters are all `EntityState`. Containment, wearing, holding and sitting are all `(parent_uid, slot)`. There are no separate inventory or equipment stores.
- **Consequences:** One serializer, one set of invariants, and "carry the bed with the kid on it" for free. Invariant checks live in one place (`WorldCommands`).

### D-006: Model/view separation; commands are the only mutation path
- **Decision:** `WorldState` is plain RefCounted data. `WorldCommands` validates, mutates and emits `WorldEvent`. Views are rebuilt or refreshed from events.
- **Consequences:** World logic is fully unit-testable headlessly. Interaction code can't corrupt state.

### D-007: Versioned JSON saves, atomic write, orphan preservation
- **Decision:** Single-slot JSON at `user://saves/world.json`, with a tmp-write, `.bak` copy and rename. An integer schema with sequential migrations. Unknown defs are kept and hidden.
- **Alternatives:** Godot binary `ResourceSaver` (opaque, version-fragile) or `ConfigFile` (awkward for nested data).
- **Consequences:** Slightly larger files (irrelevant at this scale). Vector types are encoded as arrays.

### D-008: In-house headless test runner
- **Context:** Pure-logic and light scene tests are needed under `--headless`. GUT and gdUnit4 are good but add an addon to pin and update.
- **Decision:** `tests/run_tests.gd` (a SceneTree script, about 100 lines) plus a `tests/test_case.gd` base with assert helpers. It discovers `tests/**/test_*.gd` and runs `test_*` methods. Exit code is the failure count.
- **Revisit if:** we need mocking, parameterized tests, or the runner passes 300 lines.

### D-009: Vector (SVG) art sources and procedurally synthesized SFX
- **Decision:** Visual assets are authored as SVG (hand- or agent-written, or generated by scripts in `art-src/`) and imported by Godot. SFX are synthesized by `tools/gen_sfx.py` (Python standard library only) and committed as WAV or OGG. Third-party assets are allowed only under the licenses in `ASSET_LICENSES.md`.
- **Consequences:** The license trail is simple (mostly `Original-Project`), and agents can produce art as text. The visual style must suit flat vector shapes (see `ART_GUIDE.md`).

### D-010: Zero network, zero third-party SDKs (Accepted, a product non-negotiable)
- **Decision:** Remove the `INTERNET` permission from the Android export. No SDKs, analytics or crash reporting. The validator checks `export_presets.cfg` for forbidden permissions.

### D-011: One drag per finger (multi-touch)
- **Decision:** Track drags per touch index, capped at 5 simultaneous. A second finger on an already-dragged entity is ignored.
- **Consequences:** Commands must tolerate interleaving. They're synchronous and single-threaded, so this is safe.

### D-012: Geometric "gravity" to surfaces, no physics engine
- **Decision:** On drop, an item tweens straight down to the highest surface segment under it, or else the floor. There are no rigid bodies.
- **Consequences:** Behaviour is deterministic, cheap and testable. There's no stacking-physics fun, which can be revisited later with a capability if playtests ask for it.

### D-013: Agent workflow (Accepted)
- **Decision:** See `AGENTS.md`. Architecture changes need independent review by a different provider than the author. Each task declares owned files, and two concurrent tasks never own the same file. An agent may delegate to at most two subagents at once, and subagents may not delegate further.

### D-014: Repository visibility: public (Accepted 2026-12-09, owner decision)
- **Context:** The original brief said private. The owner chose to keep `xStayCurious/little-worlds` public.
- **Decision:** The repository and its full history are public.
- **Consequences:**
  - Nothing secret or personal is ever committed: no keystores, passwords, tokens, personal email addresses, absolute home paths, or machine-specific editor settings.
  - Commits use the owner's GitHub no-reply address (`107499201+xStayCurious@users.noreply.github.com`), set in the repo-local git config.
  - Before any push that adds new kinds of files, run the audit in `RELEASING.md` § Never and check `git log --format='%ae %ce'`.
  - Because the code is public, anyone can build it. Only the release key (D-018) makes an APK official.

### D-015: No CI until slice; `tools/check.sh` is the gate
- **Decision:** No GitHub Actions in Phase 0–1. Agents run `tools/check.sh` locally and paste the summary into the PR. Add a headless CI workflow in Phase 2 (task T16).

### D-016: App identity (Accepted 2026-12-09, owner decision)
- **Decision:** The display name is **Little Worlds**. The Android package ID is **`com.xstaycurious.littleworlds`**, permanent and never changed (changing it orphans every installed save). The minimum SDK is **API 26 (Android 8.0)**. The target SDK is the Godot 4.7.2 template default, which T01 confirms and records in `export_presets.cfg`.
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
