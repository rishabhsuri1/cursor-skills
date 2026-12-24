---
name: linqx-code-review
description: "Use when a developer asks for a local code review of their own branch or uncommitted changes before opening a PR, e.g. 'review my local diff', 'code review my branch', 'check my staged changes before I raise the PR'. Also the Code Reviewer that linqx-dev-loop dispatches as its post-loop Code Review gate. A strictly local, read-only review of the changed + lines with Code Review Bot's review brain: High and Medium findings block, Low is advisory, blocked or empty is never clean. Not for building or fixing code (linqx-dev-loop) or design documents (linqx-design-doc)."
license: UNLICENSED
metadata:
  author: Rishabh Suri (LINQX team, WalkingTree Technologies)
  version: 1.1.0
---

# LINQX code review (local Code Reviewer)

A **strictly local, read-only** code review of the local diff, applying Code Review Bot's review brain: changed `+` lines only, excluded files, low-risk docs/tests, risky paths, five categories, High/Medium/Low severity, the 17 common issues, and prior-round finding verification against the code at `HEAD`. It never accesses Azure DevOps, never posts comments, never approves, and never changes code.

Review criteria: [roles/code-reviewer.md](roles/code-reviewer.md) and [references/review-checklist.md](references/review-checklist.md).

## Two modes

