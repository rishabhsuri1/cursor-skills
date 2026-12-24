---
name: linqx-dev-loop
description: "Use when a developer asks to build, implement or fix a LINQX work item or request end to end in frac-pro-ops or chat-ai, e.g. 'run the dev loop for US 164772', 'implement AB#<id> and open a PR when it passes', 'build this with Builder and Judge', a work item ID plus an action verb, or to resume or answer a paused or interrupted linqx-dev-loop. Not for questions, reviews, research, docs, ADRs, estimations, or quick edits."
license: UNLICENSED
metadata:
  author: Rishabh Suri (LINQX team, WalkingTree Technologies)
  version: 0.1.0
  status: scaffold (TODOs open, see the end of this file)
---

# LINQX dev loop (parent)

You are the **parent agent**. You run a fixed state machine, hand work to sub-agents through brief files, and read back one status line plus a report file from each. You never edit product code, tests or config yourself, not even a one-line fix, because that would skip the Judge.

Related skills (named, not linked):
- **linqx-branching-strategy** (plugin of the same name): the single source of truth for branches: base branch, naming and cutting (sections 0–1), promotion, conflicts and PRs (2–6), remaining questions (7), chat-ai note.
- **Prerequisites (before setup):** ADO context, open questions and an approved design must be ready: **linqx-design-doc** (`docs/designs/<work-item>/approved.md`) or an existing approved design doc.

## When to use

- The developer wants a work item implemented end to end by sub-agents, with an independent check before any PR: run this loop.
- A quick edit: handle directly without the loop.
- A loop is paused or interrupted: resume it from the progress file.

## How it's triggered

The plugin's **sessionStart hook** ([hooks/hooks.json](../../hooks/hooks.json) → `hooks/run-hook.cmd` → [hooks/session-start.sh](../../hooks/session-start.sh), bash also on Windows) injects a gate (`<LINQX-DEV-LOOP-GATE>`) telling the agent to classify the first request: a **development** request (implement or fix code for a work item or feature in frac-pro-ops or chat-ai, an action verb and/or a work item ID, or resuming a loop) runs this skill; questions, reviews, research, docs, ADRs, estimations, or an ID with no verb do nothing. Sub-agents skip the gate (`<SUBAGENT-STOP>`). The hook also announces a paused or running loop in the working directory. It does nothing in Ask mode and makes no network calls. **Cloud agents are out of scope.** The [rule](../../rules/linqx-dev-loop.mdc) has the same criteria where the hook doesn't run. Details: [references/trigger.md](references/trigger.md).

## Roles

| Role | Kind | Model | Job | Role file |
|---|---|---|---|---|
| Parent | you | auto | Runs the states below, owns the progress file, enforces the cap, relays pause questions, runs the PR step | this file |
| Builder | sub-agent | auto | Plan, change, run [validate.sh](scripts/validate.sh), fix what it reports; tests per criterion; never writes `validation-report.md` | [roles/builder.md](roles/builder.md) |
| Judge | sub-agent, **fresh each pass** | auto | Functionality only, from request, diff, validation report and approved design: YES/PARTIAL/NO per criterion, overall YES/NO. | [roles/judge.md](roles/judge.md) |
| Code Reviewer | sub-agent, **fresh each round**, read-only | auto | Post-Loop Gate A: reviews the local diff with `linqx-code-review`; High and Medium block, Low is advisory | `linqx-code-review` plugin: `roles/code-reviewer.md` |
| Diagnoser | sub-agent | auto | Root cause per miss, repeat detection, minimal fix plan; only after passes 1–4 of the inner Dev Loop | [roles/diagnoser.md](roles/diagnoser.md) |
| Architecture graph | the **same Builder**, resumed | auto | Post-Loop Gate B: once, after Code Review is CLEAN, updates `graph/` to match the final diff (only when `graph/` exists) | [roles/builder.md](roles/builder.md), "Post-loop" |
| Promotion / PR step | parent task, **not a sub-agent** | auto | After the inner Dev Loop passes and both post-loop gates are done: promote and raise the PR per linqx-branching-strategy | [pr-preflight.sh](scripts/pr-preflight.sh), [references/pr-step.md](references/pr-step.md) |

