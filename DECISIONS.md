# Decisions

Lightweight ADRs. Append only. To change a decision, add a new entry that supersedes the old one. Use the template in `.agents/templates/decision.md`.

Status values: `Proposed` (awaiting review), `Accepted`, `Superseded by D-NNN`, `Open` (needs owner input).

| ID | Title | Status |
|---|---|---|
| D-001 | Pin Godot 4.7.2-stable, statically typed GDScript | Proposed |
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
| D-014 | Repository visibility | Open |
| D-015 | No CI until slice; `tools/check.sh` is the gate | Proposed |

---

### D-001: Pin Godot 4.7.2-stable, statically typed GDScript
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

### D-014: Repository visibility (Open)
- **Context:** The brief specifies a private GitHub repository. `xStayCurious/little-worlds` is currently **public**.
- **Needs:** The owner either makes it private, or accepts public and records why. Nothing should be pushed until this is resolved.

### D-015: No CI until slice; `tools/check.sh` is the gate
- **Decision:** No GitHub Actions in Phase 0–1. Agents run `tools/check.sh` locally and paste the summary into the PR. Add a headless CI workflow in Phase 2 (task T16).
