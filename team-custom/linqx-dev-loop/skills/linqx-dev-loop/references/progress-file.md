# Progress file spec (`progress.md`)

The progress file is the loop's memory. The parent writes it as the loop runs, so the loop survives context compaction, a crashed session or a resume days later. Whatever it says wins over memory and chat. (The idea comes from the Superpowers progress-file pattern; the format is LINQX's own.) It is deliberately small: a richer file has more ways to break, so it holds only a header, the current state, who the loop is waiting on, and one line per finished pass.

## 1. Location and ignore

- Path: `.linqx/dev-loop/<work-item>/progress.md` in the working repo (frac-pro-ops or chat-ai). `<work-item>` is the bare ADO ID, e.g. `.linqx/dev-loop/164772/`. This folder is `LOOP_DIR` in SKILL.md and the role files.
- Never committed or pushed. At `S1 REQUEST` the parent adds `.linqx/` to `.git/info/exclude` if `git check-ignore .linqx` says it isn't ignored (`.git/info/exclude`, local to the clone). Only if a file under `.linqx/` ever shows up staged (`git diff --cached --name-only`) does the parent unstage it and add a `.linqx/` line to `.gitignore`, which then goes through the normal commit with the developer's confirmation.
- One file per work item. A second unrelated loop on the same work item starts only after the first is `PASSED` or `STOPPED` (archive the old folder as `.linqx/dev-loop/<work-item>-<YYYYMMDD-HHMM>/` first). **Exception — PR review comment fixes:** reuse the existing `LOOP_DIR` and preserve `decisions.md` and `request.md` intact ([references/review-fixes.md](review-fixes.md)).
- Only the **parent** writes it. Sub-agents never open it. The parent copies earlier `PASS` lines into the Diagnoser brief as `{{PRIOR_PASS_LINES}}`.

## 2. Format

### 2.1 Header (written once, at the start of `S1 REQUEST`)

```
# linqx-dev-loop progress
WORK_ITEM: <ADO id>
REPO: <frac-pro-ops|chat-ai>
BRANCH: <work branch | pending until S2>
BASE_BRANCH: <branch the work branch was cut from | pending until S2>
BASE: <full 40-char sha | pending until S3>
STARTED: <ISO 8601 time, Asia/Calcutta, e.g. 2026-12-11T15:40+05:30>
```
`BRANCH`, `BASE_BRANCH` and `BASE` go from `pending` to their value once, during setup, and never change. (`BASE` is the one field beyond the minimum: every diff is `BASE..HEAD`.) The PR source and target are not stored in the header: the PR step takes them from **linqx-branching-strategy**.

### 2.2 State lines (append-only, the last one is the current state)

```
STATE: <RUNNING|PAUSED|PASSED|STOPPED> | pass: <N, or 0 during setup>
```
plus the field the state needs:

| State | Extra fields |
|---|---|
| `RUNNING` | none |
| `PAUSED` | `waiting_on: <builder|diagnoser|criteria|branch|branching>` (`branching`: a question linqx-branching-strategy asks; older files may carry `promotion-confirm` or `pr-confirm`) and `question: <one short line>` (the full questions are in the file named in 2.4) |
| `PASSED` | `pr: <url|pending manual creation|declined by developer>` |
| `STOPPED` | `reason: <cap|blocked|ended-by-human|review-cap>` (`review-cap`: High/Medium Code Review findings still open after round 3 of the post-loop Code Review) |

Post-loop `RUNNING` lines may add the optional fields `stage: <code-review|arch-graph>` and, for code review, `round: <1|2|3>`, e.g. `STATE: RUNNING | pass: 2 | stage: code-review | round: 2`. They are informational for resume; a plain `STATE: RUNNING | pass: N` stays valid.

Append a new `STATE:` line whenever the state changes: `RUNNING` when a pass starts, `PAUSED` when the loop waits for the developer, `RUNNING` again when the answer is saved, and `PASSED` or `STOPPED` at the end. Nothing else marks progress: there are no per-state marker lines.

### 2.3 Pass lines (append-only, one per finished pass)

```
PASS <N>: <BASE short sha>..<HEAD short sha> | validation: <PASS|FAIL|SKIPPED> | judge: <YES|NO|n/a> | note: <one line>
```
- Written when a pass closes: after the Judge (the pass passed, or it is the cap pass 5), after a Diagnoser `FIXABLE` (passes 1–4), or after a Builder `BLOCKED` (`validation: SKIPPED`, `judge: n/a`, the reason in the note). Never for a pause.
- `validation` is the last line of the script's `validation-report.md` (`SKIPPED` only when the script never ran); it counts only if the report's `HEAD:` equals the HEAD used for `diff.patch`. `judge` is the Judge's `VERDICT`. The commit range is `BASE..HEAD` of that pass.
- **Pass count = number of `PASS` lines.** That is how the parent enforces the cap. A pause never uses a pass up.
- **Why the cap is 5 total passes.** It bounds cost and rules out endless loops while giving complex multi-stack changes enough room to converge: passes 2–5 each address the Diagnoser's fix plan, and a fifth failure usually means the request, the acceptance criteria or the design needs a human, not a sixth attempt. This echoes Superpowers' systematic-debugging ("3+ fixes failed: question the architecture"). It **deliberately differs** from Superpowers' subagent-driven-development, which repeats review and fix "until approved" with no number; here the developer, not the loop, decides what happens after a `cap` stop.