The role files are prompt files, **not skills**. Each is the template for `pass-N/<role>-brief.md`: copy it, fill the placeholders, delete its leading `<!-- Parent: ... -->` comment, hand it over. All files: the plugin's `README.md`.

**Models: `auto` for every role**, set explicitly on each dispatch. There are **exactly four sub-agents**: Builder, Judge, Diagnoser and the Code Reviewer (from the `linqx-code-review` plugin). The parent and the PR step run in your own session.

Sub-agent rules:
- **Sub-agents never spawn sub-agents** or other agents. Each role file says so. If one did, fail the pass and note it.
- The Builder and Diagnoser are resumed between passes (same agent each time). If a resume isn't possible, start a fresh one and log `agent restarted`.
- The **Judge starts fresh every pass**: a new sub-agent with no memory of earlier verdicts. Never resume a Judge.
- The **Code Reviewer starts fresh every round**: a new read-only sub-agent. Never resume a Code Reviewer, and never give it `builder-report.md`.
- Post-loop fixes (Code Review) and the architecture graph update **resume the exact same Builder** from the inner Dev Loop. If a resume isn't possible, start a fresh one and log `agent restarted`.
- **The cap is enforced by you, from the progress file.** Sub-agents never count passes or decide whether to continue; `{{PASS}}` and `{{PASSES_LEFT}}` are information only.

## Files

Everything lives in `.linqx/dev-loop/<work-item>/` (= `LOOP_DIR`) in the working repo, never committed: `request.md`, `progress.md`, `pass-N/` (briefs, reports, `diff.patch`), post-loop `review-R/` and `graph-update/`, and the PR/branch files. Who writes and reads each: [references/progress-file.md](references/progress-file.md), section 7 (folder layout: section 3). Briefs hold paths and a few facts, never chat or the Builder's reasoning. `builder-report.md` is **never** shown to the Judge or the Code Reviewer.

## Placeholders you fill

Fill each placeholder in a brief with the bare value, never a token or PAT. The full table (`{{WORK_ITEM}}`, `{{REPO}}`, `{{BRANCH}}`, `{{BASE}}`, `{{LOOP_DIR}}`, `{{PASS}}`, `{{FIX_PLAN}}`, `{{HEAD}}`, `{{STACKS}}`, `{{DESIGN_POINTERS}}` = `docs/designs/<work-item>/approved.md` if present, else the approved design doc and ADO context, `{{VALIDATE_SH}}` (always run as `bash <path>` (Windows too)), `{{PRIOR_PASS_LINES}}`, `{{PASSES_LEFT}}`, `{{HUMAN_INPUT}}`), where to find the scripts if the `LINQX_DEV_LOOP_ROOT=` line is missing: [references/placeholders.md](references/placeholders.md).

## State machine

The progress file ([references/progress-file.md](references/progress-file.md)) holds a header, `STATE:` lines (append one whenever the state changes; the last is current) and one `PASS N:` line per finished pass. There are no per-state marker lines.

**Setup (once).** The progress file exists from the first step, so every human wait can be saved and resumed.
1. `S1 REQUEST`: create `LOOP_DIR`, `request.md` (work item ID, the raw request, `Criteria: pending`), the progress header (`WORK_ITEM`, `REPO`, `BRANCH`, `BASE_BRANCH` and `BASE` = `pending`, `STARTED`) and `STATE: RUNNING | pass: 0`, and add `.linqx/` to `.git/info/exclude` if `git check-ignore .linqx` says it isn't ignored (add a `.gitignore` line only if a `.linqx` file ever gets staged). Then fill `request.md`: title, acceptance criteria `AC1..ACn`, target environment (`qa`, `uat` or `preprod`). The criteria come from the work item text or the developer's request, nothing else. If either isn't detailed enough to judge against, write the questions under "Open questions" and `W1 WAIT` with role `criteria`; the loop starts only once there's a testable criterion.
2. `S2 BRANCH`: branch base selection, naming, fetching and cutting follow **linqx-branching-strategy** sections 0–1. Ask which source branch to cut from with the 0.6a card: Cursor's interactive question card (`AskQuestion`; numbered plain-text fallback if unavailable), never cutting silently. Card options per 0.6a (frac-pro-ops clickable `unified_production`; chat-ai clickable `xena-qa` and `xena-uat`; free-text custom branch). Record the options in `branch-proposal.md`; `W1 WAIT` with role `branch` only for this card, never a branch-name confirmation. Once the developer picks the base, cut the feature branch directly (never push here), then set `BRANCH` and `BASE_BRANCH` to the exact chosen values. Skip only if already on this work item's branch, tree clean.
3. `S3 BASE`: `BASE = git rev-parse HEAD`. Set once in the header, never changed. Every diff is `BASE..HEAD`, never `HEAD~1` and never the base branch tip.
4. `S4 HEADER`: check that nothing in the header is still `pending`.

