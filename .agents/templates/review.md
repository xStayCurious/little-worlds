# Review: <T<NN> or doc set> · reviewer <provider> · <date>

Author provider: <…>  (must differ from the reviewer's)
Scope reviewed: <commit range / files>
`tools/check.sh` re-run by reviewer: pass / fail / n/a (docs only)

## Findings

| # | Severity | File:line / section | Finding | Proposed change |
|---|---|---|---|---|
| 1 | blocker \| should \| nit | | | |

Severity: **blocker** means it must change before merge or phase start. **should** means change it, or record a reason not to. **nit** is optional.

## Checklist
- [ ] Only owned files changed (plus shared append-only files, appended only)
- [ ] Contracts honoured; no silent contract drift
- [ ] Acceptance criteria met; listed tests exist and are meaningful (not tautological)
- [ ] No network, SDK, analytics, IAP or external links; no text-required play
- [ ] New assets licensed and validator clean
- [ ] Static typing; no direct `EntityState` mutation outside `WorldCommands`; no direct audio calls
- [ ] PROGRESS / HANDOFF / FEATURES updated

## Verdict
approve | approve-with-changes | rework

## Author response (filled by author)
| # | Response | Commit |
|---|---|---|
