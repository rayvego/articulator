### Feature

**You own the design and implementation. Plan, review, verify.**

1. `how` over the affected subsystem.
2. `architect` for one design sketch and its source skeleton. Honor its approval checkpoint before business logic.
3. Write the throughput checkpoint as four todo items. A dimension that genuinely does not apply keeps its item with `n/a: <reason>` rather than being dropped:
   - **Blocking first steps.** Settle facts and gates before implementation.
   - **Sequential work slices.** Identify the smallest useful slice and its result.
   - **Shared mutable state.** Split ownership when possible (the **separate-before-serializing-shared-state** principle skill). Serialize only for real invariants.
   - **Smallest safe decomposition.** Name what will be verified before the next slice.
4. Write code within a specific scope: file paths, named data shape and its organizing structure per **principle-model-the-domain**, a state machine over scattered booleans, a table/registry over branching, a typed model over repeated shape assumptions, chosen before logic, and success criteria. Review the diff. Comments per **Comments**. Surgical edits, re-ground against the source for upstream-derived files. Port shared-primitive improvements to all consumers and verify each. Commit liberally.
5. Verify on the matching surface. "Inconclusive" or wrong-surface is not a pass. Flag it.
6. Rebase into small, ordered commits. Keep follow-ups separate.
   Use the **sequence-verifiable-units** principle skill, building, verifying, and committing each small unit before the next.
7. If the design is contested, recheck the evidence and architect's design red flags before shipping.

Code-coupled work (one feature, one migration) stays with this agent and keeps the checkpoint inline. Rewrite it at phase boundaries.

**Reply:** what you built, what you chose and why, the throughput checkpoint, open decisions. Tables for design alternatives.
