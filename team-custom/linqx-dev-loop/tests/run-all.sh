#!/usr/bin/env bash
# Runs every tests/test-*.sh (one behaviour per file), then bash -n on all scripts and shellcheck if installed.
# Prints PASS or FAIL per test file with its check count, the output of any failing file, and a summary.
# Exit 0 only if everything passes.   Usage: bash tests/run-all.sh [-v]   (-v shows every check)
# Needs bash, git, python3 (or python), mktemp. Optional: shellcheck.
set -u
cd "$(dirname "$0")" || exit 1
verbose=0; [ "${1:-}" = "-v" ] && verbose=1
files=0 files_failed=0 checks=0 checks_failed=0
failed_list=""
for t in test-*.sh; do
  files=$((files + 1))
  out="$(bash "$t" 2>&1)"; rc=$?
  last="$(printf '%s\n' "$out" | tail -n 1)"
  p="$(printf '%s' "$last" | sed -n 's/^.*: \([0-9][0-9]*\) passed, \([0-9][0-9]*\) failed$/\1/p')"
  f="$(printf '%s' "$last" | sed -n 's/^.*: \([0-9][0-9]*\) passed, \([0-9][0-9]*\) failed$/\2/p')"
  [ -n "$p" ] || { p=0; f=1; }
  checks=$((checks + p + f)); checks_failed=$((checks_failed + f))
  if [ "$rc" -eq 0 ] && [ "$f" -eq 0 ]; then
    printf 'PASS  %-46s %3s checks\n' "${t%.sh}" "$p"
    [ "$verbose" -eq 1 ] && printf '%s\n' "$out" | sed 's/^/      /'
  else
    files_failed=$((files_failed + 1)); failed_list="$failed_list $t"
    printf 'FAIL  %-46s %3s passed, %s failed (exit %s)\n' "${t%.sh}" "$p" "$f" "$rc"
    printf '%s\n' "$out" | sed 's/^/      /'
  fi
done
echo "== syntax (bash -n)"
syn_fail=0
for f in test-*.sh lib.sh classify-request.sh run-all.sh ../hooks/session-start.sh ../hooks/run-hook.cmd ../skills/linqx-dev-loop/scripts/*.sh; do
  if bash -n "$f" 2>/dev/null; then :; else echo "  FAIL $f"; syn_fail=$((syn_fail + 1)); fi
done
[ "$syn_fail" -eq 0 ] && echo "  ok   all scripts parse"
sc_fail=0
if command -v shellcheck >/dev/null 2>&1; then
  echo "== shellcheck"
  # SC1090/SC1091: sourced lib.sh; SC2154: set by lib.sh.
  if shellcheck -x -S warning -e SC1090,SC1091,SC2154 test-*.sh lib.sh classify-request.sh run-all.sh ../hooks/session-start.sh ../skills/linqx-dev-loop/scripts/*.sh; then echo "  ok   shellcheck"; else echo "  FAIL shellcheck"; sc_fail=1; fi
else
  echo "== shellcheck: not installed, skipped"
fi
echo "== summary"
echo "  test files: $files, passed: $((files - files_failed)), failed: $files_failed"
echo "  checks:     $checks, passed: $((checks - checks_failed)), failed: $checks_failed"
[ -n "$failed_list" ] && echo "  failed files:$failed_list"
if [ "$files_failed" -eq 0 ] && [ "$syn_fail" -eq 0 ] && [ "$sc_fail" -eq 0 ]; then echo "ALL TESTS PASSED"; exit 0; fi
echo "SOME TESTS FAILED"; exit 1
