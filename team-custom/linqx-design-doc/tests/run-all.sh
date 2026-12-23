#!/usr/bin/env bash
# Runs every tests/test-*.sh, then bash -n on all scripts and shellcheck if installed.
set -u
cd "$(dirname "$0")" || exit 1
files=0 files_failed=0 checks=0 checks_failed=0
for t in test-*.sh; do
  files=$((files + 1))
  out="$(bash "$t" 2>&1)"; rc=$?
  last="$(printf '%s\n' "$out" | tail -n 1)"
  p="$(printf '%s' "$last" | sed -n 's/^.*: \([0-9][0-9]*\) passed, \([0-9][0-9]*\) failed$/\1/p')"
  f="$(printf '%s' "$last" | sed -n 's/^.*: \([0-9][0-9]*\) passed, \([0-9][0-9]*\) failed$/\2/p')"
  [ -n "$p" ] || { p=0; f=1; }
  checks=$((checks + p + f)); checks_failed=$((checks_failed + f))
  if [ "$rc" -eq 0 ] && [ "$f" -eq 0 ]; then printf 'PASS  %-40s %3s checks\n' "${t%.sh}" "$p"
  else files_failed=$((files_failed + 1)); printf 'FAIL  %-40s %3s passed, %s failed (exit %s)\n' "${t%.sh}" "$p" "$f" "$rc"; printf '%s\n' "$out" | sed 's/^/      /'; fi
done
echo "== syntax (bash -n)"
syn_fail=0
for f in test-*.sh lib.sh run-all.sh ../skills/linqx-design-doc/scripts/*.sh; do
  bash -n "$f" 2>/dev/null || { echo "  FAIL $f"; syn_fail=$((syn_fail + 1)); }
done
[ "$syn_fail" -eq 0 ] && echo "  ok   all scripts parse"
sc_fail=0
if command -v shellcheck >/dev/null 2>&1; then
  echo "== shellcheck"
  shellcheck -S warning -e SC1090,SC1091 test-*.sh lib.sh run-all.sh ../skills/linqx-design-doc/scripts/*.sh && echo "  ok   shellcheck" || sc_fail=1
else echo "== shellcheck: not installed, skipped"; fi
echo "== summary"
echo "  test files: $files, passed: $((files - files_failed)), failed: $files_failed"
echo "  checks:     $checks, passed: $((checks - checks_failed)), failed: $checks_failed"
if [ "$files_failed" -eq 0 ] && [ "$syn_fail" -eq 0 ] && [ "$sc_fail" -eq 0 ]; then echo "ALL TESTS PASSED"; exit 0; fi
echo "SOME TESTS FAILED"; exit 1
