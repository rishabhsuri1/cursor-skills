---
name: linqx-dev-self-check
description: "LINQX developer self-check for frac-pro-ops and chat-ai: verify code leanness, run own sanity tests and document cross-module impact. Use before a commit or check-in, pushing, raising or updating a pull request, or moving a work item to QA / Ready for QA / Resolved, e.g. 'commit this', 'raise a PR', 'ready for QA', 'move US 164772 to QA'."
license: UNLICENSED
metadata:
  author: Rishabh Suri (LINQX team, WalkingTree Technologies)
  version: 1.1.0
---
# Developer self-check gate: before check-in or QA hand-off (frac-pro-ops, chat-ai)

## When this applies
Before any commit or check-in, pull request, or moving a work item to QA. Run all three checks, and report each one as pass or fail before going further.

## 1. Code leanness
- No unnecessary complexity: no dead code, commented-out blocks, debug logging, unused imports or variables, speculative abstractions or "just in case" options.
- Follows existing patterns in the repo. frac-pro-ops: Angular 9.1 NgModule components and the existing `_services` data-service pattern in fracproop-ui, and the existing Spring Boot service layering in the Java services. chat-ai: the existing `src/linqx_rag` structure (api, core, services, kb) and `mcp_*_server.py` conventions. Reuse an existing helper before adding a new one.
- The diff contains only what the work item needs. Unrelated refactors or formatting go in a separate change.

## 2. Own sanity tests
- Run the changed functionality yourself end to end, covering the happy path plus at least one edge or failure case taken from the acceptance criteria.
- Run the existing automated tests for the touched area, and add or update tests where the repo already has them for that code.
- For production logic and bug fixes, follow Superpowers' **test-driven-development** skill (enforced mechanically via `validate.sh` `T1` reverse-tree proof inside **linqx-dev-loop**).
- Record what was tested and the result: steps, data and outcome.

## 3. Impact on other modules
- List the other modules, components, services, APIs or shared code that could be affected. Look at shared services, DTOs and contracts, DB scripts, config, MCP servers and anything that imports what changed.
- For each one, say whether it was checked and how, or why it isn't affected.
- Put this impact note in the PR description and the work item. Don't leave it only in chat.

## If any check fails
- Fix it before check-in. Don't commit, open a PR or move to QA with known issues.
- Never hand off to QA with a known defect, failing test or unchecked impact. If something truly can't be fixed now, stop and raise it with the tech lead (Rishabh Suri). Don't hand it off quietly.

## Output before check-in
A short self-check summary covering Leanness (pass or fail, with notes), Sanity tests (what was run and the result) and Impact (affected areas and how each was checked). It belongs in the PR description and the work item.
