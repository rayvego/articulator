# Articulator

Read both working docs in `docs/design-docs-and-implementation-plans/` before feature work and after context compaction.

For macOS UI work, use the imported `.agents/skills` design guidance. Start with `apple-design` and `emil-design-eng`. Apply `better-layout` and `better-accessibility` to sizing and navigation. Use `animate` before adding motion and `review-animations` to check it. Review the rendered window with `design-review`.

Use Apple Notes on macOS as the visual reference. Prefer native toolbar items, SF Symbols, glass, split views, and system accessibility behavior. Keep Articulator's palette. RayCAD's web branding, scroll reveals, and Revit conventions apply only to their original platforms.

Inspect the complete window including the title bar, with panels expanded and collapsed. Test keyboard access, rapid reversal, and Reduce Motion. Document any untested states.

Keep skill use local. Skip telemetry, usage pings, and external uploads.
