---
name: linqx-dev-loop
description: "LINQX development loop for frac-pro-ops and chat-ai. Use when a developer wants a work item implemented end to end by sub-agents, with an independent check before any PR, e.g. 'run the dev loop for US 164772', 'build this with Builder and Judge', 'implement AB#<id> and open a PR when it passes', or to resume a paused or interrupted loop. Not for quick edits, or when the developer wants to drive each step by hand (use linqx-dev-workflow)."
license: UNLICENSED
metadata:
  author: Rishabh Suri (LINQX team, WalkingTree Technologies)
  version: 0.1.0
  status: scaffold (TODOs open, see the end of this file)
---

# LINQX dev loop (parent orchestrator)

You are the **parent agent**. You run a fixed state machine, hand work to sub-agents through brief files, and read back one status line plus a report file from each. You never edit product code, tests or config yourself, not even a one-line fix, because that would skip the Judge.

Related skills (named, not linked, so they resolve once the plugins are installed):
- **linqx-branching-strategy** (plugin of the same name): base branch and branch name (sections 0–1), PR rules (6), confirmations (7), chat-ai note.
- **linqx-dev-workflow** (plugin of the same name): intake, ADO context, questions and design (Phases 1–4) must be done before setup. Phase 5 is what the Builder follows.

## How it's triggered

The plugin's **sessionStart hook** ([hooks/hooks.json](../../hooks/hooks.json), [hooks/session-start.sh](../../hooks/session-start.sh), declared in `.cursor-plugin/plugin.json`) is the trigger. sessionStart fires when a conversation is created, before the first prompt exists, so the hook can't see the request. It injects a short gate (`additional_context`, wrapped in `<LINQX-DEV-LOOP-GATE>`) that tells the agent to classify the first request:
- **Development** (run this skill): it asks to implement or fix code for a work item or feature in frac-pro-ops or chat-ai. Signals: an action verb (develop, implement, fix bug, start work on, build this, pick up, code this) and/or a work item ID (`164772`, `US 164772`, `Task 164351`, `Bug 12345`, `#164772`, a `_workitems/edit/<id>` URL); an ID plus an action verb counts. The exact list is in the gate and the rule. Resuming or answering a paused loop also counts.
- **Not development** (do nothing, leave the session alone): questions (how does, explain, what is), reviews, research, docs, ADRs, estimations, or an ID with no action verb.
- Unsure → one yes/no question to the developer.

Sub-agents skip the gate (`<SUBAGENT-STOP>` in the gate, and a line in each brief). The hook also scans the working directory (and any `workspace_roots` in its input) for `.linqx/dev-loop/*/progress.md` with `STATE: PAUSED` or `RUNNING`, and adds a note naming the work item and `WAITING_ON`. Act on it even when the first request isn't a development request, and treat a later reply that answers a loop question as a resume. The hook does nothing in Ask mode and makes no network calls. **Cloud agents are out of scope.** The [rule](../../rules/linqx-dev-loop.mdc) carries the same criteria as a fallback where the hook doesn't run.

## Roles

| Role | Kind | Model | Job | Template |
|---|---|---|---|---|
| Parent | you | auto | Runs the states below, owns the ledger, enforces the cap, relays pause questions, runs the PR step | this file |
| Builder | sub-agent | auto | Plan, change, then run [validate.sh](scripts/validate.sh) and fix what it reports. Writes tests per criterion. Never writes `validation-report.md` | [builder-brief.md](templates/builder-brief.md) |
| Judge | sub-agent, **fresh each pass** | auto | Functionality only: YES/PARTIAL/NO per criterion and an overall YES/NO, from request, diff and validation report. Quality is the script's call, not its | [judge-brief.md](templates/judge-brief.md) |
| Diagnoser | sub-agent | auto | Root cause per miss, repeat detection, minimal fix plan. Runs only after pass 1 or 2 | [diagnoser-brief.md](templates/diagnoser-brief.md) |
| PR step | a task the parent runs, **not a sub-agent** | auto | Once the Judge says YES and validation is PASS: preflight, title and description, ask the developer, then the ADO MCP call if configured, else a ready-to-paste PR | [pr-preflight.sh](scripts/pr-preflight.sh) |