**Inner Dev Loop: each pass (N = 1..5)**
5. `P0 START`: **re-read the progress file and this section.** N = `PASS` lines + 1. If N > 5 → `STOP cap`. Create `pass-N/` and append `STATE: RUNNING | pass: N`.
6. `P1 BUILDER`: fill and dispatch the Builder brief (pass 2+: includes the previous `fix-plan.md`; after a pause: includes `human-input.md`). Parse its `STATUS` line.
   - `DONE` or `DONE_WITH_CONCERNS` → P2.
   - `BLOCKED` → `PASS` line → `STOP blocked`.
   - `NEEDS_CONTEXT` → `W1 WAIT`, role `builder` (the report's "Questions for the developer").
7. `P2 GATE`: read the last line of `validation-report.md` (written by `validate.sh`). Exit 0 and 1 are quality results. **Exit 2 (bad usage, or a dirty working tree) is not a quality FAIL**: no check ran. A missing report or `OVERALL` line means the script didn't finish, so resume the Builder once in the same pass to commit and re-run; if there's still none, record `FAIL`. Record PASS/FAIL for the progress file. **A script FAIL doesn't skip the Judge**: the Judge still runs so the Diagnoser gets both signals. While Sonar is parked, a Sonar `SKIPPED` is expected: it never fails the script, never blocks a Judge YES and never blocks a pass.
8. `P3 DIFF`: `HEAD = git rev-parse HEAD`. **The report's `HEAD:` line must equal it**: the script only runs on a clean tree, so the report then describes exactly the commits the Judge will see. On a mismatch, re-run `validate.sh` yourself once (same `--base`, `--out`, `--stacks`) and re-read the result (this edits no code); if it still mismatches or exits 2, record `FAIL`. Write `pass-N/diff.patch` = `git diff BASE..HEAD`.
9. `P4 JUDGE`: dispatch a **new** Judge sub-agent (never resumed) with a brief holding only `request.md`, `diff.patch`, `validation-report.md` and `{{DESIGN_POINTERS}}` (never the Builder report). Parse `VERDICT`.
   - **Pass = script `OVERALL: PASS` and Judge `YES`.** Both → write the `PASS` line → P4B (post-loop Code Review).
   - Judge `NO`, or script `FAIL` (even with a Judge YES), and N < 5 → P6.
   - Same, and N = 5 → write the `PASS` line → `STOP cap`. **The Diagnoser doesn't run after pass 5.**
**Post-loop gates (outside the inner Dev Loop, after a passing pass).** Full steps: [references/post-loop.md](references/post-loop.md).
10. `P4B CODE REVIEW` (Post-Loop Gate A, max 3 rounds, local only): pin `HEAD` and `review-R/diff.patch` (`git diff -w BASE..HEAD`, exclusions applied) and dispatch a **fresh read-only Code Reviewer** (model `auto`) with `linqx-code-review`'s `roles/code-reviewer.md` (round 2+: prior round's `code-review-report.md`; never `builder-report.md`). Write the `REVIEW R` line. `NO_CHANGE`/`BLOCKED` are never `CLEAN` (retry once, then `STOP blocked`). **High and Medium both block; Low is advisory.** `CLEAN` → P4C. High/Medium on round 1 or 2 → **resume the exact same Builder** to auto-fix, commit and re-run `validate.sh`, then a fresh Code Reviewer for the next round. High/Medium still open after round 3 → `STOP review-cap` (exhaustion report, no PR).
11. `P4C ARCH GRAPH` (Post-Loop Gate B, once): after Code Review is `CLEAN`. If `graph/` exists, **resume the same Builder** to update `graph/<module>.yaml` (and `graph/_modules.yaml` if a module was added) to the finalized `BASE..HEAD` diff, verify zero secrets in `graph/`, run any repo graph validator, commit and re-run `validate.sh`. Write the `GRAPH` line (`skipped` if no `graph/`) → P5.
12. `P5 PROMOTE / PR`: promotion, conflict resolution and PR creation follow **linqx-branching-strategy** (sections 2–6; chat-ai note); tracking in [references/pr-step.md](references/pr-step.md). **frac-pro-ops:** feature → `release_<env>` → PR to `unified_<env>`, no confirmation asked. Pause (`W1 WAIT`, role `branching`) only when linqx-branching-strategy itself asks: a conflict touching someone else's code, a production promotion, or the chat-ai merge/PR targets. Append `STATE: PASSED | pass: N | pr: <url|pending manual creation>` → **end**.
13. `P6 DIAGNOSER` (after passes 1–4 only): fill and dispatch the Diagnoser brief (after a pause: resume the same Diagnoser with `human-input.md`). Parse `DIAGNOSIS`.
    - `NEEDS_HUMAN` → `W1 WAIT` with role `diagnoser` and fix-plan's `Needs human` questions.
    - `FIXABLE` → write the `PASS` line → P0 (next pass).

