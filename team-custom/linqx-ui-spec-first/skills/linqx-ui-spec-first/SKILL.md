---
name: linqx-ui-spec-first
description: "LINQX spec gate for UI work in frac-pro-ops fracproop-ui (Angular 9.1, Sean Color Admin v4.6.0 on Bootstrap 4.4): before generating any mockup, wireframe, component, template or styling code, write a plain-text UI spec (real component fields, loading/empty/error states, layout and design-system classes) and wait for the developer's explicit approval. Use at the start of any visual or UI task."
license: UNLICENSED
metadata:
  author: Rishabh Suri (LINQX team, WalkingTree Technologies)
  version: 1.0.0
---
# LINQX UI spec first: approve the spec before any visual work

## The gate
1. **Before any visual output** (a mockup, wireframe, thumbnail, browser preview, component, template, `.html`, `.scss`/`.css` or UI-related `.component.ts` change), write the plain-text spec below in the chat.
2. **Stop and wait for the developer's explicit approval of the spec** ("approved", "go ahead", or a reply that clearly accepts it). Silence, a question or partial feedback is not approval: revise the spec and show it again.
3. Only after the spec is approved, move on to the mockup gate in **linqx-ux-designer** (mockup approval), and only after the mockup is approved, write code. Gate order: **spec approval → mockup approval → code.**
4. If the work changes scope later (new fields, sections or states), update the spec and get it re-approved before changing the mockup or code.

This gate applies to every UI change, however small. It does not block reading code to gather the facts the spec needs.

## Spec template (plain text, no visuals)
**Screen / component:** name, route or entry point, and the component files read (`<name>.component.ts`, `<name>.component.html`).

**Purpose:** one sentence on what the user does on this screen.

**(a) Field list: real fields only**
- List only fields that exist today in the component's `.ts` (properties, `@Input()`s, model or interface fields, service response fields it binds) and `.html` (bindings, `*ngFor` items, pipes). Give each as `fieldName` → human-readable label → source (file and property).
- Never invent fields, KPIs, statuses or sample records. If the design needs data the component doesn't have, list it separately under **New data needed (not yet in the component)** with where it would come from, and ask; don't fold it into the field list.
- For tables: the default visible columns (a short set) and the optional ones, each with a readable header, never raw camelCase.

**(b) States**
- **Loading:** what shows while data loads (theme `panel-loading` or skeleton in the panel), and whether the rest of the page stays usable.
- **Empty:** what shows when there's no data (message text, dashes in KPIs, hide or keep empty panels).
- **Error:** what shows on an API failure (theme `alert alert-danger` or the existing `showApiError()` path, plus Retry) and what stays visible.

**(c) Layout rules**
- Sections in order (page header, KPI cards, status views, charts, paged tables) and how the user moves between them (route, tab, side panel).
- Grid per section at desktop and tablet widths: `row` / `col-xl-*` / `col-lg-*` / `col-md-*`, making sure each row adds up to 12 with no half-empty rows.
- Design-system classes per section from **Sean Color Admin v4.6.0 / Bootstrap 4** (e.g. `panel panel-inverse`, `widget-stats`, `nav-tabs`, `table table-striped`, `pagination`, theme `text-*` / `bg-*`, `m-*` / `p-*`, `f-s-*`), following **linqx-ux-designer**.
- Confirm: **no inline `style=""`, no hard-coded hex colours, gradients or pixel spacing,** and no new UI packages.
- Components reused (host component, panels, `xops-dropdown`, maps, charts, existing services) and components that would be new, each with a one-line reason.

**Open questions:** anything ambiguous (e.g. what "side panel" means), each with a recommended default.

End the spec with: *"Approve this spec, or tell me what to change. I won't build a mockup or write UI code until you approve."*

## Python skills (where relevant)
Agents have access to Cursor's Python skills, e.g. the team marketplace's **python-testing-patterns** and **fastapi** plugins plus any Python skills Cursor provides, and may use them where relevant: for example a small script to generate realistic sample data for the mockup from the spec's real fields, or to render screenshots of the mockup at desktop and tablet widths. Keep such scripts outside the app source and don't add them to the repo unless asked.

## Related skills (cross-references only)
- **linqx-ux-designer**: theme classes, the mockup gate and screen structure (the step after spec approval).
- **linqx-prompt-writing**: the pre-coding checklist, including the UI layout check.
