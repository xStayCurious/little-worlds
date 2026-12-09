# Asset Licenses

Every file under `assets/` must have exactly one row in the registry below. `tools/validate_assets.gd` parses this table (contract C8) and fails the gate on missing, extra or invalid rows.

## Policy

Allowed `license` values:

| Value | Use | Obligation |
|---|---|---|
| `Original-Project` | Made for this project (by hand, by an agent, or by a generator script in this repo) | None. Record the generator and seed in notes. |
| `CC0-1.0` | Public-domain dedication | Record the source URL. |
| `CC-BY-4.0` | Attribution required | Record the author and source. It appears in the parent-gate credits. |
| `OFL-1.1` | Fonts only | Ship the license text alongside. |
| `MIT` | Code-like assets (shaders) only | Keep the notice. |

**Not allowed:** NC (non-commercial), ND, SA/copyleft art licenses, "free for personal use", unknown or unclear provenance, AI output from tools whose terms restrict commercial use, and anything derived from existing games, characters or franchises.

Godot engine itself is MIT-licensed. Its notice is shown in the credits (parent gate) as Godot requires.

## Registry

| path | license | author | source | notes |
|---|---|---|---|---|
