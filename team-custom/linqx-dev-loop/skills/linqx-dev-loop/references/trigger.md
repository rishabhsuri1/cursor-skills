# How linqx-dev-loop is triggered

Moved from SKILL.md ("How it's triggered") to keep SKILL.md within its size limit. SKILL.md links here.

The plugin's **sessionStart hook** ([hooks/hooks.json](../../../hooks/hooks.json) calls `hooks/run-hook.cmd`, which runs [hooks/session-start.sh](../../../hooks/session-start.sh) with bash, also on Windows; declared in `.cursor-plugin/plugin.json`) is the trigger. sessionStart fires before the first prompt exists, so the hook can't see the request. It injects a short gate (`additional_context`, wrapped in `<LINQX-DEV-LOOP-GATE>`) that tells the agent to classify the first request:
- **Development** (run this skill): it asks to implement or fix code for a work item or feature in frac-pro-ops or chat-ai: an action verb (develop, implement, fix bug, start work on, pick up...) and/or a work item ID (`164772`, `US 164772`, `#164772`, a `_workitems/edit` URL); an ID plus a verb counts, as do addressing/fixing PR review comments and resuming a loop. The exact list is in the gate and the [rule](../../../rules/linqx-dev-loop.mdc).
- **Not development** (do nothing): questions, reviews, research, docs, ADRs, estimations, or an ID with no verb. Unsure: one yes/no question.

Sub-agents skip the gate (`<SUBAGENT-STOP>`, plus a line in each brief). The hook also scans the working directory (and any `workspace_roots`) for `.linqx/dev-loop/*/progress.md` whose last `STATE:` line is `PAUSED` or `RUNNING` and adds a note naming the work item and `waiting_on`. Act on it even when the first request isn't a development request, and treat a later reply that answers a loop question as a resume. It does nothing in Ask mode and makes no network calls. **Cloud agents are out of scope.** The rule has the same criteria where the hook doesn't run.

