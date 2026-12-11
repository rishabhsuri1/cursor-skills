#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
# pr-preflight.sh: needs a valid progress.md with a finished PASS line, and refuses a STOPPED loop.
mk_pf_repo frac-pro-ops
rm "$PF_LOOP/progress.md"
run_pf frac-pro-ops --target-env qa
assert_eq "no progress.md: exit 3" 3 "$RC"
set_pf PASS YES YES PASS
sed -i.bak '/^PASS 1:/d' "$PF_LOOP/progress.md"; rm -f "$PF_LOOP/progress.md.bak"
run_pf frac-pro-ops --target-env qa
assert_eq "no PASS line: exit 3" 3 "$RC"
assert_contains "says no finished PASS line" "$ERR" "no finished PASS line"
set_pf PASS YES YES PASS
sed -i.bak '/^WORK_ITEM:/d' "$PF_LOOP/progress.md"; rm -f "$PF_LOOP/progress.md.bak"
run_pf frac-pro-ops --target-env qa
assert_eq "broken header: exit 3" 3 "$RC"
assert_contains "names the header field" "$ERR" "WORK_ITEM"
set_pf PASS YES YES PASS
printf 'STATE: STOPPED | pass: 3 | reason: cap\n' >> "$PF_LOOP/progress.md"
run_pf frac-pro-ops --target-env qa
assert_eq "STOPPED loop: exit 3" 3 "$RC"
assert_contains "says STOPPED" "$ERR" "STOPPED"
finish
