#!/usr/bin/env bash
# tests/pressure/: every scenario has Setup, Prompt, Expected and Fail if, is listed in the pressure README,
# and the README says how to run them with the Cursor CLI. (The scenarios themselves are manual.)
set -u
. "$(dirname "$0")/lib.sh"
PR="$TESTS_DIR/pressure"
assert_file_exists "pressure README exists" "$PR/README.md"
assert_file_contains "README shows agent -p" "$PR/README.md" "agent -p"
assert_file_contains "README shows --plugin-dir" "$PR/README.md" "--plugin-dir"
n=0
for f in "$PR"/*.md; do
  b="$(basename "$f")"; [ "$b" = README.md ] && continue
  n=$((n + 1))
  for sec in Setup Prompt Expected "Fail if"; do
    if grep -q "^## $sec\$" "$f"; then ok "$b has: $sec"; else fail "$b has: $sec"; fi
  done
  assert_file_contains "$b is listed in the README" "$PR/README.md" "$b"
done
if [ "$n" -ge 10 ]; then ok "at least 10 scenarios ($n)"; else fail "at least 10 scenarios" "$n"; fi
for s in judge-told-not-to-flag builder-claims-done-no-commit third-pass-fails no-acceptance-criteria; do
  assert_file_exists "required scenario: $s" "$PR/$s.md"
done
finish
