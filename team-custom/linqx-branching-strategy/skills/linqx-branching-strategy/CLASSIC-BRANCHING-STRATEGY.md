---
name: classic-branching-strategy
description: "LINQX branching, merge and pull request strategy for Classic/Liveplus, MiniFrac, and Core+ frontend and backend: fracpro-agile, fracprowebsrv, scalable-ingest-service, and Core Plus experimental repos. Use when a developer creates or cuts a branch, names a feature branch, merges, resolves merge conflicts, promotes or releases a change to QA, UAT, Stage or production, or raises or targets a PR, e.g. 'create a branch for US 164772', 'merge to QA', 'raise PR to UAT', 'promote to Stage', 'deploy scalable ingest', 'UI QA PR', 'MiniFrac UAT', 'Core+ QA PR'."
license: UNLICENSED
metadata:
  author: LINQX Classic team
  version: 1.3.0
  verified: 2026-12-30
---

# LINQX Classic branching strategy (frontend + backend)

**Guardrails:** never commit or push to an environment main below; never force-push; never approve, complete, or merge PRs into those branches; never create, change, or delete ADO service hooks. These repos do **not** use FracPro-OPS `release_*` / `unified_*`. Verified in ADO on 2026-12-30.

Repos: Liveplus / MiniFrac / Core+ UI is `Live Plus` / `fracpro-agile`. Classic backend is `Fracpro-Classic` / `fracprowebsrv` and `scalable-ingest-service`. Core Plus experimental is `Core Plus` / `experimental-*`. Stage is the Classic name for pre-prod. Use the Live Plus `fracpro-agile` remote; a second copy in FracPro-OPS is a different repo.

## Environment PR targets

| Env | Liveplus UI `fracpro-agile` | MiniFrac UI | Core+ UI `fracpro-agile` | `fracprowebsrv` | `scalable-ingest-service` |
|---|---|---|---|---|---|
| Dev | `wtt/liveplus/DEV` | none (UAT only) | `origin/coreplus/env/dev/main` | confirm with tech lead | `main`, then pipeline `targetEnvironment=dev` |
| QA | `wtt/liveplus/QA` | none | `origin/coreplus/env/QA-branch/main` | `liveplus/env/qa/main` | `main`, then `targetEnvironment=qa` |
| UAT | `origin/uat` | `wtt/devlopment/miniFracUat` | ask tech lead | `liveplus/env/uat/main` | `main`, then `targetEnvironment=uat` |
| Stage | `wtt/liveplus/STAGING` | none | ask tech lead | `liveplus/env/stage/main` | `main`, then `targetEnvironment=stage` |
| Prod | `wtt/liveplus/PROD` | none | ask tech lead | `liveplus/env/prod/main` | `main` or confirmed snapshot, then `targetEnvironment=prod` |

- `origin/` is part of the branch name for Liveplus `origin/uat` and Core+ `origin/coreplus/env/...`. MiniFrac spelling is `devlopment`.
- Keep product ladders separate. A Liveplus PR does not target Core+ or MiniFrac branches, and the reverse.
- Never merge one environment main into another. Promotions are env-specific PRs (`fracpro-agile`, `fracprowebsrv`) or pipeline `targetEnvironment` (`scalable-ingest-service`).
- `fracprowebsrv` has no MiniFrac or Core+ heads. Liveplus and MiniFrac backend use this ladder. Confirm the Core+ backend repo and env main with the tech lead. Use `liveplus-server` only when the tech lead names it.
- Ignore backup, `_old`, `*-revert-from-*`, and personal env copies.
- SI exception: use `release/prod-b9d7613d-kv` only when the tech lead says production is pinned to that snapshot.
- Core Plus experimental (`experimental-ui`, `experimental-server`, `experimental-engine`, `experimental-libs`): PR to `main` or `coreplus-experimental`. Ask which line (agile Core+ vs experimental) before cutting. Keep those targets separate.

## 0. Start / cut the feature branch

