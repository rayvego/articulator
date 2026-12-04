### Branch delivery

Use this workflow when the user asks to commit or merge work. Use the repository's target branch and merge conventions.

**Worktree.** Work from an isolated git worktree off the target branch when the current branch holds unrelated work. Preserve uncommitted changes. Rebase or move only the work that belongs in the change.

**Cleanup.** When asked to reclaim worktree space, enumerate paths from `git worktree list`, then audit each tree's size, merge state, uncommitted work, and active use. A suggested safe bucket is not permission to delete. Hold work in progress and active trees. Remove only the confirmed set and compare disk space before and after.

**Commits.** Commit in small, ordered units. Each commit should be understandable and verifiable. Amend when a fix belongs in a just-made commit. Make a new commit when the fix is separable.

**Messages.** Apply `/unslop` to prose and review code comments before commit. Write commit subjects and bodies with `/technical-writing`, then apply `/unslop`.

For a substantial change, use the commit body as a short briefing. Explain why it exists, the scope, a real tradeoff if there was one, the blast radius, and what was verified. Do not restate the subject or turn it into a file-by-file notebook. Keep it under about 40 lines.

**Titles.** Use Conventional Commits in the form `type(scope): subject`. Use `feat`, `fix`, `docs`, `refactor`, `test`, `chore`, or `perf` as the type. Use the changed area as the scope. Keep the subject short and imperative. Name a real symbol when one carries the change. Do not add a trailing period.

**Prepare.** Compare the branch with its actual target. Resolve conflicts before reviewing checks, and look for callers added on the target since the branch diverged. Keep unrelated work out of the diff. Review the patch and its likely effects before delivery.

**Checks.** Classify a failed check before rerunning it. A suspected infrastructure failure or flake earns one clean rerun. If it fails the same way again, read its logs and diagnose it. Check whether a changed target branch caused the failure before editing code. Fix a failure caused by the branch in the code that owns it. Run only checks needed to establish the requested outcome.

**Review findings.** Treat automated findings as hypotheses. Fix a plausible correctness or security issue after checking the code. Dismiss a noisy finding with concrete disproof. Ask the user about a novel, high-risk ambiguity that evidence cannot settle. Do not change code solely to silence a bot.

**Freshness.** Record the branch head and target used for review. A rebase can change the patch without invalidating a check, so compare the current diff with the reviewed diff; use `git patch-id` when commit SHAs changed but the patch may be equivalent. Reverify affected behavior if code changed. Recheck mergeability and relevant checks at the current head even when the patch is equivalent. Green checks from an older head are not evidence for the current one.

**Merge.** When asked to merge, inspect the current branch, target branch, diff, and verification evidence. Merge with the repository's CLI workflow, one branch at a time. Confirm the resulting target branch and commit before reporting completion. Do not open a PR.

**Reply.** Report the branch and target, the change and its observed result, current verification, any unresolved risk, and the merged commit when a merge occurred.
