#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
# validate.sh: .linqx/ (the loop folder) and the --out folder do not count as a dirty tree.
mk_java_repo
mkdir -p .linqx/dev-loop/1 && echo x > .linqx/dev-loop/1/progress.md
run_validate ""
assert_eq ".linqx/ untracked: exit 0" 0 "$RC"
rm -rf .linqx
RC=0; bash "$VALIDATE" --base "$BASE" --out "$REPO/pass-1-out" >/dev/null 2>&1 || RC=$?
assert_eq "--out folder inside the repo: exit 0" 0 "$RC"
finish
