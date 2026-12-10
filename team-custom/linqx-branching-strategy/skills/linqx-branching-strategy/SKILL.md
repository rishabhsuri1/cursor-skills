---
name: linqx-branching-strategy
description: "LINQX branching, merge and pull request strategy for frac-pro-ops (and the chat-ai exception) on Azure DevOps FracPro-OPS. Use when a developer creates or cuts a branch, names a feature branch, merges, resolves merge conflicts, promotes or releases a change to QA, UAT, pre-prod or production, or raises or targets a PR, e.g. 'create a branch for US 164772', 'merge to QA', 'raise PR to UAT', 'promote to pre-prod'."
license: UNLICENSED
metadata:
  author: Rishabh Suri (LINQX team, WalkingTree Technologies)
  version: 1.0.0
---

# LINQX branching strategy (frac-pro-ops, chat-ai)

**Guardrails:** never commit or push directly to any `unified_*` branch; never force-push; create a branch, push, merge or raise a PR only after the user confirms; never create, change or delete ADO service hooks.

## Branch set (frac-pro-ops, verified in ADO FracPro-OPS)
| Environment | Release branch (merge target) | Unified branch (PR target) |
|---|---|---|
| QA | `release_qa` | `unified_qa` |
| UAT | `release_uat` | `unified_uat` |
| Pre-prod | `release_preprod` | `unified_preprod` |
| Production | none (no release branch in this flow) | `unified_production` (feature branch base) |

- Names are lowercase with underscores: `release_preprod` and `unified_preprod`, not `pre-prod`.
- `release_production`, `release_dev` and `unified_dev` also exist in the repo, but they are **not** part of this flow. Don't use them unless the tech lead says so.
- Ignore personal, backup, `_old` and `*-revert-from-*` branches as targets.

## 1. Cut the feature branch
1.1. One feature branch per user story (a task or bug uses its parent story's branch unless the tech lead says otherwise).
1.2. Fetch the latest `unified_production` and cut the feature branch from it. Never cut from a `release_*` or other `unified_*` branch.
1.3. Name it `<work item ID>-<short-description>`: lowercase, hyphen-separated, a few words, e.g. `164772-fix-chemical-sync-conflict`.
1.4. Confirm the base and name with the user, then create the branch. Commit and push only to this branch.

## 2. Promote to QA
2.1. After implementation and the developer self-check, merge the feature branch **into `release_qa`** (`release_qa` is the target branch; the feature branch is merged in, not the other way round).
2.2. Resolve any merge conflicts **on `release_qa`**, never on a `unified_*` branch and never by merging `unified_*` or `release_*` back into the feature branch. Keep the resolution to the feature's own changes; if a conflict touches someone else's work, ask its owner or the tech lead.
2.3. Build and smoke-test `release_qa` after the merge.
2.4. Raise a PR **`release_qa` → `unified_qa`**.

## 3. Promote to UAT
3.1. Merge the same feature branch into **`release_uat`**, resolving conflicts on `release_uat`.
3.2. Raise a PR **`release_uat` → `unified_uat`**.

## 4. Promote to pre-prod
4.1. Merge the same feature branch into **`release_preprod`**, resolving conflicts on `release_preprod`.
4.2. Raise a PR **`release_preprod` → `unified_preprod`**.

## 5. Production
5.1. There is no release branch for production, and nothing is merged into `unified_production` from a feature branch. Promotion to production follows the team's release process; ask the tech lead (Rishabh Suri) instead of improvising.

## 6. Pull requests
6.1. PRs go only from `release_*` to its matching `unified_*` branch (`release_qa` → `unified_qa`, `release_uat` → `unified_uat`, `release_preprod` → `unified_preprod`).
6.2. Title and commits reference the work item using the repo's existing convention (check `git log`, e.g. `AB#<id>`).
6.3. Description: summary of the change, linked work item, test notes and the developer self-check / impact summary.
6.4. Show the PR title, source, target and description to the user and create it only after they confirm. Don't approve, complete or merge PRs into `unified_*` yourself.

## 7. Confirmations
Ask the user before each of these, showing the exact branch names: creating the feature branch, pushing it, each merge into a `release_*` branch, conflict resolutions that touch others' code, and each PR.

## chat-ai
chat-ai does **not** have `release_*` or `unified_*` branches. Its environment branches (verified in ADO) are `main`, `qa`, `uat`, `preprod` and `prod`, and its work branches use prefixes such as `story/us-<id>-<description>`, `feature/...`, `task/...` and `fix/...`. The flow above doesn't apply as-is: confirm the base, merge and PR targets with the tech lead before branching in chat-ai, and don't invent `release_*` / `unified_*` names there.
