---
name: feature-development
description: RayCAD feature workflow. Use when adding a capability, supported case, workflow, or meaningful state. Establish product intent and Revit facts, then use architect for a reviewable source skeleton before implementation.
---

# Feature development

Use this skill when the primary goal is to add or change supported behavior. For a defect in behavior that is already intended to work, trace its root cause with `principle-fix-root-causes` and use `revit-discovery` when Revit behavior is uncertain.

Apply `core-engineering-principles` throughout. It owns the semantic ownership rules. This skill owns the RayCAD feature sequence and the questions needed before design.

## Establish the product outcome

State the user outcome, the behavior it extends or replaces, the scope, and any behavior that must remain unchanged. Inspect product context, code, and existing behavior before asking the human. Surface only questions whose answers would change behavior, architecture, or scope.

## Discover facts that affect the design

Do not design around an unverified Revit assumption. Use `revit-discovery` when geometry, visible representation, view context, transaction timing, regeneration, or API meaning is uncertain. Use `revit-brain` and existing runtime evidence when they already settle the question. Stop discovery once the facts needed for design are known.

Before choosing new components, identify the semantic decisions the feature changes and their current owners. Use `core-engineering-principles` to decide whether this is a new responsibility or another case within an existing owner.

## Define state only when the feature needs it

If the feature introduces meaningful state, identify who creates it, who may change it, who only reads it, and when it becomes invalid. Define what happens when source data changes and whether the state must stay synchronized with Revit. For Revit-backed state, account for transactions, regeneration, element invalidation, view changes, undo and redo, document close and reopen, and Revit version differences. Derive state instead when that is reliable and cheap.

## Show the source skeleton

For a non-trivial feature, invoke `architect` after product intent and design-critical facts are clear. It owns the design sketch, source skeleton, execution flow, and checkpoint rule. Follow that rule before adding business logic.

A feature is non-trivial when it changes services, domain types, DTO boundaries, semantic ownership, pipeline behavior, Revit integration, shared contracts, significant state, or multi-stage execution. A tiny extension of an established pattern can use a brief shape review without the full architect workflow when no meaningful design choice exists.

The skeleton must make the Revit-to-domain boundary and each semantic owner visible. Apply `revit-architecture` for Revit integration. If implementation reveals a material change to an approved design, show the evidence and revise the skeleton before continuing.

## Choose verification evidence

After the source skeleton is ready and any required approval is granted, decide what evidence will prove the user outcome before implementing business logic. For a tiny change, make this decision after the shape review. For domain logic, use concrete behavior examples or invariants when practical. For Revit integration, plan observation in a real model, an inspector command, or a focused runtime probe. Do not write tests against unverified Revit assumptions. A discovery probe is evidence, not automatically a permanent test. If the behavior cannot be isolated realistically, define the runtime verification procedure.

## Implement and verify

After the design review and any required approval, implement within the agreed ownership boundaries. Choose an order that gives useful feedback, such as a narrow path from real input through domain logic to real output when integration is uncertain.

Use the planned evidence to check the user outcome, important edge cases, state changes, view or version differences, and visible failures where relevant. Apply `principle-test-behavior-not-implementation` to tests and `principle-prove-it-works` to the final result. Review the completed change with `code-review`, including whether the implementation still matches the approved skeleton.
