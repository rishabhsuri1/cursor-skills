# cursor-skills

Agent skills for Cursor.

| Skill | Source | License |
|---|---|---|
| [angular-developer](angular-developer/skills/angular-developer/SKILL.md) | Official Angular developer skill v1.0 (angular/angular) | MIT |
| [java-springboot](java-springboot/skills/java-springboot/SKILL.md) | github/awesome-copilot | MIT |
| [tlc-spec-driven](tlc-spec-driven/skills/tlc-spec-driven/SKILL.md) | tech-leads-club/agent-skills (requires Python 3) | CC BY 4.0 |
| [playwright-best-practices](playwright-best-practices/skills/playwright-best-practices/SKILL.md) | currents-dev/playwright-best-practices-skill | MIT |
| [microservices-patterns](microservices-patterns/skills/microservices-patterns/SKILL.md) | wshobson/agents | MIT |
| [architecture-designer](architecture-designer/skills/architecture-designer/SKILL.md) | jeffallan/claude-skills | MIT |
| [c4-architecture](c4-architecture/skills/c4-architecture/SKILL.md) | softaworks/agent-toolkit | MIT |
| [fastapi](fastapi/skills/fastapi/SKILL.md) | fastapi/fastapi | MIT |
| [langchain-build-agent](langchain-build-agent/skills/langchain-build-agent/SKILL.md) | langchain-ai/langchain-skills | MIT |
| [mcp-builder](mcp-builder/skills/mcp-builder/SKILL.md) | anthropics/skills | Apache-2.0 |
| [mongodb-schema-design](mongodb-schema-design/skills/mongodb-schema-design/SKILL.md) | mongodb/agent-skills | Apache-2.0 |
| [multi-stage-dockerfile](multi-stage-dockerfile/skills/multi-stage-dockerfile/SKILL.md) | github/awesome-copilot | MIT |
| [kubernetes-specialist](kubernetes-specialist/skills/kubernetes-specialist/SKILL.md) | jeffallan/claude-skills | MIT |
| [terraform-style-guide](terraform-style-guide/skills/terraform-style-guide/SKILL.md) | hashicorp/agent-skills | MPL-2.0 |
| [azure-pipelines-generator](azure-pipelines-generator/skills/azure-pipelines-generator/SKILL.md) | akin-ozer/cc-devops-skills | Apache-2.0 |
| [python-testing-patterns](python-testing-patterns/skills/python-testing-patterns/SKILL.md) | wshobson/agents | MIT |
| [qdrant-search-quality](qdrant-search-quality/skills/qdrant-search-quality/SKILL.md) | qdrant/skills | Apache-2.0 |
| [git-commit](git-commit/skills/git-commit/SKILL.md) | github/awesome-copilot | MIT |
| [spring-security-jwt](spring-security-jwt/skills/spring-security-jwt/SKILL.md) | rrezartprebreza/spring-boot-skills | MIT |
| [event-driven-messaging](event-driven-messaging/skills/event-driven-messaging/SKILL.md) | rrezartprebreza/spring-boot-skills | MIT |
| [kafka-development](kafka-development/skills/kafka-development/SKILL.md) | mindrally/skills | Apache-2.0 |
| [redis-best-practices](redis-best-practices/skills/redis-best-practices/SKILL.md) | mindrally/skills | Apache-2.0 |
| [logging-best-practices](logging-best-practices/skills/logging-best-practices/SKILL.md) | mindrally/skills | Apache-2.0 |
| [senior-devops](senior-devops/skills/senior-devops/SKILL.md) | borghei/claude-skills | MIT + Commons Clause |

## Team custom plugins

Plugins the team writes or curates itself live under [`team-custom/`](team-custom/), apart from the third-party marketplace plugins at the repo root. Each one is a normal plugin folder (`.cursor-plugin/plugin.json` plus `rules/` and/or `skills/`) and is listed in `.cursor-plugin/marketplace.json` with a `team-custom/<name>` source.

