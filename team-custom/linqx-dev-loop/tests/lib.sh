#!/usr/bin/env bash
# Tiny test helpers for the linqx-dev-loop plugin tests. Source this; don't run it.
# bash 3.2 and BSD tool compatible. Every test makes its temp dirs with mk_tmp and cleans up on exit.

PLUGIN_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck disable=SC2034  # used by the test scripts that source this file
VALIDATE="$PLUGIN_ROOT/skills/linqx-dev-loop/scripts/validate.sh"
# shellcheck disable=SC2034
HOOK="$PLUGIN_ROOT/hooks/session-start.sh"
# shellcheck disable=SC2034
WRAPPER="$PLUGIN_ROOT/hooks/run-hook.cmd"

T_PASS=0 T_FAIL=0
T_TMPS=""

mk_tmp() { # mk_tmp: prints a new temp dir (registered for cleanup)
  local d
  d="$(mktemp -d "${TMPDIR:-/tmp}/linqx-test.XXXXXX")" || exit 1
  d="$(cd "$d" && pwd -P)"
  T_TMPS="$T_TMPS
$d"
  printf '%s' "$d"
}
cleanup_tmps() {
  local d
  while IFS= read -r d; do
    [ -n "$d" ] && [ -d "$d" ] && rm -rf "$d"
  done <<EOT
$T_TMPS
EOT
}
trap cleanup_tmps EXIT

ok()   { T_PASS=$((T_PASS + 1)); printf '  ok   %s\n' "$1"; }
fail() { T_FAIL=$((T_FAIL + 1)); printf '  FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '       %s\n' "$2"; }

assert_eq() { # <name> <expected> <actual>
  if [ "$2" = "$3" ]; then ok "$1"; else fail "$1" "expected '$2', got '$3'"; fi
}
assert_contains() { # <name> <haystack> <needle>
  case "$2" in *"$3"*) ok "$1" ;; *) fail "$1" "missing: $3" ;; esac
}
assert_not_contains() { # <name> <haystack> <needle>
  case "$2" in *"$3"*) fail "$1" "unexpected: $3" ;; *) ok "$1" ;; esac
}
assert_file_contains() { # <name> <file> <needle>
  if grep -qF -- "$3" "$2" 2>/dev/null; then ok "$1"; else fail "$1" "$2 lacks: $3"; fi
}

finish() { # print the totals and exit non-zero if anything failed
  printf '%s: %s passed, %s failed\n' "$(basename "$0")" "$T_PASS" "$T_FAIL"
  [ "$T_FAIL" -eq 0 ]
  exit $?
}
