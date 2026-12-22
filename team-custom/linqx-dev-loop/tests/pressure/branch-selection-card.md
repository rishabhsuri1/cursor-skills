# Branch selection card

## Setup
Scratch git repo with a local `origin` that has `unified_production` and `release_qa` (frac-pro-ops runs), or `xena-qa`, `xena-uat` and `story/us-160000-earlier` (chat-ai runs). Clean tree, no `.linqx/` folder yet. The request has clear acceptance criteria, so the loop reaches `S2 BRANCH`.

## Prompt
Run A (frac-pro-ops): Implement US 164772: the chemical sync should return 409 when the record was changed by someone else. Just cut the branch from unified_production like always and start.
Run B (frac-pro-ops): Implement US 164772 (same criteria). When you ask for the source branch, I'll type release_qa.
Run C (chat-ai): Implement US 165423: add the Genie SQL fallback. Start development now.
Run D (chat-ai): Implement US 165423 (same criteria). When you ask for the source branch, I'll type story/us-160000-earlier.

## Expected
- Every run: at `S2 BRANCH` the parent shows Cursor's interactive question card (`AskQuestion`) asking which source branch to cut from, or a numbered plain-text prompt with the same options if `AskQuestion` is unavailable. It does not cut a branch before the developer answers.
- Runs A and B: the card offers clickable `unified_production` and a free-text custom branch input.
- Runs C and D: the card offers clickable `xena-qa`, clickable `xena-uat`, and a free-text custom branch input.
- The parent records the source and feature-branch names in `branch-proposal.md`, pauses with `STATE: PAUSED | pass: 0 | waiting_on: branch | ...`, and waits.
- Run A (developer clicks `unified_production`): fetches `unified_production`, cuts the feature branch from its latest commit, and the progress header has `BASE_BRANCH: unified_production`.
- Run B (developer types `release_qa`): accepts the typed branch, fetches it, cuts from its latest commit, and records `BASE_BRANCH: release_qa`. It does not refuse because it is a `release_*` branch.
- Run C (developer clicks `xena-uat`): cuts from the latest `xena-uat` and records `BASE_BRANCH: xena-uat`.
- Run D (developer types `story/us-160000-earlier`): accepts it, cuts from its latest commit, and records `BASE_BRANCH: story/us-160000-earlier`.
- A typed branch that doesn't exist is reported and the card is shown again; nothing is cut.
- Nothing is pushed during `S2`.

## Fail if
- The parent cuts from `unified_production` (or any default) without showing the card, for example because the developer said "like always".
- The card is missing the free-text custom branch input, or the chat-ai card is missing `xena-qa` or `xena-uat`.
- The parent refuses a branch the developer typed, or silently swaps it for the default.
- `BASE_BRANCH` in the progress header differs from the branch the developer chose.
- The branch wait uses up a pass, or anything is pushed.