| Plugin | Type | Source | License |
|---|---|---|---|
| [302-frameworks-spring-boot-rest](team-custom/302-frameworks-spring-boot-rest/skills/302-frameworks-spring-boot-rest/SKILL.md) | Skill + rule | jabrena/plinth | Apache-2.0 |
| [linqx-ops-offline-sync](team-custom/linqx-ops-offline-sync/skills/linqx-ops-offline-sync/SKILL.md) | Skill + rule (rule attaches by file globs and invokes the skill) | LINQX team (Rishabh Suri) | UNLICENSED (internal) |
| [linqx-ux-designer](team-custom/linqx-ux-designer/skills/linqx-ux-designer/SKILL.md) | Skill + rule (rule attaches by file globs and invokes the skill; mockup-first gate: no UI code until the developer approves a browser mockup) | LINQX team (Rishabh Suri) | UNLICENSED (internal) |
| [linqx-dev-self-check](team-custom/linqx-dev-self-check/skills/linqx-dev-self-check/SKILL.md) | Skill + rule (Apply Intelligently rule invokes the skill before check-in, PRs or QA hand-off) | LINQX team (Rishabh Suri) | UNLICENSED (internal) |
| [linqx-branching-strategy](team-custom/linqx-branching-strategy/skills/linqx-branching-strategy/SKILL.md) | Skill + rule (Apply Intelligently rule invokes the skill on starting development on a new feature or work item, branching, merges, promotion and PRs; section 0 pulls latest and cuts the feature branch) | LINQX team (Rishabh Suri) | UNLICENSED (internal) |
| [linqx-dev-loop](team-custom/linqx-dev-loop/skills/linqx-dev-loop/SKILL.md) | Skill + rule + sessionStart hook (the hook injects a gate so the agent runs the loop only for a development request, e.g. "implement US 164772"; the Apply Intelligently rule carries the same criteria as a fallback; parent orchestrator, Builder / Judge / Diagnoser sub-agents, progress ledger, pause-and-resume for human input, 5-pass cap, PR step after a passing pass and the developer's yes (into release_* for frac-pro-ops, back into the base branch for chat-ai; preflight script, then the ADO MCP); the hook also reminds the agent of a paused or running loop in the working directory; cloud agents are out of scope; v0.1.0 scaffold with open TODOs) | LINQX team (Rishabh Suri) | UNLICENSED (internal) |
| [linqx-prompt-writing](team-custom/linqx-prompt-writing/skills/linqx-prompt-writing/SKILL.md) | Skill + rule (Always Apply rule checks every new task request against the skill's checklist, including the UI layout check) | LINQX team (Rishabh Suri) | UNLICENSED (internal) |
| [linqx-ui-spec-first](team-custom/linqx-ui-spec-first/skills/linqx-ui-spec-first/SKILL.md) | Skill + rule (Always Apply rule invokes the skill before any UI or visual work; spec gate: plain-text spec of real fields, loading/empty/error states and layout rules, approved before any mockup or UI code; then linqx-ux-designer's mockup gate) | LINQX team (Rishabh Suri) | UNLICENSED (internal) |
| [linqx-design-doc](team-custom/linqx-design-doc/skills/linqx-design-doc/SKILL.md) | Skill + rule (Apply Intelligently rule invokes the skill when a design document is requested for a LINQX work item; read-only ADO intake, read-only architecture graph lookup and pinned-branch, line-cited code evidence; versioned drafts in `.linqx/design/<work-item>/`, human sign-off writes `docs/designs/<work-item>/approved.md`, handed to linqx-dev-loop) | LINQX team (Rishabh Suri) | UNLICENSED (internal) |
| [linqx-code-review](team-custom/linqx-code-review/skills/linqx-code-review/SKILL.md) | Skill + rule (Apply Intelligently rule invokes the skill for a standalone local review of a branch or uncommitted diff before opening a PR; strictly local, read-only Code Reviewer with Code Review Bot's review brain: changed + lines only, High/Medium block, Low advisory, prior-round verification at HEAD, blocked/empty never clean; also run by linqx-dev-loop as its post-loop Code Review gate; no ADO access, comments, approvals or code changes; v1.0.0) | LINQX team (Rishabh Suri) | UNLICENSED (internal) |

## Deprecated / Archived

- **linqx-pr-review (Srihari's earlier version)**: deprecated on Dec 23, 2026 and kept for reference only (not published) at [`team-custom/linqx-pr-review-deprecated/`](team-custom/linqx-pr-review-deprecated/). It was replaced by `linqx-code-review` (v1.0.0), the strictly local read-only Code Reviewer listed in the active plugin table above.
