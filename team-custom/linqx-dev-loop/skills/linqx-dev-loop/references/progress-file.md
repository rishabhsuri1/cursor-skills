# Progress ledger spec (`progress.md`)

The ledger is the loop's memory. The parent writes it as the loop runs, so the loop survives context compaction, a crashed session or a resume days later. Whatever the ledger says wins over memory and chat. (The idea comes from the Superpowers progress-file pattern. The format here is LINQX's own.)

## 1. Location and ignore

- Path: `.linqx/dev-loop/<work-item>/progress.md` in the working repo (frac-pro-ops or chat-ai). `<work-item>` is the bare ADO ID, e.g. `.linqx/dev-loop/164772/`. This folder is `LOOP_DIR` in SKILL.md and the role files.
- Never committed or pushed. At `S1 REQUEST` (the first thing the loop does) the parent adds `.linqx/` to `.git/info/exclude` automatically if `git check-ignore .linqx` says it isn't ignored (decided: `.git/info/exclude`, local to the clone). Only if a ledger file ever shows up staged (`git diff --cached --name-only` lists `.linqx/`) does the parent unstage it and add a `.linqx/` line to `.gitignore`, which then goes through the normal commit with the developer's confirmation.
- One ledger per work item. A second loop on the same work item starts only after the first is `PASSED` or `STOPPED`. Archive the old folder as `.linqx/dev-loop/<work-item>-<YYYYMMDD-HHMM>/` first.

## 2. Header

Created at the start of `S1 REQUEST`, as the first block of the file, so that every human wait can be saved from the very first question. `BRANCH`, `BASE`, `BASE_BRANCH` and `TARGET` start as `pending`:

```
# linqx-dev-loop ledger
WORK_ITEM: <ADO id>
REPO: <frac-pro-ops|chat-ai>
BRANCH: <work branch: <id>-<short-desc> (frac-pro-ops) | story/us-<id>-<short-desc> (chat-ai)>
BASE: <full 40-char sha, set at S3 BASE | pending>
BASE_BRANCH: <branch the work branch was cut from, recorded at S2: unified_production for frac-pro-ops, the checked-out branch for chat-ai>
TARGET: <PR target: release_<env> for frac-pro-ops | BASE_BRANCH for chat-ai>
CAP: 3
STARTED: <ISO 8601 time, Asia/Calcutta, e.g. 2026-12-11T15:40+05:30>
STATE: <RUNNING|PAUSED|PASSED|STOPPED>
WAITING_ON: <none|builder|diagnoser|criteria|branch|pr-confirm>
STOP_REASON: <none|cap|blocked|ended-by-human>
```

`BRANCH`, `BASE_BRANCH`, `BASE` and `TARGET` are set once, from `pending` to their value, during setup (S2, S3, S4 HEADER). After that only `STATE`, `WAITING_ON` and `STOP_REASON` may change, and only by editing their value in place. Allowed combinations:

| STATE | WAITING_ON | STOP_REASON |
|---|---|---|
| RUNNING | none | none |
| PAUSED | builder, diagnoser, criteria, branch or pr-confirm | none |
| PASSED | none | none |
| STOPPED | none | cap, blocked or ended-by-human |

## 3. Body lines (append-only)

Everything below the header is **append-only**: one line per event, never edited, reordered or deleted. Only the **parent** writes the ledger. Sub-agents never open or write it. The parent copies earlier per-pass lines into the Diagnoser brief as `{{PRIOR_PASS_LINES}}`.

### 3.1 State marker (appended before a state starts)
```
Setup > <S1 REQUEST|S2 BRANCH|S3 BASE|S4 HEADER|W1 WAIT|W2 ANSWER>
Pass N/3 > <P0 START|P1 BUILDER|P2 GATE|P3 DIFF|P4 JUDGE|P5 PR|P6 DIAGNOSER|W1 WAIT|W2 ANSWER>
```
The ledger exists from the start of S1, so the `Setup > S1 REQUEST` marker is its first body line.

