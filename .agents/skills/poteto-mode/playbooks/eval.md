### Eval

**You own the experiment design. Plan, run, synthesize.** A truly blinded comparison needs an available sequential runner that isolates each candidate's context. Without one, assess observable structure and report that behavioral evidence is unavailable.

**When an isolated sequential runner is available, keep candidate inputs clean:**

- No `eval`, `test`, `judge`, `experiment`, `rubric`, `score`, `compare`, `benchmark`, `candidate`, or `arena` in any directory, file, or prompt the candidate sees.
- The candidate prompt looks like an organic user request. State the goal, not the meta.
- No chain-eliciting cues. Don't ask the candidate to list which skills, principles, or files they applied. Ask for design notes generally and grade chain-following from code shape, not self-report.
- Sanitize directory and slug names. Use project-shaped names a user might pick.
- Don't tell the candidate other candidates exist.
- Score outputs by sanitized label on one scale. Do not call your own assessment independent or blinded.

**Steps:**

1. **Frame.** State what variant is under test and what behavior counts as success. Write the rubric (3-6 concrete criteria) for the judge only. Hold it back from candidates.
2. **Set up sanitized environments.** Per-candidate working dir with the variant in place. Plant any context an organic task would have: a project skeleton, the skills the candidate would naturally read.
3. **Author one organic prompt.** What a user would type. No leakage of what's being measured.
4. **Run candidates sequentially** through an available isolated runner, if one exists. Use the same prompt and sanitized directory shape for each. Do not spawn subagents.
5. **Score outputs against the rubric** using artifacts, with labels that do not reveal the variant. Do not claim the verdict is independent when you judge your own run.
6. **Verify the chain from transcripts, not self-report** when the runner provides transcripts. Read only transcripts from the active workspace. Look at which files each run actually opened. Grade chain-following from the files it really read plus the shape of the code, never from a self-report.
7. **Read every output yourself** end to end. Compare it to the rubric and synthesize. If no isolated runner exists, say which criteria could not be evaluated.

**Reply:** variant under test, rubric, per-run notes, your verdict and its independence limit, your synthesis, and a recommendation for whether to promote the variant.
