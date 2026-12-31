# linqx-design-doc (v0.4.0)

LINQX team plugin that produces commit-pinned, line-cited, Judge-verified technical design documents before implementation begins in `linqx-dev-loop`.

## What v0.2.0 adds
- **Parent-owned parameterized intake + immutable `request.md`**: saves the verbatim developer prompt plus raw work-item description, ACs, and comments to `.linqx/design/<work-item>/request.md` (prompt narrows/overrides ADO; newer comments override description) and hands it straight to Builder, Judge, and Diagnoser.
- **Stable core template + 4 pluggable section packs**: `ui-change`, `backend-service`, `cross-repo-integration`, and `ai-prompt-mcp` under `skills/linqx-design-doc/references/packs/`.
- **Mandatory Step 3c Verification Pass (7 audit checks)**: getter/symbol-aware search before `"not found (checked patterns: ...)"`, end-to-end UI click-handler tracing, live-code root-cause checks before punting feedback to Open questions, exact AC-wording vs. live-code checks (signed vs. absolute, units, scope), UAT/QA branch-pin rule, binary attachment logging (`UNREAD_ATTACHMENTS:`), and architecture graph drift enforcement (`GRAPH_DRIFT:`).
- **Independent 3-role, 5-round Builder / Judge / Diagnoser loop**:
  - **Design Builder** (`roles/design-builder.md`): writes/revises drafts in `review-vX.Y/round-N/draft.md`.
  - **Design Judge** (`roles/design-judge.md`): fresh, read-only sub-agent (`model: auto`, never resumed) checking **Criterion #0 (Raw-Request Fidelity)** and the **5-part Acceptance Bar** against live pinned code.
  - **Design Diagnoser** (`roles/design-diagnoser.md`): conditional (rounds 1–4 only) — runs only when a `FAIL_ID` repeats across rounds, `NEEDS_DIAGNOSIS: yes`, or `REQ_FIDELITY` fails. On a clear first-time non-`REQ_FIDELITY` FAIL, the Builder revises directly from the Judge's exact section + `file:line` feedback.
  - Round 5 is the final shot; a Round-5 FAIL pauses with `NEEDS_HUMAN` and surfaces `judge-report.md`.
- **Human sign-off**: explicit human approval (only after `JUDGE_VERDICT: PASS`) writes `.linqx/design/<work-item>/approved.md`. Publishing the approved doc is this plugin's job. The plugin runs only when a developer explicitly asks for a design doc, never from `linqx-dev-loop` or because a design doc is missing.

## What v0.2.1 adds
- **Fresh `status.md` `UPDATED:` timestamp**: `scripts/check-design.sh --touch-status <status.md>` atomically sets `UPDATED:` to the current ISO-8601 time; the parent runs it after every `status.md` write (every Judge round, Diagnoser invocation, promotion, and approval).
- **Top-of-doc `## Delta summary`**: the Builder writes a concise 5–10 line summary (delta vs. pinned codebase / raw request, and delta vs. previous version) after the Change log, so large specs are faster to review. `check-design.sh` requires it to be present before section 1 and non-empty.

## What v0.3.0 adds
- **Publish at sign-off**: Step 7 runs `scripts/publish-design.sh <story-id>` (`--dry-run` to preview), which publishes the approved doc to `docs/designs/<story-id>/approved.md` on the docs-only branch `docs/designs` through a temporary worktree, with no force-push and without switching or dirtying the developer's branch. The design doc is never committed to a feature branch. If `docs/designs` is missing or the push is rejected for permissions, it stops, keeps the local `.linqx/design/<story-id>/approved.md`, and says to ask Rishabh Suri or Srihari Vellaturi.
- **ADO attachment**: after asking the developer, the approved doc is attached to the ADO work item as an `AttachedFile`; if ADO tools are unavailable, the manual step is printed.

## What v0.4.0 adds
- **External API readiness blockers (`EXTERNAL_API_BLOCKERS:`)**: missing external API details, endpoints, credentials, or permissions/scopes (for example, marked `"Yet to provide"` or `"TBD"`) must be recorded in `notes.md`, flagged as explicit `BLOCKER:` items in `## Open questions`, and block Step 7 approval (enforced by both Design Judge Criterion #6 `EXTERNAL_API_GATE` and `check-design.sh --approved`).
- **Verified vendor permissions/scopes only**: only permissions or OAuth scopes actually listed in the vendor's official documentation may be named, with a doc citation; invented or guessed scopes fail Judge review.

## Layout
- `.cursor-plugin/plugin.json` — plugin manifest (`0.4.0`)
- `rules/linqx-design-doc.mdc` — companion rule (`alwaysApply: false`)
- `skills/linqx-design-doc/SKILL.md` — parent workflow (single source of truth)
- `skills/linqx-design-doc/roles/` — `design-builder.md`, `design-judge.md`, `design-diagnoser.md`
- `skills/linqx-design-doc/references/template.md` — stable core template
- `skills/linqx-design-doc/references/packs/` — `ui-change.md`, `backend-service.md`, `cross-repo-integration.md`, `ai-prompt-mcp.md`
- `skills/linqx-design-doc/references/output-files.md` — file layout, `status.md`, and `notes.md` markers
- `skills/linqx-design-doc/scripts/check-design.sh` — deterministic validator (Bash 3.2 compatible)
- `skills/linqx-design-doc/scripts/publish-design.sh` — Step 7 publish of `approved.md` to the `docs/designs` branch (Bash 3.2 compatible)
- `tests/` — automated test suite (`bash team-custom/linqx-design-doc/tests/run-all.sh`)
