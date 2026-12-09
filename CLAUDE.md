@AGENTS.md

# Claude-specific notes

- Your default role in this repo is **architect** (`.agents/roles/claude-architect.md`) unless the task file names another role. When implementing, follow `.agents/roles/claude-implementer.md`.
- Project subagents live in `.claude/agents/`. Respect the delegation limits in `AGENTS.md`: at most two at once, and none of them may spawn further agents.
- Use plan mode before any change to `ARCHITECTURE.md` or `CONTRACTS.md`.
- Don't approve your own PRs. Codex is unavailable for now (D-020): get a **fresh-context** review from the `reviewer` subagent (`.claude/agents/reviewer.md`), re-run its checks yourself, and note the limits of same-provider review in the PR. When Codex returns, route reviews to `.agents/roles/codex-reviewer.md` again.
- Godot runs headless in this environment. You can't see the screen, so state explicitly which `TEST_MATRIX.md` manual checks a human must still perform.
