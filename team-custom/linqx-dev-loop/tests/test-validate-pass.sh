#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
# validate.sh: a clean tree where typecheck and tests pass gives exit 0, OVERALL: PASS and records HEAD.
mk_java_repo
run_validate ""
assert_eq "clean passing run exits 0" 0 "$RC"
assert_file_contains "OVERALL: PASS" "$REPORT" "OVERALL: PASS"
assert_file_contains "report records HEAD" "$REPORT" "HEAD: $HEAD_SHA"
assert_file_contains "report records BASE" "$REPORT" "BASE: $BASE"
assert_file_contains "typecheck row PASS (J1)" "$REPORT" "| 0 | PASS | stub ok: -q -B compile test-compile |"
assert_file_contains "test row present (J2)" "$REPORT" "| J2[root] |"
assert_file_contains "stack detected: java" "$REPORT" "STACKS: java"
finish
