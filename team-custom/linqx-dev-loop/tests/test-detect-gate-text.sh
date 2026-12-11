#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
# The injected gate text and the rule list the SAME keywords and ID patterns the classifier helper uses,
# so the table in test-detect-dev-requests.sh stays tied to what the agent is actually told.
hook_setup
gate="$(run_hook '{"composer_mode":"agent"}')"
rule="$(cat "$PLUGIN_ROOT/rules/linqx-dev-loop.mdc")"
for k in "develop" "implement" "fix bug" "bugfix" "start work on" "build this" "pick up" "code this" "work on"; do
  assert_contains "gate lists keyword: $k" "$gate" "$k"
  assert_contains "rule lists keyword: $k" "$rule" "$k"
done
for id in "164772" "US 164772" "Task 164351" "Bug 12345" "#164772" "_workitems/edit/<id>"; do
  assert_contains "gate lists ID pattern: $id" "$gate" "$id"
  assert_contains "rule lists ID pattern: $id" "$rule" "$id"
done
assert_contains "gate lists the ADO link form" "$gate" "https://dev.azure.com/<org>/<project>/_workitems/edit/<id>"
assert_contains "rule lists the ADO link form" "$rule" "https://dev.azure.com/<org>/<project>/_workitems/edit/<id>"
assert_contains "gate: an ID alone is not enough" "$gate" "A work item ID alone, without an action verb, is not enough"
assert_contains "gate: unsure means one yes/no question" "$gate" "run the linqx-dev-loop for this, yes or no"
assert_contains "gate: a reply to a paused loop resumes it" "$gate" "resumes that loop"
assert_contains "rule: sub-agents ignore it" "$rule" "Sub-agents"
finish