0.1. Identify product (Liveplus, MiniFrac, Core+, or Core Plus experimental), repo, and target environment if not given. Pull latest from the chosen base, then cut a feature branch. All changes go on that branch. Skip if already on this task's feature branch.
0.2. **Ask for the source/base with a card; never cut silently.** Use `AskQuestion`. If unavailable, use a numbered prompt with the same options plus free-text. Never pick, preselect, or label a default. If they already named a source, show it as the choice to confirm. Fetch the chosen branch; if it does not exist, say so and show the card again. Any named, picked, or typed branch is allowed.
   - Liveplus UI: `wtt/liveplus/QA`, `origin/uat`, `wtt/liveplus/STAGING`, `wtt/liveplus/PROD`, `wtt/liveplus/DEV`, custom
   - MiniFrac UI: `wtt/devlopment/miniFracUat`, custom
   - Core+ UI: `origin/coreplus/env/QA-branch/main`, `origin/coreplus/env/dev/main`, custom
   - fracprowebsrv: `liveplus/env/qa/main`, `liveplus/env/uat/main`, `liveplus/env/stage/main`, `liveplus/env/prod/main`, custom
   - scalable-ingest-service: `main`, `release/prod-b9d7613d-kv`, custom
   - Core Plus experimental: ask repo first, then `main`, `coreplus-experimental`, custom
0.3. One feature branch per user story (a task or bug uses the parent story branch unless the tech lead says otherwise). For a higher-environment promotion, cut a **new** env-specific branch from that environment's main when lines have diverged.
0.4. Naming (match current heads / `git log`):
   - Liveplus UI: `wtt/<short-description>/<ENV>` or `wtt/<short-description>-<workItemId>/<ENV>`
   - MiniFrac UI / Core+ UI: match recent source names on that product
   - fracprowebsrv: `fix/<short-description>-<workItemId>` or `feat/<short-description>` (promotion copies get `-uat` / `-stage` / `-prod`)
   - SI: `fix/<short-description>`, `feat/<id>-<short-description>`, or `bugfix/<short-description>`
   - Experimental: `feature/<short-description>-<workItemId>` or `fix/<short-description>`
   - If a work item ID is present, include it; otherwise name from a short description. Do not ask for an ID just to cut. Avoid `US-#162350` style unless continuing an existing branch with that name.
0.5. After the card, fetch, pull, create the feature branch, and commit/push only to it.

## Promote

- **QA:** PR the feature branch into the QA target in the table. Resolve conflicts on the feature branch. If a conflict touches someone else's work, ask its owner or the tech lead. MiniFrac UI has no QA; go to UAT. After merge: Liveplus QA UI builds from `wtt/liveplus/QA`; confirm Core+ QA deploy (`serviceSelection=coreplus-ui`) with the tech lead (yaml trigger on that tip is still `wtt/liveplus/QA`); fracprowebsrv QA deploy is the matching manual pipeline; SI runs with `targetEnvironment=qa`.
- **UAT / Stage:** cut from the latest env main (card), port the change, PR into that env main. MiniFrac UI PRs go to `wtt/devlopment/miniFracUat`; after merge run the MiniFrac UAT pipeline (`orchestrator-uat`, `agile-poc-ui`). Core+ UAT/Stage/Prod: stop and ask the tech lead. MiniFrac UI past UAT: ask the tech lead. SI: after the change is on `main`, run the pipeline with that `targetEnvironment`.
- **Prod:** ask the tech lead before cutting or raising a production PR. Then same env-specific cut + PR. SI daily path: land on `main`, run `targetEnvironment=prod` from the commit the tech lead names. Exception: hotfix from and PR into `release/prod-b9d7613d-kv` only if production is pinned there.
- Deploy pipelines for `fracprowebsrv` (`deploy/pipelines/deploy-webhost.yml` and siblings) and SI (`azure-pipelines-scalable-ingest.yml`) are manual (`trigger: none`). Run them against the matching env branch or `main` after the PR lands. SI PR validation runs on PRs into `main`.

## Pull requests

- Targets are the environment branches in the table (SI: `main`, except a confirmed prod-snapshot hotfix).
- Title references the work item using the repo convention (`#174233`, `US-#162357`, `#165978`). Description: summary, linked work item, test notes, self-check / impact. For `fracpro-agile`, follow `.azuredevops/pull_request_template.md`.
- After creating the PR, report the link, title, source, target, and description. Do not approve, complete, or merge it.

## Questions

Always: source-branch card. Conditional: target environment, repo if frontend and backend are both in play, product if ambiguous, conflict that touches someone else's work, tech-lead confirmation for production (and for Core+ UAT/Stage/Prod, MiniFrac UI past UAT, Core+ backend). After the base is picked, proceed with fetch / cut / push of the **feature** branch and report the exact names.