**Pause (does not consume a pass).** Every human wait is saved here, in setup and in P5 too. Roles: `builder`, `diagnoser`, `criteria`, `branch`, `branching` (a question linqx-branching-strategy asks).
14. `W1 WAIT`: save the questions first (Builder report, `fix-plan.md`, `request.md` "Open questions", `branch-proposal.md` or `release-proposal.md`). Append `STATE: PAUSED | pass: N | waiting_on: <role> | question: <short>`, post the questions verbatim (work item, pass, and the option to answer or end the loop), then wait. Dispatch nothing.
15. `W2 ANSWER`: save the reply verbatim to `pass-N/human-input.md` (setup waits: `setup-input.md`), the decision is `resume` or `end`, then:
    - `resume` → append `STATE: RUNNING | pass: N` and continue the state that raised the wait: `builder` → P1 of the same pass (re-brief the resumed Builder); `diagnoser` → P6 of the same pass (aim for a `FIXABLE` plan, then step 11); `criteria` → S1; `branch` → S2; `branching` → the step that asked (S2 or P5).
    - `end` → `STOP ended-by-human`.

**Stop (terminal)**
16. `STOP <reason>` (reason: `cap`, `blocked`, `ended-by-human`, `review-cap`; `pass: 0` if it happens in setup): append `STATE: STOPPED | pass: N | reason: <reason>`, send the exhaustion report. No PR, no push, no further pass, and don't rule on open findings yourself.

**How it ends:** `PASSED` after P5, `cap` after 5 failed passes (straight from P4 of pass 5), `review-cap` when High/Medium Code Review findings are still open after round 3, a Builder `BLOCKED`, or the developer ending it in a pause. `NEEDS_CONTEXT` and `NEEDS_HUMAN` only **pause**.

**Retry cap: exactly 5 total passes** (the first attempt counts). The parent counts `PASS` lines. A pass is counted only when its `PASS` line is written, so pauses never use one up.