### 3.2 Per-pass line (appended when a pass closes)
```
Pass N/3 | builder: <DONE|DONE_WITH_CONCERNS|BLOCKED> | commits: <short shas, comma-separated|none> | validation: <PASS|FAIL|n/a> | sonar: <skipped|pass|fail|n/a> | judge: <YES|NO|n/a> <met>/<total> | diagnoser: <FIXABLE|NEEDS_HUMAN|n/a> <items> | head: <short sha> | note: <one line>
```
- The values come from the sub-agents' status lines: Builder `STATUS`, `commits` and `sonar`; `validation` is the last line of the script's `validation-report.md` (read by the parent at P2), and only counts if the report's `HEAD:` equals the HEAD used for `diff.patch` (P3); Judge `VERDICT` and `criteria`; Diagnoser `DIAGNOSIS` and `items`. `head` comes from P3.
- It's written in exactly four cases: after a pass (script `OVERALL: PASS` and Judge YES, `diagnoser: n/a`); after a Diagnoser `FIXABLE` (pass 1 or 2); after a failed pass 3 (Judge NO or script FAIL), with `diagnoser: n/a` because the Diagnoser doesn't run after pass 3; and after a Builder `BLOCKED` (everything after `builder:` is `n/a`, except `head`).
- It is **never** written for a pause. The Builder status recorded is its last one in that pass (a `NEEDS_CONTEXT` followed by `DONE` is recorded as `DONE`).
- **Pass count = number of per-pass lines.** That's how the parent enforces the cap.
- **Why the cap is 3 total passes.** It bounds cost and rules out endless loops. It also balances thoroughness: pass 2 fixes what the Diagnoser found in pass 1, pass 3 is the last chance to fix what pass 2 missed, and a third failure usually means the request, the acceptance criteria or the design needs a human, not a fourth attempt. This echoes Superpowers' systematic-debugging ("3+ fixes failed: question the architecture"). It **deliberately differs** from Superpowers' subagent-driven-development, which repeats review and fix "until approved" with no number; here the developer, not the loop, decides what happens after a `cap` stop. A pause for human input never uses a pass up (a pass counts only once its per-pass line is written), so the cap limits attempts, not conversation.

### 3.3 Event lines
```
<Setup|Pass N/3>: PAUSED <builder|diagnoser|criteria|branch|pr-confirm> | questions: <n>
<Setup|Pass N/3>: HUMAN_INPUT <ISO time, Asia/Calcutta> | role: <role> | decision: <resume|end|yes|no> | saved: <pass-N/human-input.md|setup-input.md>
Pass N/3: agent restarted: <builder|diagnoser>, resume not possible
PR: <url> | opened: <ISO time, Asia/Calcutta>
PR: pending manual creation | source: <branch> | target: <branch> | recorded: <ISO time, Asia/Calcutta>
PR: declined by developer | source: <branch> | target: <branch|none> | recorded: <ISO time, Asia/Calcutta>
STOPPED: <cap|blocked|ended-by-human> | pass: N | last judge: <path to judge-report.md|none> | branch state: head <sha>, <k> commits since BASE, uncommitted <yes|no>, pushed no
```
`decision` is `resume` or `end` for every role except `pr-confirm`, which is `yes` or `no`. Waits during setup use `Setup` and `setup-input.md`; a `pr-confirm` wait uses the last pass's `human-input.md`. The questions stay in a file, by role: `builder-report.md` (builder), `fix-plan.md` (diagnoser), `request.md` under "Open questions" (criteria), `branch-proposal.md` (branch), `pr-draft.md` (pr-confirm). The answers go in `human-input.md` or `setup-input.md`, never in the ledger. `STOPPED: … | pass: 0` is a stop during setup.

## 4. Per-pass folder layout

```
.linqx/dev-loop/<work-item>/
├── progress.md            ledger (this spec)
├── request.md             raw request, then AC1..ACn and "Open questions" (S1)
├── branch-proposal.md     exact base and work branch names awaiting confirmation (S2)
├── setup-input.md         developer's answers during setup (only if paused)
├── pr-draft.md            PR title, description, source, target (parent, at P5)
├── pass-1/
│   ├── builder-brief.md       parent → Builder
│   ├── builder-report.md      Builder (never shown to the Judge)
│   ├── validation-report.md   generated by validate.sh (never hand-written), ends with OVERALL: PASS|FAIL
│   ├── logs/                  validate.sh raw logs, one per check
│   ├── diff.patch             parent, git diff BASE..HEAD
│   ├── judge-brief.md         parent → fresh Judge
│   ├── judge-report.md        Judge (functionality only), ends with OVERALL: YES|NO
│   ├── diagnoser-brief.md     parent → Diagnoser (after pass 1 or 2 only)
│   ├── fix-plan.md            Diagnoser (after pass 1 or 2 only)
│   └── human-input.md         parent, developer's answers verbatim (only if paused)
├── pass-2/ …
└── pass-3/ …
```
A state that's redone after a resume overwrites its own output files in the current `pass-N/` only. `human-input.md` is only ever appended to, one `## <ISO time> (<role>)` section per answer.

## 5. Resume algorithm

