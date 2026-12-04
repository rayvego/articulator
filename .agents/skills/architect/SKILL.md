---
name: architect
description: "Design non-trivial work before implementation. Use for /architect, 'architect this', 'design this', or a feature whose types, ownership, or boundaries need review before coding. Build a source skeleton and pause for approval before business logic."
---

# Architect

Design before implementing. Sketch the types, signatures, and boundaries, then put them in the real source files. Show the source skeleton and execution flow before adding business logic. If implementation proves the design wrong, redesign.

For RayCAD work, apply `core-engineering-principles`. When `feature-development` invokes this skill, use the product requirement and discovery evidence it established. That skill owns RayCAD feature and state questions; this skill owns the design sketch and approval checkpoint.

## Start

Open a todolist with one entry per phase before starting.

1. Ground
2. Sketch
3. Build and agree
4. Implement
5. Scrap

## Phase A: Ground the problem

Build a real mental model of every system the new code touches. Run the **how** skill over the relevant subsystems.

Naming a file isn't grounding. Produce the traced model `how` prescribes. If the design redefines ownership or layering, also run the **why** skill on the existing shape so the rationale becomes a constraint, not a guess.

Skip Phase A only when the work is genuinely greenfield with no surrounding system to integrate.

## Phase B: Sketch

Produce one design sketch yourself, in this session. No subagents, no extra models. Use the Phase A grounding artifacts, `references/sketch-guidance.md`, and `references/rationale-template.md`.

Check whether the sketch gives each semantic decision one owner and keeps the caller's interface clear. Revise the sketch when evidence or a concrete failure mode shows a problem.

Screen the sketch against [`references/design-red-flags.md`](references/design-red-flags.md) before building the source skeleton. Revise shallow modules, information leakage, temporal decomposition, and pass-through methods.

Assess interface depth. Keep complexity behind a small, clear public surface where the owner has enough information to handle it. A rich interface can keep call chains short by concentrating capability instead of scattering it across layers.

Record why this shape fits the problem in the rationale's "Design decision" section.

## Phase C: Build the source skeleton and agree

Put the design in the source files before implementing business logic. Add only the types, signatures, dependencies, entry points, and wiring needed to show its shape. Show the inputs and outputs at each boundary, the result and failure contracts, and who owns any new state. Use `not implemented` bodies or pseudocode where needed. The skeleton does not need to compile, and compilation is not a checkpoint requirement. Do not add algorithms, decision logic, speculative fields, or fake implementations to make it compile. The source is the contract; the rationale explains why it has this shape.

Describe the runtime flow from the entry point to the result. Name major inputs, outputs, branches, ownership transitions, and external boundaries. Reconcile any disagreement between the flow and the source skeleton before presenting them. If the skeleton exposes a missing requirement or unclear owner, surface it before asking for approval.

For non-trivial work, present the source skeleton, flow, ownership decisions, assumptions, and remaining tradeoffs. Stop and wait for explicit approval before implementing business logic. A tiny localized change with no meaningful design choice may proceed after showing its shape. An explicit user instruction to implement without a checkpoint also overrides this gate.

The source skeleton can ship as its own commit, as the "scaffold first" mode of the **foundational-thinking** principle skill. Planned and scoped breakage during fill-in is fine, per the **outcome-oriented-execution** principle skill. Before implementing, check the sketch against plausible failure modes. Revise it when a concrete risk exposes a flaw.

If the human pushes back on the shape (in a checkpoint or after the fact), treat that as Phase A evidence. Re-ground and re-run Phase B before writing more code.

## Phase D: Implement against the sketch

After approval when the checkpoint applies, replace `not implemented` bodies with code and pseudocode with logic. The approved source skeleton is the contract.

Deviations from the sketch are signal worth surfacing, not friction to absorb silently. If a function needs a parameter the sketch did not anticipate, determine whether the design was wrong, the requirement was missed, or the implementation is overreaching. Show material changes to an approved design before implementing them.

## Phase E: Scrap when the architecture is wrong

If implementation keeps producing friction the sketch can't absorb, throw the sketch out. Don't bolt fixes onto a wrong design, per the **redesign-from-first-principles** and **fix-root-causes** principle skills.

The signal is a *pattern*, not single instances. Tells:

- The same shape of workaround appearing repeatedly across unrelated code.
- Multiple unrelated edge cases that all need special-case branches.
- Types that need escape hatches (`any`, casts, optional fields always set in practice) to compile.
- The "we need a lock" reflex when the sketch said the state wasn't shared.
- Callers having to know the abstraction's internal rules to use it.
- Two or more independent Phase D deviations of the same shape across the implementation.

Use judgment. A few edge cases don't condemn an architecture. Some problems are legitimately complex. Complexity in the data is not complexity in the design.

When you scrap:

1. Re-run the **how** skill over what's been built.
2. Redesign as if the new constraints had been day-one assumptions, per redesign-from-first-principles.
3. Subtract before adding, per the **subtract-before-you-add** principle skill. The new sketch should be smaller than the old one before it grows.
4. Return to Phase B and re-sketch.

## Outputs

Write the caller's usage first and derive the type sketch from it. A small change may need one source file with new types and signatures. Larger work needs a module map and source types. The rationale follows `references/rationale-template.md` and includes the usage sketch and design decision.
