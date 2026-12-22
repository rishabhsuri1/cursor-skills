---
name: linqx-dev-loop
description: "Use when a developer asks to build, implement or fix a LINQX work item or request end to end in frac-pro-ops or chat-ai, e.g. 'run the dev loop for US 164772', 'implement AB#<id> and open a PR when it passes', 'build this with Builder and Judge', a work item ID plus an action verb, or to resume or answer a paused or interrupted linqx-dev-loop. Not for questions, reviews, research, docs, ADRs, estimations, quick edits, or when the developer drives each step by hand (use linqx-dev-workflow)."
license: UNLICENSED
metadata:
  author: Rishabh Suri (LINQX team, WalkingTree Technologies)
  version: 0.1.0
  status: scaffold (TODOs open, see the end of this file)
---

# LINQX dev loop (parent)

You are the **parent agent**. You run a fixed state machine, hand work to sub-agents through brief files, and read back one status line plus a report file from each. You never edit product code, tests or config yourself, not even a one-line fix, because that would skip the Judge.

Related skills (named, not linked):
- **linqx-branching-strategy** (plugin of the same name): base branch and branch name (sections 0–1), PR rules (6), confirmations (7), chat-ai note.
- **linqx-dev-workflow** (plugin of the same name): intake, ADO context, questions and design (Phases 1–4) must be done before setup. Phase 5 is what the Builder follows.

## When to use

- The developer wants a work item implemented end to end by sub-agents, with an independent check before any PR: run this loop.
- A quick edit, or the developer drives each step: use linqx-dev-workflow instead.
- A loop is paused or interrupted: resume it from the progress file.

## How it's triggered

The plugin's **sessionStart hook** ([hooks/hooks.json](../../hooks/hooks.json) calls `hooks/run-hook.cmd`, which runs [hooks/session-start.sh](../../hooks/session-start.sh) with bash, also on Windows; declared in `.cursor-plugin/plugin.json`) is the trigger. sessionStart fires before the first prompt exists, so the hook can't see the request. It injects a short gate (`additional_context`, wrapped in `<LINQX-DEV-LOOP-GATE>`) that tells the agent to classify the first request:
- **Development** (run this skill): it asks to implement or fix code for a work item or feature in frac-pro-ops or chat-ai: an action verb (develop, implement, fix bug, start work on, pick up...) and/or a work item ID (`164772`, `US 164772`, `#164772`, a `_workitems/edit` URL); an ID plus a verb counts, as does resuming a loop. The exact list is in the gate and the [rule](../../rules/linqx-dev-loop.mdc).
- **Not development** (do nothing): questions, reviews, research, docs, ADRs, estimations, or an ID with no verb. Unsure: one yes/no question.

Sub-agents skip the gate (`<SUBAGENT-STOP>`, plus a line in each brief). The hook also scans the working directory (and any `workspace_roots`) for `.linqx/dev-loop/*/progress.md` whose last `STATE:` line is `PAUSED` or `RUNNING` and adds a note naming the work item and `waiting_on`. Act on it even when the first request isn't a development request, and treat a later reply that answers a loop question as a resume. It does nothing in Ask mode and makes no network calls. **Cloud agents are out of scope.** The rule has the same criteria where the hook doesn't run.

## Roles

| Role | Kind | Model | Job | Role file |
|---|---|---|---|---|
| Parent | you | auto | Runs the states below, owns the progress file, enforces the cap, relays pause questions, runs the PR step | this file |
| Builder | sub-agent | auto | Plan, change, run [validate.sh](scripts/validate.sh), fix what it reports; tests per criterion; never writes `validation-report.md` | [roles/builder.md](roles/builder.md) |
| Judge | sub-agent, **fresh each pass** | auto | Functionality only, from request, diff and validation report: YES/PARTIAL/NO per criterion, overall YES/NO | [roles/judge.md](roles/judge.md) |
| Diagnoser | sub-agent | auto | Root cause per miss, repeat detection, minimal fix plan; only after pass 1 or 2 | [roles/diagnoser.md](roles/diagnoser.md) |
| Promotion / PR step | parent task, **not a sub-agent** | auto | After Judge YES and validation PASS: ask before promotion, handle release conflicts, then ask before the PR | [pr-preflight.sh](scripts/pr-preflight.sh), [references/pr-step.md](references/pr-step.md) |

