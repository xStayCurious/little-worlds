# AGENTS.md: how to work in this repo

This is the canonical guide for **every** contributor: Claude, Codex, or a human. Provider-specific notes are in `CLAUDE.md` and `.agents/roles/`.

## Read first, in order

1. `HANDOFF.md`: where things stand right now, and what's next.
2. `PRODUCT.md`: what we're building and the non-negotiables.
3. `ARCHITECTURE.md` and `CONTRACTS.md`: how it fits together, and the interfaces you must honour.
4. `ROADMAP.md`: the backlog. Find your task there.
5. `DECISIONS.md`: why things are the way they are. Don't relitigate an `Accepted` decision without new evidence.
6. `DEVELOPMENT.md` (toolchain setup and verification) and `RELEASING.md` (signing and distribution) when your task touches tooling or builds.

## Project facts

- Godot **4.7.2-stable** (pinned; `tools/check.sh` enforces it) and GDScript with static types.
- Android-first, landscape only, offline only. There is no network code, ever.
- App: **Little Worlds**, package `com.xstaycurious.littleworlds` (permanent), Android 8.0+ (API 26). Free, sideloaded APKs via GitHub Releases. No monetization.
- Toolchain check: `tools/verify_env.sh`. Install: `tools/setup_godot.sh` (see `DEVELOPMENT.md`).
- Gate: `tools/check.sh` must exit 0 before any PR is opened.

## Public repository rules (D-014)

This repository and its history are **public**.
- Never commit keystores, passwords, tokens, `.env`, `export_credentials.cfg`, editor settings, built APKs, absolute home paths, or personal email addresses.
- Commit with the GitHub no-reply identity configured in the repo-local git config. Don't override it.
- Run `tools/audit_public.sh` before every push. It must exit 0.
- Signing credentials come only from environment variables (`RELEASING.md`). Agents never create, move or read the release keystore, and never publish a GitHub Release, without explicit owner approval.

## Working a task

1. Pick the lowest-numbered `ready` task in `PROGRESS.md` whose dependencies are all `done`.
2. Copy `.agents/templates/task.md` to `.agents/tasks/T<NN>-<slug>.md`, fill it in from `ROADMAP.md`, and set the task to `in-progress` in `PROGRESS.md` with your role and provider.
3. Branch: `task/T<NN>-<slug>` from the current integration branch.
4. Touch **only** the files the task **Owns**, plus the shared append-only files below.
5. Write the tests listed in the task first, or alongside the code. Run `tools/check.sh`.
6. Update `PROGRESS.md`, add a `HANDOFF.md` entry (template: `.agents/templates/handoff.md`), and open a PR using `.github/pull_request_template.md`.
7. A different provider reviews the PR (`.agents/templates/review.md`). Authors never approve their own work.

### Shared append-only files

These may be edited by any task, **only by appending** within their designated section:
`PROGRESS.md` (log section), `HANDOFF.md` (entries), `ASSET_LICENSES.md` (registry rows), `content/core/pack.tres` (the `defs` array), `FEATURES.md` (status column only).
If a rebase conflicts in one of these, keep both sides.

### Contract changes

If your task needs something not in `CONTRACTS.md`, or needs to change it:
stop, write a `Proposed` entry in `DECISIONS.md` (template `.agents/templates/decision.md`), and mark the task `blocked` in `PROGRESS.md`. The architect resolves it. Don't work around a contract silently.

## Coding conventions

- Files and directories use `snake_case`. A `class_name` is `PascalCase`. Functions and variables are `snake_case`. Constants are `UPPER_SNAKE`. Signals are past tense (`drag_ended`).
- Indent with tabs, per the official GDScript style guide.
- Every variable, parameter and return value is typed. Use `StringName` (`&"x"`) for IDs and slots.
- Write no comments that narrate code. Comment only on *why*.
- Never call `AudioStreamPlayer` from gameplay code. Use `Feedback.play`.
- Never mutate `EntityState` outside `WorldCommands`.
- No new autoloads, addons or dependencies without a decision entry.
- Keep scripts under about 300 lines. Split by responsibility, not by speculation.

## Definition of done

- Every acceptance criterion in the task is met, and the listed tests exist and pass in `tools/check.sh`.
- The validator is clean, and there are no new editor warnings.
- Manual checks from `TEST_MATRIX.md` are recorded in the PR, where the task names them.
- `PROGRESS.md`, `HANDOFF.md` and `FEATURES.md` are updated, and `ASSET_LICENSES.md` too if assets changed.
- A reviewer from a different provider has approved.

## Child safety and assets (non-negotiable)

- Never add network permissions, SDKs, analytics, ads, IAP, external links or text-required play. See `PRODUCT.md`.
- Every file under `assets/` needs a row in `ASSET_LICENSES.md`. Allowed licenses are listed there. Never fetch assets from the web without recording source and license, and never use assets from existing commercial games or franchises.
- Art follows `ART_GUIDE.md`. When in doubt, generate an original asset.

## Delegation limits (all providers)

- An agent may run **at most two subagents at the same time**.
- Subagents **must not** delegate further. Recursive delegation is prohibited.
- Subagents get focused, read-mostly investigations or a single owned-file task. Their results are summarized by the parent into the task file.

## Review gate

- Architecture docs (`ARCHITECTURE.md`, `CONTRACTS.md`, `DECISIONS.md` Proposed entries) require an **independent review by Codex** before Phase 1 begins (task T00).
- After T00, every PR is reviewed by a provider other than the author's.

## Commands

```
tools/check.sh                                           # the gate
godot --headless --path . --script res://tests/run_tests.gd -- --filter world
godot --headless --path . --script res://tools/validate_assets.gd
godot --path .                                           # run in editor/desktop (mouse emulates touch)
```

## Commits

Use short imperative subjects (`Add container capacity check`). Reference the task: `T04: Enforce anchor occupancy`. One task per PR.
