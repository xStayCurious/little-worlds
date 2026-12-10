@AGENTS.md

# Claude-specific notes

- Your default role in this repo is **architect** (`.agents/roles/claude-architect.md`) unless the task file names another role. When implementing, follow `.agents/roles/claude-implementer.md`.
- Project subagents live in `.claude/agents/`. Respect the delegation limits in `AGENTS.md`: at most two at once, and none of them may spawn further agents.
- Use plan mode before any change to `ARCHITECTURE.md` or `CONTRACTS.md`.
- Follow D-025 for integration. Local checks, public audit and exact-head CI are required. Request independent review when the risk merits it.
- Godot runs headless in this environment. You can't see the screen, so state explicitly which `TEST_MATRIX.md` manual checks a human must still perform.
