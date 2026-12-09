# T02 + T03: Content schema, registry and core pack scaffold

| Field | Value |
|---|---|
| Status | in-review |
| Role / provider | implementer / Claude |
| Branch | task/T02-T03-content |
| Depends | T01 (done in the integration branch: yes) |
| Reviewer (different provider) | Claude (fresh context, D-020) |

## Goal
T02: every C2 class with `validate()`. T03: `ContentRegistry`, the `Content` autoload, the core pack scaffold (five DefSets) and placeholder content. Delivered as one PR (deviation from one task per PR, requested by the architect).

## Owns (exclusive write)
- `scripts/content/*.gd`, `tests/unit/test_content_defs.gd`
- `scripts/content/content_registry.gd`, `autoload/content.gd`, `content/index.tres`, `content/core/pack.tres`, `content/core/sets/*.tres`, `assets/core/_placeholder/*.svg`, `tests/unit/test_content_registry.gd`
- Added: `tests/helpers/load_logger.gd`, `tests/helpers/content_fixtures.gd`

## Shared append-only files touched
- [x] PROGRESS.md  - [x] HANDOFF.md  - [ ] FEATURES.md (status)  - [x] ASSET_LICENSES.md (rows)  - [ ] content/core/pack.tres (defs)

## Interfaces
- **Provides:** CONTRACTS.md §C2
- **Consumes:** CONTRACTS.md §C1, §C9
- **Contract changes needed:** none

## Acceptance criteria
- [x] Valid and invalid instances of every class asserted; `.tres` round-trip keeps typed arrays and dictionaries.
- [x] Registry loads index, packs and sets; duplicates, bad prefixes, invalid defs and dangling references reported; valid defs still served; built from fixtures without autoloads.
- [x] Placeholder defs exist and the shipped index validates clean.

## Tests
- `tests/unit/test_content_defs.gd`, `tests/unit/test_content_registry.gd`.

## Notes / findings
No subagents used. Wrong-kind elements cannot be tested at engine level without logging an error that fails the run, so they are covered by text-level element counting (C2: "compares element counts"); the engine behaviour was confirmed once by hand.

## Completion
- `tools/check.sh`: `41 passed, 0 failed`, `check OK`.
