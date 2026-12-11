#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
# session-start hook: only the LAST "STATE:" line counts; PASS lines never do; a last line without a newline is read.
hook_setup
write_progress "$HOOK_CWD" 31 RUNNING none
F="$HOOK_CWD/.linqx/dev-loop/31/progress.md"
printf 'STATE: PAUSED | pass: 2 | waiting_on: builder | question: q\nSTATE: RUNNING | pass: 2\n' >> "$F"
assert_contains "paused earlier, running now: running" "$(run_hook '{"composer_mode":"agent"}')" "is running for work item 31 (waiting on none)"
printf 'STATE: PAUSED | pass: 2 | waiting_on: criteria | question: q' >> "$F"
assert_contains "last line without a newline is read" "$(run_hook '{"composer_mode":"agent"}')" "is paused for work item 31 (waiting on criteria)"
printf '\nPASS 2: a..b | validation: PASS | judge: YES | note: STATE: RUNNING waiting_on: x\n' >> "$F"
assert_contains "a PASS line that looks like a state is ignored" "$(run_hook '{"composer_mode":"agent"}')" "is paused for work item 31 (waiting on criteria)"
finish
