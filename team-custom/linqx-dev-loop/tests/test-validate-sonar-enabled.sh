#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
# validate.sh: LINQX_SONAR_ENABLED=1 while Sonar is parked fails ("not implemented"), never a silent skip.
mk_java_repo
LINQX_SONAR_ENABLED=1 run_validate ""
assert_eq "exit 1" 1 "$RC"
assert_file_contains "S1 FAIL: not implemented" "$REPORT" "not implemented"
assert_file_contains "OVERALL: FAIL" "$REPORT" "OVERALL: FAIL"
assert_file_contains "stderr says so" "$ERR" "not implemented"
for v in true yes on; do
  LINQX_SONAR_ENABLED=$v run_validate ""
  assert_eq "LINQX_SONAR_ENABLED=$v also fails" 1 "$RC"
done
LINQX_SONAR_ENABLED=0 run_validate ""
assert_eq "LINQX_SONAR_ENABLED=0 is off: exit 0" 0 "$RC"
finish
