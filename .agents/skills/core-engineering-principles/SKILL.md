---
name: core-engineering-principles
description: RayCAD rules for semantic ownership, scope, and diagnostic clarity. Use alongside RayCAD development, debugging, architecture, and review work.
---

# Core engineering principles

## Work with the human architect

The human owns product intent, final architectural approval, and approval of consequential changes. The agent owns investigation, reasoning, implementation quality, and early notice of consequential design problems. Explain a proposed approach's problem, consequence, and better alternative when needed. Once the human chooses a sound direction, follow it.

The main agent investigates and implements RayCAD work. Do not delegate this workflow to subagents.

Correctness and semantic ownership outrank a smaller diff. Once the right owner is clear, make the smallest change that implements the behavior cleanly. Keep unrelated changes out of the task. Mention unrelated findings separately.

## Resolve material uncertainty before editing

Identify assumptions that could change correctness, external behavior, architecture, or data contracts. Inspect existing implementations, callers, tests, comments that explain constraints, and observed behavior before inferring. State material inferences. Ask when local evidence cannot settle an answer that would change the implementation. Do not invent requirements or produce ritual assumption lists.

Identify the affected callers, contracts, invariants, and likely regressions before editing. Look for the existing semantic owner and classification before adding a path. Remove code made obsolete by this change when its callers are known; leave unrelated or uncertain code alone.

## Give each semantic decision one owner

**One semantic decision, one owner. Different cases may use different implementations inside that owner.**

Examples include deciding an element's collision geometry, tag orientation, placement strategy, clearance, or logical run. Organize code around who decides these meanings, not around the new element type, the customer request, or the layer with convenient access to data.

Separate participation from ownership:

1. An adapter measures or extracts facts from Revit.
2. A domain component decides what those facts mean for RayCAD.
3. An adapter converts the decision to a Revit representation.
4. An executor applies or persists it.

A downstream layer should receive the decision, not enough case data to decide again. For example, pass `ResolvedOrientation` instead of `SkipOrientationCorrection`. Keep Revit API quirks at the boundary without asking that boundary to reinterpret domain policy.

## Keep a new case inside its owner

A new element type, geometry, API quirk, or bug does not by itself justify another pipeline, writer mode, bypass, or orchestrator. Find the existing semantic owner and add the case there. Introduce a new stage only when it owns a genuinely new responsibility with clear inputs, outputs, and invariants.

Specialized algorithms and type-specific branches are fine inside that owner. Do not force different geometry or placement behavior through one generic algorithm merely to remove a branch. The concern is several unrelated layers independently knowing what being a pipe, duct, or other case implies.

Be suspicious of case flags, raw geometry, or enums forwarded through layers that do not understand them so a distant layer can make an exception. A layer should pass a domain result that it understands, such as `CollisionFootprint`, whenever practical.

When a registry or classifier already answers a semantic question, use its answer. Do not classify the same instance again from its name in one layer and connector count in another. Teach the authoritative classifier about the new case once.

For a bug, find the first incorrect semantic decision, missing fact, or boundary adaptation. Fix the component that owns it. A downstream correction or `skip...` flag needs evidence that the downstream layer owns a separate decision.

Architecture should explain how the domain works now. Do not preserve a parallel path merely because one case arrived later in development.

## Leave a useful diagnostic trail

Log important decisions, failures, unusual fallbacks, and the identifiers or inputs needed to reproduce them. Avoid duplicate logs, success spam, and large object dumps. A failed run should be explainable from the available evidence.

## Handle failures explicitly

Do not swallow exceptions, return fake success, or silently skip required work. Catch an exception only when the current layer can recover, add useful context, translate an external failure into a domain result, or preserve a transaction or cleanup guarantee. A failure should make clear what failed, which input or state was involved, and what action is possible next.

## Explain constraints in comments

Comment on non-obvious domain invariants, Revit behavior, and intentional tradeoffs. Do not restate the syntax. Keep comments about current behavior unless history explains a constraint that still applies.

## Review the ownership

For each changed behavior, ask which one component owns the semantic decision. Check that other layers do not recreate it, case knowledge stays with that owner, existing classifications are reused, and the next similar case has an obvious home.
