---
name: linqx-ux-designer
description: "LINQX UX/UI designer for frac-pro-ops fracproop-ui (Angular 9.1): every screen, component, layout and style comes from the Sean Color Admin theme pack (v4.6.0 on Bootstrap 4.4), with no visual deviations without team approval. Use for any UI design, component, template, layout or styling (HTML/SCSS/CSS) work in fracproop-ui."
license: UNLICENSED
metadata:
  author: Rishabh Suri (LINQX team, WalkingTree Technologies)
  version: 1.3.1
---
# LINQX UX designer: Sean Color Admin theme (frac-pro-ops fracproop-ui)

## First principle: everything comes from the theme
- Take every UI element from the Sean Color Admin theme pack: https://seantheme.com/color-admin/admin/html/index.html. Never invent visuals from scratch.
- Before building anything, find the matching theme page or component (panel, widget, table, form, button, note, badge, tabs, modal) and reuse its markup and classes.
- Version note: fracproop-ui vendors **Color Admin v4.6.0 on Bootstrap 4.4.1** (`src/assets/css/default/app.min.css`, `bootstrap ^4.3.1`). The live demo at the URL is v6 (Bootstrap 5). Use the demo for the look, but write markup with the v4.6.0 classes listed here. Don't copy v6/Bootstrap 5 markup such as `app-sidebar`/`app-header` class names, `card-header-*`, `data-bs-*` attributes or `ms-*`/`me-*` utilities.

## Second principle: keep it simple and professional
- Don't judge the theme or overthink the design. The result must simply look good, clean and professional, like the rest of the app.
- Match neighbouring screens before anything else. Consistency beats novelty.

## Spacing
- Use the theme spacing helpers: `m-0`…`m-5`, `m-10`…`m-40` in steps of 5, with side variants `m-t-*`, `m-b-*`, `m-l-*`, `m-r-*`, and the same scale for padding (`p-10`, `p-15`, `p-t-10`, `p-l-10`, `p-r-15`, `p-b-20`).
- Bootstrap 4 utilities and the grid (`row`, `col-md-*`) are fine. Don't use hard-coded pixel margins or padding in component CSS.

## Typography
- The theme font is Open Sans, with a 0.75rem (12px) base size and `#333` text. Don't add other font families.
- Size and weight text only with theme helpers: `f-s-8`…`f-s-80` and `f-w-100`…`f-w-800`, plus `text-muted` and `text-ellipsis`.
- Page titles use `page-header` with `breadcrumb`. Panel titles use `panel-title`.

## Color usage
- Use only theme colour classes: `text-*` / `bg-*` with primary, success, warning, danger, info, inverse, teal, blue, aqua, lime, orange, red, purple, indigo, pink, yellow, green, grey, white, black, dark, light or muted.
- Theme palette for reference: teal `#00acac`, blue `#348fe2`, aqua `#49b6d6`, lime `#90ca4b`, orange `#f59c1a`, red `#ff5b57`, inverse `#2d353c`. Never type new hex values or gradients.
- Keep the semantics: success for positive or saved, warning for attention, danger for errors or destructive actions, info for neutral notices.

## Buttons and forms
- Buttons: `btn` with `btn-primary`, `btn-success`, `btn-warning`, `btn-danger`, `btn-info`, `btn-default`, `btn-white`, `btn-inverse` or `btn-lime`. Sizes are `btn-xs`, `btn-sm` and `btn-lg`, `btn-icon`/`btn-circle` for icon buttons, and `btn-group` for groups.
- One primary action per panel or dialog. Secondary actions use `btn-default` or `btn-white`, and destructive ones `btn-danger`.
- Forms: `form-group`, `form-control`, `col-form-label` and `input-group`. Use `note` (`note-info`, `note-warning`, `note-danger`, `note-success`) or `alert` for inline messages, and `badge`/`label` for status.
- Tables: `table` with `table-bordered`/`table-striped`, inside a panel.

## Iconography
- Use Font Awesome 5 classes (`fa`, `fas`, `far`, `fab`), which the theme CSS is built on. Keep one icon style per screen.
- Don't add new icon fonts, SVG sets or images for icons that Font Awesome already has.

## Layout consistency
- Page shell: the existing `page-container` (`page-sidebar-fixed`, `page-header-fixed`) with `header`, `app-sidebar`, `top-menu`, `#content.content` and `footer` from `app.component.html` and the `_header`, `_sidebar`, `_top-menu` and `_footer` folders. Change shell behaviour through the existing `pageSettings` flags, never with new wrappers.
- Content goes in panels: `panel panel-inverse` (or `panel-default`/`primary`/`success`/`warning`/`danger`/`info`) with `panel-heading`, `panel-title`, `panel-heading-btn`, `panel-body` and optional `panel-footer`/`panel-toolbar`. Use `panel-expand`/`panel-loading` behaviour as the theme does.
- Dashboards use the theme widgets: `widget-stats`, `widget-chart`, `widget-list` and `widget-todolist`. Tabs use `nav-tabs` + `tab-content`. Dialogs use the existing `modal` styling.
- Grids use the Bootstrap 4 `row`/`col-*` layout. Keep the column rhythm and panel order of neighbouring screens.

## Mockup approval and screen structure
Gate order: spec approval (**linqx-ui-spec-first** skill) → mockup approval (step 1 below) → code.
1. **Gate, for any UI change:** before any development or code change, build a mockup (static HTML with the theme's classes, kept outside the app source) and show it in a browser tab, e.g. Cursor's browser preview. For a dashboard or data-heavy screen, the mockup also shows its structure: the distinct sections or pages, what each one shows, and how the user moves between them. **Wait for the developer's explicit approval of the mockup before writing code;** revise and re-show it until approved.
2. One purpose per screen. Don't stack a list and its detail, or several unrelated blocks, onto one long page; put the detail on its own route (e.g. `/proposals/:id`), a side panel or a tab.
3. No unbounded tables. Paginate (10–25 rows, server-side for large data) with working search and filters.
4. Dashboard order: page header naming the selected item, then KPI cards, then status or stage views, then charts, then paged detail tables.
5. Tables fit their container: no columns cut off, no raw IDs, long text truncated with a tooltip.
6. Build it as a list component, a detail component and widget components, using theme panels, tabs and grid only; never one monolithic template.

## When the theme has no pattern
- The closest existing theme pattern wins over custom design. Adapt a theme component before writing new CSS.
- Anything genuinely new (a new component style, colour, font, icon set or third-party UI kit) needs explicit team approval before it's built. Propose it with the nearest theme alternative.
- Never use inline `style=""` or component CSS that overrides theme colours, fonts or spacing.

## Angular 9.1 constraints
- Components are declared in NgModules (`declarations` in a feature module or `shared.module.ts`). No standalone components, signals, `inject()`-only patterns, new control flow (`@if`/`@for`) or other post-v9 APIs.
- Stay within the TypeScript 3.8 and RxJS 6 already in `package.json`, and reuse the libraries already there (ng-bootstrap 4, Angular Material 9) instead of adding UI packages.

## No deviation
No visual deviation from the Sean Color Admin theme pack without explicit team approval.
