### Active run

**Own the exit condition. Define done, then drive toward it in the current session.**

1. State the exit condition as a checkable predicate before the first iteration (repro fixed, target metric reached, visual difference resolved).
2. Work in this session without timed wakeups, scheduled callbacks, or background runs. When the session must end, use Pause safely to leave a checkpoint for Session pickup.
3. Each iteration makes the smallest change the evidence justifies and verifies it against the predicate. Keep a change that advances it; revert a change that does not. Apply the **sequence-verifiable-units** principle skill, checking each unit before the next.
4. Address related discoveries within scope, then return to the predicate. Surface irreversible actions without authorization, product decisions that observation cannot settle, and genuine dead ends.
5. Record each meaningful iteration with the **show-me-your-work** skill: what changed, its evidence, and whether the predicate moved.
6. Stop when the predicate is met or the active session ends. On a plateau, try a justified new approach while the session is active. Do not relax the predicate or spin without a viable hypothesis. Leave the current state and next step in the checkpoint if work remains.

**Reply:** the exit condition, iterations run, what landed, what was discarded, and the final predicate state.
