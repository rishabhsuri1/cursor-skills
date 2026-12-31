# linqx-dev-loop

LINQX development loop for frac-pro-ops and chat-ai (Cursor plugin, v0.6.0). A parent agent runs a fixed state machine: a **Builder** sub-agent changes the code, a script validates it, a fresh **Judge** checks the diff against the request and the approved design (`docs/designs/<work-item>/approved.md` from linqx-design-doc), a **Diagnoser** plans the fix after a miss. After a passing pass, two post-loop gates run outside the inner Dev Loop: a fresh read-only **Code Reviewer** from `linqx-code-review` reviews the local diff (max 3 rounds; High and Medium block, Low is advisory; the same Builder auto-fixes), then the same Builder updates the architecture graph once. Then the feature is promoted and a PR is raised per linqx-branching-strategy. The loop is capped at 5 passes. Briefs go to the sub-agents as files, and a progress file survives context loss. The roles are prompt files, not skills.

## Prerequisites

- **Git** and **bash**. On macOS and Linux that is already there. **On Windows install Git for Windows** (https://gitforwindows.org) and keep **Git Bash** (`bash.exe`) on the PATH or in its default location (`C:\Program Files\Git\bin`): the hook wrapper `hooks/run-hook.cmd` and every script run through it, and the agent runs the scripts as `bash <path>`.
- **Python** (`python3`, `python` or `py`, any 3.x) only for `pr-preflight.sh` (it prints JSON) and for Python projects in `validate.sh`.
- The project's own build tools for the stacks you change (Maven/Gradle or their wrappers, Node + `node_modules`, pytest/mypy).
- Windows is **untested**: see "Tests" below for what is covered and what isn't.

## Workflow (the steps the parent runs)

1. **Gate.** The sessionStart hook injects a gate; the agent classifies the first request. Only a development request starts the loop. A paused loop in the working directory is announced.
1b. **S0 DESIGN-CHECK (warning only).** Run `scripts/check-design-gate.sh`, which looks for `docs/designs/<work-item>/approved.md` on the `docs/designs` branch (fallback: the current branch; `--parent-story` or `--design-path` when relevant). If found, the loop uses the saved copy as design input. If missing, it shows "No approved design doc found for <id>; results may be impacted." and continues. The loop never writes or starts a design doc and never invokes `linqx-design-doc`. The warning appears only at start; `pr-preflight.sh` has no design check.
2. **S1 REQUEST.** Create `.linqx/dev-loop/<work-item>/` and `progress.md`; write `request.md` with acceptance criteria. Vague or missing criteria pause the loop for questions.
3. **S2 BRANCH.** Follow linqx-branching-strategy sections 0–1: show its source-branch card, then cut the feature branch from the chosen base without a separate branch-name confirmation.
4. **S3 BASE, S4 HEADER.** Record BASE (`git rev-parse HEAD`) in the progress file header.
5. **P0 START.** Re-read the progress file; N = `PASS` lines + 1; N > 5 means stop at the cap.
6. **P1 BUILDER.** Fill and dispatch `roles/builder.md`: plan, change, commit, run `validate.sh`, fix what it reports.
7. **P2 GATE.** Read `validation-report.md` (written by the script, `OVERALL: PASS|FAIL`).
8. **P3 DIFF.** Check the report's `HEAD:` equals `git rev-parse HEAD`; write `diff.patch` (`BASE..HEAD`).
9. **P4 JUDGE.** A new Judge (`roles/judge.md`) sees only the request, the diff, the validation report and the approved design (`docs/designs/<work-item>/approved.md`, when present); it verifies every acceptance criterion and the component change list against the design (functionality, acceptance criteria and approved design only). A pass needs script PASS **and** Judge YES.
10. **P4B CODE REVIEW (Post-Loop Gate A, max 3 rounds).** A fresh read-only Code Reviewer (`linqx-code-review`, `roles/code-reviewer.md`, model `auto`, never given `builder-report.md`) reviews `git diff -w BASE..HEAD`. High and Medium findings block; Low findings are advisory and listed in the final summary. On High/Medium in round 1 or 2, the exact same Builder is resumed to auto-fix, commit and re-run `validate.sh`, then a fresh Code Reviewer re-reviews and verifies the prior round's findings at `HEAD`. High/Medium still open after round 3 → stop with `reason: review-cap`, no PR.
11. **P4C ARCH GRAPH (Post-Loop Gate B, once).** After Code Review is CLEAN, and only when `graph/` exists, the same Builder updates `graph/<module>.yaml` (and `graph/_modules.yaml` if a module was added) to match the finalized `BASE..HEAD` diff, verifies zero secrets in `graph/`, runs any repo graph validator and commits on the feature branch.
12. **P5 PROMOTE / PR.** Delegate to linqx-branching-strategy (sections 2–6), including the source and target branches, conflicts, pushing and the PR. Pause only when linqx-branching-strategy itself asks, and end the loop when linqx-branching-strategy ends this step.
13. **P6 DIAGNOSER.** After a failed pass 1–4: `roles/diagnoser.md` writes `fix-plan.md`; back to step 5. After pass 5: stop at the cap.
14. **Pause and resume.** Any human question saves state, pauses (no pass used) and resumes from the header and the last `STATE:` line. **Stop** reasons: `cap`, `blocked`, `ended-by-human`, `review-cap`.

## Files

| Path | What it is |
|---|---|
| `.cursor-plugin/plugin.json` | Plugin manifest (declares the hooks) |
| `hooks/hooks.json` | Registers the sessionStart hook, called through `run-hook.cmd` |
| `hooks/run-hook.cmd` | Polyglot wrapper (cmd on Windows, bash elsewhere) that finds bash and runs the hook script |
| `hooks/session-start.sh` | Injects the gate, the plugin path, the role files and any paused or running loop note |
| `rules/linqx-dev-loop.mdc` | Fallback rule with the same development-request criteria where the hook doesn't run |
| `skills/linqx-dev-loop/SKILL.md` | The parent orchestrator: state machine, pause and resume, Red Flags, cap |
| `skills/linqx-dev-loop/roles/builder.md` | Builder role file (prompt file, template for `pass-N/builder-brief.md`); implements against `docs/designs/<work-item>/approved.md`; doesn't touch `graph/` during inner coding passes; post-loop, the same Builder fixes Code Review findings and updates `graph/<module>.yaml` once (Post-Loop Gate B) |
| `skills/linqx-dev-loop/roles/judge.md` | Judge role file: functionality only, never sees the Builder's report; checks the diff against the acceptance criteria and the approved design (functionality only) |
| `skills/linqx-dev-loop/roles/diagnoser.md` | Diagnoser role file: root cause, repeat detection, minimal fix plan |
| `skills/linqx-dev-loop/scripts/validate.sh` | Deterministic typecheck and tests; refuses a dirty tree; Sonar parked. Angular: `tsc` via `tsconfig.app.json` or `src/tsconfig.app.json`; affected specs only (`--include`), full suite only with `--full` |
| `skills/linqx-dev-loop/scripts/pr-preflight.sh` | PR preflight: refuses unless the last pass shows validation PASS and judge YES; never pushes without `--push` |
| `skills/linqx-dev-loop/scripts/check-design-gate.sh` | Warn-only `S0 DESIGN-CHECK`: looks up the approved design on the `docs/designs` branch (fallback: current branch), saves a local copy, and always exits 0 |
| `skills/linqx-dev-loop/references/design-gate.md` | `S0 DESIGN-CHECK` protocol (docs/designs branch lookup, fallbacks, warning and continue) |
| `skills/linqx-dev-loop/scripts/check-progress.sh` | Checks `progress.md` against its two validation rules |
| `skills/linqx-dev-loop/references/review-fixes.md` | PR review comment fix protocol, `decisions.md` bookkeeping, conflict pause and strict scope guardrails |
| `skills/linqx-dev-loop/references/progress-file.md` | Progress file format (header, `STATE:`, `PASS`, `REVIEW` and `GRAPH` lines), resume, two validation rules, why the cap is 5 |
| `skills/linqx-dev-loop/references/post-loop.md` | Post-loop gates P4B (Code Review with `linqx-code-review`, max 3 rounds, `review-cap`) and P4C (architecture graph, once), and their resume rules |
| `skills/linqx-dev-loop/references/placeholders.md` | Placeholders the parent fills in briefs, including the Code Reviewer's |
| `skills/linqx-dev-loop/references/trigger.md` | How the loop is triggered (sessionStart gate, development vs non-development requests) |
| `skills/linqx-dev-loop/references/pr-step.md` | The PR step, which delegates promotion and PR rules to linqx-branching-strategy (the PR creator is the parent plus the preflight script, not a sub-agent) |
| `skills/linqx-dev-loop/references/local-sonar.md` | Findings on running Sonar locally (parked) |
| `skills/linqx-dev-loop/references/tdd-evidence.md` | Reverse-tree TDD proof (`T1`), file classification, targeted runners, and human refactor exemption |
| `tests/run-all.sh` | Runs every `tests/test-*.sh`, `bash -n`, and shellcheck if installed |
| `tests/test-*.sh`, `tests/lib.sh`, `tests/classify-request.sh` | The tests, their shared helpers, and the request-classification helper |
| `tests/pressure/` | Manual agent-behaviour scenarios (not run automatically) |
| `.gitattributes` | Keeps LF line endings for scripts and the wrapper |

## Tests

`bash tests/run-all.sh` runs every small `tests/test-*.sh` (one behaviour per file, bash 3.2 and BSD tools compatible, temp dirs only), then `bash -n` on all scripts and shellcheck if it is installed. They cover `validate.sh`, `pr-preflight.sh`, `check-progress.sh`, the session-start hook, development-request detection (against the gate text, see below), the `run-hook.cmd` wrapper, and the structure of the plugin.

- **Request detection can't live in a hook.** Cursor's `sessionStart` hook gets no prompt text, and `beforeSubmitPrompt` gets the prompt but can only allow or block it, not add context. So the hook injects the gate text and the agent classifies the first request. `tests/classify-request.sh` is an executable copy of those criteria, used only by the tests.
- **Windows is untested.** The `cmd` half of `hooks/run-hook.cmd`, real `cygpath`, and Git Bash on Windows were never run; the tests check the bash half, simulate `cygpath`, and check statically that the files are LF-only, scripts are run as `bash <path>`, and no GNU-only or bash-4-only construct is used.
- **`tests/pressure/`** holds scenario prompts for agent behaviour (not run by `run-all.sh`); see `tests/pressure/README.md` for how to run them by hand with the Cursor CLI.
