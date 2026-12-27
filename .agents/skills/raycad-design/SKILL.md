---
name: raycad-design
description: The RayCAD website design standard. Load first for any design, build, copy, motion or illustration work on apps/web. It sets precedence between the installed design skills, the motion system (scroll reveals, ui-generation, smooth scroll), the illustration system (Hairline), the copy rules, and the AEC theme. Visual tokens (type, color, spacing, radius) live in the `raycad-tokens` skill (`.claude/skills/raycad-tokens/SKILL.md`).
---

# RayCAD design standard

This file decides. The other skills advise. When two skills disagree, the order below settles it and nobody re-litigates it per component.

## Sources of truth, in order

1. The founder's explicit instruction in the current conversation.
2. `PRODUCT.md`: who reads the site, what RayCAD does, what may be claimed. Never claim anything marked OPEN.
3. `raycad-tokens` (`.claude/skills/raycad-tokens/SKILL.md`): tokens and components. Theme, color, ground and dither are decided; type is being chosen in the lab. Use its tokens; never hard-code a value it leaves OPEN.
4. This skill.
5. The installed skills, used for the jobs listed below.

## Workflow: lab first

The working process with the founder (roles, briefs, build order, variants, fidelity steps) is in the `design-partner` skill. Load it alongside this one.


Nothing new goes straight onto a site page. Every component, effect and section is built on a throwaway lab page first (`apps/web/src/app/lab/<name>/page.tsx`, noindex, never linked), iterated there until the founder signs off, then extracted as a reusable component and used on the site.

- One lab per thing (`lab/dither`, `lab/ground`, `lab/type`, `lab/hero`). **Edits stay on the same page**: corrections, refinements, new variants and the founder's tweaks all change the lab's existing page. A new page (`lab/<name>/round-N`) only when the lab moves on to a different setting or question (type: pair → scale), and only when the founder confirms it is a new round. Never delete a past round. The founder publishes this process; `design/log.md` keeps the history of edits.
- Register every round in `apps/web/src/app/lab/rounds.ts` (question, outcome, date). `/lab` lists them; `/lab/<name>` redirects to the latest round.
- A round imports nothing from another round. Copy what it needs, so later rounds can change freely without breaking earlier ones.
- Lab pages may show variants side by side. The site gets the chosen one only.
- Shared pieces (ground, dither, reveal, highlight) live in `src/components` and the site imports them. No copy-paste between pages.
- Exception: when the founder explicitly asks to try something directly on a site page to get a feel for it.

## Which skill for which job

| Job | Use | Notes |
|---|---|---|
| Direction, new surfaces, critique, polish | `impeccable` | Run `scripts/impeccable context` once per session. Read `reference/craft-floor.md` before any UI edit. Site pages are Persuade mode; blog, tutorial, changelog, case study are Read mode. |
| Art direction and anti-template check | `design-taste-frontend` | Use its look-and-fix loop and three-width screenshots. Its house bans apply except where the drafting world below overrides them. |
| Review a finished section | `design-review`, then `better-interface` | `better-interface` orchestrates `better-accessibility`, `better-layout`, `better-writing`, `better-typography`, `better-colors`, `better-ui`. |
| Spacing | `spacing-audit` | Report, then fix. |
| Motion: deciding and building | `animate`, `emil-design-eng`, `apple-design` (springs, drag) | |
| Motion: tokens and polish | `transitions-polish`, `transitions-dev` | Token names below come from here. |
| Motion: audits | `find-animation-opportunities`, `review-animations`, `improve-animations`, `animation-performance` | Read-only until asked to implement. |
| Motion: naming an effect | `animation-vocabulary` | |
| Generation reveal | `transitions-ui-generation` | See tier 1. |
| Illustrations and artifacts | `hairline-create`, `hairline-adopt` | See Illustration. |
| Copy | `no-ai-slop` (every line), `balise-ux-writing` (interface copy) | |
| Comparing variants | `prototype`, `impeccable live` | Explicit invoke only. |
| Picking a library | `pick-ui-library` | Explicit invoke only. |

Overlaps resolved:
- Impeccable `animate` and Emil's `animate` both plan motion. Use Emil's for the per-animation decision and Impeccable's for page-level motion strategy.
- Emil says UI motion stays under 300ms. `transitions-polish` allows 400–500ms for panels and reveals. Interface motion (hover, press, menus, modals) follows Emil. Scroll reveals follow the tiers below.
- `design-taste-frontend` bans monospace labels, eyebrows and thin rules as "costume". The drafting world can use title-block labels, dimension strings and sheet rules only when they carry real information (a sheet number, a scale, a real dimension). Decorative use stays banned. Final call is in `raycad-tokens`.

