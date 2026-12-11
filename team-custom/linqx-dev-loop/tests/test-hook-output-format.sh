#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
# session-start hook: one JSON line, in the field the platform reads (Cursor additional_context;
# Claude Code hookSpecificOutput; Copilot/SDK additionalContext), never two at once.
hook_setup
out="$(run_hook '{"composer_mode":"agent"}')"
assert_eq "single line" 1 "$(printf '%s\n' "$out" | wc -l | tr -d ' ')"
assert_contains "Cursor (default): additional_context" "$out" '{"additional_context": "'
if command -v python3 >/dev/null 2>&1; then
  if printf '%s' "$out" | python3 -c 'import json,sys; d=json.load(sys.stdin); assert "LINQX-DEV-LOOP-GATE" in d["additional_context"]' 2>/dev/null; then ok "parses as JSON with the gate inside"; else fail "parses as JSON with the gate inside"; fi
fi
out="$(run_hook '{"composer_mode":"agent"}' CLAUDE_PLUGIN_ROOT=/x)"
assert_contains "Claude Code: hookSpecificOutput.additionalContext" "$out" '"hookSpecificOutput": {"hookEventName": "SessionStart", "additionalContext": "'
assert_not_contains "Claude Code: no additional_context" "$out" '"additional_context"'
out="$(run_hook '{"composer_mode":"agent"}' CLAUDE_PLUGIN_ROOT=/x COPILOT_CLI=1)"
assert_contains "Copilot CLI: top-level additionalContext" "$out" '{"additionalContext": "'
out="$(run_hook '{"composer_mode":"agent"}' CURSOR_PLUGIN_ROOT="$PLUGIN_ROOT" CLAUDE_PLUGIN_ROOT=/x)"
assert_contains "Cursor wins when both are set" "$out" '{"additional_context": "'
finish
