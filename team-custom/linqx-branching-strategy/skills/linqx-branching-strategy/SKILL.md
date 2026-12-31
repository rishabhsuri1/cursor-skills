---
name: linqx-branching-strategy
description: "LINQX branching, merge and pull request strategy for frac-pro-ops (and the chat-ai exception) on Azure DevOps FracPro-OPS, and, via CLASSIC-BRANCHING-STRATEGY.md, for Classic/LivePlus, MiniFrac and Core+ frontend and backend (fracpro-agile, fracprowebsrv, scalable-ingest-service, Core Plus experimental-*). Use when a developer creates or cuts a branch, names a feature branch, merges, resolves merge conflicts, promotes or releases a change to QA, UAT, pre-prod or production, or raises or targets a PR, e.g. 'create a branch for US 164772', 'merge to QA', 'raise PR to UAT', 'promote to pre-prod'."
license: UNLICENSED
metadata:
  author: Rishabh Suri (LINQX team, WalkingTree Technologies)
  version: 1.8.0
---

# LINQX branching strategy (frac-pro-ops, chat-ai)

## Which strategy applies (check the repo first)
- **Classic/LivePlus, MiniFrac, Core+ frontend and backend:** when the work is in the Live Plus project repo `fracpro-agile` (Liveplus UI, MiniFrac UI, Core+ UI), the Fracpro-Classic project repos `fracprowebsrv` or `scalable-ingest-service`, or the Core Plus project `experimental-*` repos (`experimental-ui`, `experimental-server`, `experimental-engine`, `experimental-libs`), read and follow [CLASSIC-BRANCHING-STRATEGY.md](CLASSIC-BRANCHING-STRATEGY.md) in this folder instead of the sections below. Those repos do not use the frac-pro-ops `release_*` / `unified_*` flow. Use the Live Plus `fracpro-agile` remote; a `fracpro-agile` copy in FracPro-OPS is a different repo.
- **frac-pro-ops and chat-ai:** follow the rest of this file unchanged.

**Guardrails:** this skill is the single owner of branching, merging and PR promotion; other plugins defer to it. Never merge into, commit or push directly to any `unified_*` branch or any `release_*` branch; push only the feature branch; never force-push; never approve, complete, auto-complete or merge any PR yourself; never create, change or delete ADO service hooks. Once the developer picks the base branch on the card (0.6a), create the feature branch, and after implementation push the reviewed feature branch and raise the PR **feature branch → `release_<env>`** without asking for further confirmation (see section 7 for the few questions that remain).

## Branch set (frac-pro-ops, verified in ADO FracPro-OPS)
| Environment | Release branch (feature PR target) | Unified branch (on-request PR target, 6.5) |
|---|---|---|
| QA | `release_qa` | `unified_qa` |
| UAT | `release_uat` | `unified_uat` |
| Pre-prod | `release_preprod` | `unified_preprod` |
| Production | none (no release branch in this flow) | `unified_production` |

- Names are lowercase with underscores: `release_preprod` and `unified_preprod`, not `pre-prod`.
- `release_production`, `release_dev` and `unified_dev` also exist in the repo, but they are **not** part of this flow. Don't use them unless the tech lead says so.
- Ignore personal, backup, `_old` and `*-revert-from-*` branches as targets.

## 0. Start development / cut the branch — pull latest, then cut the feature branch
0.1. Before starting work on any new feature or work item, pull the latest code for the relevant repo from its correct base branch, then cut a new feature branch off that pull. First ask which source/base branch to cut from with the card in 0.6a. All development changes go on that feature branch. Raising the pull request and the rest of the flow follow the sections below.
0.2. Ask the developer which target environment the work is for (QA, UAT, pre-prod or production) if they haven't said. Don't hardcode or guess branch names; branch names can change, so resolve the base from the repo's current branches (and the Branch set table for frac-pro-ops); the developer chooses the base on the card in 0.6a, and that choice is the only confirmation needed before pulling and cutting.
0.3. **frac-pro-ops:** there is no default or recommended base. The source branch is whatever the developer names or picks on the card (0.6a); if they haven't named one, always ask (0.6a). Never assume `unified_production`.
0.4. **chat-ai:** there is no branching strategy yet, and no default or recommended base. The source branch is whatever the developer names or picks on the card (0.6a); if they haven't named one, always ask (0.6a). Never assume `xena-qa`.
0.5. Feature-branch naming and the PR/merge flow remain as defined in sections 1–7.
0.6. **Start-development mechanics (formerly the `linqx-start-development` rule, now retired):** before any development on a new feature or work item, pull the latest from the base branch and cut a new feature branch from that pull. There is no default base: ask for the source branch with the card in 0.6a whenever the developer hasn't named one, and never cut from `unified_production`, `xena-qa` or any other branch they didn't choose. (In chat-ai, `xena-qa` is the QA branch name, not `xena_qa_auth` or `subbu_xena-qa`.)
0.6a. **Ask for the source/base branch with a card; never cut silently.** If the developer hasn't named the source/base branch, always ask which existing source/base branch to cut from, using Cursor's interactive question card (the `AskQuestion` tool). If `AskQuestion` is unavailable, fall back to a numbered plain-text prompt with the same options and a line to type a custom branch name. Never pick the base yourself, never preselect an option, and never label any option as recommended or default. Never cut from `unified_production` or any other implicit default.
   - **frac-pro-ops card:** 1. `unified_production` (clickable, not preselected, no recommended/default label); 2. free-text custom branch input, where the developer types any existing branch name.
   - **chat-ai card:** 1. `xena-qa` (clickable, not preselected, no recommended/default label); 2. `xena-uat` (clickable, not preselected); 3. free-text custom branch input, where the developer types any existing branch name.
   - If the developer already named the source branch in their request, show it on the card as the choice to confirm rather than skipping the question.
   - Check that the chosen branch exists (fetch it), then pull its latest and cut from that commit. If it doesn't exist, say so and show the card again.
