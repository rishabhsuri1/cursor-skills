#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
# hooks/run-hook.cmd, bash path (macOS/Linux): runs the named script, passes stdin through, fails without a name.
# The Windows (cmd) half is NOT run here.
hook_setup
out="$(cd "$HOOK_CWD" && printf '{"composer_mode":"agent"}' | bash "$WRAPPER" session-start.sh)"
assert_contains "runs the hook through bash" "$out" "<LINQX-DEV-LOOP-GATE>"
assert_eq "stdin reaches the script (Ask mode gives {})" "{}" "$(cd "$HOOK_CWD" && printf '{"composer_mode":"ask"}' | bash "$WRAPPER" session-start.sh)"
if [ -x "$WRAPPER" ]; then ok "wrapper is executable (how Cursor runs it on macOS/Linux)"; else fail "wrapper is executable"; fi
assert_eq "works when executed directly" "{}" "$(cd "$HOOK_CWD" && printf '{"composer_mode":"ask"}' | "$WRAPPER" session-start.sh)"
RC=0; "$WRAPPER" >/dev/null 2>&1 </dev/null || RC=$?
assert_eq "no script name: exit 1" 1 "$RC"
RC=0; "$WRAPPER" does-not-exist.sh >/dev/null 2>&1 </dev/null || RC=$?
if [ "$RC" -ne 0 ]; then ok "unknown script: non-zero exit"; else fail "unknown script: non-zero exit"; fi
assert_file_contains "hooks.json calls the wrapper" "$PLUGIN_ROOT/hooks/hooks.json" "./hooks/run-hook.cmd session-start.sh"
assert_file_exists "the script named in hooks.json exists" "$PLUGIN_ROOT/hooks/session-start.sh"
assert_file_contains "plugin.json points at hooks.json" "$PLUGIN_ROOT/.cursor-plugin/plugin.json" '"hooks": "./hooks/hooks.json"'
finish
