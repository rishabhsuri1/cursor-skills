#!/usr/bin/env bash
# Shared helpers for the linqx-design-doc tests. Source this; don't run it.
PLUGIN_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REPO_ROOT="$(cd "$PLUGIN_ROOT/../.." && pwd)"
SK="$PLUGIN_ROOT/skills/linqx-design-doc"
CHECK="$SK/scripts/check-design.sh"
FIX="$PLUGIN_ROOT/tests/fixtures"
T_PASS=0 T_FAIL=0
T_NAME="$(basename "$0" .sh)"
ok()   { T_PASS=$((T_PASS + 1)); printf '  ok   %s\n' "$1"; }
fail() { T_FAIL=$((T_FAIL + 1)); printf '  FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '       %s\n' "$2"; }
assert_file_exists() { if [ -f "$2" ]; then ok "$1"; else fail "$1" "no such file: $2"; fi; }
assert_file_contains() { if grep -qF -- "$3" "$2" 2>/dev/null; then ok "$1"; else fail "$1" "$2 lacks: $3"; fi; }
assert_file_lacks() { if grep -qiF -- "$3" "$2" 2>/dev/null; then fail "$1" "$2 contains: $3"; else ok "$1"; fi; }
finish() { printf '%s: %s passed, %s failed\n' "$T_NAME" "$T_PASS" "$T_FAIL"; [ "$T_FAIL" -eq 0 ]; exit $?; }
