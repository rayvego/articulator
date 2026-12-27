---
name: ui-design
description: Raycad WPF UI design rules and visual guidelines. Use when building, editing, styling, or reviewing WPF windows, XAML views, dialogs, brushes, typography, empty states, or UI copy.
---

# Raycad Design Context

## Register

Product. Raycad UI serves drafting work inside Revit. Familiarity, restraint, and native behavior matter more than novelty.

## Physical Scene

An MEP drafter is working in Revit on a Windows workstation during a production drafting session, moving between drawings, model views, and add-in dialogs while trying to finish documentation accurately and quickly.

This scene requires system-default theming. The UI must adapt to the user's Windows and Revit environment instead of forcing light or dark mode.

## Before Building a Window

Applies to a new window or a substantial restructure of an existing one. A label change, a size fix, or moving a control does not need any of this. <!-- rule:build-scope-threshold -->

Resolve these yourself. They are all answerable from the codebase, and asking the user for them is a failure. <!-- rule:build-agent-resolves-facts -->

- Does a style for this already exist in `ConfigEditorStyles.xaml` or in LookupEngine.UI?
- Which states can this window actually reach? Read the ViewModel for loading flags, collections that can be empty, and failure paths.
- Which existing window solves the closest problem, and what does it do?

Ask the user only these. Nothing in the repo knows them. <!-- rule:build-user-decides -->

- What is the one thing the drafter is here to do?
- What must stay untouched?
- What would make this feel wrong even if every rule below passed?

Use the grilling skill to ask. Arrive having already resolved the facts above and ask only what is genuinely a decision. A questionnaire on every change will be ignored within a week, which is worse than not asking at all. <!-- rule:build-use-grilling -->

## Visual Direction

The test every rule in this file serves:

**Would a drafter believe Revit shipped this?**

Answer it before building and again before shipping. A window that passes every rule below and still fails this question has not passed. <!-- rule:direction-slop-test -->

The tell is "an add-in bolted on". Look for these: <!-- rule:direction-slop-tells -->

- Body text visibly larger than the Revit dialog next to it. Revit 2026 sets no font sizes of its own, so its dialogs inherit Segoe UI 9pt, which is 12px at 100% scaling. Our library default is already 14px. A window that adds another step on top of that stops matching the host.
- An em dash in a window title. This is the one we have actually shipped.
- A search box, filter, or field that looks live and is wired to nothing. A drafter types in it once and stops trusting the window.
- An action row where every button carries the same secondary chrome, so the primary act has to be found by reading all the labels.
- A destructive action sitting beside a benign one in matching chrome, so Delete and Cancel look alike.

Two things are not tells. Spacing rhythm is not: Revit's own spacing is per-control and unsystematic, with indentation 10, padding 4, 6, and 5, and item padding 1, so there is no Revit grid to conform to. Surface shade on a floating dialog is not either: Revit's dark surfaces are mid grey, `#4F4F4F` and `#727272`, while Fluent's are near black, and a floating dialog is allowed to look like a Windows dialog. <!-- rule:direction-slop-non-tells -->

Windows 11 Settings and Revit-native dialogs are the reference points. The interface should be clean, spacious where the task allows, and quiet enough to disappear into the host application.

When those two references disagree, Revit wins where it has an actual specification: get close to it. Where Revit has no specification, use LookupEngine.UI and our own standard. This is proximity, not pixel-exact matching. <!-- rule:direction-revit-proximity -->

Do not create a Raycad visual identity in the UI. No logos, brand colors, decorative graphics, emojis, or custom visual fingerprints. <!-- rule:direction-no-brand-identity -->

## Color Strategy

Restrained, monochrome, system-native.