`
### 2.3a Post-loop lines (append-only, optional)

Written only after the inner Dev Loop passed (a `PASS` line with `validation: PASS | judge: YES`):

```
REVIEW <R>: <HEAD short sha> | verdict: <CLEAN|ACTIONABLE_FINDINGS|NO_CHANGE|BLOCKED> | high: <a> | medium: <b> | low: <c> | note: <one line>
GRAPH: <updated|skipped> | note: <one line>
```

- One `REVIEW R` line per finished Code Review round (R = 1..3) of P4B. `verdict` is the Code Reviewer's verdict; `high`, `medium` and `low` count open findings, including prior-round High/Medium findings still not fixed at `HEAD`. `CLEAN` means 0 High and 0 Medium; Low is advisory and never blocks. `NO_CHANGE` and `BLOCKED` are never `CLEAN`.
- One `GRAPH` line when P4C finishes: `updated` (the same Builder updated `graph/`, or found no structural change) or `skipped` (`graph/` not present).
- `REVIEW` and `GRAPH` lines are **not** `PASS` lines: they never count toward the 5-pass cap. The round count for the 3-round Code Review cap is the number of `REVIEW` lines.

### 2.4 Where the questions and answers live (never in the progress file)

Questions: `builder-report.md` (builder), `fix-plan.md` "Needs human" (diagnoser), `request.md` "Open questions" (criteria), `branch-proposal.md` (branch), `release-proposal.md` (branching, in P5). `pr-draft.md` holds the PR draft. Answers, verbatim: `pass-N/human-input.md` (setup waits: `setup-input.md`), only ever appended to, one `## <ISO time> (<role>)` section per answer.

## 3. Folder layout

```
.linqx/dev-loop/<work-item>/
├── progress.md            this spec
├── request.md             raw request, then AC1..ACn, target environment and "Open questions" (S1)
├── decisions.md           append-only developer decisions/instructions (D1..Dk); preserved across review fixes
├── branch-proposal.md     source-branch card options shown at S2
├── release-proposal.md    a question linqx-branching-strategy asks during P5 (only if paused)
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
│   ├── diagnoser-brief.md     parent → Diagnoser (after passes 1–4 only)
│   ├── fix-plan.md            Diagnoser (after passes 1–4 only)
│   └── human-input.md         developer's answers verbatim (only if paused)
├── pass-2/ …
├── pass-3/ …
├── pass-4/ …
├── pass-5/ …
├── review-1/ … review-3/   P4B: code-reviewer-brief.md, diff.patch, code-review-report.md; builder-report.md + validation-report.md after a fix (never shown to the Code Reviewer)
└── graph-update/          P4C: builder-brief.md, diff.patch, builder-report.md, validation-report.md
```

## 4. Resume

Run this after context loss, a new session, or when the developer says "resume the loop for <id>". It reads the header and the last `STATE:` line, nothing more:
1. Open `.linqx/dev-loop/<id>/progress.md`. If it fails either rule in section 5, stop and tell the developer.
2. Read the header. Unless `BRANCH` or `BASE` is still `pending` (setup), `git checkout <BRANCH>` and check `git merge-base --is-ancestor <BASE> HEAD`. If that fails, stop and ask.
3. Read the **last `STATE:` line**:
   - `PASSED` or `STOPPED`: the loop is over. Report it. Don't restart it (`cap` is final).
   - `PAUSED`: still waiting. Re-post the saved questions from the file for `waiting_on`. If the answer is already saved in the answer file (the crash came between saving it and appending the next line), use it instead of asking again.
   - `RUNNING`: N = number of `PASS` lines + 1 (setup if `pass: 0`). Restart at the first state of pass N whose output is missing, in this order: `builder-report.md` (P1; the Builder is re-briefed and keeps its commits), `validation-report.md` (P2), `diff.patch` (P3), `judge-report.md` (P4), then the outcome (P5 PR, P6 Diagnoser, or the cap stop). If pass N's `PASS` line is already written with `validation: PASS | judge: YES`, the loop is in the post-loop gates: use `stage`/`round` and the `REVIEW`/`GRAPH` lines. No `REVIEW` line for the current round → P4B for that round; last `REVIEW` is `CLEAN` and no `GRAPH` line → P4C; `GRAPH` line written → P4D (full Angular suite once, post-loop.md), then P5; last `REVIEW` is `ACTIONABLE_FINDINGS` on round 1 or 2 → resume the same Builder for the fix, then the next round. In setup, redo the first setup step whose header field is still `pending`. The PR step first looks for an existing PR from the source branch before creating one.
   - After a pause is answered, resume where the wait came from: `builder` → P1 of the same pass, `diagnoser` → P6, `criteria` → S1, `branch` → S2, `branching` → the step that asked (S2 or P5).
4. Re-read SKILL.md's state machine and the role file for the next dispatch, then continue.

