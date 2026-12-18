#!/usr/bin/env bash
set -u
cd "$(dirname "$0")" || exit 1
failed=0
for t in test-*.sh; do
  if bash "$t"; then :; else failed=$((failed + 1)); fi
done
echo "== syntax"
if bash -n ../hooks/session-start.sh ../hooks/run-hook.cmd ../skills/linqx-pr-review/scripts/*.sh; then
  echo "all shell files parse"
else
  failed=$((failed + 1))
fi
[ "$failed" -eq 0 ] || { echo "$failed checks failed"; exit 1; }
echo "ALL TESTS PASSED"