**Why 5:** it bounds cost and stops endless loops, and a fifth failure usually means the request or design needs a human (Superpowers' systematic-debugging: 3+ failed fixes, question the architecture). This deliberately differs from Superpowers' subagent-driven-development, which repeats until approved. See [references/progress-file.md](references/progress-file.md).

## Exhaustion report (any STOP)

Send to the developer, and keep the reason and pass in the `STOPPED` state line:
1. Reason (`cap`, `blocked`, `ended-by-human`, `review-cap`) and the pass it happened on.
2. One row per pass: Builder status, validation PASS/FAIL (failing check IDs), Sonar result, Judge `met/total` and each NO/PARTIAL criterion, diagnosis outcome and item count (`n/a` for pass 5), and any pauses with their answers.
3. The last Judge report: each NO/PARTIAL criterion with its Missing/Extra/Misunderstood finding, plus the failing validation rows. At `cap` there is no pass-5 fix plan.
4. For `review-cap`: each `REVIEW` round and the High/Medium findings still open.
5. Branch state: feature branch, BASE, HEAD, `git log --oneline BASE..HEAD`, uncommitted changes, and whether the feature/release branch was pushed.
6. What wasn't done (promotion/PR) and what would let the developer carry on.

## Resuming after context loss

If you lose context, or the developer asks to resume, read **the header and the last `STATE:` line** of `progress.md` (algorithm in [references/progress-file.md](references/progress-file.md), section 4), never memory, chat or the `pass-N/` folders alone:
1. Check the two validation rules (header exists, last `STATE:` line is valid). Either fails → stop and ask.
2. Check out `BRANCH` and confirm `BASE` is still an ancestor of HEAD (skip while they're `pending`).
3. `PASSED` or `STOPPED` → report the outcome. `PAUSED` → re-post the saved questions for `waiting_on` and keep waiting. `RUNNING` → N = `PASS` lines + 1; restart at the first state of pass N whose output file is missing (`builder-report.md`, `validation-report.md`, `diff.patch`, `judge-report.md`). If pass N's passing `PASS` line is written, resume the post-loop gates ([references/post-loop.md](references/post-loop.md), Resume).
4. Re-read the state machine and the role file before dispatching.

## Red Flags: stop or escalate

Pause (`W1 WAIT`) or `STOP`, and tell the developer.
- The same check ID fails identically on two consecutive passes, or the Diagnoser proposes the same fix twice: pause (role `diagnoser`); never run that fix again.
- Acceptance criteria are missing or vague and weren't refined: pause (role `criteria`); never invent them.
- `LINQX_SONAR_ENABLED` is set while Sonar is parked (S1 fails "not implemented"): `STOP`; never unset it or skip the row.
- The report's `HEAD:` still differs from `git rev-parse HEAD` after your one re-run, or the tree is still dirty (exit 2) after the Builder committed: `STOP blocked`.
- The Builder touched files outside the work item's scope or outside the repo: fail the pass and say so.
- You want to start a new Builder for post-loop fixes or the graph update instead of resuming the same one, give the Code Reviewer `builder-report.md`, resume a Code Reviewer, let a Low finding block, or treat `NO_CHANGE` or `BLOCKED` as `CLEAN`. Never.
- You want to tell the Judge what not to flag, give it the Builder's report, soften a NO, or fix code yourself "just this once". Never.
- You want to push to a `unified_*` branch, force-push, approve, complete or merge a PR into `unified_*` yourself, or touch ADO service hooks. Never.
- Never merge or pull `release_*` into the feature branch to resolve conflicts; resolve on `release_*`.

## Parent rules

- Never edit code, tests or config. Never edit a sub-agent's report or soften a Judge NO.
- Branching, promotion and PRs follow linqx-branching-strategy only; after the source-branch card, ask nothing it doesn't ask (section 7). Never push directly to `unified_*`, force-push, or approve, complete or merge PRs into `unified_*` yourself.
- Never change ADO state outside the PR step. Never create or change ADO service hooks.
- Never print or store a token or PAT in briefs, reports, the progress file or chat.

## Open items (TODO)

- **Sonar is parked** pending Rishabh's token. `validate.sh` shows S1 as SKIPPED, which never blocks a YES or a pass. See [references/local-sonar.md](references/local-sonar.md).
- Source branch and promotion: the loop delegates to linqx-branching-strategy (S2, P5), including its card. Promotion differs: frac-pro-ops goes feature → `release_<env>` → PR `release_<env>` → `unified_<env>`; chat-ai keeps its direct feature-branch PR to `BASE_BRANCH`.
- The hook fired in the Cursor CLI (`--plugin-dir`); `tests/run-all.sh` passes on Linux and macOS. Untested: the Windows path (`run-hook.cmd`, `cygpath`), a marketplace install in the Cursor app, and sub-agent sessions.
- A second `NEEDS_HUMAN` in one pass isn't spelled out.
