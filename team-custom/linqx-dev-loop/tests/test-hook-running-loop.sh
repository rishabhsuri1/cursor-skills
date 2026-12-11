#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
# session-start hook: a running loop is announced too (waiting on none); finished loops are not.
hook_setup
write_progress "$HOOK_CWD" 1234 RUNNING none
assert_contains "running loop is announced" "$(run_hook '{"composer_mode":"agent"}')" "is running for work item 1234 (waiting on none)"
rm -rf "$HOOK_CWD/.linqx"
write_progress "$HOOK_CWD" 55 PASSED none
write_progress "$HOOK_CWD" 56 STOPPED none
assert_not_contains "PASSED and STOPPED loops are not announced" "$(run_hook '{"composer_mode":"agent"}')" "LINQX-DEV-LOOP-STATE"
finish