## Motion system

Everything on the page enters on scroll. Nothing is already sitting there when the viewport arrives. The founder wants the generation look on every artifact, even with zero load time. The ui-generation skill forbids its 2.4s draw on small or frequent UI, so we use three tiers that share one visual language (dotted construction lines resolving into the real thing).

**Tier 1. Generation reveal** (`transitions-ui-generation`). Kept for big blocks built from real parts (it traces DOM structure; on a flat image it only draws one box). Settings in `raycad-tokens` "Motion" (founder pick: lab/generation round 3, 1600ms, no ripple, no probe). Plays once on scroll into view, ~260ms between siblings, at most one in the viewport at a time.

**Tier 2. Skeleton reveal** (`transitions-dev` 14). Images, cards, list rows, testimonials. Values in `raycad-tokens` "Motion".

**Tier 3. Text.** Headings lift and unblur line by line (`transitions-dev` 18, not masked lines). Body fades and lifts after. Buttons, badges and icons fade in with their parent, never on their own. Values in `raycad-tokens` "Motion".

Rules for all tiers:
- Trigger once, at about 15% of the element in view. Never replay on scroll-up.
- Stagger 40ms per item, total under ~300ms per group (`transitions-polish`).
- Animate `transform`, `opacity`, `clip-path`, `filter` only (`animation-performance`).
- Ease-out for entrances. Never ease-in.
- `prefers-reduced-motion`: everything is visible immediately, tier 1 falls back to its built-in 200ms fade.
- Content above the fold on first load starts its reveal right after `document.fonts.ready`, so nothing waits for a scroll.
- Interface motion (hover, press, menus, accordions) follows `emil-design-eng`: under 300ms, exact properties, no `transition: all`.

**Smooth scroll.** Lenis, one instance at the root, `lerp: 0.12` (founder pick, Light). Disabled under `prefers-reduced-motion`. Anchor links and the ui-generation IntersectionObserver must work with it; native scroll position stays the source of truth (Lenis drives `window` scroll, no custom scroll container).

**Reference for motion character:** motion.zajno.com. Ease-out, offset and delay, follow-through, fade paired with position, masked text, morphs. Floating dimensionality only on tier-1 artifacts.

## Illustration

Every illustration, icon-scale artifact and diagram is a Hairline figure: isometric line drawing that answers the pointer. Make new ones with `hairline-create` ("an air terminal", "a duct run with an elevation change"). Convert existing SVGs with `hairline-adopt`.

- Subjects come from the MEPF world: air terminals, duct runs, fittings, pipe risers, equipment, tags with leaders, title blocks, section cuts.
- Real geometry over metaphor. Draw the duct. Do not draw a lightbulb for "ideas".
- No stock photos, no 3D renders, no generic icon sets or emoji. Icons are custom, drawn in the site's language.
- AI-generated images are allowed only where the founder approves a specific use (so far: the engraved footer image).
- Tier 1 reveals apply to large Hairline figures as well.

## AEC theme

Every surface carries an idea from drafting or construction, including the small ones. Examples, not a checklist:
- 404: a sheet reference that points to a view that does not exist ("View not on sheet").
- Loading and empty states read like a sheet being plotted.
- Page sections can map to a drawing set (sheet numbers, revision clouds on the changelog).
- Cursor and focus states can borrow from Revit selection (blue element highlight, grips).

The theme has to stay legible to a drafter and invisible as decoration. If a detail needs explaining, cut it.

## Copy

- Reader is a drafter or drafting lead who already knows the pain. No backstory.
- Every line passes `no-ai-slop`, including the house rules at its top. No em dashes anywhere on the site.
- Interface copy (buttons, forms, errors, empty states) also goes through `balise-ux-writing`.
- Facts only from `PRODUCT.md` and `apps/web/public/facts.json`. The Orbit 70% figure is tagging time only.

## Done means

1. Rendered and screenshotted at 1440, 768, 390.
2. `spacing-audit` clean.
3. `design-review` and `better-interface` with no P0/P1 findings.
4. `review-animations` passes on any new motion; reduced-motion checked.
5. Copy checked with `no-ai-slop` detect mode.
