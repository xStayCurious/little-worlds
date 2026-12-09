# Review: T00 Phase 0 architecture · reviewer Claude (two fresh subagents) · 2026-12-09

**Author provider:** Claude. **Reviewer provider: Claude, not Codex.** Codex was unavailable; see D-020.
**Scope reviewed:** commit `980e95d` (PRODUCT, ARCHITECTURE, CONTRACTS, DECISIONS, ROADMAP, TEST_MATRIX, ART_GUIDE, AGENTS, RELEASING, DEVELOPMENT, tools/*.sh, roles and templates).
**`tools/check.sh` re-run:** n/a (docs only; it doesn't exist yet). Auditors ran `verify_env`/Godot experiments themselves.

## Method and limits of same-provider review

- Two read-only `Plan`-type subagents (no Edit/Write tools; no Agent tool, so no recursion), started in parallel with fresh contexts: **Technical Architecture Auditor** and **Quality and Development Auditor**. Each read the docs and `0001-architecture-request.md`, was told to challenge rather than defend, and neither saw the other's work.
- Both ran **empirical experiments** against the installed Godot 4.7.2 and its Android templates in separate scratch directories, tagging each finding VERIFIED / SOURCE / JUDGEMENT. The coordinator re-verified the min-SDK claim (template `config.gradle`: `minSdk 24`, `targetSdk 36`) and the runner failure mode (a runtime error aborted `_init` before `quit()`, and the process **hung** until killed).
- **Limitations, stated plainly:**
  1. Reviewers share the author's model family, so correlated blind spots are likely; they may agree with the same wrong assumption. Findings are strong where verified experimentally and weaker where JUDGEMENT.
  2. They were briefed by the author. The request lists the author's own doubts, which steers attention.
  3. Visual/art quality, real-device feel and child usability can't be judged by agents. Those stay manual (TEST_MATRIX).
  4. A Codex re-review (T00b) is queued and non-blocking. Treat this approval as weaker than a cross-provider one. Backstops: CI from T01, fresh per-task reviewers, owner approval of PR #1.
- Side effects: both auditors ran Godot with default config dirs for a few early runs, which created throwaway `~/.local/share/godot/app_userdata/{p1,AuditTech,[unnamed project]}` (logs and probe files) and touched `~/.config/godot/editor_settings-4.7.tres` (Android keys unchanged) and the Godot doc cache. No repository file was changed by either auditor.

## Consolidated findings

Severity validated by the coordinator. "Src": T = Technical auditor, Q = Quality auditor; ✓ = both found it independently. **All blockers and majors are resolved** in contract version 0.2; the resolution points to where.

### Blockers

| # | Src | Finding | Evidence | Resolution |
|---|---|---|---|---|
| B1 | Q | The review gate deadlocks without Codex: rules demand a different provider; no Claude reviewer exists; the existing agents have write tools. | S | **D-020**; `.claude/agents/reviewer.md` (read-only), `claude-reviewer` role, AGENTS review gate, T00b. |
| B2 | ✓ | "Min SDK 26" is impossible without Gradle: export errors; template declares minSdk 24 / targetSdk 36. | VERIFIED (both; coordinator re-checked) | **D-016 amended**: APK minSdk 24, supported/tested 26+, no Gradle; target 36; ARCH §6; T01 acceptance. |
| B3 | ✓ | Drag previews written into the model (`transient`) get persisted by any other save trigger under multi-touch, breaking "never save mid-drag" and TM-PER-02. | S/J | **D-021**: drags are view-only, one command at drop, `transient` removed; C3, C5, ARCH §1/§4.3. |
| B4 | T | Resting on a surface isn't a parent relation: moving the bed strands the teddy; cross-room carry has the same hole. | J (follows from C3/C5 text) | New slot `&"surface"`; C1–C3, ARCH §4.2, D-005; T04 invariant + tests. |
| B5 | Q | Several tasks append to one `pack.tres`; Godot writes the array on one line with random ext-resource IDs, so concurrent appends are unmergeable. | VERIFIED | **`DefSet` per owning task**; `pack.tres` written once by T03; C2, ARCH §4.1, AGENTS, ROADMAP. |
| B6 | ✓ | Gate tooling can be false-green or hang: runtime errors in a test don't fail it (or leave `quit()` unreached and hang); `--import` exits 0 on parse errors; fresh checkouts lack the `class_name` cache; exit codes wrap at 256; autoloads unavailable in `_init`. | VERIFIED (both; hang re-verified by coordinator) | C9 rules 1–7, D-008 amended, T01 acceptance incl. negative checks. |
| B7 | Q | Parent gate fails PRODUCT's own non-negotiable: shape-matching is a toddler skill; a palm satisfies a 2 s hold; "Reset world" deletes a world, contradicting reversibility. | S/J | **D-023**; PRODUCT, ARCH §5, T14, TM-UI-03; save moved to `world.reset.json`. |

### Majors

| # | Src | Finding | Resolution |
|---|---|---|---|
| M1 | ✓ | Atomic write ignores no-fsync, uses copy for `.bak`, doesn't check write results, and a fresh-world fallback can destroy recoverable files. | C4 sequence, quarantine `.corrupt-<unix>`, load order, ARCH §4.9, D-007, T05 failing-writer tests. |
| M2 | T | Content drift breaks invariants after load; children of orphaned parents vanish; `next_uid` can collide. | `SaveCodec.repair`, C4, T05. |
| M3 | T | Per-room `seeded_rooms` blocks new content for existing players and makes `reset_room` lose visitors or duplicate characters. | Per-`seed_id` seeding, C1/C3, ARCH §4.2, T04. |
| M4 | T | `CharacterDef` lacks tags/material/pivot/hitbox/capabilities. | `EntityDef` base, C2. |
| M5 | T | Untyped nested dictionaries; mixed `Array[Resource]` hides type errors, and one bad typed element silently empties the array. | Typed sub-resources/dictionaries, per-kind arrays, Logger-checked loading, C2, ARCH §4.1, T02/T06. |
| M6 | T | One back/main/front texture per slot can't follow a cutout rig; position-keyed shared animations break across bodies. | `WearPiece` per rig part, joints in data, rotation/scale-only animations, one body shape in the slice (C2, C6, ARCH §4.4–4.5, ART_GUIDE). |
| M7 | T | Per-character shader materials break batching; VRAM compression harms greyscale ramps. | One shared palette material via `self_modulate`; lossless imports (ARCH §3/§4.4, ART_GUIDE). |
| M8 | T | `expand` shows void above/below on 16:10 and 4:3 (the primary tablets). | Backgrounds 2560×1440 with bleed; validator; T13 (ARCH §7, ART_GUIDE). |
| M9 | ✓ | Engine defaults harm children and builds: `quit_on_go_back=true`; no immersive mode; ETC2/ASTC import flag required; arm64-only excludes Android Go phones. | T01 acceptance, ARCH §3/§6, TM-MNK-01 flags. |
| M10 | T | Unspecified: characters in containers, nested peeks, z ordering, container order by `pos.x`. | C1/C3 invariants (`living`, sibling `z`), ARCH §4.2. |
| M11 | Q | Touch tuning wrong for ages 3–4: 250 ms tap cap makes long presses dead, 16 px slop too small, frame-rate dependent lerp; drop resolution ambiguous (finger vs pivot), type-priority beats visual stacking, no upward surface tolerance; pan with palms/5 fingers, no edge auto-pan; cancelled drags unspecified. | C5, ARCH §4.3, D-011, T08 table, TM-INT-06/07. |
| M12 | Q | Mouse emulation breaks UI-Control peek tray and double-handles input. | Node2D tray on shared controller; ignore mouse events (C5, ARCH §4.6, T12). |
| M13 | Q | Headless test windows are distorted (64×64 root), frames uncapped; synthetic touch does work. | SubViewport harness, injectable clock, direct `handle()` tests (C9 rule 7, T08). |
| M14 | Q | Tests, tools and art-src ship in the APK; credits can't read a `.md` at runtime. | `exclude_filter`, `.gdignore`, generated `credits.tres`, TM-SAF-04, T14. |
| M15 | Q | `verify_env.sh` reports OK with no Java path; JRE is enough but default Java is 8; `check.sh` would fail on test-only machines and CI. | Rewritten with `--core/--android/--release`, exact version, Java from `JAVA_HOME`/Godot setting; DEVELOPMENT. **Done now.** |
| M16 | Q | `setup_godot.sh` trusts a sums file from the same release. | SHA-512 values pinned in the script. **Done now.** |
| M17 | Q | `audit_public.sh` false negatives: Godot's own key names, other OS paths, webmail-only emails, `.idsig`, errors swallowed, no CI. | Patterns, generic email with allowlist, failure detection, batching; test with planted leaks. **Done now**; CI in D-022. |
| M18 | ✓ | DAG gaps: nothing runnable or device-testable until T15; hidden edges (T07 needs T10 for CharacterView; T09 needs T07/T08; T12 and T11 need hooks); `.uid`/`.import` sidecars and `project.godot` unowned. | T01 produces a dev APK; **T08b walking skeleton**; `EntityFactory.register`, tap-handler registry, outfit-layerer stub handover; sidecar and `project.godot` rules (ROADMAP). |
| M19 | ✓ | D-015 defers CI, the only gate not tied to the agent's environment. | **D-022**: CI in T01. |
| M20 | T | `WorldCommands` coupled to the `Content` autoload; displaced-item placement needs geometry; drop targets must exclude held items. | `ContentRegistry` injected; pure `RoomGeometry`; `excluded` parameter (C2, C3, C5). |

### Minor (resolved or recorded)

JSON number/typed-array pitfalls (C1 codec rule); T19's migration motive was wrong (now a Phase-2 outline); texture loading grows with packs (noted, TM-PRF-02, T20); split-screen aspects (T21); TEST_MATRIX feasibility for a solo developer (DV-4 may be an AVD, PSS measurement defined); subagent wording in AGENTS; password visible in `apksigner` process args (RELEASING note); over-built items trimmed (pack `version`, saved `packs` map, def-level cue overrides, long-press, alias resolution deferred).

## Coordinator's validation notes

- **Accepted as written:** B2, B3, B5, B6 (reproduced or independently re-checked), and all items the auditors VERIFIED in Godot.
- **Adjusted:** per-body-shape clothing variants (T) deferred in favour of one body shape in the slice; the Q auditor's `T07b` became **T08b** and the factory/tap registries were added rather than reordering T07/T10; the `.mono`/custom-build check became an exact build-string match.
- **Not adopted:** Gradle build (rejected for offline reproducibility); SHA-pinned CI action examples are specified, but the workflow itself is T01's deliverable.
- **Unverified by anyone:** palette shader behaviour on Mali, SVG (ThorVG) fidelity for complex characters, and Android-specific `rename` semantics (Linux verified). T10's spike on a device covers the first two; T05's tests plus TM-PER-03 cover the third.

## Checklist
- [x] Only documentation/tooling changed on the architecture branch
- [x] Contracts self-consistent after revision (coordinator re-read C1–C9 against ARCH and ROADMAP)
- [x] Acceptance criteria testable as written (see T01, T04, T08 tests)
- [x] No network, SDK, analytics, IAP, external links or text-required play
- [x] Public-repo audit clean; environment verification run

## Verdict
**approve-with-changes.** All blockers and majors are resolved in the revised documents. **Remaining gate:** owner approval of PR #1, then T01. T00b (Codex) remains open and non-blocking.

## Author response
| # | Response | Commit |
|---|---|---|
| B1–B7, M1–M20 | Accepted; resolved as listed above | see PR #1 |
