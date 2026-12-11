#!/usr/bin/env bash
# Runs every tests/test-*.sh and the syntax checks. Exit 0 only if everything passes.
# Needs bash, git, python3 (validate.sh needs it) and mktemp. Optional: shellcheck (used if installed).
set -u
cd "$(dirname "$0")" || exit 1
rc=0
for t in test-*.sh; do
  echo "== $t"
  bash "$t" || rc=1
done
echo "== syntax (bash -n)"
for f in test-*.sh lib.sh run-all.sh ../hooks/session-start.sh ../hooks/run-hook.cmd ../skills/linqx-dev-loop/scripts/*.sh; do
  if bash -n "$f"; then echo "  ok   $f"; else echo "  FAIL $f"; rc=1; fi
done
if command -v shellcheck >/dev/null 2>&1; then
  echo "== shellcheck"
  # SC1090/SC1091: sourced lib.sh; SC2154: set by lib.sh.
  if shellcheck -x -S warning -e SC1090,SC1091,SC2154 test-*.sh lib.sh run-all.sh ../hooks/session-start.sh ../skills/linqx-dev-loop/scripts/*.sh; then echo "  ok   shellcheck"; else echo "  FAIL shellcheck"; rc=1; fi
else
  echo "== shellcheck: not installed, skipped"
fi
if [ "$rc" -eq 0 ]; then echo "ALL TESTS PASSED"; else echo "SOME TESTS FAILED"; fi
exit "$rc"
