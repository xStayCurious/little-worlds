# T06: Asset validator

| Field | Value |
|---|---|
| Status | in-review |
| Role / provider | implementer / Claude |
| Branch | task/T06-validator |
| Depends | T03 (done: yes) |
| Reviewer (different provider) | Claude (fresh context, D-020) |

## Goal
Every rule in ARCHITECTURE 4.10 that is checkable today, as `tools/validate_assets.gd`, run by `tools/check.sh`; exit `min(n,1)`, under 10 s.

## Owns (exclusive write)
- `tools/validate_assets.gd`, `tools/validator/*.gd`, `tests/unit/test_validator.gd`, `tests/fixtures/validator/**`, `ASSET_LICENSES.md` (header only)

## Shared append-only files touched
- [x] PROGRESS.md  - [x] HANDOFF.md  - [ ] FEATURES.md (status)  - [ ] ASSET_LICENSES.md (rows)  - [ ] content/core/pack.tres (defs)

## Interfaces
- **Provides:** CONTRACTS C8, C9 validator.
- **Consumes:** C2 loading rules, `LoadLogger`, `ContentRegistry`.
- **Contract changes needed:** none

## Acceptance criteria
- [x] Rules: load capture and count check, registry errors, DefSet listing, referenced files exist, license table, texture limits and naming, pack folder, duplicate ids, SVG hygiene, hip-only position tracks, credits sync, export presets, background size.
- [x] One failing fixture per rule and a clean fixture; mutation-checked.
- [x] Validator clean on the real repo; `check.sh` exits 0.

## Tests
- `tests/unit/test_validator.gd` (22 tests, 19 fixture dirs; the dirty-SVG case is built at run time in user:// because committed SVG editor metadata fails tools/audit_public.sh).

## Notes / findings
- Fixtures under `tests/fixtures/validator/` are hidden from the editor by `.gdignore`; the real scan only reads `assets/`, `content/`, `art-src/` and the root files, never `tests/`.