- Use Fluent dynamic brushes only: `{DynamicResource ...Brush}`. <!-- rule:color-dynamic-brush -->
- Do not use hardcoded hex, RGB, HSL, or OKLCH values in WPF UI files. <!-- rule:color-no-hardcoded-values -->
- Do not use custom accent colors. <!-- rule:color-no-custom-accent -->
- Let the operating system accent appear only through native Fluent control states such as focus, selection, and primary interaction. <!-- rule:color-system-accent-native-only -->
- Use system warning, error, success, or information brushes only when the semantic state requires them. <!-- rule:color-semantic-brushes-only -->
- Color may carry a status on its own. A word or icon beside it is not required. <!-- rule:color-status-may-be-color-alone -->
- Interaction states use the library's neutral tokens. Do not import the host application's own state colors into a Fluent window: Revit's hover and selection colors are blue gradients defined for its ribbon dropdowns, menus, and browsers, and reproducing them inside a Fluent surface dates the window without matching anything next to it. <!-- rule:color-host-state-colors-not-imported -->
- Name a state's value once and reference it. No control states a raw color or opacity at the point of use, and two surfaces that respond to the same state resolve to the same key. <!-- rule:color-state-value-named-once -->
- Distinguish selection from hover by depth of the same wash plus text color, not by introducing a second color. <!-- rule:color-selection-by-depth -->

## Typography

- Use Segoe UI only. <!-- rule:typo-segoe-ui-only -->
- Prefer Fluent typography resources already provided by LookupEngine.UI and WPF-UI. <!-- rule:typo-prefer-fluent-resources -->
- Do not set `FontSize` in XAML on text elements. Use `FontTypography` on `ui:TextBlock`, or a named text style. `FontTypography` has no `CaptionStrong` value, so `CaptionStrongTextBlockStyle` is a local named style for that caption-sized semibold variant. `ui:SymbolIcon` is exempt, because its `FontSize` is icon sizing and not typography. Two headings at 16px and 17px are a parked exception pending a visual check: `StartupBoosterGenerationSummaryWindow.xaml:49` and `PresetsView.xaml:219` (a loading message rather than a dialog heading). The `PickerChevron` `TextBlock` setters at `FontSize` 13, in `ParameterSyncWindow.xaml` and `ElementSetupView.xaml`, are open violations, not exceptions. <!-- rule:typo-no-raw-fontsize -->
- Keep hierarchy modest and functional. <!-- rule:typo-modest-hierarchy -->
- Use stronger weight, spacing, and grouping before introducing larger type. <!-- rule:typo-weight-before-size -->
- Body copy should stay short and direct. Long explanatory text should be avoided in task dialogs. <!-- rule:typo-short-body-copy -->

## Layout

- Prefer vertical task flow for dialogs and review panels. <!-- rule:layout-vertical-flow -->
- Use generous spacing when it clarifies the task, but avoid web-style expansiveness that feels foreign inside Revit. <!-- rule:layout-spacing-restraint -->
- Use one consistent spacing scale across the UI instead of per-control ad hoc values. The numeric values are not fixed yet. They are pending a visual review of the running app. <!-- rule:layout-spacing-scale -->
- Avoid nested card stacks. <!-- rule:layout-no-nested-cards -->
- Use panels, lists, sections, separators, and native control grouping before inventing custom containers. <!-- rule:layout-native-grouping -->
- Where a screen presents many options, group them under labels instead of presenting a flat list. <!-- rule:layout-group-options -->
- Keep primary actions predictable: bottom action rows or native command placement depending on the dialog. <!-- rule:layout-predictable-actions -->
- Review surfaces may use grouped summaries and rows, but the structure should feel like a Windows settings or details surface rather than a dashboard. <!-- rule:layout-settings-not-dashboard -->

## Components

