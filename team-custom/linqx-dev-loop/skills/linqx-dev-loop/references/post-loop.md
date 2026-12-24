# Post-loop gates: P4B Code Review and P4C Architecture Graph

Both gates run **outside the inner Dev Loop**, only after a passing inner pass (`validate.sh` `OVERALL: PASS` and Judge `YES`, recorded in the `PASS` line). They are local only: no push, no PR, no ADO writes. Order: inner Dev Loop → **P4B CODE REVIEW** → **P4C ARCH GRAPH** → **P5 PROMOTE / PR**.

## P4B CODE REVIEW (Post-Loop Gate A, at most 3 rounds)

Runs `linqx-code-review` in in-loop mode on the finalized local diff.

1. **Round R (R = 1..3).** Append `STATE: RUNNING | pass: N | stage: code-review | round: R`, create `review-R/`, pin `HEAD = git rev-parse HEAD`, and write `review-R/diff.patch` = `git diff -w BASE..HEAD` with the 42 exclusions in `linqx-code-review`'s review checklist (plus the diff stat, low-risk docs/tests summary and risky files).
2. **Empty diff.** If there are no reviewable changed lines, the verdict is `NO_CHANGE`, never `CLEAN`: treat it as blocked (retry once; still `NO_CHANGE` → `STOP blocked`).
3. **Dispatch a fresh read-only Code Reviewer** (model `auto`, never resumed) with `linqx-code-review`'s `roles/code-reviewer.md`, saved as `review-R/code-reviewer-brief.md`:
   - `{{MODE}}` = `in-loop`, `{{ROUND}}` = R, `{{MAX_ROUNDS}}` = 3
   - `{{REPO}}`, `{{BRANCH}}`, `{{BASE}}`, `{{HEAD}}`, `{{TARGET_ENV}}` (from `request.md`)
   - `{{REVIEW_DIR}}` = `LOOP_DIR/review-R`
   - `{{PRIOR_REPORT}}` = `review-(R-1)/code-review-report.md` on round 2+ (`none` on round 1), so it verifies each prior High/Medium finding against the code at `HEAD`
   - **Never give it `builder-report.md`** or the Builder's claims.
4. **Parse** its `VERDICT` line and `review-R/code-review-report.md`; write `REVIEW R: <HEAD short> | verdict: <CLEAN|ACTIONABLE_FINDINGS|NO_CHANGE|BLOCKED> | high: <a> | medium: <b> | low: <c> | note: <one line>`. `BLOCKED` (failed, empty or unparseable output, a finding without `<file>:<line>` or severity) is never `CLEAN`: retry once with a fresh Code Reviewer; if still blocked → `STOP blocked`.
5. **Severity gate: High and Medium both block. Low is advisory**: list Low findings in the final summary to the developer; they never block.
   - `CLEAN` (0 open High/Medium, including prior-round ones) → P4C.
   - `ACTIONABLE_FINDINGS` on round 1 or 2 → **resume the exact same Builder** from the inner Dev Loop with only the open High/Medium findings (never a new Builder unless the resume fails; then log `agent restarted`). The Builder auto-fixes them on the feature branch, commits, and re-runs `validate.sh` ([roles/builder.md](../roles/builder.md), "Post-loop: Code Review fixes"); its report goes to `review-R/builder-report.md`.
     - The parent checks the validation report as in P2/P3 (report exists, ends `OVERALL: PASS`, `HEAD:` matches `git rev-parse HEAD`). If `validate.sh` fails, resume the same Builder once more to make it pass; if it still fails → `STOP blocked`.
     - Then pin the new `HEAD` and `diff.patch` and go to round R+1 with a fresh Code Reviewer.
   - `ACTIONABLE_FINDINGS` on round 3 → write the `REVIEW 3` line → `STOP review-cap`: exhaustion report, no PR.

The Code Review round count is separate from the inner 5-pass cap: `REVIEW` lines are never counted as `PASS` lines.

