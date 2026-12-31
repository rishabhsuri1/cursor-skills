#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
# v0.6.0 review-fix guardrails: PR review comments go back through linqx-dev-loop,
# developer decisions are recorded in decisions.md, conflicts stop and ask, strict scope enforced.

S="$SK/SKILL.md"
RF="$SK/references/review-fixes.md"
PF="$SK/references/progress-file.md"
TR="$SK/references/trigger.md"
B="$SK/roles/builder.md"
J="$SK/roles/judge.md"
R="$PLUGIN_ROOT/rules/linqx-dev-loop.mdc"
H="$PLUGIN_ROOT/hooks/session-start.sh"
PJ="$PLUGIN_ROOT/.cursor-plugin/plugin.json"

assert_file_contains "plugin.json version 0.6.0" "$PJ" '"version": "0.6.0"'
assert_file_contains "SKILL.md version 0.6.0" "$S" "version: 0.6.0"
assert_file_exists "references/review-fixes.md exists" "$RF"
assert_file_contains "README lists references/review-fixes.md" "$PLUGIN_ROOT/README.md" "skills/linqx-dev-loop/references/review-fixes.md"

# PR review comments route back through linqx-dev-loop
assert_file_contains "SKILL routes PR review comments through loop" "$S" "PR review comment fixes: route back through the original dev loop"
assert_file_contains "rule triggers on PR review comments" "$R" "PR review comments"
assert_file_contains "sessionStart hook triggers on PR review comments" "$H" "PR review comments"
assert_file_contains "trigger.md documents PR review comments" "$TR" "PR review comments"
assert_file_contains "review-fixes forbids ad-hoc patches" "$RF" "Never patch PR review comments ad hoc"

# decisions.md bookkeeping
assert_file_contains "SKILL names decisions.md" "$S" "decisions.md"
assert_file_contains "progress-file lists decisions.md in layout" "$PF" "decisions.md"
assert_file_contains "progress-file preserves decisions.md on review fixes" "$PF" "preserve `decisions.md`"
assert_file_contains "review-fixes defines decisions.md format" "$RF" "# Developer decisions:"
assert_file_contains "Builder reads decisions.md" "$B" '{{LOOP_DIR}}/decisions.md'
assert_file_contains "Judge reads decisions.md" "$J" '{{LOOP_DIR}}/decisions.md'

# Conflict detection (stop and ask developer)
assert_file_contains "SKILL stops and pauses on review comment conflict" "$S" "A PR review comment conflicts with an earlier recorded decision"
assert_file_contains "review-fixes pauses on conflict before coding" "$RF" "stop immediately and pause"
assert_file_contains "Builder returns NEEDS_CONTEXT on decision conflict" "$B" "conflicts with an earlier decision in `decisions.md`"

# Strict scope & no unrequested fields/buttons/features
assert_file_contains "SKILL forbids unrequested fields/buttons/features" "$S" "unrequested fields, buttons or features"
assert_file_contains "review-fixes forbids unrequested fields/buttons/features" "$RF" "Never add unrequested backend fields, buttons, caches, endpoints, or features"
assert_file_contains "Builder forbids unrequested fields/buttons/features" "$B" "Never add unrequested backend fields, buttons, caches, endpoints, or features"
assert_file_contains "Judge fails decision/scope violations" "$J" "Decision/scope violation"

# Ownership: dev-loop must not duplicate design-doc's EXTERNAL_API_BLOCKERS gate
assert_file_lacks "dev-loop does not duplicate EXTERNAL_API_BLOCKERS" "$S" "EXTERNAL_API_BLOCKERS"
assert_file_lacks "review-fixes does not duplicate EXTERNAL_API_BLOCKERS" "$RF" "EXTERNAL_API_BLOCKERS"

finish
