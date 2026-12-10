---
name: linqx-dev-workflow
description: "LINQX development workflow for frac-pro-ops (Angular 9.1 fracproop-ui, Java 21 / Spring Boot microservices) and chat-ai (Python FastAPI RAG service) on Azure DevOps FracPro-OPS. Use when a developer starts work on a work item (user story, task or bug), e.g. 'start work on US 164772', 'pick up work item', 'implement Task #', 'fix Bug #', 'begin development on', 'let's work on AB#'. Walks through intake, ADO context, open questions, technical design, implementation, self-check and check-in, in that order."
license: UNLICENSED
metadata:
  author: Rishabh Suri (LINQX team, WalkingTree Technologies)
  version: 1.0.0
---

# LINQX development workflow (frac-pro-ops, chat-ai)

**Guardrails:** no ADO writes except the Phase 3 "Needs clarification" comment and the Phase 7 feature-branch push and PR, each only after the user confirms; never create, change or delete ADO service hooks.

## Scope
- **frac-pro-ops**: `fracproop-ui` (Angular 9.1 NgModule, Bootstrap 4.4 / Color Admin v4.6) and the Java 21 / Spring Boot microservices.
- **chat-ai**: Python FastAPI RAG service (`src/linqx_rag`, `mcp_*_server.py`).
- Both live in Azure DevOps, org/project **FracPro-OPS**.

Run the phases in order. Don't skip a phase. At the end of each phase, give the user a short status (done / blocked, and why) before moving on.

---

## Phase 1: Work item intake
1.1. Get the ADO work item ID or link. If the user didn't give one, ask for it. **Do not proceed without it.**
1.2. Fetch the work item (read-only) and check its type.
   - **User Story**: continue.
   - **Task or Bug**: find its parent User Story, show it to the user and confirm that's the story being worked. The story's design and acceptance criteria govern the task.
   - No parent story, or another type (Feature, Epic, Issue): tell the user and ask how to proceed.