## 5. Validation rules (two)

The parent checks these on every `P0 START` and on every resume. On a failure it **stops and asks the developer** and never repairs the file on its own:
1. **The header exists:** `progress.md` is there with `WORK_ITEM`, `REPO`, `BRANCH`, `BASE_BRANCH`, `BASE` and `STARTED`, each once. (A `LOOP_DIR` or `pass-N/` folder with no `progress.md` counts as a failure: never rebuild it from the folders.)
2. **The last `STATE:` line is a valid state:** one of the four, with its extra field from 2.2 (`waiting_on` one of the five roles, `reason` one of the four, including `review-cap`). Optional post-loop `stage`/`round` fields on a `RUNNING` line are allowed.

`scripts/check-progress.sh <progress.md>` runs exactly these two checks (run it as `bash <path>`); `pr-preflight.sh` calls it too. Nothing else is validated. A token or PAT must never be written to it (SKILL.md, Parent rules).

## 6. Example

A frac-pro-ops loop: pass 1 fails, the Diagnoser needs a human answer, pass 2 passes, the developer confirms the PR.

```
# linqx-dev-loop progress
WORK_ITEM: 164772
REPO: frac-pro-ops
BRANCH: 164772-fix-chemical-sync-conflict
BASE_BRANCH: <source-branch>
BASE: 3f9c2a1e0b7d4c6a8e5f1029384756abcdef0123
STARTED: 2026-12-11T15:40+05:30

STATE: RUNNING | pass: 0
STATE: RUNNING | pass: 1
PASS 1: 3f9c2a1..b2c3d4e | validation: FAIL | judge: NO | note: AC3 409 path missing; A2[ui] test failing
STATE: RUNNING | pass: 2
STATE: PAUSED | pass: 2 | waiting_on: diagnoser | question: AC2 can be read two ways, which one?
STATE: RUNNING | pass: 2
PASS 2: 3f9c2a1..c3d4e5f | validation: PASS | judge: YES | note: all criteria met; AC2 as decided in pass-2/human-input.md
STATE: PAUSED | pass: 2 | waiting_on: branching | question: chat-ai merge and PR target?
STATE: RUNNING | pass: 2
STATE: PASSED | pass: 2 | pr: https://dev.azure.com/…/pullrequest/21234
```
While the loop waited for the developer, the last line was the `PAUSED` one. Reading only the header and the last `STATE:` line is enough to resume.

A stop at the cap ends with five `PASS` lines and `STATE: STOPPED | pass: 5 | reason: cap`; the exhaustion report (SKILL.md) carries the details. A chat-ai header differs only in its values (`REPO: chat-ai`, `BRANCH: story/us-165423-genie-sql-fallback`, `BASE_BRANCH: xena-qa`, the branch that was checked out at S2; the PR goes back into it).

## 7. Files in LOOP_DIR: who writes and reads them

Moved from SKILL.md ("Files") to keep SKILL.md within its size limit.

Everything lives in `.linqx/dev-loop/<work-item>/` (= `LOOP_DIR`) in the working repo, never committed. Progress file spec: [references/progress-file.md](references/progress-file.md).

| File | Written by | Read by |
|---|---|---|
| `request.md` | Parent (setup) | Builder, Judge, Diagnoser |
| `decisions.md` | Parent (append-only) | Builder, Judge, Diagnoser |
| `progress.md` | Parent only | Parent |
| `pass-N/builder-brief.md` | Parent | Builder |
| `pass-N/builder-report.md` | Builder | Parent, Diagnoser (**never the Judge**) |
| `pass-N/validation-report.md`, `logs/` | `validate.sh` (never hand-written) | Parent, Judge, Diagnoser |
| `pass-N/diff.patch` | Parent: `git diff BASE..HEAD` | Judge, Diagnoser |
| `pass-N/judge-brief.md`, `judge-report.md` | Parent, Judge | Judge; Parent, Diagnoser |
| `pass-N/diagnoser-brief.md`, `fix-plan.md` | Parent, Diagnoser | Diagnoser; Parent, next Builder |
| `pass-N/human-input.md` | Parent (developer's answers, verbatim) | Builder or Diagnoser on resume |
| `review-R/code-reviewer-brief.md`, `review-R/diff.patch` | Parent (P4B, round R = 1..3) | Code Reviewer |
| `review-R/code-review-report.md` | Code Reviewer | Parent; next round's Code Reviewer (prior-round verification) |
| `review-R/builder-report.md`, `review-R/validation-report.md` | Builder (fix rounds), `validate.sh` | Parent (**never the Code Reviewer**) |
| `graph-update/builder-brief.md`, `graph-update/builder-report.md`, `graph-update/validation-report.md` | Parent (P4C), Builder, `validate.sh` | Builder; Parent |
| `pr-draft.md` | Parent (P5: title, description, source, target) | Parent, developer |
| `branch-proposal.md`, `setup-input.md`, `release-proposal.md` | Parent (S2 card options; setup answers; a branching question asked in P5) | Parent on resume |

Briefs hold paths and a few facts, never chat or the Builder's reasoning.
