#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
# validate.sh: a modified tracked file makes it refuse with exit 2.
mk_java_repo
echo more >> README.md
run_validate ""
assert_eq "modified tracked file: exit 2" 2 "$RC"
assert_file_contains "says dirty working tree" "$ERR" "dirty working tree"
git checkout -q -- README.md
run_validate ""
assert_eq "after reverting it: exit 0" 0 "$RC"
finish