The role files are prompt files (Overview, When to Use, Process, Red Flags, Integration, Example), **not skills**. Each is the template for `pass-N/<role>-brief.md`: copy it, fill the placeholders, delete its leading `<!-- Parent: ... -->` comment, hand it over. All files: the plugin's `README.md`.

**Models: `auto` for every role**, set explicitly on each dispatch. There are **exactly three sub-agents**: Builder, Judge and Diagnoser. The parent and the PR step run in your own session.

Sub-agent rules:
- **Sub-agents never spawn sub-agents** or other agents. Each role file says so. If one did, fail the pass and note it.
- The Builder and Diagnoser are resumed between passes (same agent each time). If a resume isn't possible, start a fresh one and log `agent restarted`.
- The **Judge starts fresh every pass**: a new sub-agent with no memory of earlier verdicts. Never resume a Judge.
- **The cap is enforced by you, from the progress file.** Sub-agents never count passes or decide whether to continue; `{{PASS}}` and `{{PASSES_LEFT}}` are information only.

## Files

Everything lives in `.linqx/dev-loop/<work-item>/` (= `LOOP_DIR`) in the working repo, never committed. Progress file spec: [references/progress-file.md](references/progress-file.md).

| File | Written by | Read by |
|---|---|---|
| `request.md` | Parent (setup) | Builder, Judge, Diagnoser |
| `progress.md` | Parent only | Parent |
| `pass-N/builder-brief.md` | Parent | Builder |
| `pass-N/builder-report.md` | Builder | Parent, Diagnoser (**never the Judge**) |
| `pass-N/validation-report.md`, `logs/` | `validate.sh` (never hand-written) | Parent, Judge, Diagnoser |
| `pass-N/diff.patch` | Parent: `git diff BASE..HEAD` | Judge, Diagnoser |
| `pass-N/judge-brief.md`, `judge-report.md` | Parent, Judge | Judge; Parent, Diagnoser |
| `pass-N/diagnoser-brief.md`, `fix-plan.md` | Parent, Diagnoser | Diagnoser; Parent, next Builder |
| `pass-N/human-input.md` | Parent (developer's answers, verbatim) | Builder or Diagnoser on resume |
| `pr-draft.md` | Parent (P5: title, description, source, target) | Parent, developer |
| `branch-proposal.md`, `setup-input.md`, `release-proposal.md` | Parent (S2 branch names; setup answers; release merge awaiting confirmation) | Parent on resume |

Briefs hold paths and a few facts, never chat or the Builder's reasoning.

## Placeholders you fill

| Placeholder | Value | Used in |
|---|---|---|
| `{{WORK_ITEM}}`, `{{REPO}}`, `{{BRANCH}}`, `{{BASE}}` | from the progress header | all |
| `{{LOOP_DIR}}` | `.linqx/dev-loop/<work-item>` | all |
| `{{PASS}}` | current pass number from the progress file (1–3) | all |
| `{{FIX_PLAN}}` | path to the previous pass's `fix-plan.md` on pass 2+, `none` on pass 1 | builder |
| `{{HEAD}}` | `git rev-parse HEAD` after the Builder returns | judge, diagnoser |
| `{{STACKS}}` | a comma-separated list with **no spaces**, from `java`, `python`, `angular` (e.g. `java,angular`), from the design / files expected to change | builder |
| `{{DESIGN_POINTERS}}` | paths or links to the approved design and ADO context from linqx-dev-workflow Phase 4 | builder |
| `{{VALIDATE_SH}}` | `<LINQX_DEV_LOOP_ROOT>/skills/linqx-dev-loop/scripts/validate.sh`, always run as `bash <path>` (Windows too); take the root from the `LINQX_DEV_LOOP_ROOT=` line the session hook put in your context | builder |
| `{{PRIOR_PASS_LINES}}` | the `PASS` lines for passes before this one, verbatim, or `none` | diagnoser |
| `{{PASSES_LEFT}}` | `3 - PASS` (1 or 2: the Diagnoser never runs after pass 3) | diagnoser |
| `{{HUMAN_INPUT}}` | path to `pass-N/human-input.md` after a pause in this pass, else `none` | builder, diagnoser |

`pr-preflight.sh` is in the same folder. If the `LINQX_DEV_LOOP_ROOT=` line is missing (the hook didn't run), look in `~/.cursor/plugins/cache/*/linqx-dev-loop/*/skills/linqx-dev-loop/scripts/` (newest), then `team-custom/linqx-dev-loop/skills/linqx-dev-loop/scripts/` in a cursor-skills checkout; else ask the developer. Fill each placeholder with the bare value, never a token or PAT. 

## State machine

The progress file ([references/progress-file.md](references/progress-file.md)) holds a header, `STATE:` lines (append one whenever the state changes; the last is current) and one `PASS N:` line per finished pass. There are no per-state marker lines.

**Setup (once).** The progress file exists from the first step, so every human wait can be saved and resumed.
1. `S1 REQUEST`: create `LOOP_DIR`, `request.md` (work item ID, the raw request, `Criteria: pending`), the progress header (`WORK_ITEM`, `REPO`, `BRANCH`, `BASE_BRANCH` and `BASE` = `pending`, `STARTED`) and `STATE: RUNNING | pass: 0`, and add `.linqx/` to `.git/info/exclude` if `git check-ignore .linqx` says it isn't ignored (add a `.gitignore` line only if a `.linqx` file ever gets staged). Then fill `request.md`: title, acceptance criteria `AC1..ACn`, target environment (`qa`, `uat` or `preprod`). The criteria come from the work item text or the developer's request, nothing else. If either isn't detailed enough to judge against, write the questions under "Open questions" and `W1 WAIT` with role `criteria`; the loop starts only once there's a testable criterion.
2. `S2 BRANCH`: ask which source branch to cut from with Cursor's interactive question card (`AskQuestion`; numbered plain-text fallback if unavailable), never cutting silently. Card options: frac-pro-ops clickable `unified_production` (default); chat-ai clickable `xena-qa` (default) and `xena-uat`; both add a free-text custom branch input. Confirm the feature-branch name (`<id>-<short-desc>` for frac-pro-ops; chat-ai's naming convention). Record both exact names in `branch-proposal.md`; `W1 WAIT` with role `branch`. Fetch the chosen source, cut from its latest commit (never push here), then set `BRANCH` and `BASE_BRANCH` to the exact chosen values. Skip only if already on this work item's branch, tree clean.
3. `S3 BASE`: `BASE = git rev-parse HEAD`. Set once in the header, never changed. Every diff is `BASE..HEAD`, never `HEAD~1` and never the base branch tip.
4. `S4 HEADER`: check that nothing in the header is still `pending`.

**Each pass (N = 1, 2, 3)**
5. `P0 START`: **re-read the progress file and this section.** N = `PASS` lines + 1. If N > 3 → `STOP cap`. Create `pass-N/` and append `STATE: RUNNING | pass: N`.
6. `P1 BUILDER`: fill and dispatch the Builder brief (pass 2+: includes the previous `fix-plan.md`; after a pause: includes `human-input.md`). Parse its `STATUS` line.
   - `DONE` or `DONE_WITH_CONCERNS` → P2.
   - `BLOCKED` → `PASS` line → `STOP blocked`.
   - `NEEDS_CONTEXT` → `W1 WAIT`, role `builder` (the report's "Questions for the developer").
7. `P2 GATE`: read the last line of `validation-report.md` (written by `validate.sh`). Exit 0 and 1 are quality results. **Exit 2 (bad usage, or a dirty working tree) is not a quality FAIL**: no check ran. A missing report or `OVERALL` line means the script didn't finish, so resume the Builder once in the same pass to commit and re-run; if there's still none, record `FAIL`. Record PASS/FAIL for the progress file. **A script FAIL doesn't skip the Judge**: the Judge still runs so the Diagnoser gets both signals. While Sonar is parked, a Sonar `SKIPPED` is expected: it never fails the script, never blocks a Judge YES and never blocks a pass.
8. `P3 DIFF`: `HEAD = git rev-parse HEAD`. **The report's `HEAD:` line must equal it**: the script only runs on a clean tree, so the report then describes exactly the commits the Judge will see. On a mismatch, re-run `validate.sh` yourself once (same `--base`, `--out`, `--stacks`) and re-read the result (this edits no code); if it still mismatches or exits 2, record `FAIL`. Write `pass-N/diff.patch` = `git diff BASE..HEAD`.
9. `P4 JUDGE`: dispatch a **new** Judge sub-agent (never resumed) with a brief holding only `request.md`, `diff.patch` and `validation-report.md`. Parse `VERDICT`.
   - **Pass = script `OVERALL: PASS` and Judge `YES`.** Both → write the `PASS` line → P5.
   - Judge `NO`, or script `FAIL` (even with a Judge YES), and N < 3 → P6.
   - Same, and N = 3 → write the `PASS` line → `STOP cap`. **The Diagnoser doesn't run after pass 3.**
10. `P5 PROMOTE / PR`: follow [references/pr-step.md](references/pr-step.md). **frac-pro-ops:** ask `promotion-confirm` before merging the feature branch into the selected `release_<env>`, resolving conflicts and pushing it; then check/safely resolve release-to-unified conflicts and ask `pr-confirm` before the PR from `release_<env>` to `unified_<env>`. **chat-ai:** retain its existing direct feature-branch PR to `BASE_BRANCH`. Append `STATE: PASSED | pass: N | pr: <url|pending manual creation|declined by developer>` → **end**.
11. `P6 DIAGNOSER` (after pass 1 or 2 only): fill and dispatch the Diagnoser brief (after a pause: resume the same Diagnoser with `human-input.md`). Parse `DIAGNOSIS`.
    - `NEEDS_HUMAN` → `W1 WAIT` with role `diagnoser` and fix-plan's `Needs human` questions.
    - `FIXABLE` → write the `PASS` line → P0 (next pass).

**Pause (does not consume a pass).** Every human wait is saved here, in setup and in P5 too. Roles: `builder`, `diagnoser`, `criteria`, `branch`, `promotion-confirm`, `pr-confirm`.
12. `W1 WAIT`: save the questions first (Builder report, `fix-plan.md`, `request.md` "Open questions", `branch-proposal.md`, `release-proposal.md` or `pr-draft.md`). Append `STATE: PAUSED | pass: N | waiting_on: <role> | question: <short>`, post the questions verbatim (work item, pass, and the option to answer or end the loop), then wait. Dispatch nothing.
13. `W2 ANSWER`: save the reply verbatim to `pass-N/human-input.md` (setup waits: `setup-input.md`), the decision is `resume` or `end` (`pr-confirm`: `yes` or `no`), then:
    - `resume` or `yes` → append `STATE: RUNNING | pass: N` and continue the state that raised the wait: `builder` → P1 of the same pass (re-brief the resumed Builder); `diagnoser` → P6 of the same pass (aim for a `FIXABLE` plan, then step 11); `criteria` → S1; `branch` → S2; `promotion-confirm` → the exact merge/push in `release-proposal.md`; `pr-confirm` → PR step.
    - `no` (`pr-confirm`) → `STATE: PASSED | pass: N | pr: declined by developer`. For `promotion-confirm`, use the stage in `release-proposal.md`: decline the initial promotion without changing the release branch, or decline a later conflict-sync without undoing an already approved promotion and do not raise the blocked PR.
    - `end` → `STOP ended-by-human`.

**Stop (terminal)**
14. `STOP <reason>` (reason: `cap`, `blocked`, `ended-by-human`; `pass: 0` if it happens in setup): append `STATE: STOPPED | pass: N | reason: <reason>`, send the exhaustion report. No PR, no push, no further pass, and don't rule on open findings yourself.

**How it ends:** `PASSED` after P5, `cap` after 3 failed passes (straight from P4 of pass 3), a Builder `BLOCKED`, or the developer ending it in a pause. `NEEDS_CONTEXT` and `NEEDS_HUMAN` only **pause**.

**Retry cap: exactly 3 total passes** (the first attempt counts). The parent counts `PASS` lines. A pass is counted only when its `PASS` line is written, so pauses never use one up.

**Why 3:** it bounds cost and stops endless loops, and a third failure usually means the request or design needs a human (Superpowers' systematic-debugging: 3+ failed fixes, question the architecture). This deliberately differs from Superpowers' subagent-driven-development, which repeats until approved. See [references/progress-file.md](references/progress-file.md).

## Exhaustion report (any STOP)

Send to the developer, and keep the reason and pass in the `STOPPED` state line:
1. Reason (`cap`, `blocked`, `ended-by-human`) and the pass it happened on.
2. One row per pass: Builder status, validation PASS/FAIL (failing check IDs), Sonar result, Judge `met/total` and each NO/PARTIAL criterion, diagnosis outcome and item count (`n/a` for pass 3), and any pauses with their answers.
3. The last Judge report: each NO/PARTIAL criterion with its Missing/Extra/Misunderstood finding, plus the failing validation rows. At `cap` there is no pass-3 fix plan.
4. Branch state: feature branch, BASE, HEAD, `git log --oneline BASE..HEAD`, uncommitted changes, and whether the feature/release branch was pushed.
5. What wasn't done (promotion/PR) and what would let the developer carry on.

## Resuming after context loss

If you lose context, or the developer asks to resume, read **the header and the last `STATE:` line** of `progress.md` (algorithm in [references/progress-file.md](references/progress-file.md), section 4), never memory, chat or the `pass-N/` folders alone:
1. Check the two validation rules (header exists, last `STATE:` line is valid). Either fails → stop and ask.
2. Check out `BRANCH` and confirm `BASE` is still an ancestor of HEAD (skip while they're `pending`).
3. `PASSED` or `STOPPED` → report the outcome. `PAUSED` → re-post the saved questions for `waiting_on` (`pr-confirm`: re-ask from `pr-draft.md`) and keep waiting. `RUNNING` → N = `PASS` lines + 1; restart at the first state of pass N whose output file is missing (`builder-report.md`, `validation-report.md`, `diff.patch`, `judge-report.md`).
4. Re-read the state machine and the role file before dispatching.

## Red Flags: stop or escalate

Pause (`W1 WAIT`) or `STOP`, and tell the developer.
- The same check ID fails identically on two consecutive passes, or the Diagnoser proposes the same fix twice: pause (role `diagnoser`); never run that fix again.
- Acceptance criteria are missing or vague and weren't refined: pause (role `criteria`); never invent them.
- `LINQX_SONAR_ENABLED` is set while Sonar is parked (S1 fails "not implemented"): `STOP`; never unset it or skip the row.
- The report's `HEAD:` still differs from `git rev-parse HEAD` after your one re-run, or the tree is still dirty (exit 2) after the Builder committed: `STOP blocked`.
- The Builder touched files outside the work item's scope or outside the repo: fail the pass and say so.
- You want to tell the Judge what not to flag, give it the Builder's report, soften a NO, or fix code yourself "just this once". Never.
- You want to merge/push into `release_*` without the developer's promotion yes, raise a PR without its separate yes, push to a `unified_*` branch, or force-push. Never.
- Never merge or pull `release_*` into the feature branch to resolve conflicts; resolve on `release_*`.

## Parent rules

- Never edit code, tests or config. Never edit a sub-agent's report or soften a Judge NO.
- Never push, merge or create a PR without the developer's explicit yes in the promotion / PR step ([references/pr-step.md](references/pr-step.md)) and the other confirmations in linqx-branching-strategy section 7.
- Never change ADO state outside the confirmed PR step. Never create or change ADO service hooks.
- Never print or store a token or PAT in briefs, reports, the progress file or chat.

## Open items (TODO)

- **Sonar is parked** pending Rishabh's token. `validate.sh` shows S1 as SKIPPED, which never blocks a YES or a pass. See [references/local-sonar.md](references/local-sonar.md).
- Source branch: the loop uses the linqx-branching-strategy card (S2). Promotion differs: frac-pro-ops goes feature → `release_<env>` → PR `release_<env>` → `unified_<env>`; chat-ai keeps its direct feature-branch PR to `BASE_BRANCH`.
- The hook fired in the Cursor CLI (`--plugin-dir`); `tests/run-all.sh` passes on Linux and macOS. Untested: the Windows path (`run-hook.cmd`, `cygpath`), a marketplace install in the Cursor app, and sub-agent sessions.
- A second `NEEDS_HUMAN` in one pass isn't spelled out.
