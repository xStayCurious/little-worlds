# AGENTS.md: how to work in this repo

This is the canonical guide for **every** contributor: Claude, Codex, or a human. Provider-specific notes are in `CLAUDE.md` and `.agents/roles/`.

## Start a session

Read the current-state summary at the top of `HANDOFF.md`, then `PRODUCT.md`, the active milestone in `ROADMAP.md`, and the `PROGRESS.md` task board. Verify the actual Git branch, worktree, and PR state. Read only the relevant architecture, contracts, decisions and task records. Read the build and distribution guides for tooling or signing work.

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

1. Work within the owner-authorized milestone in `ROADMAP.md`. Select an available task that advances it. Task numbers are stable identifiers.
2. Record scope, provider, branch and ownership in the task record and set its board status before substantive implementation. Update the current handoff at milestones and before ending a session.
3. Branch from the current integration branch as `task/T<NN>-<slug>`. Concurrent implementers use separate worktrees.
4. Touch **only** the files the task **Owns**, plus the shared append-only files below.
5. Write the task’s regression tests alongside the code. Use mutation testing when it materially validates critical behavior. Otherwise it is optional.
6. Run `tools/check.sh` and `tools/audit_public.sh`. Record what shipped, results, and any remaining playtests or concrete issues in the PR and a short `HANDOFF.md` entry. Update `PROGRESS.md` and the relevant feature statuses.
7. Implementers may merge their own PR once both local checks and CI for the exact PR head pass. Ask for an independent review only when complexity or risk merits it, such as a save migration or data recovery change (D-025).

### Shared append-only files

These may be edited by any task, **only by appending** within their designated section:
`PROGRESS.md` (log section, and your own task's row only), `HANDOFF.md` (update the current summary, preserve useful history), `ASSET_LICENSES.md` (registry rows), `FEATURES.md` (status column only), and the registration block in `scripts/main.gd` (one line per registered kind or handler).
If a rebase conflicts in one of these, keep both sides. **Content is not shared:** each task owns its own `content/core/sets/<owner>.tres` DefSet; the current milestone owner sequences any shared pack registration changes. Ownership of `X` includes `X.uid` and `X.import`. `project.godot` and `export_presets.cfg` are owned by one task at a time and the section is named in the task's Owns.

### Contract changes

Document meaningful contract changes in `DECISIONS.md` and update `CONTRACTS.md` in the authorized task. Ask the owner about consequential changes outside the active milestone.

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
- Record any manual checks performed and flag any still pending. Device claims require an actual device run.
- `PROGRESS.md`, `HANDOFF.md` and `FEATURES.md` are updated, and `ASSET_LICENSES.md` too if assets changed.
- The public audit is clean and CI passed on the exact PR head.

## Child safety and assets (non-negotiable)

- Never add network permissions, SDKs, analytics, ads, IAP, external links or text-required play. See `PRODUCT.md`.
- Every file under `assets/` needs a row in `ASSET_LICENSES.md`. Allowed licenses are listed there. Never fetch assets from the web without recording source and license, and never use assets from existing commercial games or franchises.
- Art follows `ART_GUIDE.md`. When in doubt, generate an original asset.

## Delegation limits (all providers)

- An agent may run **at most two subagents at the same time**.
- Subagents **must not** delegate further. Recursive delegation is prohibited.
- A subagent may do a read-only investigation, or implement a whole task whose Owns set is disjoint from every other running subagent, in its own git worktree. Reviewers are always read-only. The parent summarizes results into the task file.

## Risk and delivery

Prefer small changes that make the game more enjoyable and playable. Keep documentation and handoffs short. Preserve offline operation, child privacy and recoverable saves. Optional reviews should focus on concrete risks. Add a gate only when it addresses a specific problem.

## Commands

```
tools/check.sh                                           # the gate
godot --headless --path . --script res://tests/run_tests.gd -- --filter world
godot --headless --path . --script res://tools/validate_assets.gd
godot --path .                                           # run in editor/desktop (mouse emulates touch)
```

## Commits

Use short imperative subjects (`Add container capacity check`). Reference the task: `T04: Enforce anchor occupancy`. One task per PR.
