# T24 · Eye animation defect and rig appearance API

Provider: Claude subagent B. Branch `task/T24-eye-fix`, worktree `~/Projects/lw-wt/T24`. Owns the character files listed in `dev-0.0.4-decisions.md` section 10.

**Bug (critical, highest priority):** on the owner's Android device the eyes become excessively large during emotes and extend beyond the head. The earlier pivot-only fix (`0903208`) is insufficient. Reproduce through the real CharacterView and RoomView paths; check scale tracks and blending, repeated interruptions, ancestor transforms, expression texture sizes and pivots, landing squash, held poses and flipping. Prefer a robust fix: if needed replace scaling blinks with expression texture swaps. Add a regression that checks eye geometry against the head through whole transitions, not only pose endpoints. Render a sequence of the old problem. Do not claim Android verification.

**Also deliver:** the rig appearance API and `core:kid` template def from the shared contract (decisions section 9), with tests: two characters sharing a template keep independent looks; flipping, poses and animations still hold with a custom look.

**Status:** claimed.
