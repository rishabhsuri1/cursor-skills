#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
# session-start hook: Windows path handling, simulated with a fake cygpath (Git Bash has the real one):
# workspace roots are converted with cygpath -u, JSON-escaped backslashes (C:\\Users\\x) are unescaped
# first, and LINQX_DEV_LOOP_ROOT is printed with cygpath -m (C:/...). NOT tested on real Windows.
hook_setup
BIN="$(mk_tmp)"
cat > "$BIN/cygpath" <<'X'
#!/bin/sh
# fake cygpath: -u turns "W:<rest>" into "<rest>" (and \ into /); -m turns "<path>" into "M:<path>"
mode="$1"; p="$2"
case "$mode" in
  -u) printf '%s' "$p" | sed -e 's|^W:||' -e 's|\\|/|g' ;;
  -m) printf 'M:%s' "$p" ;;
esac
X
chmod +x "$BIN/cygpath"
WS="$(mk_tmp)"; write_progress "$WS" 999 PAUSED pr-confirm
out="$(run_hook "{\"composer_mode\":\"agent\",\"workspace_roots\":[\"W:$WS\"]}" PATH="$BIN:$PATH")"
assert_contains "drive-letter root converted with cygpath -u" "$out" "work item 999 (waiting on pr-confirm)"
assert_contains "LINQX_DEV_LOOP_ROOT printed with cygpath -m" "$out" "LINQX_DEV_LOOP_ROOT=M:$PLUGIN_ROOT;"
bs="$(printf '%s' "$WS" | sed 's|/|\\\\|g')"
out="$(run_hook "{\"composer_mode\":\"agent\",\"workspace_roots\":[\"W:$bs\"]}" PATH="$BIN:$PATH")"
assert_contains "JSON-escaped backslash root is unescaped and converted" "$out" "work item 999 (waiting on pr-confirm)"
out="$(run_hook '{"composer_mode":"agent"}' PATH="$BIN:$PATH" CURSOR_PROJECT_DIR="W:$WS")"
assert_contains "CURSOR_PROJECT_DIR with a drive letter" "$out" "work item 999"
out="$(run_hook '{"composer_mode":"agent"}' PATH="$BIN:$PATH" CURSOR_PLUGIN_ROOT="W:$PLUGIN_ROOT")"
assert_contains "CURSOR_PLUGIN_ROOT with a drive letter converts, then prints as -m" "$out" "LINQX_DEV_LOOP_ROOT=M:$PLUGIN_ROOT;"
assert_contains "output is a single JSON line even then" "$(printf '%s\n' "$out" | wc -l | tr -d ' ')" "1"
finish