1.3. Check the state. If it is **Closed, Removed or Done**, flag it and stop until the user confirms work should go ahead. Note if it's unassigned or assigned to someone else.
1.4. Read the title, description and acceptance criteria (for a task or bug, also the parent story's). If there are no acceptance criteria, record that as an open question for Phase 3.
1.5. Output: ID, type, state, assignee, title, parent story, and a 2–3 line summary of what's being asked.

## Phase 2: ADO context gathering
2.1. **Parent feature** (and epic if useful): its goal and any constraints it sets.
2.2. **Linked tasks and children** of the story: what's done, in progress or not started, and who owns them.
2.3. **Prior related work items**: Related / Predecessor / Duplicate links, and earlier items on the same module or screen (search by title keywords and area path).
2.4. **Comment history** on the item and its parent: decisions, clarifications and changed requirements. Later comments override the description.
2.5. **Attachments**: mockups, screenshots, specs, sample data.
2.6. **Linked design docs**: wiki pages, hyperlinks, attached documents, or a design section in the description of the item or its parent story.
2.7. **Linked PRs, branches and commits**: what was already changed and where.
2.8. Output: a context summary covering what's being asked, what already exists, the touched repo(s) and modules, dependencies, and any conflicts between sources.

## Phase 3: Open questions
3.1. List every open question: missing or ambiguous acceptance criteria, conflicting comments, unclear UX, data or API contracts, edge cases, dependencies on other teams or items.
3.2. Discuss them with the user first. Record each answer.
3.3. If any remain unresolved, draft **one** comment for **that same work item only**, starting with the tag **`Needs clarification:`** and listing the questions as numbered items.
3.4. Show the exact comment text to the user and **post it only after they confirm**. No other threads, channels, chats, emails or work items.
3.5. Don't design or build anything that depends on an unanswered question. Work that doesn't depend on it may continue; say clearly what is blocked.

## Phase 4: Technical design
Design tool: **technical-design-doc-creator**
- skills.sh: https://www.skills.sh/tech-leads-club/agent-skills/technical-design-doc-creator
- Source: github.com/tech-leads-club/agent-skills (code MIT; SKILL.md content CC-BY-4.0)
- Install: `npx skills add https://github.com/tech-leads-club/agent-skills --skill technical-design-doc-creator`
- If it isn't installed, tell the user to install it with the command above and stop. Don't improvise a substitute design format.

4.1. Check for an existing design: a linked doc or wiki page, a design section in the description, an attachment, or the parent story's design. **A task or bug inherits its parent story's design.**
4.2. **If a design exists**:
   - Read it with technical-design-doc-creator.
   - Review it against the actual codebase: do the referenced components, services, endpoints, DTOs, tables and configs exist and match? Is it consistent with current patterns?
   - Flag the gaps (missing pieces, outdated assumptions, unhandled acceptance criteria, edge cases, impact) and extend the design with the skill to cover them.
4.3. **If no design exists**: invoke technical-design-doc-creator with the work item context (the story, its acceptance criteria, the Phase 2 context summary and the Phase 3 answers) and produce the design doc. Cover at least the approach, the components and files touched per repo, API and data contract changes, risks, and the test approach.
4.4. Map every acceptance criterion to a part of the design.
4.5. **Get the user's explicit sign-off on the design before writing any code.** Saving the design to ADO counts as an ADO write: hand it to the user to attach, or ask before doing it.

## Phase 5: Implementation
5.1. Create or check out a feature branch for the work item, following the repo's existing branch naming.
5.2. Implement against the approved design and acceptance criteria only. Anything outside the work item goes back to the user as a new item; don't fold it in.
5.3. Break the work into **small, lean commits**, each one a coherent step that builds.
5.4. Follow the existing patterns in the module you touch (structure, naming, services, error handling, styling). Reuse existing helpers before adding new ones.
5.5. Stack skills and rules apply automatically by file globs and descriptions: Angular 9, Java / Spring Boot, FastAPI, linqx-ux-designer, linqx-ops-offline-sync and others. Follow them; this skill doesn't restate them.
5.6. Keep each change minimal. If the design turns out wrong or incomplete, stop, update the design (Phase 4) and get sign-off again before continuing.

## Phase 6: Self-check before check-in
Same checks as the team rule `linqx-dev-self-check`. Report each as pass or fail.
6.1. **Code leanness review**: no dead code, commented-out blocks, debug logging, unused imports or variables, or speculative abstractions. Follows existing patterns. The diff holds only what the work item needs.
6.2. **Sanity tests run locally**: exercise the change end to end (the happy path plus at least one edge or failure case from the acceptance criteria). Run the existing automated tests for the touched area, and add or update tests where the repo already has them. Record the steps, data and result.
6.3. **Impact on other modules**: list the shared services, DTOs and contracts, DB scripts, config, MCP servers and anything that imports changed code. For each one, say how it was checked or why it isn't affected.
6.4. Fix every failure before check-in. If one can't be fixed now, stop and raise it with the tech lead (Rishabh Suri).
6.5. **Output a short self-check summary**: Leanness (pass/fail, notes), Sanity tests (what was run and the result), Impact (areas and how each was checked).

## Phase 7: Check-in
7.1. Check the repo's `git log` for its commit message convention, and reference the work item the same way (for example `AB#<id>`, which links the commit in ADO).
7.2. Push the **feature branch** only. **Never push directly to protected branches** (main, master, develop, release/*), and never force-push a shared branch.
7.3. Raise a PR into the repo's usual target branch with:
   - a summary of the change
   - the linked work item
   - test notes (from 6.2)
   - the impact summary (from 6.3 / 6.5)
7.4. Creating the PR and linking it to the work item are ADO writes: show the PR title and description to the user and create it only after they confirm. Don't change the work item's state yourself; leave moving it to QA to the developer.
7.5. Output: the branch, commit list, PR link and a final status for the work item.
