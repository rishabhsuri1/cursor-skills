---
name: linqx-dev-workflow
description: "LINQX development workflow for frac-pro-ops (Angular 9.1 fracproop-ui, Java 21 / Spring Boot microservices) and chat-ai (Python FastAPI RAG service) on Azure DevOps FracPro-OPS. Use when a developer starts work on a work item (user story, task or bug), e.g. 'start work on US 164772', 'pick up work item', 'implement Task #', 'fix Bug #', 'begin development on', 'let's work on AB#'. Walks through intake, ADO context, open questions, technical design, implementation, self-check and check-in, in that order."
license: UNLICENSED
metadata:
  author: Rishabh Suri (LINQX team, WalkingTree Technologies)
  version: 1.4.3
---

# LINQX development workflow (frac-pro-ops, chat-ai)

**Guardrails:** no ADO writes beyond what the user confirms (such as the Phase 3 "Needs clarification" comment); never create, change or delete ADO service hooks.

## Scope
- **frac-pro-ops**: `fracproop-ui` (Angular 9.1 NgModule, Bootstrap 4.4 / Color Admin v4.6) and the Java 21 / Spring Boot microservices.
- **chat-ai**: Python FastAPI RAG service (`src/linqx_rag`, `mcp_*_server.py`).
- Both live in Azure DevOps, org/project **FracPro-OPS**.

Run the phases in order. Don't skip a phase. At the end of each phase, give the user a short status (done / blocked, and why) before moving on.

---

## Phase 1: Work item intake
1.0. Before anything else, follow the **linqx-branching-strategy** skill, section 0 (start development / cut the branch): pull latest from the base branch and cut the feature branch (with the work item ID in its name if one was given).
1.1. Get the ADO work item ID or link. If the user didn't give one, ask for it. **Do not proceed without it.**
1.2. Fetch the work item (read-only) and check its type.
   - **User Story**: continue.
   - **Task or Bug**: find its parent User Story, show it to the user and confirm that's the story being worked. The story's design and acceptance criteria govern the task.
   - No parent story, or another type (Feature, Epic, Issue): tell the user and ask how to proceed.
1.3. Check the state. If it is **Closed, Removed or Done**, flag it and stop until the user confirms work should go ahead. Note if it's unassigned or assigned to someone else.
1.4. Read the title, description and acceptance criteria (for a task or bug, also the parent story's). If acceptance criteria are missing or not testable, record that as an open question for Phase 3, to be asked of the work item's author.
1.5. Output: ID, type, state, assignee, title, parent story, and a 2–3 line summary of what's being asked.

## Phase 2: ADO context gathering
2.1. **Parent feature** (and epic if useful): its goal and any constraints it sets.
2.2. **Linked tasks and children** of the story: what's done, in progress or not started, and who owns them.
2.3. **Prior related work items**: Related / Predecessor / Duplicate links, and earlier items on the same module or screen (search by title keywords and area path).
2.4. **Comment history** on the item and its parent: decisions, clarifications and changed requirements. Later comments override the description.
2.5. **Attachments**: mockups, screenshots, specs, sample data.
2.6. **Linked design docs**: wiki pages, hyperlinks, attached documents, or a design section in the description of the item or its parent story.
2.7. **Linked code**: PRs and commits already made for the item, and what they changed.
2.8. Output: a context summary covering what's being asked, what already exists, the touched repo(s) and modules, dependencies, and any conflicts between sources.

## Phase 3: Open questions
3.1. List every open question: missing or ambiguous acceptance criteria, conflicting comments, unclear UX, data or API contracts, edge cases, dependencies on other teams or items.
3.2. Discuss them with the user first. Record each answer.
3.3. If any remain unresolved, draft **one** comment for **that same work item only**, starting with the tag **`Needs clarification:`** and listing the questions as numbered items.
3.4. Show the exact comment text to the user and **post it only after they confirm**. No other threads, channels, chats, emails or work items.
3.5. Don't design or build anything that depends on an unanswered question. Work that doesn't depend on it may continue; say clearly what is blocked.

## Phase 4: Technical design
4.1. Invoke the **technical-design-doc-creator** skill. Feed it the work item, acceptance criteria and the Phase 2–3 context.
   - **Design exists** (linked doc, description section, attachment, or the parent story's design, which a task or bug inherits): use the skill to review it against the actual codebase and close the gaps.
   - **No design**: use the skill to create one.
4.2. **Get the user's explicit sign-off on the design before writing any code.** Saving the design to ADO is an ADO write: hand it to the user or ask first.
4.3. **Gate:** no code, scaffolding or migrations until a signed-off design exists **and** the acceptance criteria are clear (the feature branch from step 1.0 is the only exception). If the design and acceptance criteria conflict, resolve it with the author through Phase 3 first. Exceptions only with the tech lead's (Rishabh Suri) approval for that item.

## Phase 5: Implementation
5.1. Work on the feature branch cut in step 1.0.
5.2. Implement against the approved design and acceptance criteria only. Anything outside the work item goes back to the user as a new item; don't fold it in.
5.3. Break the work into **small, lean commits**, each one a coherent step that builds.
5.4. Follow the existing patterns in the module you touch (structure, naming, services, error handling, styling). Reuse existing helpers before adding new ones.
5.5. Stack skills and rules apply automatically by file globs and descriptions: Angular 9, Java / Spring Boot, FastAPI, linqx-ux-designer, linqx-ops-offline-sync and others. Follow them; this skill doesn't restate them.
5.6. Keep each change minimal. If the design turns out wrong or incomplete, stop, revise the design via Phase 4 and get sign-off again before continuing.
5.7. **TDD:** Follow Superpowers' **test-driven-development** skill for production logic and bug fixes; inside **linqx-dev-loop**, `validate.sh` enforces the `T1` reverse-tree proof with auto-exemptions for UI layout/styles, config, DB scripts, and docs.
5.8. **Services you start stay running.** Any service you start during development (dev server, API, watcher, database, emulator) keeps running after the work is done, so the user can verify it. Tell the user each one's URL or port, the command that started it and how to stop it. Don't stop or shut them down when your task completes; stop one only if the user asks.

## Phase 6: Self-check before check-in
6.1. Before check-in, follow the **linqx-dev-self-check** skill.

## Phase 7: Check-in
7.1. Check the repo's `git log` for its commit message convention, and reference the work item the same way (for example `AB#<id>`, which links the commit in ADO).
7.2. For pushing, merging and pull requests, follow the **linqx-branching-strategy** skill.
7.3. Don't change the work item's state yourself; leave moving it to QA to the developer.
7.4. Output: the commit list, the self-check summary, the services left running (from 5.8) and a final status for the work item.
