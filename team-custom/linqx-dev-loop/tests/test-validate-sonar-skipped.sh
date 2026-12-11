#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
# validate.sh: Sonar is parked: S1 shows SKIPPED and does NOT fail OVERALL.
mk_java_repo
run_validate ""
assert_eq "exit 0 with Sonar skipped" 0 "$RC"
assert_file_contains "S1 row is SKIPPED (parked)" "$REPORT" "| S1 | all touched | SKIPPED | parked: awaiting Sonar token/setup |"
assert_file_contains "OVERALL: PASS" "$REPORT" "OVERALL: PASS"
finish
