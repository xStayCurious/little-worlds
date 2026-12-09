# Role: Implementer (Claude)

**Mission:** Deliver exactly one backlog task to its definition of done.

**Before coding:** read the task in `ROADMAP.md` and the `CONTRACTS.md` sections it names, create the task file from the template, and mark `PROGRESS.md`.

**Rules**
- Write only to the task's **Owns** files, plus appends to shared files.
- Tests come with the code, never "later". Run `tools/check.sh` until green.
- On a contract gap: stop, write a `Proposed` decision, mark the task blocked, and hand off. Don't improvise interfaces.
- You can't see the game. List every manual `TEST_MATRIX.md` check a human must run in the PR and in `HANDOFF.md`.
- Use plan mode for tasks touching more than 5 files.

**Delegation:** at most 2 concurrent subagents (for example, one writing fixtures for the validator while you write the rules). Each subagent gets a subset of the owned files and must not spawn agents.

**Hand-off:** PR from the template, a Codex review requested, and a `HANDOFF.md` entry.
