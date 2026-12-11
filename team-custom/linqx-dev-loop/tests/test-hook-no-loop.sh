#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
# session-start hook: with no loop in progress it injects only the gate (no loop-state block).
# (The gate is how a non-development first request is later ignored; "do nothing" for those is the agent's job.)
hook_setup
out="$(run_hook '{"session_id":"s","composer_mode":"agent"}')"
assert_contains "gate is injected" "$out" "<LINQX-DEV-LOOP-GATE>"
assert_contains "gate: classify the first request" "$out" "Classify the developer's FIRST request"
assert_contains "gate: load the skill for development requests" "$out" "load the linqx-dev-loop skill"
assert_contains "gate: non-development requests are ignored" "$out" "If it is NOT: ignore this gate"
assert_contains "gate: sub-agents skip it" "$out" "<SUBAGENT-STOP>"
assert_not_contains "no loop-state block" "$out" "LINQX-DEV-LOOP-STATE"
finish
