#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
# session-start hook: a fresh session finds a paused loop, names the work item and waiting_on, and says to resume.
hook_setup
for role in pr-confirm builder diagnoser criteria branch promotion-confirm; do
  rm -rf "$HOOK_CWD/.linqx"; write_progress "$HOOK_CWD" 164772 PAUSED "$role"
  out="$(run_hook '{"composer_mode":"agent"}')"
  assert_contains "paused on $role is announced" "$out" "A linqx-dev-loop is paused for work item 164772 (waiting on $role)"
done
assert_contains "tells the agent to resume from the progress file" "$out" "load linqx-dev-loop and resume from the progress file"
assert_contains "applies even if the first request isn't development" "$out" "even if the first request isn't a development request"
assert_contains "state block present" "$out" "<LINQX-DEV-LOOP-STATE>"
finish
