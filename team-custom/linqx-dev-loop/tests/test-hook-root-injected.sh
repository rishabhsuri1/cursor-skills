#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
# session-start hook: LINQX_DEV_LOOP_ROOT, the scripts, the role files and the README are named in the context.
hook_setup
out="$(run_hook '{"composer_mode":"agent"}')"
assert_contains "LINQX_DEV_LOOP_ROOT names this plugin" "$out" "LINQX_DEV_LOOP_ROOT=$PLUGIN_ROOT;"
assert_contains "scripts path is named" "$out" "scripts at $PLUGIN_ROOT/skills/linqx-dev-loop/scripts/"
assert_contains "scripts are run with bash <path>" "$out" "run them as: bash <path>"
assert_contains "role files are named" "$out" "roles/: builder.md, judge.md, diagnoser.md"
assert_contains "README is named" "$out" "$PLUGIN_ROOT/README.md"
for f in scripts/validate.sh scripts/pr-preflight.sh scripts/check-progress.sh roles/builder.md roles/judge.md roles/diagnoser.md; do assert_file_exists "named file exists: $f" "$SK/$f"; done
assert_file_exists "named README.md exists" "$PLUGIN_ROOT/README.md"
out="$(run_hook '{"composer_mode":"agent"}' CURSOR_PLUGIN_ROOT="$PLUGIN_ROOT")"
assert_contains "CURSOR_PLUGIN_ROOT is honoured" "$out" "LINQX_DEV_LOOP_ROOT=$PLUGIN_ROOT;"
out="$(run_hook '{"composer_mode":"agent"}' CURSOR_PLUGIN_ROOT="$HOOK_CWD/not-a-plugin")"
assert_contains "a bogus CURSOR_PLUGIN_ROOT falls back to the script's own location" "$out" "LINQX_DEV_LOOP_ROOT=$PLUGIN_ROOT;"
finish
