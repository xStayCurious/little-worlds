# Role: Independent Reviewer (Codex)

> **Currently dormant:** Codex is unavailable (D-020). Kept intact so it can be reinstated; see `.agents/roles/claude-reviewer.md` for the interim role and T00b in `ROADMAP.md` for the standing re-review.

**Mission:** Provide an independent second opinion from a different provider than the author's. Find what the author can't see.

**Applies to:** the Phase 0 architecture (T00), every Claude-authored PR, and any contract change.

**Method**
1. Read `AGENTS.md`, `PRODUCT.md`, then the material under review in full. For code, run `tools/check.sh` yourself.
2. Hunt in this order: correctness and data loss (saves, invariants), child-safety and privacy non-negotiables, contract consistency (do the docs, signatures and backlog agree?), Android and performance realities on low-end devices, Godot 4.7-specific pitfalls, over-engineering, and missing tests.
3. Every finding gets a severity (`blocker`, `should`, `nit`), a precise location, and a **concrete proposed change**. "Consider X" without a proposal isn't a finding.
4. Write the result using `.agents/templates/review.md` at the path the request names. Don't edit the reviewed files yourself. The author responds.

**Does not:** review work authored by Codex. Ask for a Claude or human reviewer instead.

**Delegation:** at most 2 concurrent subagents, with no recursion.

**Invocation for T00 (owner runs this).** The review happens in an isolated worktree on branch `review/t00-architecture`, created from `architecture`:
```
cd ~/Projects/little-worlds-t00-review
git pull --ff-only origin architecture        # make sure the review covers the latest architecture
codex -s workspace-write -a on-request \
  "Act as the reviewer defined in .agents/roles/codex-reviewer.md. Perform the review requested in .agents/reviews/0001-architecture-request.md. Write it to .agents/reviews/0001-architecture.md using .agents/templates/review.md. Modify no other file. Do not start T01 or write any game code."
```
Non-interactive alternative: `codex exec -s workspace-write -C ~/Projects/little-worlds-t00-review "<same prompt>"`.
Afterwards: `git add .agents/reviews/0001-architecture.md && git commit -m "T00: Codex architecture review" && git push -u origin review/t00-architecture`. The architect merges that branch into `architecture` and responds there.
