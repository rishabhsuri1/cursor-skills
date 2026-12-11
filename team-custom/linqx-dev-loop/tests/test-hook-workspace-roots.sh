#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
# session-start hook: finds loops under workspace_roots (JSON input) and CURSOR_PROJECT_DIR, not only the cwd.
hook_setup
WS="$(mk_tmp)"; write_progress "$WS" 777 PAUSED builder
out="$(run_hook "{\"composer_mode\":\"agent\",\"workspace_roots\":[\"$WS\"]}")"
assert_contains "ledger under workspace_roots" "$out" "work item 777 (waiting on builder)"
out="$(run_hook '{"composer_mode":"agent"}' CURSOR_PROJECT_DIR="$WS")"
assert_contains "ledger under CURSOR_PROJECT_DIR" "$out" "work item 777 (waiting on builder)"
WS2="$(mk_tmp)"; write_progress "$WS2" 778 RUNNING none
out="$(run_hook "{\"composer_mode\":\"agent\",\"workspace_roots\":[\"$WS\",\"$WS2\"]}")"
assert_contains "two roots: first" "$out" "work item 777"
assert_contains "two roots: second" "$out" "work item 778"
write_progress "$HOOK_CWD" 'bad item;rm' PAUSED builder
assert_not_contains "an unsafe work item name is never injected" "$(run_hook '{"composer_mode":"agent"}')" "bad item"
finish
