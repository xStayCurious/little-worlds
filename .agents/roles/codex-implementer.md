# Role: Implementer (Codex)

Identical duties to `.agents/roles/claude-implementer.md`, with these provider-specific notes:

- Codex reads `AGENTS.md` automatically. It's the source of truth, and this file only adds to it.
- Run with `-s workspace-write`. Network access isn't needed for any task and should stay disabled. No task requires downloading anything except the pinned Godot binary, which the owner installs.
- Codex-authored PRs must be reviewed by Claude (`.agents/roles/claude-architect.md` for contract-touching changes) or a human, never by Codex.
- Delegation limits from `AGENTS.md` apply: at most 2 concurrent subagents, no recursion.
