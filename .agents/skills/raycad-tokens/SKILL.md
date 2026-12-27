---
name: raycad-tokens
description: RayCAD visual design tokens and component decisions (theme, paper ground, color, dark ground, green highlight, dither, typography, buttons, motion, nav, tabs). Use when building, styling, or reviewing apps/web UI, lab pages, or marketing visuals.
---

# RayCAD Design System

Visual tokens for apps/web. Precedence and motion, illustration and copy rules live in `.claude/skills/raycad-design/SKILL.md`. Product facts live in `PRODUCT.md`.

Status 2026-10-22: theme, type, ground, color, highlight, dither and motion decided. Radius 0 and the three button types decided. Generation effect decided (lab/generation round 3). Nav decided (lab/nav round 1). Tabs decided (lab/tabs round 1). Section spacing OPEN.

## Theme

Light only. No dark theme, no `prefers-color-scheme` branch. Paper, not blueprint: `lab/theme` tried a royal-blue blueprint, a whiteprint (blue, then green linework) and blue panels; the founder kept the original paper. The root sets `data-theme="light"` and `color-scheme: light`, which also pins the ui-generation overlay to its light palette.

## Ground

The page is never a flat color. It is a light grey with a fine paper grain plus a dot grid, like drafting stock.

- Base `#ebebeb`.
- Grain ("Paper", `lab/ground/round-1` variant 4): grey SVG `feTurbulence` fractal noise, baseFrequency 0.75, 4 octaves, alpha 0.3, layer opacity 0.5, `mix-blend-mode: multiply`. Behind the content only: text, images and green fills stay clean. Never animated. Built to scroll with the page: never `position: fixed`, and the multiply baked into the tile rather than a live blend over the page, because a fixed blended layer repaints the whole screen on every scroll frame.
- Images: product screenshots are 8192px masters. Always serve them through `next/image` at display size; never ship a master to the page.
- Dot grid: `#cacaca` dots, about 2.5px across, on a 32px pitch (founder, round 1, over 48 and 24). Decorative only.
- Reference: founder screenshot 2026-10-22, "this sort of overall background".

## Color

| Token | Value | Use |
|---|---|---|
| `--ground` | `#ebebeb` + grain | Page |
| `--grid-dot` | `#cacaca` | Dot grid, quiet marks |
| `--ink` | `#373935` | Headings and body. 9.8:1 on ground |
| `--ink-muted` | `#5b5d59` | Secondary text: leads, descriptions, nav. 5.6:1 |
| `--ink-subtle` | `#666764` | The quietest text: "No credit card required", small labels, captions. 4.8:1, the floor for any text |
| `--line` | `#acadab` | Frames around objects (drawings, screenshots), dashed outlines. Decorative, 1.9:1 |
| `--line-faint` | `#d0d0d0` | Hairline rules where space alone can't separate. Use rarely |
| `--accent` | `#31e6a1` | Non-text only |

Derived from `--ink` over `--ground` (ink at 80%, 74%, 35%, 15%). Never lower text opacity ad hoc: the lab's 0.6 and 0.7 opacities measured 3.3 and 4.3, both under AA. No surface colors: text sits on the ground (see Surfaces).

### Dark ground (founder, 2026-10-28)

For runs of the page that turn dark (lab/sections J, night runs, after greptile.com). Each token is the light one's twin.

| Token | Value | Use |
|---|---|---|
| `--ground-dark` | `#2c2e2b` + dot grid at 7% `#ebebeb` | Dark runs |
| `--ink-on-dark` | `#ebebeb` | Headings and body. 11.5:1 |
| `--ink-muted-on-dark` | `#a3a5a1` | Secondary text. 5.5:1 |
| `--ink-off-on-dark` | `#7d7f7b` | Not-yet items only (a tool with no page). 3.4:1, never for reading text |
| `--line-on-dark` | `#6b6d69` | Rails, frames, dashed outlines. 2.6:1 |
| `--line-faint-on-dark` | `#464844` | Hairline rules |
| `--raised-on-dark` | `#363834` | Hover rows, chips |

