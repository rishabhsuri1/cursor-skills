#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
# pr-preflight.sh: refuses (exit 3, no JSON) unless the Judge said YES, in the progress file AND the report.
mk_pf_repo frac-pro-ops
set_pf PASS NO NO PASS
run_pf frac-pro-ops --target-env qa
assert_eq "progress judge NO: exit 3" 3 "$RC"
assert_contains "says the PASS line lacks judge: YES" "$ERR" "judge: YES"
assert_eq "no JSON is printed" "" "$OUT"
set_pf PASS YES NO PASS
run_pf frac-pro-ops --target-env qa
assert_eq "judge-report.md says NO (progress says YES): exit 3" 3 "$RC"
assert_contains "names the Judge verdict" "$ERR" "Judge verdict is not YES"
set_pf PASS YES YES PASS
run_pf frac-pro-ops --target-env qa
assert_eq "judge YES everywhere: exit 0" 0 "$RC"
finish