Run this after context loss, a new session, or when the developer says "resume the loop for <id>":
1. Open `.linqx/dev-loop/<id>/progress.md`. If it doesn't exist, or fails a validation rule (section 7), stop and tell the developer what's wrong.
2. Read the header. Unless BRANCH or BASE is still `pending` (setup), `git checkout <BRANCH>`, then check `git merge-base --is-ancestor <BASE> HEAD`. If that fails, stop and ask.
3. Count the per-pass lines (P) and find the last state marker after the last per-pass line (M).
4. Branch on `STATE`:
   - `PASSED` or `STOPPED`: the loop is over. Report the result from the ledger. Don't restart it (`cap` is final).
   - `PAUSED`: look for a `HUMAN_INPUT` line after the last `PAUSED` line.
     - None: re-post the questions from the file for WAITING_ON (section 3.3), using the pass in the last `PAUSED` line, and keep waiting. For `pr-confirm`, re-ask "Raise this PR?" from `pr-draft.md`.
     - Found: carry on from `W2 ANSWER` with its decision, resuming the state that raised the wait (the marker before `W1 WAIT`).
   - `RUNNING`: N = P + 1. If N > 3, go to `STOP cap`. Otherwise restart at M from its beginning (P0 if there's no marker for pass N yet). A half-finished state's outputs are redone, never trusted. Marker `P5 PR` (RUNNING) redoes the PR step, which checks the ADO MCP for an existing PR from the source branch before creating one.
5. Re-read SKILL.md's state machine and the role file for the next dispatch, then continue.

## 6. Worked examples

### 6.1 Two passes, passes (with no pause)
```
# linqx-dev-loop ledger
WORK_ITEM: 164772
REPO: frac-pro-ops
BRANCH: 164772-fix-chemical-sync-conflict
BASE: 3f9c2a1e0b7d4c6a8e5f1029384756abcdef0123
BASE_BRANCH: unified_production
TARGET: release_qa
CAP: 3
STARTED: 2026-12-11T15:40+05:30
STATE: PASSED
WAITING_ON: none
STOP_REASON: none
Setup > S1 REQUEST
Setup > S2 BRANCH
Setup > S3 BASE
Setup > S4 HEADER
Pass 1/3 > P0 START
Pass 1/3 > P1 BUILDER
Pass 1/3 > P2 GATE
Pass 1/3 > P3 DIFF
Pass 1/3 > P4 JUDGE
Pass 1/3 > P6 DIAGNOSER
Pass 1/3 | builder: DONE | commits: a1b2c3d,b2c3d4e | validation: FAIL | sonar: skipped | judge: NO 2/3 | diagnoser: FIXABLE 2 | head: b2c3d4e | note: AC3 409 path missing; A2[ui] test failing
Pass 2/3 > P0 START
Pass 2/3 > P1 BUILDER
Pass 2/3 > P2 GATE
Pass 2/3 > P3 DIFF
Pass 2/3 > P4 JUDGE
Pass 2/3 | builder: DONE | commits: c3d4e5f | validation: PASS | sonar: skipped | judge: YES 3/3 | diagnoser: n/a | head: c3d4e5f | note: all criteria met
Pass 2/3 > P5 PR
PR: pending manual creation | source: 164772-fix-chemical-sync-conflict | target: release_qa | recorded: 2026-12-11T16:35+05:30
```
(`PR: <url>` when the ADO MCP created it; `PR: pending manual creation` when the ADO MCP isn't available (title and description are in `pr-draft.md`); `PR: declined by developer` when the developer answered no to "raise this PR?". STATE is `PASSED` in all three.)

### 6.2 A pause, then resumed (body lines only, pass 2)
```
Pass 2/3 > P6 DIAGNOSER
Pass 2/3 > W1 WAIT
Pass 2/3: PAUSED diagnoser | questions: 1
Pass 2/3 > W2 ANSWER
Pass 2/3: HUMAN_INPUT 2026-12-11T17:05+05:30 | role: diagnoser | decision: resume | saved: pass-2/human-input.md
Pass 2/3 > P6 DIAGNOSER
Pass 2/3 | builder: DONE | commits: d4e5f60 | validation: PASS | sonar: skipped | judge: NO 2/3 | diagnoser: FIXABLE 1 | head: d4e5f60 | note: AC2 ambiguity resolved by developer (pass-2/human-input.md)
Pass 3/3 > P0 START
```
While paused, the header read `STATE: PAUSED`, `WAITING_ON: diagnoser`. If the developer had said end, the next lines would have been `Pass 2/3: HUMAN_INPUT … | decision: end | …`, then `STOPPED: ended-by-human | pass: 2 | …`, with `STATE: STOPPED`, `STOP_REASON: ended-by-human`. A Builder `NEEDS_CONTEXT` pause looks the same, with role `builder`, and resumes at `P1 BUILDER` of the same pass.

### 6.3 Three passes, cap reached (body lines only)
```
Pass 1/3 | builder: DONE | commits: a1b2c3d | validation: FAIL | sonar: skipped | judge: NO 1/2 | diagnoser: FIXABLE 2 | head: a1b2c3d | note: A2 tests failing; AC2 missing
Pass 2/3 | builder: DONE_WITH_CONCERNS | commits: b2c3d4e | validation: PASS | sonar: skipped | judge: NO 1/2 | diagnoser: FIXABLE 1 | head: b2c3d4e | note: AC2 partial (repeat)
Pass 3/3 | builder: DONE | commits: c3d4e5f | validation: PASS | sonar: skipped | judge: NO 1/2 | diagnoser: n/a | head: c3d4e5f | note: AC2 still not met
STOPPED: cap | pass: 3 | last judge: pass-3/judge-report.md | branch state: head c3d4e5f, 3 commits since BASE, uncommitted no, pushed no
```
The Diagnoser doesn't run after pass 3, so there's no pass-3 fix plan; the exhaustion report uses the pass-3 Judge report.

### 6.4 chat-ai (header and PR line)
```
WORK_ITEM: 165423
REPO: chat-ai
BRANCH: story/us-165423-genie-sql-fallback
BASE: 9d8c7b6a5f4e3d2c1b0a99887766554433221100
BASE_BRANCH: xena-qa
TARGET: xena-qa
...
PR: <url> | opened: 2026-12-11T18:10+05:30
```
`BASE_BRANCH` is whatever branch was checked out when S2 cut the work branch (here `xena-qa`), and the PR goes back into it.

### 6.5 Setup and PR waits (body lines only)
```
Setup > S1 REQUEST
Setup > W1 WAIT
Setup: PAUSED criteria | questions: 2
Setup > W2 ANSWER
Setup: HUMAN_INPUT 2026-12-11T15:50+05:30 | role: criteria | decision: resume | saved: setup-input.md
Setup > S1 REQUEST
...
Pass 1/3 | builder: DONE | ... | judge: YES 3/3 | diagnoser: n/a | head: c3d4e5f | note: all criteria met
Pass 1/3 > P5 PR
Pass 1/3 > W1 WAIT
Pass 1/3: PAUSED pr-confirm | questions: 1
Pass 1/3 > W2 ANSWER
Pass 1/3: HUMAN_INPUT 2026-12-11T16:20+05:30 | role: pr-confirm | decision: yes | saved: pass-1/human-input.md
Pass 1/3 > P5 PR
PR: https://dev.azure.com/… | opened: 2026-12-11T16:22+05:30
```
While waiting at P5 the header reads `STATE: PAUSED`, `WAITING_ON: pr-confirm`, and `pr-draft.md` holds what to re-ask. With `decision: no` the next line is `PR: declined by developer | …`.

## 7. Validation rules (missing or corrupt ledger)

The parent checks these on every `P0 START` and on every resume. On any failure it **stops and asks the developer**, and never repairs the ledger on its own:
1. **Missing ledger** but `LOOP_DIR` or `pass-N/` folders exist → corrupt. Don't rebuild it from the folders.
2. **Header:** every field in section 2 is present exactly once. BASE is a full sha that exists in the repo, and no field is still `pending` once `Pass 1/3 > P0 START` exists. CAP is `3`. STATE, WAITING_ON and STOP_REASON form an allowed combination.
3. **Order:** pass numbers in per-pass lines run 1, 2, 3 with no gaps or repeats. No marker or event line names a pass greater than P + 1.
4. **Cap:** more than 3 per-pass lines, or a per-pass line after a `STOPPED:` or `PR:` line → corrupt.
5. **Pause:** `STATE: PAUSED` needs a `PAUSED` line for the same role as WAITING_ON, with no `HUMAN_INPUT` after it. Every `HUMAN_INPUT` line's `saved:` file must exist.
6. **Terminal:** `PASSED` needs a Judge `YES` per-pass line and a `PR:` line (a URL, `pending manual creation` or `declined by developer`). `STOPPED` needs a `STOPPED:` line whose reason matches STOP_REASON.
7. **Line formats:** any body line that doesn't match section 3 → corrupt (it may be a hand edit).
8. **Secrets:** a token or PAT anywhere in the ledger → stop, tell the developer, and don't copy the line anywhere.
