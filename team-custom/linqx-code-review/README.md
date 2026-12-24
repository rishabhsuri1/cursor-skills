# linqx-code-review (v1.1.0)

LINQX team plugin for a **strictly local, read-only Code Reviewer**. It reviews the **local diff** (the changed `+` lines only) with the same review brain Code Review Bot applies to Azure DevOps PRs: excluded files, low-risk docs/tests, risky paths, five categories, High/Medium/Low severity, the 17 common issues, and prior-round finding verification against the code at `HEAD`. **High and Medium findings block; Low findings are advisory.**

It never talks to Azure DevOps, never posts comments, never approves, and never changes code.

> New plugin, built from scratch on Dec 23, 2026. It replaces the temporary `linqx-pr-review` rebuild. Srihari's earlier `linqx-pr-review` stays archived (not published) at [`team-custom/linqx-pr-review-deprecated/`](../linqx-pr-review-deprecated/).

## Two ways to use it
- **In-loop mode:** `linqx-dev-loop` runs it as **Post-Loop Gate A (P4B CODE REVIEW)**, after its inner Dev Loop passes (`validate.sh` PASS + Judge YES) and before the post-loop architecture graph step and P5. `linqx-dev-loop` pins `HEAD` and `diff.patch`, dispatches a fresh read-only Code Reviewer with [`roles/code-reviewer.md`](skills/linqx-code-review/roles/code-reviewer.md), and handles fixes (the same Builder, at most 3 rounds).
- **Standalone local mode:** a developer asks for a local review of their branch or uncommitted diff before opening a PR. The [Apply Intelligently rule](rules/linqx-code-review.mdc) (`alwaysApply: false`) loads [`SKILL.md`](skills/linqx-code-review/SKILL.md).

## Contents
| Path | Purpose |
|---|---|
| `.cursor-plugin/plugin.json` | Plugin manifest; registers `hooks/hooks.json` |
| `hooks/` | `hooks.json` (`beforeShellExecution`), the cross-platform `run-hook.cmd` wrapper, and `before-push-review-gate.sh`, the push review gate |
| `rules/linqx-code-review.mdc` | Apply Intelligently companion rule for standalone local reviews; points to the skill |
| `skills/linqx-code-review/SKILL.md` | Standalone local mode workflow, in-loop contract, verdicts and severity gating. Single source of truth |
| `skills/linqx-code-review/roles/code-reviewer.md` | Read-only Code Reviewer brief (fresh every round), inputs, process, output format and verdicts |
| `skills/linqx-code-review/references/review-checklist.md` | Code Review Bot parity: diff command, 42 excluded-file patterns, low-risk regex, risky regex, categories, severity rubric, the 17 common issues, prior-round verification, blocked/empty rule |
| `tests/` | `bash tests/run-all.sh` |

## Push review gate (v1.1.0)
The plugin's `beforeShellExecution` hook checks every `git push` Cursor's agent runs against the local stamp `$(git rev-parse --git-dir)/linqx-code-review-clean`. If the stamp records `verdict=CLEAN` for the current `HEAD`, the push proceeds. Otherwise the push is denied and the agent is told to run linqx-code-review right away, write the stamp only on `CLEAN`, and retry the push (or stop and show the High/Medium findings). Dry runs, deletes, non-push commands and pushes outside a git repo pass through. The hook never runs the review itself and installs no `.git/hooks/pre-push`. Details: [SKILL.md](skills/linqx-code-review/SKILL.md), "Review-clean stamp (push review gate)".

## Boundaries (no overlap)
- **linqx-dev-loop Judge:** functionality, the request criteria and the approved design. linqx-code-review never checks those.
- **linqx-dev-loop post-loop architecture graph step:** updates the architecture graph files once after Code Review passes. linqx-code-review never checks them.
- **Code Review Bot:** reviews the actual PR on Azure DevOps after it is opened.

## Referenced by name (not copied)
`linqx-dev-loop`, `linqx-dev-self-check`, and Superpowers `verification-before-completion`.

## Tests
```
bash team-custom/linqx-code-review/tests/run-all.sh
```