| | **In-loop mode** | **Standalone local mode** |
|---|---|---|
| Who calls it | **linqx-dev-loop**, as **Post-Loop Gate A (P4B CODE REVIEW)**, after its inner Dev Loop passes (`validate.sh` PASS + Judge YES) | The developer, directly, before opening a PR |
| Rounds | Up to 3; linqx-dev-loop resumes its same Builder to auto-fix High/Medium findings between rounds | Up to 3 re-reviews after the developer fixes findings, if they ask |
| Diff | `git diff -w <BASE>..HEAD` pinned by linqx-dev-loop | Branch diff plus staged, unstaged and untracked changes |
| Folder | `.linqx/dev-loop/<work-item>/review-<R>/` | `.linqx/code-review/<branch-or-id>/round-<R>/` (local only; add `.linqx/` to `.git/info/exclude` if it isn't ignored) |
| Output | `code-review-report.md` + one `VERDICT` line, read by linqx-dev-loop | `code-review-report.md` + a summary shown to the developer |

## Boundaries (no overlap)
- **linqx-dev-loop Judge:** functionality, the request criteria and the approved design. This review never checks those.
- **linqx-dev-loop post-loop architecture graph step:** runs once after Code Review passes. This review never checks the architecture graph.
- **Code Review Bot:** reviews the actual PR on Azure DevOps after it is opened. This review only looks at the local diff.

## Severity gate
- **High and Medium both block:** any open High or Medium finding (including a prior-round High/Medium finding not fixed at `HEAD`) → `ACTIONABLE_FINDINGS` (`FAIL`).
- **Low stays advisory:** only Low findings, or none → `CLEAN`, with the Low notes listed as advisory in the report and the final summary. Low never blocks.
- **Blocked or empty is never `CLEAN`:** no reviewable changed lines → `NO_CHANGE`; Code Reviewer failed, returned nothing, or its report can't be parsed (no `HEAD`, no `VERDICT`, missing sections, or a finding without `<file>:<line>` or severity) → `BLOCKED`. Retry a `BLOCKED` review once with a fresh Code Reviewer; if still blocked, report it as blocked.

## In-loop mode (called by linqx-dev-loop)
linqx-dev-loop owns orchestration, the round count (max 3) and the fixes. For each round it:
1. Pins `HEAD = git rev-parse HEAD` and writes `review-<R>/diff.patch` = `git diff -w <BASE>..HEAD` with the 42 exclusions, plus the diff stat, low-risk summary and risky files.
2. Fills [roles/code-reviewer.md](roles/code-reviewer.md) with `{{MODE}}` = `in-loop`, `{{MAX_ROUNDS}}` = `3`, the target environment, and `{{PRIOR_REPORT}}` = the prior round's `code-review-report.md` on round 2+ (`none` on round 1). Never `builder-report.md`.
3. Dispatches a **fresh** read-only Code Reviewer sub-agent (model `auto`, never resumed) and parses its `VERDICT` line and report.
4. Applies the severity gate and its own post-loop rules (fix by the same Builder, `review-cap`, architecture graph step, P5).

## Standalone local mode (developer, before a PR)
1. **Pin the change.** Record the branch, `BASE` (the merge-base with the branch it will be merged into, or the base the developer names) and `HEAD = git rev-parse HEAD`. Note whether there are uncommitted changes (`git status --porcelain`).
2. **Build the diff.** Create the round folder. Write `diff.patch`:
   - clean tree: `git diff -w <BASE>..HEAD -- . <42 exclusions>`;
   - uncommitted work present: `git diff -w <BASE> -- . <42 exclusions>` (BASE to the working tree, so it includes committed, staged and unstaged changes), plus each untracked, non-ignored file as a fully added file (`git diff -w --no-index -- /dev/null <file>`).
   Also record `git diff -w --stat` for the same range, the low-risk docs/tests files with their line counts, and the risky files (path or changed `+`/`-` lines matching the risky pattern).
3. **Empty check.** If there are no reviewable changed lines after exclusions (and no low-risk docs/tests changes), the verdict is `NO_CHANGE`, never `CLEAN`. Don't dispatch.
4. **Dispatch a fresh Code Reviewer.** Fill [roles/code-reviewer.md](roles/code-reviewer.md) with `{{MODE}}` = `standalone`, `{{ROUND}}`, `{{MAX_ROUNDS}}` = `3`, `{{TARGET_ENV}}`, and on a re-review `{{PRIOR_REPORT}}` = the prior round's `code-review-report.md`. Dispatch a new read-only Code Reviewer sub-agent (model `auto`). If sub-agents aren't available, follow the role file yourself, staying read-only.
5. **Parse and gate.** Apply the severity gate above.
6. **Report to the developer.** Show: branch, BASE, HEAD (and whether uncommitted changes were included), round, verdict, findings by severity with `<file>:<line>`, the advisory Low notes, prior-round verification (round 2+), impact areas and promotion risk. Say whether it is ready for a PR (0 High/Medium) or what blocks it.
7. **Re-review after fixes (optional).** If the developer fixes findings and asks for a re-review, start the next round (up to 3) with a fresh Code Reviewer that gets the prior round's `code-review-report.md` and verifies each prior High/Medium finding at the new `HEAD`. This skill never fixes code itself; the developer decides what to change (a self-check before check-in follows **linqx-dev-self-check**).

The review is read-only: it never edits, stages, commits, pushes, or touches Azure DevOps.

## Review-clean stamp (push review gate)
This plugin ships a `beforeShellExecution` hook ([hooks/hooks.json](../../hooks/hooks.json) → [hooks/run-hook.cmd](../../hooks/run-hook.cmd) → [hooks/before-push-review-gate.sh](../../hooks/before-push-review-gate.sh)) that gates every `git push` Cursor's agent runs. It lets the push through only when a local stamp says linqx-code-review returned `CLEAN` for the exact current `HEAD`.

- **Stamp file:** `$(git rev-parse --git-dir)/linqx-code-review-clean` (`--git-dir` is worktree-safe). Plain `key=value` lines:
  ```
  head=<full sha from git rev-parse HEAD>
  verdict=CLEAN
  ```
- **Write it only after a `CLEAN` verdict** (0 open High/Medium findings), for the exact `HEAD` that was reviewed, and only when the working tree has no uncommitted, staged or untracked changes (otherwise `HEAD` is not what was reviewed). Write it in both modes: standalone after step 6, and in-loop when linqx-dev-loop's P4B Code Review returns `CLEAN` (linqx-dev-loop writes it; see its `references/post-loop.md`).
  ``` bash
  gd="$(git rev-parse --git-dir)"; printf 'head=%s\nverdict=CLEAN\n' "$(git rev-parse HEAD)" > "$gd/linqx-code-review-clean"
  ```
- **Never write it** on `ACTIONABLE_FINDINGS`, `NO_CHANGE` or `BLOCKED`. It lives inside the git directory, so it is never committed or pushed.
- **Any new commit makes it stale** (the stamp's `head` no longer equals `HEAD`), so the next push is gated again.

### Push review gate behavior
When the agent runs a command, the hook checks whether it really invokes `git push` (including `git -C <dir> push`, `cd <dir> && git push`, `FOO=1 git push`, and chained `... && git push` / `... ; git push`).
- **Allow immediately:** any other command (including `echo "git push"` or a commit message containing `git push`), `git push --dry-run` / `-n`, `git push --delete` / `-d`, and pushes outside a git repository.
- **Allow:** the stamp exists, `verdict=CLEAN`, and `head` equals the target repo's `HEAD`.
- **Deny:** the stamp is missing, malformed, not `CLEAN`, or for another commit. The hook returns `permission: "deny"` with a `<LINQX-CODE-REVIEW-GATE>` `agent_message`. The agent must then, in the same turn:
  1. run this skill on the current local diff (`BASE..HEAD`);
  2. if `CLEAN`, write the stamp for that `HEAD` and retry the exact same `git push`;
  3. if High or Medium findings come back, not push and not write the stamp, and show the findings to the developer (or let linqx-dev-loop's same Builder auto-fix them when inside the loop).
- The hook itself never runs the review, never calls the Cursor CLI, never writes files and never installs a `.git/hooks/pre-push` hook. It covers only commands Cursor's agent runs, not manual terminal pushes or IDE git buttons.

## Referenced skills (by name; their content isn't copied here)
- **linqx-dev-loop**: runs this review as its post-loop Code Review gate; its Judge covers functionality, the request criteria and the approved design.
- **linqx-dev-self-check**: the developer's own pre-check-in self-check.
- Superpowers **verification-before-completion**: show real evidence before claiming a check or a fix is done.

## Red flags
- Calling `NO_CHANGE` or `BLOCKED` `CLEAN`.
- Letting a Low finding block, or letting a High or Medium finding through.
- Giving the Code Reviewer `builder-report.md`, or trusting a "fixed" claim without checking the code at `HEAD`.
- Editing code, or accessing Azure DevOps, during the review.
- Writing the review-clean stamp when the verdict isn't `CLEAN`, for a different `HEAD`, or while uncommitted changes exist.
