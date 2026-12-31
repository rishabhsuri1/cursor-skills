# linqx-design-doc output files (v0.4.0)

## Working folder: `.linqx/design/<work-item>/` (local, git-ignored)

The parent ensures `.linqx/` is listed in `.git/info/exclude` before writing anything. Never commit `.linqx/`.

```
.linqx/design/<work-item>/
  request.md                    # IMMUTABLE verbatim developer prompt + raw ADO story/ACs/comments + intake block
  status.md                     # current version, pins, section packs, Judge verdict/round, approval metadata
  notes.md                      # read-only intake notes, graph lookup, deterministic GRAPH_DRIFT & UNREAD_ATTACHMENTS markers
  review-v0.1/
    round-1/
      draft.md                  # internal Builder draft for round 1 (never burns design-v0.X.md)
      judge-report.md           # fresh read-only Judge report for round 1
      fix-plan.md               # Diagnoser fix plan (only if conditional Diagnoser triggered)
    round-2/
      draft.md
      judge-report.md
    judge-report.md             # copy/pointer of the latest (or passing) round's judge-report.md for v0.1
    fix-plan.md                 # latest Diagnoser fix plan (if any)
  design-v0.1.md                # promoted ONLY after JUDGE_VERDICT: PASS (or surfaced on NEEDS_HUMAN)
  design-v0.2.md                # revision after developer feedback (goes through review-v0.2/ Judge loop)
  approved.md                   # written at Step 7 on explicit human approval; kept locally after publishing
```

### `request.md` (immutable, parent-owned)
Written once in Step 1 before any sub-agent runs, never edited by Builder, Judge, or Diagnoser.
Contains:
1. **Precedence rule**: *Developer prompt narrows or overrides ADO description/ACs; newer ADO comments override older description/ACs.*
2. **Parameterized intake block**:
   - `work_item_id`, `work_item_source` (`ado` | `prompt-only` | `other`), `work_item_type` (`user-story` | `bug` | `task` | `feature`)
   - `target_repos[]` (`repo`, `pin_branch`, `pin_sha`, `pin_reason`)
   - `feedback_sources[]` (ADO comments, UAT notes, attachments)
   - `section_packs[]` (`ui-change`, `backend-service`, `cross-repo-integration`, `ai-prompt-mcp`, or `none`)
3. **Verbatim developer prompt** (exact text, never summarized or paraphrased).
4. **Raw work-item content** (ADO title, description, ACs, and chronological comments verbatim).

### `status.md`
```markdown
WORK_ITEM: <id>
TITLE: <title>
VERSION: v0.1
STATUS: DRAFT | IN_REVIEW | NEEDS_HUMAN | APPROVED
SECTION_PACKS: ui-change, backend-service
JUDGE_VERDICT: PENDING | PASS | FAIL
JUDGE_ROUND: 1
DIAGNOSER_INVOKED: no | yes (rounds: 2)
PINS: <repo>@<sha> (<branch>, pin_reason: default|uat-deployed|custom)
APPROVED_BY: none | <developer name / handle>
APPROVED_AT: none | <ISO-8601 with timezone>
UPDATED: <ISO-8601 with timezone>
```
`UPDATED:` is the time of the **latest** `status.md` write, never an earlier one. After **every** write to `status.md` (initialization, every Judge round, every Diagnoser invocation, promotion to `design-vX.Y.md`, `NEEDS_HUMAN`, revision bump, and approval), the parent runs:
```bash
bash <skill-dir>/scripts/check-design.sh --touch-status .linqx/design/<work-item>/status.md
```
which atomically rewrites `UPDATED:` with `date '+%Y-%m-%dT%H:%M:%S%z'` (adds the line if missing) and prints the new value.

### `notes.md` deterministic markers (checked by `check-design.sh --notes`)
Include these exact top-level lines in `notes.md` (use `none` when there is nothing to report):
```markdown
GRAPH_DRIFT: none | <one-line summary of each graph vs. pinned-code mismatch>
UNREAD_ATTACHMENTS: none | <filename (date, impact)>
EXTERNAL_API_BLOCKERS: none | <missing external API details, credentials, or permissions/scopes>
PIN_REASON: default | uat-deployed (<reason>) | custom (<reason>)
```
When `GRAPH_DRIFT:` is anything other than `none`, `check-design.sh --notes` requires `## Open questions` in the design doc to mention graph drift.
When `UNREAD_ATTACHMENTS:` is anything other than `none`, `check-design.sh --notes` requires `## Open questions` to mention the unread attachment.

### `review-vX.Y/judge-report.md` required fields
```markdown
JUDGE_VERDICT: PASS | FAIL
ROUND: <1..5>
FAIL_IDS: none | F1[REQ_FIDELITY], F2[SEC2_CONTRADICTION]
NEEDS_DIAGNOSIS: no | yes
```

## Approved handoff: `.linqx/design/<story-id>/approved.md` → `docs/designs` branch `docs/designs/<story-id>/approved.md`

- **Step 7 (Human Sign-Off)** runs ONLY when `JUDGE_VERDICT: PASS` and the developer explicitly approves.
- Step 7 writes `.linqx/design/<work-item>/approved.md` with `| Status | Approved, **vX.Y** |` and `| Judge verdict | PASS (round N, <date>) |` and updates `status.md` (`STATUS: APPROVED`, `APPROVED_BY`, `APPROVED_AT`).
- Step 7 then publishes it with `scripts/publish-design.sh <story-id>` to `docs/designs/<story-id>/approved.md` on the docs-only branch `docs/designs` of the target repo (temporary worktree, no force-push, never committed to a feature branch). If the branch is missing or the push is rejected for permissions, the local `.linqx/design/<story-id>/approved.md` is kept and the developer is told to ask Rishabh Suri or Srihari Vellaturi. Publishing the approved doc is `linqx-design-doc`'s job; no other plugin commits it.
- After asking the developer, Step 7 attaches `approved.md` to the ADO work item as an `AttachedFile` (or gives the manual step if ADO tools are unavailable).
- For multi-repo stories, the secondary repo's `linqx-dev-loop` can be pointed at the primary repo's approved design with `--design-path` when looking it up at start.
