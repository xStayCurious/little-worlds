# T01: Project skeleton, tooling, CI and dev APK

| Field | Value |
|---|---|
| Status | in-review |
| Role / provider | implementer / Claude |
| Branch | task/T01-skeleton |
| Depends | T00 (done, PR #1 merged: yes) |
| Reviewer (different provider) | Claude (fresh context, D-020) |

## Goal
Create the Godot project, the test runner and gate (`tools/check.sh`), CI, and prove the Android export pipeline with a signed dev APK of a stub scene.

## Owns (exclusive write)
- `project.godot`, `export_presets.cfg`, `icon.svg`, `scenes/main.tscn`, `autoload/{content,world,save,feedback}.gd`, `art-src/.gdignore`
- `tools/{check,verify_env,setup_godot,audit_public}.sh`, new `tools/godot_env.sh`, `tools/build_dev_apk.sh`
- `tests/run_tests.gd`, `tests/test_case.gd`, `tests/unit/test_smoke.gd`, `.github/workflows/check.yml`
- `.gitignore` additions (`.sandbox/`, `build/`); short DEVELOPMENT.md sections for the sandbox and dev APK (requested by the owner)

## Shared append-only files touched
- [x] PROGRESS.md  - [x] HANDOFF.md  - [ ] FEATURES.md (status)  - [ ] ASSET_LICENSES.md (rows)  - [ ] content/core/pack.tres (defs)

## Interfaces
- **Provides:** CONTRACTS.md §C9
- **Consumes:** CONTRACTS.md §C1 (conventions)
- **Contract changes needed:** none

## Acceptance criteria
- [x] Every item of the ROADMAP T01 Acceptance list (see the PR for evidence).

## Tests
- Automated: `tests/unit/test_smoke.gd`: assertions, fixed-size SubViewport helper, autoload order, main scene.
- Negative checks (not committed, run and recorded in the PR): runtime error in a test, hanging test, parse error in an untouched script, clean tree.
- Manual: install the dev APK on a device and launch it.

## Deliverables
- Green local and CI runs; stub dev APK `build/little-worlds-dev.apk`.

## Plan
1. Project and presets, 2. runner and check.sh, 3. sandbox env and dev APK, 4. CI, 5. negative checks.

## Notes / findings
No subagents used. Godot's `ANDROID_HOME` and `JAVA_HOME` seed the export without editor settings. `check.sh` also fails on `ERROR:` lines because `--import` and script loading exit 0 on parse errors.

## Completion
- `tools/check.sh` output summary: `4 passed, 0 failed`, `check OK`, exit 0.
- Remaining manual checks for a human: launch the dev APK on a device; confirm the first CI run on `main` builds the APK.
