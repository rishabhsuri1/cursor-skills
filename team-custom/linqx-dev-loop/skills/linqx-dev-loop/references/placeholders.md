# Placeholders the parent fills

Moved from SKILL.md ("Placeholders you fill") to keep SKILL.md within its size limit. SKILL.md links here.

| Placeholder | Value | Used in |
|---|---|---|
| `{{WORK_ITEM}}`, `{{REPO}}`, `{{BRANCH}}`, `{{BASE}}` | from the progress header | all |
| `{{LOOP_DIR}}` | `.linqx/dev-loop/<work-item>` | all |
| `{{PASS}}` | current pass number from the progress file (1–5) | all |
| `{{FIX_PLAN}}` | path to the previous pass's `fix-plan.md` on pass 2+, `none` on pass 1 | builder |
| `{{HEAD}}` | `git rev-parse HEAD` after the Builder returns | judge, diagnoser |
| `{{STACKS}}` | a comma-separated list with **no spaces**, from `java`, `python`, `angular` (e.g. `java,angular`), from the design / files expected to change | builder |
| `{{DESIGN_POINTERS}}` | `docs/designs/<work-item>/approved.md` if present, else the approved design doc and ADO context | builder, judge |
| `{{VALIDATE_SH}}` | `<LINQX_DEV_LOOP_ROOT>/skills/linqx-dev-loop/scripts/validate.sh`, always run as `bash <path>` (Windows too); take the root from the `LINQX_DEV_LOOP_ROOT=` line the session hook put in your context | builder |
| `{{PRIOR_PASS_LINES}}` | the `PASS` lines for passes before this one, verbatim, or `none` | diagnoser |
| `{{PASSES_LEFT}}` | `5 - PASS` (1–4: the Diagnoser never runs after pass 5) | diagnoser |
| `{{HUMAN_INPUT}}` | path to `pass-N/human-input.md` after a pause in this pass, else `none` | builder, diagnoser |

`pr-preflight.sh` is in the same folder. If the `LINQX_DEV_LOOP_ROOT=` line is missing (the hook didn't run), look in `~/.cursor/plugins/cache/*/linqx-dev-loop/*/skills/linqx-dev-loop/scripts/` (newest), then `team-custom/linqx-dev-loop/skills/linqx-dev-loop/scripts/` in a cursor-skills checkout; else ask the developer. Fill each placeholder with the bare value, never a token or PAT.

## Code Reviewer placeholders (P4B, `linqx-code-review` plugin, `roles/code-reviewer.md`)

| Placeholder | Value |
|---|---|
| `{{MODE}}` | `in-loop` |
| `{{ROUND}}`, `{{MAX_ROUNDS}}` | current Code Review round (1–3), `3` |
| `{{REPO}}`, `{{BRANCH}}`, `{{BASE}}` | from the progress header |
| `{{HEAD}}` | `git rev-parse HEAD` pinned for this round |
| `{{TARGET_ENV}}` | target environment from `request.md` |
| `{{REVIEW_DIR}}` | `.linqx/dev-loop/<work-item>/review-<R>` |
| `{{PRIOR_REPORT}}` | `review-<R-1>/code-review-report.md` on round 2+, `none` on round 1 (never `builder-report.md`) |

`linqx-code-review`'s role file is in that plugin: `team-custom/linqx-code-review/skills/linqx-code-review/roles/code-reviewer.md` in a cursor-skills checkout, or the `linqx-code-review` plugin folder in `~/.cursor/plugins/`.