**Models: `auto` for every role.** There are **exactly three sub-agents**: Builder, Judge and Diagnoser. The parent and the PR step run in your own session.

Sub-agent rules:
- **Sub-agents never spawn sub-agents** or other agents. Each template says so. If one did, treat the pass as failed and note it in the ledger.
- The Builder and Diagnoser are resumed between passes (same agent each time). If a resume isn't possible, start a fresh one and log `agent restarted`.
- The **Judge starts fresh every pass**: a new sub-agent with no memory of earlier verdicts. Never resume a Judge.
- **The cap is enforced by you, from the ledger.** Sub-agents never count passes or decide whether to continue; `{{PASS}}` and `{{PASSES_LEFT}}` are information only.

## Files

Everything lives in `.linqx/dev-loop/<work-item>/` (= `LOOP_DIR`) in the working repo, never committed. Ledger spec: [references/progress-file.md](references/progress-file.md).

| File | Written by | Read by |
|---|---|---|
| `request.md` | Parent (setup) | Builder, Judge, Diagnoser |
| `progress.md` (ledger) | Parent only | Parent |
| `pass-N/builder-brief.md` | Parent | Builder |
| `pass-N/builder-report.md` | Builder | Parent, Diagnoser (**never the Judge**) |
| `pass-N/validation-report.md`, `logs/` | `validate.sh` (never hand-written) | Parent, Judge, Diagnoser |
| `pass-N/diff.patch` | Parent: `git diff BASE..HEAD` | Judge, Diagnoser |
| `pass-N/judge-brief.md`, `judge-report.md` | Parent, Judge | Judge; Parent, Diagnoser |
| `pass-N/diagnoser-brief.md`, `fix-plan.md` | Parent, Diagnoser | Diagnoser; Parent, next Builder |
| `pass-N/human-input.md` | Parent (developer's answers, verbatim) | Builder or Diagnoser on resume |
| `pr-draft.md` | Parent (P5: title, description, source, target) | Parent, developer |
| `branch-proposal.md`, `setup-input.md` | Parent (S2 names awaiting confirmation; setup answers) | Parent on resume |

Briefs hold paths and a few facts. Never paste chat or the Builder's reasoning into a brief.

## Placeholders you fill

| Placeholder | Value | Used in |
|---|---|---|
| `{{WORK_ITEM}}`, `{{REPO}}`, `{{BRANCH}}`, `{{BASE}}` | from the ledger header | all |
| `{{LOOP_DIR}}` | `.linqx/dev-loop/<work-item>` | all |
| `{{PASS}}` | current pass number from the ledger (1–3) | all |
| `{{FIX_PLAN}}` | path to the previous pass's `fix-plan.md` on pass 2+, `none` on pass 1 | builder |
| `{{HEAD}}` | `git rev-parse HEAD` after the Builder returns | judge, diagnoser |
| `{{STACKS}}` | a comma-separated list with **no spaces**, from `java`, `python`, `angular` (e.g. `java,angular`), from the design / files expected to change | builder |
| `{{DESIGN_POINTERS}}` | paths or links to the approved design and ADO context from linqx-dev-workflow Phase 4 | builder |
| `{{VALIDATE_SH}}` | `<LINQX_DEV_LOOP_ROOT>/skills/linqx-dev-loop/scripts/validate.sh`, taking the root from the `LINQX_DEV_LOOP_ROOT=` line the session hook put in your context | builder |
| `{{PRIOR_PASS_LINES}}` | the ledger's per-pass lines for passes before this one, verbatim, or `none` | diagnoser |
| `{{PASSES_LEFT}}` | `3 - PASS` (1 or 2: the Diagnoser never runs after pass 3) | diagnoser |
| `{{HUMAN_INPUT}}` | path to `pass-N/human-input.md` after a pause in this pass, else `none` | builder, diagnoser |

The pre-flight script is in the same folder (`pr-preflight.sh`). If the `LINQX_DEV_LOOP_ROOT=` line is missing (the hook didn't run), look for the scripts in this order: `~/.cursor/plugins/cache/*/linqx-dev-loop/*/skills/linqx-dev-loop/scripts/` (newest), then `team-custom/linqx-dev-loop/skills/linqx-dev-loop/scripts/` in a cursor-skills checkout; if neither exists, ask the developer. Fill each placeholder with the bare value; the templates carry no hints you need to delete. Never put a token or PAT in a placeholder. Delete the judge-brief's leading parent comment before handing it over.

## State machine

Before each state, append a marker line to the ledger: `Setup > <STATE>` or `Pass N/3 > <STATE>`. Line formats: [references/progress-file.md](references/progress-file.md).

**Setup (once).** The ledger exists from the first step, so every human wait can be saved and resumed.
1. `S1 REQUEST`: create `LOOP_DIR`, `request.md` (work item ID, the raw request, `Criteria: pending`), the ledger header (`BRANCH`, `BASE`, `BASE_BRANCH`, `TARGET` = `pending`, STATE `RUNNING`, CAP 3), and add `.linqx/` to `.git/info/exclude` if `git check-ignore .linqx` says it isn't ignored (add a `.gitignore` line only if a ledger file ever gets staged). Then fill `request.md`: title, acceptance criteria `AC1..ACn`, target environment (`qa`, `uat` or `preprod`). The criteria come from the work item text or the developer's request, nothing else. If either isn't detailed enough to judge against, write the questions under "Open questions" and `W1 WAIT` with role `criteria`; the loop starts only once there's a testable criterion.
2. `S2 BRANCH`: write the exact base branch and work-branch names to `branch-proposal.md`, and `W1 WAIT` with role `branch` for the developer's confirmation (skip if you're already on this work item's branch with a clean tree). Then cut it (never push here) and set `BRANCH` and `BASE_BRANCH` in the header. **frac-pro-ops:** per linqx-branching-strategy section 0 (base `unified_production`), named `<id>-<short-desc>`. **chat-ai** (the loop overrides the strategy): cut from **whatever branch is currently checked out**, pulled fast-forward only, named `story/us-<id>-<short-desc>` (task or bug: `task/<id>-<short-desc>` or `fix/<id>-<short-desc>`, matching an existing branch if there is one).
3. `S3 BASE`: `BASE = git rev-parse HEAD`. Set once in the header, never changed. Every diff is `BASE..HEAD`, never `HEAD~1` and never the base branch tip.
4. `S4 HEADER`: set `TARGET` (`release_<env>` for frac-pro-ops, `BASE_BRANCH` for chat-ai) and check that nothing is still `pending`.

**Each pass (N = 1, 2, 3)**
5. `P0 START`: **re-read the ledger and this section.** N = per-pass lines + 1. If N > 3 → `STOP cap`. Create `pass-N/`.
6. `P1 BUILDER`: fill and dispatch the Builder brief (pass 2+: includes the previous `fix-plan.md`; after a pause: includes `human-input.md`). Parse its `STATUS` line.
   - `DONE` or `DONE_WITH_CONCERNS` → P2.
   - `BLOCKED` → per-pass line → `STOP blocked`.
   - `NEEDS_CONTEXT` → `W1 WAIT`, role `builder` (the report's "Questions for the developer").
7. `P2 GATE`: read the last line of `validation-report.md` (written by `validate.sh`). Exit 0 and 1 are quality results. **Exit 2 (bad usage, or a dirty working tree) is not a quality FAIL**: no check ran. A missing report or `OVERALL` line means the script didn't finish, so resume the Builder once in the same pass to commit and re-run; if there's still none, record `FAIL`. Record PASS/FAIL for the ledger. **A script FAIL doesn't skip the Judge**: the Judge still runs so the Diagnoser gets both signals. While Sonar is parked, a Sonar `SKIPPED` is expected: it never fails the script, never blocks a Judge YES and never blocks a pass.
8. `P3 DIFF`: `HEAD = git rev-parse HEAD`. **The report's `HEAD:` line must equal it**: the script only runs on a clean tree, so the report then describes exactly the commits the Judge will see. On a mismatch, re-run `validate.sh` yourself once (same `--base`, `--out`, `--stacks`) and re-read the result (this edits no code); if it still mismatches or exits 2, record `FAIL`. Write `pass-N/diff.patch` = `git diff BASE..HEAD`.
9. `P4 JUDGE`: dispatch a **new** Judge sub-agent (never resumed) with a brief holding only `request.md`, `diff.patch` and `validation-report.md`. Parse `VERDICT`.
   - **Pass = script `OVERALL: PASS` and Judge `YES`.** Both → write the per-pass line → P5.
   - Judge `NO`, or script `FAIL` (even with a Judge YES), and N < 3 → P6.
   - Same, and N = 3 → write the per-pass line with `diagnoser: n/a` → `STOP cap`. **The Diagnoser doesn't run after pass 3.**
10. `P5 PR`: run the PR step ([references/pr-step.md](references/pr-step.md)): preflight, draft, then `W1 WAIT` (`pr-confirm`: "Raise this PR?"). Append the `PR:` line (a URL, `pending manual creation` or `declined by developer`) and set STATE `PASSED` → **end**.
11. `P6 DIAGNOSER` (after pass 1 or 2 only): fill and dispatch the Diagnoser brief (after a pause: resume the same Diagnoser with `human-input.md`). Parse `DIAGNOSIS`.
    - `NEEDS_HUMAN` → `W1 WAIT` with role `diagnoser` and fix-plan's `Needs human` questions.
    - `FIXABLE` → write the per-pass line → P0 (next pass).

**Pause (does not consume a pass).** Every human wait is saved here, in setup and in P5 too. Roles: `builder`, `diagnoser`, `criteria`, `branch`, `pr-confirm`.
12. `W1 WAIT`: save the questions first (Builder report, `fix-plan.md`, `request.md` "Open questions", `branch-proposal.md` or `pr-draft.md`). Set STATE `PAUSED` and WAITING_ON to the role, append `<Setup|Pass N/3>: PAUSED <role> | questions: <n>`, post the questions verbatim (work item, pass, and the option to answer or end the loop), then wait. Dispatch nothing.
13. `W2 ANSWER`: save the reply verbatim to `pass-N/human-input.md` (setup waits: `setup-input.md`), append the `HUMAN_INPUT` line with `decision` `resume` or `end` (`pr-confirm`: `yes` or `no`), then:
    - `resume` or `yes` → STATE `RUNNING`, WAITING_ON `none`, and continue the state that raised the wait: `builder` → P1 of the same pass (re-brief the resumed Builder); `diagnoser` → P6 of the same pass (aim for a `FIXABLE` plan, then step 11); `criteria` → S1; `branch` → S2; `pr-confirm` → PR step 5.
    - `no` (`pr-confirm` only) → `PR: declined by developer`, STATE `PASSED`.
    - `end` → `STOP ended-by-human`.

**Stop (terminal)**
14. `STOP <reason>` (reason: `cap`, `blocked`, `ended-by-human`; `pass: 0` if it happens in setup): set STATE `STOPPED` and STOP_REASON, append the `STOPPED:` line, send the exhaustion report. No PR, no push, no further pass, and don't rule on open findings yourself.

**How the loop ends:** a pass (`PASSED` after P5), 3 failed passes (`cap`, straight from P4 of pass 3), a Builder `BLOCKED`, or the developer ending it during a pause. A Builder `NEEDS_CONTEXT` or a Diagnoser `NEEDS_HUMAN` **pauses** the loop; it never stops it.

**Retry cap: exactly 3 total passes** (the first attempt counts). The parent counts per-pass lines in the ledger. A pass is counted only when its per-pass line is written, so pauses never use one up.

```mermaid
flowchart TD
  S[Setup: ledger, request, branch, BASE] -->|questions| W
  S --> P0[P0 re-read ledger, N = lines + 1]
  P0 -->|N > 3| X[STOP cap]
  P0 --> B[P1 Builder]
  B -->|BLOCKED| XB[STOP blocked]
  B -->|NEEDS_CONTEXT| W[W1 WAIT: ask developer]
  B -->|DONE*| G[P2 gate] --> D[P3 diff BASE..HEAD] --> J[P4 fresh Judge]
  J -->|pass: YES and script PASS| PR[P5 PR step] --> OK[PASSED]
  PR -->|raise this PR?| W
  J -->|no pass, N < 3| DG[P6 Diagnoser]
  J -->|no pass, N = 3| X
  DG -->|NEEDS_HUMAN| W
  DG -->|FIXABLE| P0
  W --> A[W2 answer saved]
  A -->|resume, builder| B
  A -->|resume, diagnoser| DG
  A -->|resume, criteria or branch| S
  A -->|yes| PR
  A -->|no| OK
  A -->|end| XE[STOP ended-by-human]
```

## Exhaustion report (any STOP)

Send to the developer, and keep the same facts in the ledger's `STOPPED:` line:
1. Reason (`cap`, `blocked`, `ended-by-human`) and the pass it happened on.
2. One row per pass: Builder status, validation PASS/FAIL (with failing check IDs), Sonar result, Judge `met/total` and each NO/PARTIAL criterion, diagnosis outcome and item count (`n/a` for pass 3), and any pauses with their answers.
3. The last Judge report (`pass-N/judge-report.md`): each NO/PARTIAL criterion with its Missing/Extra/Misunderstood finding, plus the failing validation rows. At `cap` there is no pass-3 fix plan; mention the previous pass's `fix-plan.md` only if it helps.
4. Branch state: branch, BASE, HEAD, `git log --oneline BASE..HEAD`, uncommitted changes yes/no, pushed: no.
5. What wasn't done (no PR, nothing pushed) and what would let the developer carry on.

## Resuming after context loss

If you lose context, or the developer asks to resume, rebuild state **from the ledger alone** (resume algorithm in [references/progress-file.md](references/progress-file.md)), not from memory or chat. In short:
1. Validate the ledger (that spec's validation rules). If it's missing or corrupt, stop and ask. Never rebuild it from the `pass-N/` folders alone.
2. Check out BRANCH and confirm BASE is still an ancestor of HEAD (skip while they're still `pending`).
3. `PASSED` or `STOPPED` → nothing to resume. Report the outcome.
4. `PAUSED` → you're still waiting, whatever WAITING_ON says (`builder`, `diagnoser`, `criteria`, `branch`, `pr-confirm`). If no `HUMAN_INPUT` line follows the last `PAUSED` line, re-post the saved questions (for `pr-confirm`, re-ask from `pr-draft.md`) and keep waiting. If one does, carry on from `W2 ANSWER`.
5. `RUNNING` → N = per-pass lines + 1. The last `Pass N/3 > <STATE>` marker says where you were. Redo that state from its start, because a half-finished state's outputs can't be trusted.
6. Re-read the state machine and the template before dispatching.

## Models

Every role runs on `auto`. Set `auto` explicitly on each sub-agent you dispatch.

## Parent rules

- Never edit code, tests or config. Never edit a sub-agent's report or soften a Judge NO.
- Never tell the Judge what not to flag, and never give it the Builder's report.
- Never push, merge or create a PR without the developer's yes in the PR step (references/pr-step.md, step 3) (and the other confirmations in linqx-branching-strategy section 7).
- Never change ADO state outside the confirmed PR step. Never create or change ADO service hooks.
- Never print or store a token or PAT in briefs, reports, the ledger or chat.

## Open items (TODO)

- **Sonar is parked** pending Rishabh's token (no server, scanner, token or SonarCloud work until then). `validate.sh` reports S1 as SKIPPED, which never blocks a YES or a pass. The severity gate to implement later is documented in `validate.sh`. Findings so far: [references/local-sonar.md](references/local-sonar.md).
- The loop overrides linqx-branching-strategy (which wasn't edited): frac-pro-ops PRs the work branch into `release_<env>` (the strategy merges there, then PRs `release_*` → `unified_*`); chat-ai cuts from the checked-out branch and PRs back into it (the strategy says cut from QA and confirm targets with the tech lead).
- The hook fired in the Cursor CLI (`--plugin-dir`) and is tested on Linux and macOS (bash 3.2, BSD sed). Not yet tried through a marketplace install in the Cursor app, or for sub-agent sessions.
- After a pause, the per-pass line's fields must be rebuilt from the reports; a second `NEEDS_HUMAN` in one pass isn't spelled out.