**Review-clean stamp (shared with the linqx-code-review push gate).** linqx-code-review ships a `beforeShellExecution` hook that denies a `git push` run by Cursor's agent unless the local stamp `$(git rev-parse --git-dir)/linqx-code-review-clean` contains `head=<current HEAD sha>` and `verdict=CLEAN`. So that P5's push isn't reviewed twice:
- When P4B returns `CLEAN`, record that reviewed commit as `P4B_HEAD = git rev-parse HEAD` and write the stamp for it:
``` bash
gd="$(git rev-parse --git-dir)"; printf 'head=%s\nverdict=CLEAN\n' "$(git rev-parse HEAD)" > "$gd/linqx-code-review-clean"
```
- Never write or refresh the stamp for `ACTIONABLE_FINDINGS`, `NO_CHANGE`, `BLOCKED` or `review-cap`. The stamp lives in the git directory, so it is never committed.
- If P5's push is still denied with a `<LINQX-CODE-REVIEW-GATE>` message, `HEAD` changed after the review: don't just re-stamp. Check what changed since `P4B_HEAD` (below) and run Code Review again unless only `graph/` files changed.

## P4C ARCH GRAPH (Post-Loop Gate B, once)

Only after Code Review is `CLEAN`.

1. If `graph/` doesn't exist in the repo, write `GRAPH: skipped | note: graph/ not present` and go to P5.
2. Otherwise append `STATE: RUNNING | pass: N | stage: arch-graph`, create `graph-update/`, pin `HEAD`, write `graph-update/diff.patch` = `git diff BASE..HEAD`, and **resume the same Builder** (log `agent restarted` if a new one had to start) with the "Post-loop: architecture graph" brief ([roles/builder.md](../roles/builder.md)).
3. The Builder updates `graph/<module>.yaml` (and `graph/_modules.yaml` if a module was added) to match the finalized `BASE..HEAD` diff, verifies zero secrets in `graph/`, runs any repo graph validator, commits on the feature branch and re-runs `validate.sh`.
4. The parent checks `graph-update/builder-report.md` and the validation report. Done → write `GRAPH: updated | note: <files | no structural change>` → P5. If the Builder can't finish, finds a secret it can't remove, or validation fails and the Builder can't fix it → `STOP blocked`.

**Stamp refresh after P4C (`graph/`-only commits).** P4C usually commits `graph/` updates, which moves `HEAD` past `P4B_HEAD` and makes the P4B stamp stale. After P4C is done and its `validate.sh` passed:
- Run `git diff --name-only <P4B_HEAD>..HEAD`.
- If every changed path is under `graph/` (or nothing changed), refresh the stamp to the new `HEAD` with the same command as in P4B, so P5's push passes without reviewing the product code again.
- If **any** path outside `graph/` changed, do **not** refresh the stamp. Run linqx-code-review again on the new `HEAD` (same brief and severity gate as P4B); only a `CLEAN` verdict lets you write the stamp for the new `HEAD` and continue to P5. High/Medium findings go back to the same Builder as in P4B.

## Review-clean stamp at P5 (push review gate)

Before any push in P5, the branch being pushed must carry a stamp for its own `HEAD`.

- **chat-ai:** P5 pushes the feature branch, so the P4B stamp (refreshed after a `graph/`-only P4C) applies directly.
- **frac-pro-ops:** P5 switches to `release_<env>`, merges the feature branch into it and pushes `release_<env>`. That changes `HEAD`, so the feature-branch stamp won't match. After the merge into `release_<env>` (and again after merging `unified_<env>` into `release_<env>` for mergeability, if that happened):
  - **Fast-forward, or a merge with no conflicts:** no product code was edited on `release_<env>`. Write the stamp for `release_<env>`'s current `HEAD`, then push.
  - **The merge had conflicts** (resolved on `release_<env>`), or any other edit was made on `release_<env>`: do not stamp. Run linqx-code-review on `release_<env>`'s `HEAD` (diff against `origin/unified_<env>`) before pushing; write the stamp for `release_<env>`'s `HEAD` only if that review is `CLEAN`, otherwise resume the same Builder to fix and re-review.
- Never bypass the gate by re-stamping a `HEAD` that contains unreviewed product-code changes.

## Resume

If the last `STATE:` line is `RUNNING` and the passing `PASS` line is already written, continue here: no `REVIEW` line for the current round → P4B for that round; last `REVIEW` is `ACTIONABLE_FINDINGS` on round 1 or 2 → same Builder fix, then the next round; last `REVIEW` is `CLEAN` and no `GRAPH` line → P4C; `GRAPH` line written → P5.
