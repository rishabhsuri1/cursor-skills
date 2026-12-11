#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
# session-start hook: Ask mode (can't edit code) outputs {} and nothing else, even with a paused loop.
hook_setup
assert_eq "Ask mode, no loop: {}" "{}" "$(run_hook '{"session_id":"s","composer_mode":"ask"}')"
write_progress "$HOOK_CWD" 164772 PAUSED pr-confirm
assert_eq "Ask mode, paused loop: still {}" "{}" "$(run_hook '{"composer_mode":"ask"}')"
assert_eq "Ask mode with CRLF stdin: {}" "{}" "$(run_hook "$(printf '{"composer_mode":"ask"\r\n}')")"
assert_contains "agent mode is not affected" "$(run_hook '{"composer_mode":"agent"}')" "<LINQX-DEV-LOOP-GATE>"
finish