- Use `FluentWindow` for top-level windows. <!-- rule:comp-fluent-window -->
- Use `TitleBar` with extended content into title bar when appropriate. <!-- rule:comp-title-bar -->
- Use Mica backdrop for supported windows. <!-- rule:comp-mica-backdrop -->
- Use LookupEngine.UI controls before raw WPF controls when a native Fluent equivalent exists. <!-- rule:comp-prefer-library-controls -->
- Buttons use standard LookupEngine.UI appearances. Do not use `Appearance="Primary"` or any other accented button, anywhere. Emphasis comes from position and grouping. Revit 2026's theme files define colors for dropdown buttons, the title bar close button, aspect tab buttons, and a mini toggle, and for no other button; its dialog buttons are unthemed native controls and its only emphasis colors are the blue focus outlines `#4195DB` and `#0160BF`, so an accent fill is something the host never shows. The cost is that a reviewer will not be able to identify a primary action with the labels covered; that is known and accepted. Decided 2026-08-17. <!-- rule:comp-button-appearance -->
- A control that permanently destroys saved user data uses the critical color, on the glyph and the label both, on top of the glyph and the confirmation dialog. Every other control that takes something away stays neutral: clearing a picker field, resetting a form, disconnecting a source. Those are all recoverable by doing the thing again, and colouring them costs the mark its meaning. Revit's own theme defines no critical color and marks danger with an icon plus a dialog, which is why this used to read the other way; a config editor that deletes presets and whole family selectors in one click is further from a Revit dialog than the earlier reading allowed for. Decided 2026-08-19, replacing `rule:comp-destructive-glyph-not-color`. <!-- rule:comp-destructive-color -->
- A destructive control that is temporarily blocked shows the critical color at the disabled alpha rather than the neutral disabled grey, so it still reports what it is. Muted means the control's own color at `RaycadMutedOpacity`, the 36% the theme already applies to disabled text, which puts it at the same weight as the greyed labels beside it and different only in hue. A control that can never become enabled is still hidden, not muted, under `rule:comp-hide-not-disable`. <!-- rule:comp-destructive-muted-when-blocked -->
- Drive a destructive control's color through the control's own `Foreground`, not through the library's presenter keys. The template writes `ButtonForegroundDisabled` and `ButtonForegroundPressed` to `TextElement.Foreground` on the content presenter, and content declared at the call site inherits from the button instead, so overriding those keys recolors nothing. The style therefore sets the button's `Foreground` for rest, pressed, and disabled: critical, the library's `ButtonForegroundPressed`, and critical muted. A destructive menu item is the exception and carries its `Foreground` at the call site, because the library's disabled trigger sets that property untargeted and the item's own value outranks it; its fade then has to come from opacity on the item. Pressed already works on the menu item, because `Header` is a string and the generated text reads the presenter's `MenuBarItemTextForegroundPressed`. Both routes reference keys and neither writes a color, so `rule:color-state-value-named-once` still holds. <!-- rule:comp-destructive-color-mechanism -->
- One act gets one glyph everywhere it appears, and the glyph names the act rather than reporting a condition. `Delete24` for delete; a warning triangle is the wrong mark on a control already labelled Delete. <!-- rule:comp-one-act-one-glyph -->
- Inputs, lists, toggles, checkboxes, and status text should inherit Fluent states for hover, focus, active, disabled, and selection. <!-- rule:comp-inherit-fluent-states -->
- Empty states must distinguish six cases instead of showing one generic message: first use, user cleared, no results, filtered to nothing, no permissions, and failed to load. <!-- rule:comp-empty-state-cases -->
- No permissions covers a read-only model, an unlicensed session, and a workshared file the drafter cannot edit. Say why the surface is unavailable and how to get access. <!-- rule:comp-empty-state-no-permissions -->
- User cleared is the drafter deleting everything on purpose, for example every preset. Keep it light and say how to make one again. It is not first use. <!-- rule:comp-empty-state-user-cleared -->
- Each empty state must say what happened and what to do next. <!-- rule:comp-empty-state-next-step -->
- An empty state must not offer a next step the user cannot take in that state. Telling someone to clear a filter they never set is worse than saying nothing. <!-- rule:comp-empty-state-actionable-next-step -->
- Show a failure in the surface that failed, not only in a status line. A surface that renders its success-but-empty appearance while the status line carries the error reports the wrong thing to anyone not looking at the status line. <!-- rule:comp-failure-in-surface -->
- A persistent status line carries state. It never restates something already visible on screen, such as the title of the page it sits under. <!-- rule:comp-status-line-not-redundant -->
- Hide a control that cannot become enabled in the current context rather than showing it disabled. A permanently dead control teaches the user to stop reading the region it sits in. <!-- rule:comp-hide-not-disable -->
- Two settled exceptions, decided 2026-08-17. The Config Editor's Issues page distinguishes only "has issues" and "no issues"; it does not separate never-validated or validation-failed, and a review should not raise that again. Preset duplicate naming appends " copy" per duplication rather than incrementing, so repeated duplicates read "X copy copy copy"; this is known and accepted. <!-- rule:comp-settled-exceptions -->

