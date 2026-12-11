#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
# validate.sh: a failing typecheck gives exit 1, OVERALL: FAIL, keeps the excerpt, and marks the tests NOT_RUN.
mk_java_repo
run_validate compile
assert_eq "typecheck failure: exit 1" 1 "$RC"
assert_file_contains "OVERALL: FAIL" "$REPORT" "OVERALL: FAIL"
assert_file_contains "J1 row is FAIL with the summary" "$REPORT" "| 1 | FAIL | COMPILATION ERROR (stub) |"
assert_file_contains "tests are NOT_RUN (fails fast)" "$REPORT" "| NOT_RUN | typecheck failed |"
assert_file_contains "failing output excerpt kept" "$REPORT" "COMPILATION ERROR (stub)"
finish
