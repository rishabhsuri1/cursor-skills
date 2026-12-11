#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
# validate.sh: a diff with no recognised stack verifies nothing, so OVERALL is FAIL ("nothing was verified").
mk_java_repo
git checkout -q "$BASE"
echo doc > NOTES.txt && git add NOTES.txt && git commit -q -m docs
run_validate ""
assert_eq "no stack: exit 1" 1 "$RC"
assert_file_contains "says nothing was verified" "$REPORT" "nothing was verified"
assert_file_contains "OVERALL: FAIL" "$REPORT" "OVERALL: FAIL"
finish
