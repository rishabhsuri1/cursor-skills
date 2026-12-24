> [!WARNING]
> **DEPRECATED (Dec 23, 2026).** This plugin was deprecated on Dec 23, 2026 and removed from the active Cursor Team Marketplace plugin list. It is kept here for reference only and is not published. Automated ADO PR reviews are handled by Code Review Bot, and local pre-PR verification is handled by `linqx-dev-loop`'s Judge + `linqx-dev-self-check`. Do not install or use this plugin.

# linqx-pr-review

Independent multi-agent review and optional fix workflow for Azure DevOps pull requests. The parent **PR Review Controller** owns all orchestration and ADO/Git writes; a fresh **Reviewer** independently checks each PR iteration; a separate **Resolver** changes code in an isolated worktree. The plugin is a Cursor skill/rule/sessionStart hook, not a background service or continuous PR watcher: a Cursor agent session must run it, and an Azure DevOps MCP connection must expose the required operations.

## Safety defaults

- `allowPush`, `publishComments`, and `autoApproval` are `false`; `autoComplete` is permanently `false`.
- Reviewer read-only access must be enforced by available tools or a read-only snapshot, not by prompt alone.
- Resolver cannot modify findings, reports, threads, or ADO state.
- No force-push, implicit approval, merge, or policy bypass.
- Approval is a vote from the authenticated MCP/service identity, never an impersonated developer. The PR is never completed automatically.
- A latest-SHA mismatch, missing check, API error, unresolved blocking comment, Critical/High finding, or inconclusive review blocks approval.

## Setup

1. Install the plugin from the team marketplace.
2. Connect an Azure DevOps MCP in Cursor and authenticate using its secure credential storage. The plugin discovers tool operations at runtime; it does not assume tool names. At minimum the MCP must read PR details, latest iteration/diff, commits, comment threads, build status and policy evaluations. Optional publishing requires thread-write and reviewer-vote operations. Source pushes use Git only after explicit authorization.
3. Optionally copy `skills/linqx-pr-review/references/config.example.json` to `.linqx/pr-review-config.json` in the workspace and adjust it. Do not put PATs or other credentials in this file. Keep writes disabled for a review-only pilot.
4. Ask the Cursor agent to review a specific ADO PR. For fix mode, explicitly request review and fixes; publishing, pushing and voting each have separate gates.

The repository currently has no separate PR-review automation or ADO MCP configuration to reuse. The plugin therefore relies on the organization's connected ADO MCP rather than embedding another REST client. Authentication is intentionally not an example-config field; Cursor/MCP owns credentials.

## Workflow

See `skills/linqx-pr-review/SKILL.md` for the state machine and `references/progress-file.md` for durable run state, findings, and audit records. Runs are stored under `.linqx/pr-review/<repo>-<pr-id>/` and must not be committed. A fresh Reviewer runs for every updated SHA. The default iteration cap is three; cap exhaustion reports findings and never approves.

## ADO API capability notes

Microsoft documents REST operations for [getting a PR](https://learn.microsoft.com/en-us/rest/api/azure/devops/git/pull-requests/get-pull-request?view=azure-devops-rest-7.1), [listing PR iterations](https://learn.microsoft.com/en-us/rest/api/azure/devops/git/pull-request-iterations/list?view=azure-devops-rest-7.1), [creating PR threads](https://learn.microsoft.com/en-us/rest/api/azure/devops/git/pull-request-threads/create?view=azure-devops-rest-7.1), [casting a reviewer vote](https://learn.microsoft.com/en-us/rest/api/azure/devops/git/pull-request-reviewers/create-pull-request-reviewer?view=azure-devops-rest-7.1), [listing policy evaluations](https://learn.microsoft.com/en-us/rest/api/azure/devops/policy/evaluations/list?view=azure-devops-rest-7.1), and [listing builds](https://learn.microsoft.com/en-us/rest/api/azure/devops/build/builds/list?view=azure-devops-rest-7.1). The connected MCP must expose equivalent capabilities; the existence of an API endpoint does not imply the current MCP has it or that the identity is authorized.

The REST API's reviewer vote is associated with an identity and requires write permission. Use a dedicated, auditable service identity with the minimum required rights. Keep automatic approval disabled unless an operator explicitly enables it after reviewing organizational policy.

## Tests

Run `bash tests/run-all.sh` from this plugin directory. Tests validate progress-state handling, plugin files/config shape, the session-start gate, and shell syntax. They do not call ADO or prove Cursor subagent permissions; validate those against a disposable PR before enabling writes.
