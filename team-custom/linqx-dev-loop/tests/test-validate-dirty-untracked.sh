#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
# validate.sh: an untracked file makes it refuse with exit 2 (no check ran, not a quality FAIL), and write no report.
mk_java_repo
echo junk > untracked.txt
run_validate ""
assert_eq "untracked file: exit 2" 2 "$RC"
assert_file_contains "says dirty working tree" "$ERR" "dirty working tree"
assert_file_contains "names the file" "$ERR" "untracked.txt"
if [ -f "$REPORT" ]; then fail "no report is written"; else ok "no report is written"; fi
finish
