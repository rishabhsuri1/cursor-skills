#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
# session-start hook: CRLF progress files and CRLF stdin (a Windows checkout) parse the same as LF.
hook_setup
write_progress "$HOOK_CWD" 888 PAUSED pr-confirm crlf
assert_file_contains "fixture really has CRs" "$HOOK_CWD/.linqx/dev-loop/888/progress.md" "$(printf '\r')"
assert_contains "CRLF progress file: paused on pr-confirm" "$(run_hook '{"composer_mode":"agent"}')" "work item 888 (waiting on pr-confirm)"
out="$(run_hook "$(printf '{"composer_mode":"agent",\r\n"workspace_roots":[]}')")"
assert_contains "CRLF stdin in agent mode still works" "$out" "<LINQX-DEV-LOOP-GATE>"
rm -rf "$HOOK_CWD/.linqx"; write_progress "$HOOK_CWD" 889 RUNNING none crlf
assert_contains "CRLF running loop" "$(run_hook '{"composer_mode":"agent"}')" "work item 889 (waiting on none)"
finish
