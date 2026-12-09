# Handoff

The newest entry goes at the **bottom**. Each entry follows `.agents/templates/handoff.md`. Keep entries short. Detail belongs in task files and PRs.

---

## 2026-12-09 · Claude (architect) · Phase 0 architecture draft

**State:** Architecture and harness docs drafted on branch `architecture`. No game code exists yet, by design.

**Done**
- Product definition, architecture, contracts (C1–C9), 15 decisions (D-001 to D-015), a dependency-ordered backlog (T00 to T15 detailed, Phase 2–3 outlined), feature list, test matrix, art guide, and license policy.
- Harness: `AGENTS.md` (canonical), `CLAUDE.md`, role definitions in `.agents/roles/`, templates in `.agents/templates/`, Claude Code subagents in `.claude/agents/`, and a PR template.

**Next (in order)**
1. **Owner:** resolve D-014. The GitHub repo is currently public, but the brief says private.
2. **Codex:** run T00 using `.agents/reviews/0001-architecture-request.md`, and write `.agents/reviews/0001-architecture.md`.
3. **Claude (architect):** respond to the review, update the docs, and flip accepted decisions to `Accepted`.
4. Then T01 (project skeleton) becomes `ready`.

**Open questions for the owner**
- D-014 repo visibility.
- Minimum Android API 26 (Android 8)? This is assumed in `PRODUCT.md`.
- Name and package ID (e.g. `com.<you>.littleworlds`) are needed by T01's export preset.

**Environment notes**
- Godot is **not installed** on the dev machine. Install the official 4.7.2-stable Linux binary and export templates. Point `GODOT=/path/to/Godot_v4.7.2-stable_linux.x86_64`, or put it on `PATH` as `godot`. Don't use a rolling distro package, because it won't match the pin.
- Android export (T15) needs JDK 17, the Android SDK (build-tools and platform for the chosen target API), and a debug keystore configured in Editor Settings. That's never committed.

**Risks**
- SVG import fidelity (ThorVG) for complex character art. T10 should spike one character early.
- Palette-swap shader on Mali GLES3 drivers. Verify on DV-1 during T10, not at T15.
- Agent-generated art quality and consistency. `ART_GUIDE.md` and the character template are the mitigation, and a human visual review should be part of T13 and T10 sign-off.
