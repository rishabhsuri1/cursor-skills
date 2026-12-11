#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
# pr-preflight.sh: a failed gate must not push, even with --push.
mk_pf_repo frac-pro-ops
BARE="$(mk_tmp)/origin.git"; git init -q --bare "$BARE"; git remote add origin "$BARE"
set_pf PASS NO NO PASS
run_pf frac-pro-ops --target-env qa --push
assert_eq "judge NO with --push: exit 3" 3 "$RC"
assert_eq "nothing was pushed" "" "$(git ls-remote --heads "$BARE")"
set_pf FAIL YES YES FAIL
run_pf frac-pro-ops --target-env qa --push
assert_eq "validation FAIL with --push: exit 3" 3 "$RC"
assert_eq "still nothing pushed" "" "$(git ls-remote --heads "$BARE")"
finish
