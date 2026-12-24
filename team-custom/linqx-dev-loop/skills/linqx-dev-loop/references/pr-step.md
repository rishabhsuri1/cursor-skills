# Promotion and PR step (P5): parent only, after validation PASS and Judge YES, the post-loop Code Review is CLEAN, and the architecture graph step is done

The feature branch is already committed and validated. Never let the Builder, Judge or Diagnoser push, merge, or open a PR. **Promotion, conflict resolution and PR rules come from linqx-branching-strategy** (sections 2–6, section 7 and its chat-ai note); this file only adds the loop's own execution and tracking. linqx-branching-strategy 1.4.0 asks for no confirmation before the release merge, the release push or the PR, so the loop adds none either.

## When to pause

Pause with `W1 WAIT`, role `branching`, only when linqx-branching-strategy itself asks a question, and save it in `release-proposal.md`:
- a merge conflict that touches someone else's work (its 2.2): ask its owner or the tech lead;
- a production promotion (its 5.1): ask the tech lead;
- chat-ai: confirm the merge and PR targets with the tech lead.
After the answer, continue P5 from where it paused. An `end` answer stops the loop (`STOP ended-by-human`).

## frac-pro-ops

1. **Promote.** Follow linqx-branching-strategy section 2 (or 3/4 for UAT/pre-prod). Require a clean worktree, fetch the feature branch and `release_<env>`, switch to `release_<env>` and fast-forward it to `origin/release_<env>` (if it diverged, stop and ask). Merge the feature branch **into** `release_<env>`, never the reverse. Resolve conflicts while checked out on `release_<env>`, keeping both its existing behavior and the feature's intent; never merge, rebase, pull or copy `release_*` or `unified_*` changes into the feature branch, and never blindly take one side. Run the relevant build, smoke and regression tests on the merged release branch. Push only `release_<env>`, with a normal non-forced push; if the push is rejected because the remote advanced, fetch and re-check. Never change a `unified_*` branch.
2. **Check release-to-unified mergeability.** Fetch `unified_<env>` and check whether the PR `release_<env>` → `unified_<env>` would merge cleanly. If not, update `release_<env>` by merging `unified_<env>` into it (same conflict rules as step 1), re-test and push it. If clean, change nothing.
3. **Preflight and draft.** Run `bash <LINQX_DEV_LOOP_ROOT>/skills/linqx-dev-loop/scripts/pr-preflight.sh` with `--repo frac-pro-ops --source release_<env> --base "$(git rev-parse origin/unified_<env>)" --target-env <env> --loop-dir <LOOP_DIR>` (no `--push`). It verifies the pass reports and prints the source, target (`unified_<env>`), commits, files and compare URL. Draft `pr-draft.md` from `request.md`, the Judge report and preflight output: title per linqx-branching-strategy 6.2 (e.g. `AB#<id> <short title>`), summary, one line per AC with evidence, validation summary, linked work item, source and target.
4. **Create the PR.** Re-run preflight with `--push` (it pushes only the release source branch, never forced). Check for an existing open PR from that source to that target and reuse it if found; otherwise create the PR through the ADO MCP, linking the work item. Append `STATE: PASSED | pass: N | pr: <url>` immediately. If no ADO MCP is available, report the ready-to-paste PR and compare URL and append `pr: pending manual creation`. Afterwards report the PR link, title, source, target and description. Never approve, complete or merge the PR into `unified_<env>`.

## chat-ai

Run preflight with `--repo chat-ai --source <feature branch> --base <BASE> --base-branch <BASE_BRANCH> --loop-dir <LOOP_DIR>`. Draft the PR from the feature branch to `BASE_BRANCH`. There is no `release_*` / `unified_*` flow for chat-ai; confirm the merge and PR targets with the tech lead (pause, role `branching`) before pushing and raising the PR, then re-run preflight with `--push` and create or hand over the PR as in step 4.

## Resume

If the last `STATE:` line is `PAUSED` with `waiting_on: branching`, re-post the question saved in `release-proposal.md` and continue P5 after the answer. Loops paused by an older version on its old promotion or PR confirmation roles continue P5 under linqx-branching-strategy 1.4.0 without asking those confirmations again. Always look for an existing open PR before creating one.
