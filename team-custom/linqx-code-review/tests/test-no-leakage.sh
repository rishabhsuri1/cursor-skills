#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
# Strictly local, read-only: no ADO connector/MCP, voting, comment publishing, mentions, blame, PR metadata checks,
# Resolver, controller loop, sessionStart hook; no overlap with the Judge (no graph/ or approved.md/AC checks).
for pat in user-ado repo_pull_request repo_pull_request_thread repo_pull_request_thread_write \
  autoApproval autoComplete allowPush fixes.patch resolver maxIterations STALE_REVIEW config.example.json \
  sessionStart 'git blame' 'AB#' 'ADO GUID' 'identical PRs' 'Azure DevOps email' vote \
  'graph/' approved.md 'acceptance criteri' 'design compliance' 'publishComments' 'threads.md'; do
  assert_tree_lacks "no '$pat' anywhere in linqx-code-review" "$pat"
done
if [ -d "$PLUGIN_ROOT/hooks" ] && ! grep -q 'sessionStart\|beforeSubmitPrompt\|afterFileEdit' "$PLUGIN_ROOT/hooks/hooks.json" && grep -q 'beforeShellExecution' "$PLUGIN_ROOT/hooks/hooks.json"; then ok "hooks/ only registers the beforeShellExecution push review gate"; else fail "hooks/ only registers the beforeShellExecution push review gate"; fi
finish
