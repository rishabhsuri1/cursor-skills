#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
# validate.sh: check IDs are qualified with the project: J1[root] at the repo root, J1[services/inv] for a service.
mk_java_repo
mkdir -p services/inv && echo '<project/>' > services/inv/pom.xml && echo 'class Bar {}' > services/inv/Bar.java
git add -A && git commit -q -m service
run_validate ""
assert_eq "two projects: exit 0" 0 "$RC"
assert_file_contains "root project: J1[root]" "$REPORT" "| J1[root] |"
assert_file_contains "service project: J1[services/inv]" "$REPORT" "| J1[services/inv] |"
assert_file_contains "service tests: J2[services/inv]" "$REPORT" "| J2[services/inv] |"
finish