On dark: ink buttons turn light (`#ebebeb` fill, `#2c2e2b` text), outline buttons take `--line-on-dark`. Revit windows and drawings stay as Revit shows them, white with the light set inside. Green stays `#31e6a1` (8.5:1 on the dark ground) and is still never text. Dither on dark runs at a lower intensity (`--dither-intensity`, lab/dither round 2).

Accent rules:

- Green is never text, never a text color, never an icon stroke that carries meaning alone.
- Green is mostly fill: the highlight block behind a word or label (ink text on green, 7.2:1), the selected or active state, what RayCAD placed on a drawing.
- Green as dither marks state. See below.
- The only green is `#31e6a1`. The reference's softer `#74e4a6` was tried and rejected for good; never use it or any other tint of the green.

## Highlight

Picked in `lab/highlight/round-1`, variant E. Green `#31e6a1` only.

- **Display headings:** thick green underline, `text-decoration-thickness: max(4px, 0.1em)` (Heavy).
- **All other headings and subheadings:** `max(5px, 0.13em)` (Bold).
- **Underline settings, both:** `text-underline-offset: min(0.14em, 6px)` (the cap keeps it close at display sizes), `text-decoration-skip-ink: auto`, so the line breaks around descenders.
- **Body text:** full green box behind the phrase. Padding `0 0.14em` with matching negative margin, `box-decoration-break: clone`. Paint it on an underlay behind the text so the letters always sit on top. Ink text on green, 7.2:1.
- **Standalone labels and selected items** (the reference's ENTERPRISE): padded green block.
- Wrapping onto a second line is fine. How much to highlight is a per-case call, no fixed rule.
- Underlines on headings only, so a green underline never reads as a link in running text.

## Dither (state primitive)

Ordered dither in green on the ground marks a state: hover, selected, active, in progress. Picked in `lab/dither/round-1`. The primitive is `Dither` in that round, a canvas behind the component, `pointer-events: none`, `aria-hidden`.

| Property | Value |
|---|---|
| Pattern | Bayer 8×8 ("Fine") |
| Pixel pitch | 2px, snapped to whole device pixels |
| Dot size | 1 (squares touch) |
| Density | 0.5 at the dense end |
| Falloff | 0.7 along the motion direction |
| Motion | Ocean: 4 swells, irregularity 0.5, direction 30°, wavelength 260px, speed 24px/s, strength 0.3, crest sharpness 1.6 |
| Transition | Fade: the area thickens evenly in pattern order. In 450ms, out in three quarters of that |

- Every surface samples one shared field in page coordinates on one clock, so neighbouring surfaces show one continuous sea.
- Section backgrounds: 60% density, half strength.
- Use it sparingly. It marks a state; it is not decoration. Never on buttons.
- The state change stays quiet. Fade only; no sweeps, wipes or pointer-led reveals. The motion lives in the slow sea, not in the transition.
- Reduced motion: the field holds still and states switch without the fade.
- Ink text sits above it and stays readable. Green only, never another color.

## Type

Modern sans for all prose. No serif.

- Headings: Manrope. Body and UI: Inter. Chosen by the founder in `lab/type/round-1` over General Sans/Switzer, Satoshi/Inter and Geist.
- Scale: "Balanced", heading weight 500 (`lab/type/round-2`). Five sizes; fluid sizes run from the phone floor to the desktop size at 1440px.

  | Role | Font | Size (phone → desktop) | Line height | Tracking |
  |---|---|---|---|---|
  | Display | Manrope 500 | 44 → 80px | 1.02 | -0.03em |
  | Heading | Manrope 500 | 30 → 44px | 1.1 | -0.02em |
  | Lead | Inter 400 | 20px | 1.5 | 0 |
  | Body | Inter 400 | 17px | 1.65 | 0 |
  | Small | Inter 400 | 14px | normal | 0 |

  Measure: lead 56ch, body 62ch, display 16ch.
- Body should stay close to Helvetica in feel.
- ISOCPEUR (`public/fonts/ISOCPEUR.ttf`): only for Revit tag replicas, the tags drawn on sheets. Nowhere else: not headings, labels, buttons, nav, footer or decoration.
- Tag replicas copy Revit's output exactly: text at 0.894 width, italic as a 15° shear, lines 0.335pt, pipe leaders 0.258pt. Components and measurements in `lab/tags/round-1/Tags.tsx` (proposed, founder checking).
- Mono: JetBrains Mono, only for real data (sheet numbers, dimensions, tag values, code). Never for headings, body, nav, footer or decoration.
- Small labels (on trial, founder likes them for now): small uppercase JetBrains Mono, about 11–12px, tracked, muted ink, above a section or block. This is the one exception to "mono only for real data". Re-check once real sections exist; drop them if they read as decoration.

## Surfaces

- Text sits straight on the ground. No borders, cards, boxes or rules around prose: a heading and its body are grouped by space and alignment alone (founder, lab/type: the section heading left, body right).
- Cards and frames are for things that are objects (a drawing, a tag, a product screenshot), not for text.

## Spacing

4/8pt scale per `.claude/skills/spacing-audit`. Section rhythm OPEN.

## Page column and rails (founder, 2026-11-15)

- Every page sits on one column: `max-w-[1280px]`, `px-6 md:px-10`. No page keeps its own width (Next Client had 1200 and 1120; moved).
- Rails: dashed `#acadab` lines at `max(16px, 50% - 640px)` from each edge, running down the page (`.nr` in `components/home/night-run.css`).
- Page top: `PageHead` (H1 and lead) or the page's own hero, on the column. Sections below go in `NightRun` parts: divider, numbered folio tab ("01 Recent runs ... 01 of 02"), then content in the column with `pt-12 pb-20`.
- Dark sections are `dark: true` parts. A `seam` opens and closes a dark run; parts inside one dark run are split by `rule`.
- Tool pages (the Next Client report) keep the column and the rails, without folios.
- Plain list pages (Next Client all runs) are `PageHead` and the list on the column: light, no rails, no folio (founder, 2026-11-15).

## Radius, elevation

Radius 0 everywhere: buttons, frames, inputs. Square like a drawing. No shadows.

## Buttons

Three types, all square, 48px tall, 24px side padding, Inter 500 at 16px. No dither on buttons, no arrows or icons.

| Type | Rest | Hover |
|---|---|---|
| Green | `#31e6a1` fill, ink text, no border, on either ground | Fill deepens to `#1fd08f` |
| Ink | `#373935` fill, white text | Fill darkens to `#2a2c28` |
| Outline | 1px `#acadab` inside the edge, ink text | Edge turns ink |

- Pressed: scale to 0.97 over 150ms, `cubic-bezier(0.23, 1, 0.32, 1)`.
- Keyboard focus: 2px ink ring, 3px clear of the edge.
- Ink is the default primary. Green only where we need the reader's attention, and sparingly. The hero pair is green "Start free trial" with an outline "See real results".
- "No credit card required" sits under the button pair, left-aligned, Inter 14px in `--ink-subtle`.

## Motion

Picked in `lab/motion/round-1`. One curve, one tempo, applied everywhere. Reveals play once when about 15% of the element is in view, and above-the-fold reveals wait for `document.fonts.ready`. Transform, opacity and filter only.

| Token | Value |
|---|---|
| Curve | Quart out, `cubic-bezier(0.25, 1, 0.5, 1)`, for reveals and the tab bar. Interface keeps what the lab showed: press on Emil's ease-out `cubic-bezier(0.23, 1, 0.32, 1)`, hover and color changes on `ease-out` |
| Tempo | Slow: reveal durations are 1.6× the transitions.dev base. Interface timing is not stretched |
| Heading reveal | Lift and blur (transitions.dev 18): each line rises 12px out of a 3px blur, 800ms, 40ms between lines |
| Body after a heading | Fades in and lifts 12px, 640ms, delayed by (heading lines × 40ms) + 80ms, so 200ms for a 3-line heading |
| Images and cards | Skeleton reveal (transitions.dev 14): a `#dcdcdb` skeleton in the same slot pulses once over 1600ms (down to 0.5), then cross-fades with the content over 640ms, `ease-in-out`, 2px blur |
| Hover | 150ms `ease-out`, the same in and out |
| Press | Scale 0.97, 150ms `cubic-bezier(0.23, 1, 0.32, 1)` |
| Tabs | Sliding bar, 250ms on the curve, same both ways |
| Smooth scroll | Lenis, `lerp: 0.12` (Light) |

- Masked line reveals were tried and rejected.
- The stagger delay applies only while revealing, never to the reset.
- Under `prefers-reduced-motion`, everything is visible at once: no transitions, no pulse, no smooth scroll.
- Generation reveal (our fork of transitions-ui-generation, `lab/generation/round-3/generation.js`): 1600ms, drawing only. Steps: guides and box, then the parts, then the scan reveal and fade. No dot-field ripple, no probe sweep, no agent log. Parts under 24px get no marks of their own. Coordinates sit under the block's bottom-right corner. Only for big blocks built from real parts, never a flat image.


## Nav

Picked in `lab/nav/round-1`.

- **Announcement strip:** green band `#31e6a1`, ink text, 36px tall, 13px, one line with a link at the end. Content from the founder.
- **Nav:** 64px, solid ground `#ebebeb` (never transparent, no dots). Pinned to the top; a 1px `#d0d0d0` rule fades in (250ms Quart) once the page scrolls under it.
- **Links:** Product, Results, Pricing, Blog, Changelog, Docs. 15px Inter, muted `#5b5d59` at rest. Docs stays even though no docs site exists yet. No log in until accounts exist.
- **Links inside body text:** grey `#acadab` underline, turning ink on hover.
- **Hover:** the text turns ink and a 3px ink underline comes in under it, in the current page's underline position (6px below), 150ms ease-out. No fill behind it (founder, 2026-10-27; the green block is dropped). The current page keeps its green underline. `lab/nav` round 1, option g.
- **Muted text that turns ink on hover** (tabs, footer links, small text buttons): set the muted colour as a class, never an inline style, which beats the hover class; on a link the hover colour needs `!`, because `a { color: inherit }` in globals.css sits outside a layer.
- **Current page:** ink text, 3px green underline. Founder's call: the nav stays green even though a thin green line is faint on the ground (about 1.4:1); the ink text carries the meaning.
- **Focus:** 2px ink outline, 3px offset.
- **Right side:** ink "Start free trial" button only, no log in.
- **Phone (under 768px):** links fold into a "Menu" text button that turns to "Close". It opens a drop-down: a panel as tall as its contents hanging off the nav, rows 56px of 17px Inter split by `#d0d0d0` lines, full-width ink trial button at the foot, the page under it dimmed with ink at 24% (tap to close). Opens 320ms Quart with rows staggered 30ms, closes 200ms ease-out at once. Current page green underline, no fill on tap. Trial stays in the bar too.
- **Mark:** the rebuilt mark, round joins (centerlines on a 60-unit lattice, one stroke weight). Lives at `public/raycad-logo.svg` (and `raycad-logo.png`); the old auto-traced `lumyst-logo.*` is gone. Favicon, app icon and Apple icon are generated from it.

## Tabs

Picked in `lab/tabs/round-1` (look 5 · Centred, ink lines).

- **Look:** one row of names centred over the panel, no box around them. 15px Inter, muted `#5b5d59`, the selected one ink. Pause/Play sits at the right end of the row, 13px muted.
- **Names:** industry language, the drawing as a drafter would name it, with the trade ahead of it: `HVAC / Level 2 supply duct`, all Inter 15px, the trade in `#8a8b88` and the slash in `#acadab`, the name in the tab colour. Real names come with the founder's scenarios.
- **Phone:** the row keeps one line and scrolls sideways; Pause sits under it at the right.
- **Progress:** the selected name's underline is the clock. A 3px `#d0d0d0` track fills with ink, linear, left to right. Ink, not green: a thin green line is about 1.4:1 on the ground and does not read.
- **Hover:** the name turns ink, 150ms ease-out. No fill behind it (founder, 2026-10-27; the grey block is dropped).
- **Focus:** 2px ink outline, 3px offset. Arrow keys move between tabs.
- **Time:** 6s per tab. The fill is a CSS animation and its end moves to the next tab, so bar and clock never drift.
- **Pauses:** while the pointer is on the tabs or panel, while under 40% of it is on screen, and on Pause. Reduced motion starts paused.
- **Click:** jumps to the tab and restarts its clock.
- **Change:** crossfade, 640ms ease-in-out with a 2px blur on the way out.
