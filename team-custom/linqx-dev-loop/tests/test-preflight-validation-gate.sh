#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
# pr-preflight.sh: refuses (exit 3) unless validation PASSED, in the progress file AND the report.
# A SKIPPED Sonar row in a passing report is fine.
mk_pf_repo frac-pro-ops
set_pf FAIL YES YES PASS
run_pf frac-pro-ops --target-env qa
assert_eq "progress validation FAIL: exit 3" 3 "$RC"
assert_contains "says the PASS line lacks validation: PASS" "$ERR" "validation: PASS"
set_pf PASS YES YES FAIL
run_pf frac-pro-ops --target-env qa
assert_eq "validation-report.md says FAIL: exit 3" 3 "$RC"
assert_contains "names the validation report" "$ERR" "validation did not end OVERALL: PASS"
assert_eq "no JSON is printed" "" "$OUT"
set_pf PASS YES YES PASS
assert_file_contains "fixture has a SKIPPED Sonar row" "$PF_LOOP/pass-1/validation-report.md" "| S1 | all touched | SKIPPED |"
run_pf frac-pro-ops --target-env qa
assert_eq "PASS with Sonar SKIPPED: exit 0" 0 "$RC"
finish
