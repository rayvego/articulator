---
name: spacing-audit
description: Audit and fix spacing in code (CSS, Tailwind classes, inline styles, component props) against a 4/8pt scale. Use when the user asks to audit spacing, check padding/margins/gaps, fix rhythm, or before shipping a section or component. Reports first, fixes only after.
---

# Spacing audit

Adapted from the Figma community skill "Spacing Audit" (Tran Mau Tri Tam) for code.

## The scale

Allowed values in px: 0, 4, 8, 12, 16, 24, 32, 40, 48, 56, 64, 80, 96, 128, 160.

- Structural steps (layout, sections, card padding, grid gaps): 8, 16, 24, 32, 48, 64, 96, 128, 160.
- Fine steps (icon-to-label, inline gaps, tight stacks): 4, 12, 20.
- In Tailwind v4 with the default `--spacing: 0.25rem`, `p-4` is 16px. Use the project's spacing tokens when they exist; a token-bound value is on the scale by definition.

## What to check

Padding, margin, gap, row/column gap, inset (top/right/bottom/left), and space between stacked text blocks. Read computed values when a browser is available; otherwise read the source.

## Leave alone

- Hairlines and borders (1px, 0.5px).
- Optical offsets that are commented as such (a 1–2px nudge to align a glyph or icon).
- Values bound to a token, `clamp()` fluid spacing built from scale endpoints, and line-height-derived spacing.
- Third-party component internals.

## Rules

1. Flag every off-scale value and give the nearest scale value. When two are equally near, pick the one that matches siblings.
2. Consistency inside a group beats the scale. Four cards with 20/24/24/24 padding become 24/24/24/24, even if 20 is legal.
3. Proximity carries meaning. Space inside a group must be smaller than space between groups. Flag any case where it is not.
4. Section rhythm: vertical space between page sections uses one or two structural values, not a new value per section.
5. Do not invent new tokens to dodge a fix.

## Output

Report before touching any file:

```
Spacing audit: <target>

Off-scale
- Card padding: 14 -> 16   (src/components/Card.tsx:12, p-[14px])
- Hero gap: 30 -> 32       (src/sections/Hero.tsx:40)

Inconsistent in group
- Feature cards padding: 20/24/24/24 -> 24

Proximity
- Pricing: label-to-price 24 > card-to-card 16. Swap to 8 / 24.

Rhythm
- Sections use 96, 112, 128, 96. Settle on 96 and 128.
```

Fix only after the user approves, or when the user asked for fixes in the first place. Finish with one rhythm note: the two or three values that now carry the page.