## Motion

- Avoid decorative animation. <!-- rule:motion-no-decorative-animation -->
- Use only native control transitions or small state transitions that communicate feedback. <!-- rule:motion-native-transitions-only -->
- Do not animate layout properties. <!-- rule:motion-no-layout-animation -->
- No page-load choreography. <!-- rule:motion-no-page-choreography -->

## Copy Rules

- Plain prose, no marketing language. <!-- rule:copy-plain-prose -->
- No emojis. <!-- rule:copy-no-emojis -->
- No em dashes anywhere, including XML comments. <!-- rule:copy-no-em-dash -->
- Labels should describe the action or state, not the feature name. <!-- rule:copy-action-labels -->
- Error messages must include what failed, why it failed, and what to do next when actionable. <!-- rule:copy-error-content -->

## Accessibility

- Both light and dark themes must work automatically. <!-- rule:a11y-both-themes -->
- Do not render UI text below 12px. That is the readable floor on this platform. <!-- rule:a11y-min-text-size -->
- Preserve keyboard focus behavior and native tab order. <!-- rule:a11y-keyboard-focus -->
- A row that does nothing when activated is not a keyboard focus stop. Focus chrome on an inert row is its own kind of lie; the controls inside it stay reachable. <!-- rule:a11y-no-empty-focus-stop -->
- Keep controls reachable without mouse-only interactions. <!-- rule:a11y-no-mouse-only -->
- Do not replace native controls with custom visuals unless the native control cannot support the task. <!-- rule:a11y-native-controls -->

## Absolute Bans

- Hardcoded UI colors. <!-- rule:ban-hardcoded-colors -->
- Brand colors in product UI. <!-- rule:ban-brand-colors -->
- Logos or branding in dialog chrome. <!-- rule:ban-logos -->
- Emojis or illustrations. <!-- rule:ban-emojis-illustrations -->
- Decorative gradients. <!-- rule:ban-decorative-gradients -->
- Gradient text. <!-- rule:ban-gradient-text -->
- Glassmorphism. <!-- rule:ban-glassmorphism -->
- Web-app card grids. <!-- rule:ban-card-grids -->
- Custom shadows outside the Fluent system. <!-- rule:ban-custom-shadows -->
- Display fonts. <!-- rule:ban-display-fonts -->
- Decorative motion. <!-- rule:ban-decorative-motion -->

## Implementation Notes

- Prefer `{DynamicResource ...Brush}` for all brushes. <!-- rule:impl-dynamic-resource-brushes -->
- Prefer existing LookupEngine.UI styles and typography resources over local styles. <!-- rule:impl-prefer-library-styles -->
- Keep sample UI data in C# sample providers, not XAML. <!-- rule:impl-sample-data-in-cs -->
- Modeless Revit interaction must use `ExternalEvent` for Revit API calls. <!-- rule:impl-external-event -->
- Revit remains the editing surface; Raycad UI should act as navigator, checklist, or configuration surface. <!-- rule:impl-revit-is-editing-surface -->
