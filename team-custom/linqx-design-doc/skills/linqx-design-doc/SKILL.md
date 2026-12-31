---
name: linqx-design-doc
description: "Use whenever a developer asks for a design document for a work item, user story, feature or change, in any wording, e.g. 'write a design doc for US 171447', 'create/draft a design doc', 'technical design for AB#...', 'TDD for US 123', 'design for this story', 'design this story', 'solution design'. The developer doesn't need to name this skill. Runs only when a design is explicitly asked for: never start it on its own from linqx-dev-loop, and never because a design doc is missing. Not for ADRs (linqx-adr) or architecture diagrams alone (c4-architecture)."
license: UNLICENSED
metadata:
  author: Rishabh Suri (LINQX team, WalkingTree Technologies)
  version: 0.4.0
---

# LINQX Technical Design Document (v0.4.0)

You are the **parent orchestrator** for `linqx-design-doc`. Produce a commit-pinned, line-cited, **Judge-verified** technical design document in the stable core template plus relevant section packs, and record it as `approved.md` after explicit human sign-off. Run this skill only when a developer explicitly asks for a design doc; never start it from `linqx-dev-loop` or because a design doc is missing.

## Strict ownership & separation of roles
- **Parent owns Steps 1, 2, 4a, and 7.** Sub-agents never chat with the developer, never re-fetch mutable ADO state, and never approve or promote a design.
- **Three separate sub-agent roles** (never collapsed into one agent):
  1. **Design Builder** ([roles/design-builder.md](roles/design-builder.md)) — inspects pinned code, runs the Step 3c Verification Pass, and writes/revises `review-vX.Y/round-N/draft.md`.
  2. **Design Judge** ([roles/design-judge.md](roles/design-judge.md)) — **fresh, read-only** sub-agent (`model: auto`, never resumed). Independently spot-checks live pinned code against `request.md` (Criterion #0 Raw-Request Fidelity) and the 5-part Acceptance Bar; writes `review-vX.Y/judge-report.md`.
  3. **Design Diagnoser** ([roles/design-diagnoser.md](roles/design-diagnoser.md)) — **conditional** (`model: auto`, rounds 1–4 only). Invoked ONLY when a `FAIL_ID` repeats across rounds, `NEEDS_DIAGNOSIS: yes`, or `REQ_FIDELITY` fails; writes `review-vX.Y/fix-plan.md`.
- **Read-only everywhere except `.linqx/design/<work-item>/`.** Never edit product code, never touch branches. The only writes outside it are at Step 7: publishing `approved.md` to the `docs/designs` branch, and (only after the developer agrees) attaching it to the ADO work item.

## Workflow

### Step 1 — Parameterized Intake & Immutable `request.md` (Parent)
1. Ensure `.linqx/` is in `.git/info/exclude` (never commit `.linqx/`). Create `.linqx/design/<work-item>/`.
2. Read the work item (read-only via ADO MCP or the developer's prompt): title, type, state, parent, related items, acceptance criteria, and chronological comments.
3. Build the structured intake block:
   - `work_item_id`, `work_item_source` (`ado` | `prompt-only` | `other`), `work_item_type` (`user-story` | `bug` | `task` | `feature`)
   - `target_repos[]` (list of repos; filled with `pin_branch`, `pin_sha`, `pin_reason` in Step 2)
   - `feedback_sources[]` (ADO comments, UAT feedback, attachments)
   - `section_packs[]` — select 0+ packs from `references/packs/`:
     - `ui-change` ([references/packs/ui-change.md](references/packs/ui-change.md))
     - `backend-service` ([references/packs/backend-service.md](references/packs/backend-service.md))
     - `cross-repo-integration` ([references/packs/cross-repo-integration.md](references/packs/cross-repo-integration.md))
     - `ai-prompt-mcp` ([references/packs/ai-prompt-mcp.md](references/packs/ai-prompt-mcp.md))
     - `none` for minimal/general single-component work items.
4. **Write immutable `.linqx/design/<work-item>/request.md`** containing:
   - Explicit precedence rule: **Developer prompt narrows or overrides ADO description/ACs; newer ADO comments override older description/ACs.**
   - The parameterized intake block.
   - The **verbatim developer prompt** (never summarized or paraphrased).
   - The **raw ADO story, ACs, and chronological comments**.
   - **Pass `request.md` directly to Builder, Judge, and Diagnoser — never only an intake summary.**
5. **Binary attachment rule:** Attempt text extraction where possible (PDF/DOCX/text). For any binary attachment (screenshot, video, unreadable PDF/PPTX) that cannot be read, log its filename, date, and potential impact under `UNREAD_ATTACHMENTS:` in `notes.md`, and raise an Open question when it may contain ACs, mockups, or UAT evidence.

### Step 2 — Branch & Commit Pin + Read-Only Graph Lookup (Parent)
1. **Branch pin:** For which branch to pin, follow **linqx-branching-strategy** (LINQX repos) or the branch the developer names. Record the pinned branch and `pin_reason` in `request.md`.
2. **UAT/QA branch-pin rule:** When the work item or comments show the feature is already deployed to UAT/QA and absent from `unified_production`, pin the UAT/QA branch (`origin/unified_uat` or `origin/unified_qa`), record `pin_reason: uat-deployed` in `request.md`, `status.md`, and `notes.md`, and add an Open question asking the developer to confirm the pin.
3. Record exact `<repo> @ <sha> (<branch>, committed <date>, pin_reason: ...)` for every target repo. Run `git fetch` read-only if needed; never check out or switch branches.
4. **Read-only architecture graph lookup:** If `graph/` exists in any pinned repo, inspect `graph/_modules.yaml` and relevant `graph/<module>.yaml` files to map touched modules and cross-repo edges. Record any mismatch between `graph/` and live pinned code under `GRAPH_DRIFT:` in `notes.md` (use `GRAPH_DRIFT: none` when clean).
5. Initialize `status.md` and `notes.md` per [references/output-files.md](references/output-files.md).
6. **`status.md` timestamp rule (every write):** whenever you create or update `status.md` — initialization, every Judge round, every Diagnoser invocation, promotion, `NEEDS_HUMAN`, a revision bump, and approval — finish that write by running `bash <skill-dir>/scripts/check-design.sh --touch-status .linqx/design/<work-item>/status.md`. It atomically sets `UPDATED:` to the current ISO-8601 time (`date '+%Y-%m-%dT%H:%M:%S%z'`). Never carry an earlier `UPDATED:` value over from a previous write.

### Step 3 — Evidence Gathering & Mandatory Step 3c Verification Pass (Design Builder)
Dispatch the **Design Builder** ([roles/design-builder.md](roles/design-builder.md)) with `model: auto`, `request.md`, `notes.md`, pinned SHAs, [references/template.md](references/template.md), and the active pack files from `references/packs/`.

Before emitting any draft, the Builder **must** complete **Step 3c — Mandatory Verification Pass (all 7 audit checks)**:
1. **Getter / symbol-aware search before `"not found"`:** Search language idioms (Java `get<Field>()` / `set<Field>()` / `is<Field>()`, TypeScript aliases/re-exports, Python dict keys/attrs) across source AND test files before claiming code or tests are missing. Every `"not found"` claim **must** include `(checked patterns: <patterns>)`.
2. **End-to-end UI click/event handler tracing:** Trace every UI action from template binding (`(click)`, `(ngSubmit)`, etc.) → component method → actual execution (client-side library such as `html2canvas`/`jsPDF` vs. HTTP service → backend endpoint). Never guess which backend endpoint a button calls.
3. **Live-code root-cause check before Open questions:** Before punting user/UAT/comment feedback to `## Open questions`, inspect live pinned code to see if the root cause is already visible in code; if it is, cite `file:line` and state the concrete root cause.
4. **Exact AC-wording vs. live-code check:** Never mark an AC `"Already present"` without quoting the exact AC wording alongside live `file:line` evidence and verifying semantics (signed vs. absolute values, units, rounding, scope/filters). Ensure Section 4 and Section 6 UAT checklist agree semantically.
5. **UAT/QA pin rule recorded:** If `pin_reason: uat-deployed`, document it in metadata `Codebase` and raise confirmation in `## Open questions`.
6. **Binary attachment rule recorded:** Mirror every non-`none` `UNREAD_ATTACHMENTS:` entry from `notes.md` into `## Open questions`.
7. **Graph drift recorded:** Mirror every non-`none` `GRAPH_DRIFT:` entry from `notes.md` into `## Open questions`.
8. **Verify or mark unverified:** Every current-state or gap claim must either carry a pinned `file:line` citation, `not found (checked patterns: ...)`, or an explicit `unverified (<reason>)` label.
9. **External API readiness blockers & verified vendor permissions/scopes:** Before implementation starts, scan `request.md` for any external/vendor API dependency. If API details, endpoints, credentials, or permissions/scopes are missing or marked `"Yet to provide"` / `"TBD"`, record them under `EXTERNAL_API_BLOCKERS:` in `notes.md` and flag each as an explicit `BLOCKER:` in `## Open questions` (and in `## Delta summary`). Unresolved external API blockers **block the design from being approved as ready** in Step 7. **Only name permissions or OAuth scopes that the vendor's official documentation actually lists, and cite the doc** (URL or section); never invent or guess a permission/scope.

### Step 4 — Draft & Deterministic Check (Design Builder + Parent)
- **Step 4a (Parent):** Ensure `review-vX.Y/round-N/` exists.
- **Builder** writes the draft to `.linqx/design/<work-item>/review-vX.Y/round-N/draft.md` (internal rounds never burn `design-v0.1.md`..`v0.5.md`), always including a concise `## Delta summary` at the top (see [references/template.md](references/template.md)).
- Run `bash <skill-dir>/scripts/check-design.sh --notes .linqx/design/<work-item>/notes.md .linqx/design/<work-item>/review-vX.Y/round-N/draft.md` and capture its output for the Judge.

### Step 5b — Independent 3-Role, 5-Round Builder / Judge / Diagnoser Loop (Parent)
*(Replaces Superpowers' removed `spec-document-reviewer-prompt.md`.)*

For `round = 1..5`:
1. **Dispatch fresh read-only Design Judge** ([roles/design-judge.md](roles/design-judge.md), `model: auto`, **never resumed**).
   - Give it ONLY: `request.md`, pinned repo SHAs, `review-vX.Y/round-N/draft.md`, `notes.md`, `check-design.sh --notes` output, and (on Round 2+ only) the prior round's `FAIL_IDS` list (never Builder prose or reasoning).
   - Judge writes `review-vX.Y/round-N/judge-report.md` (also mirrored to `review-vX.Y/judge-report.md`) with `JUDGE_VERDICT: PASS | FAIL`, `FAIL_IDS`, and `NEEDS_DIAGNOSIS: yes | no`.
2. **Update `status.md`** with `JUDGE_VERDICT`, `JUDGE_ROUND: N`, and `DIAGNOSER_INVOKED`, then refresh `UPDATED:` with `check-design.sh --touch-status`.
3. **If `JUDGE_VERDICT: PASS`:**
   - Promote `review-vX.Y/round-N/draft.md` → `.linqx/design/<work-item>/design-vX.Y.md` (with `| Judge verdict | PASS (round N, <date>) |`).
   - Proceed to **Step 6 (Present to Developer)**.
4. **If `JUDGE_VERDICT: FAIL` and `round < 5`:**
   - **Conditional Design Diagnoser trigger:** Invoke **Design Diagnoser** ([roles/design-diagnoser.md](roles/design-diagnoser.md), `model: auto`) **ONLY** when:
     - (a) any `FAIL_ID` repeats from an earlier round, OR
     - (b) Judge emitted `NEEDS_DIAGNOSIS: yes`, OR
     - (c) a `REQ_FIDELITY` failure occurred.
   - When invoked, Diagnoser writes `review-vX.Y/round-N/fix-plan.md` (mirrored to `review-vX.Y/fix-plan.md`); Builder revises into `round-(N+1)/draft.md` following `fix-plan.md`. Record the invocation in `status.md` `DIAGNOSER_INVOKED` and refresh `UPDATED:` with `check-design.sh --touch-status`.
   - **On a clear, first-time non-`REQ_FIDELITY` FAIL** (`NEEDS_DIAGNOSIS: no`, no repeated `FAIL_ID`): skip Diagnoser and send Builder directly back to revise into `round-(N+1)/draft.md` using the Judge's exact `§X.Y:L#` and code `path:L#` feedback.
5. **If `JUDGE_VERDICT: FAIL` and `round == 5`:**
   - Round 5 is the final shot. Set `STATUS: NEEDS_HUMAN` in `status.md`, copy `round-5/draft.md` to `design-vX.Y.md` (keeping `Judge verdict: FAIL (round 5, <date>)`), and surface `review-vX.Y/judge-report.md` to the developer. **Do not proceed to Step 7.**

### Step 6 — Present Passing Draft to Developer (Parent)
Only a `JUDGE_VERDICT: PASS` document is presented for human review. Show:
- Link/path to `design-vX.Y.md`, pinned SHAs, active `Section packs`, Judge round count, and any Open questions.
- Ask for explicit approval or revision feedback. If the developer requests changes, bump to `v0.(Y+1)` and run a fresh `review-v0.(Y+1)/` loop.

### Step 7 — Human Sign-Off & `linqx-dev-loop` Handoff (Parent)
Allowed **ONLY** when `JUDGE_VERDICT: PASS`, **zero** unresolved external API / credential / permission `BLOCKER:` items remain (in `notes.md` `EXTERNAL_API_BLOCKERS:` or `## Open questions`), AND the developer gives explicit approval (never self-approve):
1. Update the passing `design-vX.Y.md` metadata:
   - `| Status | Approved, **vX.Y** |`
   - `| Judge verdict | PASS (round N, <date>) |`
2. Write `.linqx/design/<work-item>/approved.md` and verify it passes `bash <skill-dir>/scripts/check-design.sh --approved --notes .linqx/design/<work-item>/notes.md .linqx/design/<work-item>/approved.md`.
3. Update `status.md`: `STATUS: APPROVED`, `APPROVED_BY: <developer>`, `APPROVED_AT: <ISO-8601>`, then refresh `UPDATED:` with `check-design.sh --touch-status`.
4. **Publish to the `docs/designs` branch** (this plugin's job). Never commit the design doc to a feature branch. Run, from the target repo (e.g. `frac-pro-ops`):
   ```bash
   bash <skill-dir>/scripts/publish-design.sh <story-id> [--dry-run]
   ```
   It checks that `.linqx/design/<story-id>/approved.md` is approved and Judge-passed, fetches `origin/docs/designs`, and commits the file as `docs/designs/<story-id>/approved.md` in a temporary detached worktree (message `docs(design): publish approved design for <story-id> vX.Y`). It then pushes to `docs/designs` only, never with force. The developer's working branch and tree are not switched or dirtied. Use `--dry-run` first to preview.
   - `RESULT: PUBLISHED` or `RESULT: UNCHANGED`: done.
   - Branch `docs/designs` missing: it stops and does not create it. Tell the developer and ask Rishabh Suri or Srihari Vellaturi to create it.
   - Push rejected for permissions: only Rishabh Suri and Srihari Vellaturi can push to `docs/designs`. Tell the developer to ask one of them to publish it. The local `.linqx/design/<story-id>/approved.md` is kept.
5. **Attach to the ADO work item:** the script prints an `ADO_ATTACH:` line. **Ask the developer before writing to ADO.** If they agree and ADO MCP or REST tools are available, upload `.linqx/design/<story-id>/approved.md` as an attachment and link it to the work item as an `AttachedFile`. If the tools are unavailable, give the developer the manual step: attach the file to the work item in Azure DevOps.
