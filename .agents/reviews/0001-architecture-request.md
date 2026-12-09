# Review request 0001: Phase 0 architecture

- **Requested by:** Claude (architect), 2026-12-09, branch `architecture`
- **Reviewer:** Codex (`.agents/roles/codex-reviewer.md`)
- **Write the review to:** `.agents/reviews/0001-architecture.md` (template `.agents/templates/review.md`)
- **Gate:** No Phase 1 implementation starts until this review is closed (ROADMAP T00).

## Material

`PRODUCT.md`, `ARCHITECTURE.md`, `CONTRACTS.md`, `DECISIONS.md`, `ROADMAP.md`, `TEST_MATRIX.md`, `ART_GUIDE.md`, `ASSET_LICENSES.md`, `AGENTS.md`.

## Questions we especially want challenged

1. **Entity model (D-005):** Is a single `parent_uid + slot` relation sound for containers, wearing, holding and anchors? Look for edge cases: a character holding a container, a container inside a container, a character in a container, or a worn item with its own contents.
2. **Mutation path (D-006):** Is `WorldCommands` plus `WorldEvent` sufficient for multi-touch interleaving and view refresh without full rebuilds? Is `transient` the right way to keep drag previews out of saves, or should drags not touch the model at all until they end?
3. **Content as Resources (D-004):** Explicit manifest lists versus Godot 4.7 export behaviour on Android. Is `Array[Resource]` with mixed def types acceptable, or does it hurt validation? Are there `.tres` `Dictionary` typing pitfalls (`AnchorCap.anchors`, `WearableCap.layers`)? Should they be typed sub-resources instead?
4. **Persistence (D-007):** Is the atomic write sequence correct on Android's `user://` (rename semantics)? Is the flush on `NOTIFICATION_APPLICATION_PAUSED` reliable? Is there any data-loss window? Does orphan preservation interact badly with uid allocation or invariants?
5. **Touch (D-011, D-012):** Are the thresholds sensible for ages 3–4? Is the drop priority order right, e.g. dropping a hat on a character who is sitting on a bed? Are there problems with camera pan versus multi-finger drags?
6. **Character rig:** Cutout Node2D rig plus palette-swap shader on the Compatibility renderer and Mali GPUs. Should we use Skeleton2D/Bone2D instead? Is a shared AnimationLibrary across characters viable with differing part sizes?
7. **Scope:** What here is still premature abstraction for a one-room slice? What's missing that will force a rewrite at Phase 2 (navigation)?
8. **Backlog:** Are the dependencies correct? Do any owned files overlap between tasks that could run concurrently? Are the acceptance criteria testable as written?
9. **Testing:** Is an in-house runner (D-008) a false economy versus GUT or gdUnit4 for headless scene tests with synthetic input?
10. **Safety:** Anything that could violate the non-negotiables in `PRODUCT.md`, including Godot export defaults that add permissions.

## Out of scope

Visual style taste (needs human review), and naming or branding.