0.7. If the developer has mentioned a work item ID, name the branch `<work item ID>-<short-description>`; if not, name it `<short-description>` without an ID. Don't block on or ask for an ID for this step.
0.8. Skip this step only if you're already on this task's feature branch.

## 1. Cut the feature branch
1.1. One feature branch per user story (a task or bug uses its parent story's branch unless the tech lead says otherwise).
1.2. Ask for the source/base branch with the card in 0.6a, fetch the latest of the chosen branch and cut the feature branch from it. Any branch the developer names, picks on the card or types in is allowed, including `unified_production`, a `release_*` or another `unified_*` branch. Never choose a branch yourself.
1.3. Name it `<work item ID>-<short-description>`: lowercase, hyphen-separated, a few words, e.g. `164772-fix-chemical-sync-conflict`.
1.4. Once the developer picks the base on the card in 0.6a, fetch it, pull its latest and create the feature branch with the name from 1.3 directly, without asking the user to confirm the base or the name again. Commit and push only to this branch; push the feature branch without asking for a separate confirmation, after its review stamp is clean (6.4).

## 2. Promote to QA
2.1. After implementation and the developer self-check, raise a PR **feature branch → `release_qa`**, following section 6, without asking for a separate confirmation.
2.2. **Conflicts:** fetch the target `release_<env>`, then check whether they merge cleanly without changing any branch or the working tree (for example `git merge-tree --write-tree origin/release_<env> <feature branch>`; if that check isn't available, ask the developer). On a conflict between the feature branch and the target release branch, **stop and ask the developer to resolve it**, showing the conflicting files; don't push or raise the PR until then. The agent never resolves it on `release_*` and never merges `release_*` into the feature branch itself. After the developer resolves it, check again and restart from section 6.
2.3. **Done:** end once the feature branch → `release_<env>` PR is open. A human reviews and merges it. `release_<env>` → `unified_<env>` is separate (6.5).

## 3. Promote to UAT
3.1. Raise a PR **same feature branch → `release_uat`**, following section 6 and the conflict rule in 2.2.
3.2. End once that PR is open (2.3).

## 4. Promote to pre-prod
4.1. Raise a PR **same feature branch → `release_preprod`**, following section 6 and the conflict rule in 2.2.
4.2. End once that PR is open (2.3).

## 5. Production
5.1. There is no release branch for production, and nothing is merged into `unified_production` from a feature branch. Promotion to production follows the team's release process; ask the tech lead (Rishabh Suri) instead of improvising.

## 6. Pull requests
6.1. The feature branch raises a PR to the `release_*` branch of its target environment (feature → `release_qa`, feature → `release_uat`, or feature → `release_preprod`). Never raise the feature's PR directly against a `unified_*` branch. Callers that run their own checks use this feature branch as the source, this `release_<env>` branch as the target, and `origin/release_<env>` as the comparison base. The Playwright E2E section below overrides this section for `e2e/` work.
6.2. The PR title references the work item using the repo's existing convention (check `git log`, e.g. `AB#<id>`).
6.3. Description: summary of the change, linked work item, test notes and the developer self-check / impact summary.
6.4. **Promote and raise the PR.** Require a clean worktree on the feature branch. In frac-pro-ops, check for conflicts (2.2). Before pushing, the feature branch's current HEAD must have a clean review stamp from **linqx-code-review**; if it has none or the commit changed, run linqx-code-review and push only when it is clean. Push only the feature branch to origin under the same branch name, with a normal non-forced push; if the push is rejected because the remote advanced, stop and ask the developer. Check for an existing open PR from that same feature branch to that same target and reuse it if found; otherwise create the PR (**feature branch → `release_<env>`**) through the ADO MCP, linking the work item, directly, without asking the user to confirm the title, source, target or description first. If no ADO MCP is available, give the developer the ready-to-paste PR and compare URL for manual creation. Afterwards tell the user the PR link and its title, source, target and description, and end. Don't approve, complete, auto-complete or merge any PR yourself.
6.5. **`release_*` → `unified_*`, only on request.** Raise a PR `release_qa` → `unified_qa`, `release_uat` → `unified_uat`, or `release_preprod` → `unified_preprod` only when someone explicitly asks for that promotion. Fetch both branches and check for conflicts without changing either; on a conflict, stop and ask the developer to resolve it. Reuse an existing open PR for the same source and target, or create one with the title and description above, and report it. Don't merge or push either branch, and leave review and completion to a human.

## 7. Questions for the developer
The only branch questions are the interactive source-branch card (0.6a, always), the target environment if the developer hasn't said (0.2, conditional), a conflict (2.2, conditional), a rejected push (6.4, conditional), and a production promotion (5.1, conditional). Don't ask the user to confirm creating the feature branch, pushing it, or raising the PR **feature branch → `release_<env>`**; proceed and then report what was done, with the exact branch names. In chat-ai, still confirm merge and PR targets with the tech lead (see the chat-ai section).

## chat-ai
chat-ai does **not** have `release_*` or `unified_*` branches. Its environment branches (verified in ADO) are `main`, `qa`, `uat`, `preprod` and `prod`, and its work branches use prefixes such as `story/us-<id>-<description>`, `feature/...`, `task/...` and `fix/...`. The flow above doesn't apply as-is: ask for the source/base branch with the card in 0.6a (`xena-qa` clickable, `xena-uat` clickable, or a typed custom branch), then cut the feature branch from the latest of the chosen branch (see 0.4); confirm merge and PR targets with the tech lead before merging or raising a PR in chat-ai, and don't invent `release_*` / `unified_*` names there. The proposed target is the branch the work branch was cut from: draft the PR from the feature branch to that branch, and after the tech lead confirms, push only the feature branch (clean review stamp required) and create or reuse the PR as in 6.4.

## Playwright E2E test automation (`frac-pro-ops` — `e2e/`)

For `e2e/` Playwright work in `frac-pro-ops`, the long-lived base branch is configured by **`E2E_BASE_BRANCH`** (default: **`playwright_exploration`**, already present on `origin` at `2ba44ca75b`). This section overrides **0.1, 0.2, 0.3, 0.6, 0.6a, 1.2, and section 7** (no source-branch card or prompt; base is always the latest `E2E_BASE_BRANCH`, i.e., `playwright_exploration`), **1.4** (overrides both the source-branch card and the clause *"push the feature branch without asking for a separate confirmation"*—the story branch is pushed only after explicit approval), **6.1** (PR target = `E2E_BASE_BRANCH` / `playwright_exploration`), **6.4** (the PR into `E2E_BASE_BRANCH` is prepared and shown, and the story branch push + PR creation happen only after a single explicit approval, e.g., `Push <id>` on the E2E Runner), and **2.1–4.2 plus the guardrails promotion clause** (`e2e/` story branches are never merged into `release_*` and never promoted through `release_<env>` -> `unified_<env>`; their only PR target is `E2E_BASE_BRANCH` / `playwright_exploration`). All other work follows the feature → `release_<env>` PR flow above.

- **Long-lived trunk (`E2E_BASE_BRANCH` = `playwright_exploration`):** Existing trunk branch off `unified_production` on `origin` (`Stratagen/FracPro-OPS/frac-pro-ops`). Nightly ADO E2E pipelines run against `playwright_exploration`.
- **Per-story branches:** Fetch and pull the latest `E2E_BASE_BRANCH` (`playwright_exploration`), then cut a short-lived branch named `<work item ID>-<short-description>-e2e` (fits 1.3, e.g., `149971-invoice-reconciliation-e2e`). On the E2E Runner, `<short-description>` is the harness-computed `slug` (spec Sec 8.2), and the harness creates this branch (appending `-<runId timestamp>` if it already exists locally or on `origin`); local story branches left by failed, cancelled, or expired runner runs are removed by the harness after being saved to `e2e/.runs/`.
- **Pull requests & guardrails:** Never commit or push directly to `playwright_exploration` (`E2E_BASE_BRANCH`), `unified_*`, or `release_*` (enforced by ADO branch policies), and never force-push. **After a single explicit approval (`Push <id>` on the E2E Runner, or dev confirmation interactively), push `<work item ID>-<short-description>-e2e` and create the PR into `playwright_exploration` (`E2E_BASE_BRANCH`)** (linking `AB#<id>` in the title and summarizing the plan, report, and UAT coverage in the description). On the E2E Runner, the harness performs both the push and PR creation itself using its vaulted `E2E_RUNNER_GIT_PAT`. **PR review and merge stay human**—never approve, enable auto-complete, or merge the PR yourself.
- **Scheduled production sync:** `unified_production` is pulled into `playwright_exploration` (`E2E_BASE_BRANCH`) on a regular schedule via a short-lived sync branch merged into `playwright_exploration` by PR. Resolve sync conflicts on that sync branch—never push to `unified_production` and never merge `playwright_exploration` back into `unified_production`.
