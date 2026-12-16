#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
# check-progress.sh rule 2: the LAST STATE line must be a valid state with its required field.
P="$(mk_tmp)"; write_progress "$P" 1 RUNNING none; F="$P/.linqx/dev-loop/1/progress.md"
run_cp() { RC=0; OUT="$(bash "$CHECK_PROGRESS" "$F" 2>&1)" || RC=$?; }
add() { printf '%s\n' "$1" >> "$F"; run_cp; }
add "STATE: PAUSED | pass: 2 | waiting_on: pr-confirm | question: raise it?"
assert_eq "PAUSED with waiting_on: valid" 0 "$RC"
assert_contains "reports the state" "$OUT" "state=PAUSED"
for role in builder diagnoser criteria branch promotion-confirm; do
  add "STATE: PAUSED | pass: 2 | waiting_on: $role | question: q"; assert_eq "PAUSED waiting_on $role: valid" 0 "$RC"
done
add "STATE: PAUSED | pass: 2"
assert_eq "PAUSED without waiting_on: invalid" 1 "$RC"
add "STATE: PAUSED | pass: 2 | waiting_on: nobody | question: q"
assert_eq "PAUSED with an unknown role: invalid" 1 "$RC"
add "STATE: STOPPED | pass: 3 | reason: cap"
assert_eq "STOPPED reason cap: valid" 0 "$RC"
add "STATE: STOPPED | pass: 3"
assert_eq "STOPPED without reason: invalid" 1 "$RC"
add "STATE: STOPPED | pass: 3 | reason: tired"
assert_eq "STOPPED with an unknown reason: invalid" 1 "$RC"
add "STATE: PASSED | pass: 2 | pr: declined by developer"
assert_eq "PASSED with pr: valid" 0 "$RC"
add "STATE: PASSED | pass: 2"
assert_eq "PASSED without pr: invalid" 1 "$RC"
add "STATE: DONE | pass: 2"
assert_eq "unknown state: invalid" 1 "$RC"
add "STATE: RUNNING"
assert_eq "no pass number: invalid" 1 "$RC"
add "STATE: RUNNING | pass: x"
assert_eq "non-numeric pass: invalid" 1 "$RC"
add "STATE: RUNNING | pass: 2"
assert_eq "valid last line after invalid ones: valid again (only the last counts)" 0 "$RC"
grep -v '^STATE:' "$F" > "$F.n"; mv "$F.n" "$F"; run_cp
assert_eq "no STATE line at all: invalid" 1 "$RC"
finish
