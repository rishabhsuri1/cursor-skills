#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
# validate.sh: failing tests give exit 1 and OVERALL: FAIL, with the excerpt.
mk_java_repo
run_validate test
assert_eq "test failure: exit 1" 1 "$RC"
assert_file_contains "OVERALL: FAIL" "$REPORT" "OVERALL: FAIL"
assert_file_contains "J1 typecheck still PASS" "$REPORT" "| 0 | PASS | stub ok: -q -B compile test-compile |"
assert_file_contains "J2 row is FAIL" "$REPORT" "| 1 | FAIL | Tests run: 1, Failures: 1 (stub) |"
assert_file_contains "failing output excerpt kept" "$REPORT" "Tests run: 1, Failures: 1 (stub)"
finish
