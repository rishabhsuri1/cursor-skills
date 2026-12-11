# linqx-dev-loop

LINQX development loop for frac-pro-ops and chat-ai (Cursor plugin, v0.1.0, scaffold). A parent agent runs a fixed state machine: a **Builder** sub-agent changes the code, a script validates it, a fresh **Judge** checks the diff against the request, a **Diagnoser** plans the fix after a miss, and a PR is raised only after a pass and the developer's yes. The loop is capped at 3 passes. Briefs go to the sub-agents as files, and a progress file survives context loss. The roles are prompt files, not skills.

## Workflow (the steps the parent runs)

1. **Gate.** The sessionStart hook injects a gate; the agent classifies the first request. Only a development request starts the loop. A paused loop in the working directory is announced.
2. **S1 REQUEST.** Create `.linqx/dev-loop/<work-item>/` and the ledger; write `request.md` with acceptance criteria. Vague or missing criteria pause the loop for questions.
3. **S2 BRANCH.** Propose the base and work-branch names, get the developer's confirmation, cut the branch.
4. **S3 BASE, S4 HEADER.** Record BASE (`git rev-parse HEAD`) and the PR target in the ledger.
5. **P0 START.** Re-read the ledger; N = per-pass lines + 1; N > 3 means stop at the cap.
6. **P1 BUILDER.** Fill and dispatch `roles/builder.md`: plan, change, commit, run `validate.sh`, fix what it reports.
7. **P2 GATE.** Read `validation-report.md` (written by the script, `OVERALL: PASS|FAIL`).
8. **P3 DIFF.** Check the report's `HEAD:` equals `git rev-parse HEAD`; write `diff.patch` (`BASE..HEAD`).
9. **P4 JUDGE.** A new Judge (`roles/judge.md`) sees only the request, the diff and the validation report. A pass needs script PASS **and** Judge YES.
10. **P5 PR.** Preflight, draft, ask "Raise this PR?", then create it (ADO MCP) or hand over a ready-to-paste PR.
11. **P6 DIAGNOSER.** After a failed pass 1 or 2: `roles/diagnoser.md` writes `fix-plan.md`; back to step 5. After pass 3: stop at the cap.
12. **Pause and resume.** Any human question saves state, pauses (no pass used) and resumes from the ledger. **Stop** reasons: `cap`, `blocked`, `ended-by-human`.

## Files

| Path | What it is |
|---|---|
| `.cursor-plugin/plugin.json` | Plugin manifest (declares the hooks) |
| `hooks/hooks.json` | Registers the sessionStart hook, called through `run-hook.cmd` |
| `hooks/run-hook.cmd` | Polyglot wrapper (cmd on Windows, bash elsewhere) that finds bash and runs the hook script |
| `hooks/session-start.sh` | Injects the gate, the plugin path, the role files and any paused or running loop note |
| `rules/linqx-dev-loop.mdc` | Fallback rule with the same development-request criteria where the hook doesn't run |
| `skills/linqx-dev-loop/SKILL.md` | The parent orchestrator: state machine, pause and resume, Red Flags, cap |
| `skills/linqx-dev-loop/roles/builder.md` | Builder role file (prompt file, template for `pass-N/builder-brief.md`) |
| `skills/linqx-dev-loop/roles/judge.md` | Judge role file: functionality only, never sees the Builder's report |
| `skills/linqx-dev-loop/roles/diagnoser.md` | Diagnoser role file: root cause, repeat detection, minimal fix plan |
| `skills/linqx-dev-loop/scripts/validate.sh` | Deterministic typecheck and tests; refuses a dirty tree; Sonar parked |
| `skills/linqx-dev-loop/scripts/pr-preflight.sh` | Checks before a PR is drafted |
| `skills/linqx-dev-loop/references/progress-file.md` | Ledger spec, validation rules, resume algorithm, why the cap is 3 |
| `skills/linqx-dev-loop/references/pr-step.md` | The PR step (the PR creator is the parent plus the preflight script, not a sub-agent) |
| `skills/linqx-dev-loop/references/local-sonar.md` | Findings on running Sonar locally (parked) |
| `tests/run-all.sh` | Runs every `tests/test-*.sh`, `bash -n`, and shellcheck if installed |
| `tests/test-validate.sh`, `tests/test-session-start-hook.sh`, `tests/lib.sh` | Tests for `validate.sh`, the hook and the wrapper's bash path; shared helpers |
| `.gitattributes` | Keeps LF line endings for scripts and the wrapper |

## Tests

`bash tests/run-all.sh` (bash 3.2 and BSD tools compatible). The Windows path of `run-hook.cmd` is untested.
