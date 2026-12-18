# PR review progress and audit format

Run data lives in `.linqx/pr-review/<repo>-<pr-id>/` in the workspace. It must remain untracked and must never be pushed or attached to the PR. Add the directory to local Git exclude when necessary; only add a repository `.gitignore` entry if audit files are accidentally staged.

## Progress header

Write each field exactly once:
```
# linqx-pr-review progress
ADO_ORG: <organization>
ADO_PROJECT: <project>
REPOSITORY: <repository name or ID>
PR_ID: <numeric ID>
SOURCE_REF: <refs/heads/...>
TARGET_REF: <refs/heads/...>
INITIAL_SHA: <full source SHA at intake>
STARTED: <ISO 8601 timestamp>
```

Append a state line on each transition; the **last** line is authoritative:
```
STATE: RUNNING | iteration: 1 | stage: review
STATE: PAUSED | iteration: 1 | waiting_on: developer | question: <short>
STATE: STOPPED | iteration: 3 | reason: iteration-cap
STATE: COMPLETE | iteration: 2 | decision: CLEAN | vote: not-requested
```

Allowed stages: `intake`, `review`, `resolve`, `validate`, `publish`, `final-gate`, `vote`.
Allowed waiting roles: `developer`, `ado-mcp`, `resolver`, `reviewer`, `validation`.
Allowed stop reasons: `iteration-cap`, `blocked`, `needs-human`, `stale-pr`, `ado-error`, `validation-failed`, `reviewer-error`.

The progress file is a pointer/state machine only. Detailed facts belong in iteration reports.

## Directory layout

```
.linqx/pr-review/<repo>-<pr-id>/
├── progress.md
├── audit.json
├── findings.json
├── iteration-1/
│   ├── intake.json
│   ├── reviewer-report.md
│   ├── resolver-report.md       (only when Resolver ran)
│   └── validation-report.md     (exact command, exit, summary per check)
└── iteration-2/...
```

`findings.json` is the Controller-owned ledger. Each finding has an ID, severity, category, path/line, first-seen iteration, latest evidence, status (`open`, `resolved-verified`, `regressed`, `not-reproducible`, `needs-human`), and ADO thread ID if published. A finding becomes resolved only after a fresh Reviewer verifies it. Never let Reviewer or Resolver edit this ledger.

Each `intake.json` records PR/repository IDs, source and target refs, full source and target SHAs, PR iteration, changed paths and retrieval time. Each Reviewer report includes the SHA it reviewed and its decision. Resolver evidence and validation results are separate and do not constitute a Reviewer verdict.

`audit.json` is append-only event history. Record timestamps, iteration, event type, source/target SHA, actor/role, tool operation name, result, report path, and error summary if any. Never write credentials, authorization headers, secrets, or full source file contents.

## Resume rules

1. Validate the header and last state with `scripts/check-progress.sh`.
2. Re-fetch ADO PR details before resuming; compare the source and target SHAs with the last iteration.
3. If either SHA changed, retain earlier artifacts, start a new iteration, and obtain a fresh Reviewer verdict.
4. Before retrying a failed or interrupted mutating ADO operation, read current ADO state and avoid duplicate comments/votes.
5. A malformed ledger, inconsistent SHA, unknown state, or uncertain write outcome requires human reconciliation; do not repair by guessing.
