---
name: linqx-prompt-writing
description: "How to write effective Cursor agent prompts for LINQX work in frac-pro-ops (FractalOps) and chat-ai (Chat AI): context, done condition, constraints and output format, with a checklist. Use when a developer is composing, reviewing or asking for help phrasing a task prompt for an AI coding agent."
license: UNLICENSED
metadata:
  author: Rishabh Suri (LINQX team, WalkingTree Technologies)
  version: 1.0.0
---
# Writing effective Cursor prompts (LINQX)

Before writing code, check the developer's prompt against the checklist at the end. If context, a done condition, constraints or the output format is missing, ask for it first. A good prompt answers four questions: where, what, within which limits, and what to return.

## 1. Context: where the work is
- Repo and area: frac-pro-ops services (`<service>/src/main/java`, for example `jobservice`, `operations-overview-service`), its Angular UI (`fracproop-ui/src/app/...`), or chat-ai (`src/linqx_rag/api`, `src/linqx_rag/services`, `src/linqx_rag/kb`, `mcp_*_server.py`).
- Attach the exact files with `@file` or `@folder` rather than describing them.
- Point to one existing file to copy, for example `@fracproop-ui/src/app/_services/operations-overview-data.service.ts`.
- Include the work item (US or Task number) with its acceptance criteria pasted in full, not paraphrased.
- Say what was already tried and what happened: the error text, the failing test or the log line.

## 2. Task: one clear outcome
- One prompt, one outcome. Split "endpoint + UI + tests" into separate prompts.
- Use a precise verb: add, refactor, fix, explain, review, write tests for.
- State the done condition, for example "done when GET /api/... returns 200 for X and the existing tests pass".

## 3. Constraints: limits to respect
- **Lean change:** the smallest change that meets the acceptance criteria. No new libraries, no speculative abstractions, no unrelated refactors.
- **Existing patterns:** match the module's current structure, naming, error handling and logging.
- **Stack versions:** frac-pro-ops services use Java 21, Spring Boot 3.1 and Gradle (one `build.gradle` per service). `fracproop-ui` is Angular 9.1, so no standalone components and no signals. chat-ai is Python 3.11 with FastAPI (`src/linqx_rag/api/main.py`), LangGraph (`src/linqx_rag/core/workflow.py`), Qdrant (`src/linqx_rag/kb/qdrant_store.py`) and FastMCP servers (`mcp_*_server.py`).
- **Operations module (`fracproop-ui/src/app/operations/`, `current-job/operation-sub-page/`, backend `operations-overview-service`):** use the one agreed call pattern across the IndexTV (IndexedDB store in `_services/db-context.service.ts`), offline (sync services such as `_services/activity-log-sync.service.ts`) and direct-API paths. Never mix direct API calls with offline-module calls in the same flow.
- **Impact:** ask the agent to list the other FractalOps and Chat AI modules the change could affect.
- **Off limits:** name the files, API contracts, DTOs, DB scripts (`DBscripts/`), pipeline YAMLs and configs that must not change.

## 4. Expected output: what to return
- Format: a diff only, full files, a plan then code, or an explanation with no code.
- Ask for a plan first on anything touching more than two files.
- Ask for the tests you expect (unit or integration) and how to run them (`./gradlew test`, `ng test`, `pytest tests/`).
- Ask for a short impact note: modules touched, risks, and what QA should check.

## Template
```
Context: <repo> / <module>. Files: @... Pattern to follow: @...
Work item: US/Task <number>. Acceptance criteria: <paste>
Task: <one outcome>. Done when: <condition>
Constraints: lean change, follow existing patterns, <stack/version>,
  operations-module rule if relevant, don't touch <files>
Output: <plan first | diff | full file>, plus tests and an impact note
```

## Before and after
Weak: "fix the offline sync bug in operations"

Strong: "Context: frac-pro-ops, fracproop-ui, operations module, offline path. Files: @fracproop-ui/src/app/_services/db-context.service.ts @fracproop-ui/src/app/_services/activity-log-sync.service.ts. Work item: Task <number>, acceptance criteria below. Task: stop duplicate activity-log records being replayed from IndexedDB when the device reconnects. Done when existing specs pass and a new spec covers reconnect. Constraints: Angular 9.1, smallest change, keep the offline-module call pattern, no direct API calls in this flow, don't change the request payload. Output: plan first, then the diff, the spec, and a list of other modules that use DbContextService."

## Checklist (verify before writing code)
- [ ] Files and one example pattern attached
- [ ] Work item and acceptance criteria included
- [ ] One outcome with a done condition
- [ ] Lean, pattern and version constraints stated
- [ ] Operations-module rule stated if touching IndexTV, offline or direct-API code
- [ ] Output format, tests and impact note requested

## Anti-patterns
- "Make it better" or "clean this up" with no target
- A whole stack trace pasted with no expected behaviour
- A feature, its tests and a refactor in one prompt
- Accepting a large diff without a plan first
