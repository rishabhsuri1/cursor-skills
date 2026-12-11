#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
# check-progress.sh rule 1: the header exists, with all six fields exactly once and not empty.
P="$(mk_tmp)"
good() { write_progress "$P" 1 RUNNING none; F="$P/.linqx/dev-loop/1/progress.md"; }
run_cp() { RC=0; OUT="$(bash "$CHECK_PROGRESS" "$F" 2>&1)" || RC=$?; }
good; run_cp
assert_eq "valid file: exit 0" 0 "$RC"
assert_contains "valid file: summary" "$OUT" "progress OK: state=RUNNING pass=2 passes=1"
for key in WORK_ITEM REPO BRANCH BASE_BRANCH BASE STARTED; do
  good; grep -v "^$key:" "$F" > "$F.n"; mv "$F.n" "$F"; run_cp
  assert_eq "missing $key: exit 1" 1 "$RC"
  assert_contains "missing $key: named" "$OUT" "$key"
done
good; echo "REPO: chat-ai" >> "$F"; run_cp
assert_eq "REPO twice: exit 1" 1 "$RC"
good; sed 's/^BASE: .*/BASE:   /' "$F" > "$F.n"; mv "$F.n" "$F"; run_cp
assert_eq "empty BASE: exit 1" 1 "$RC"
F="$P/nope.md"; run_cp
assert_eq "no progress.md at all: exit 1" 1 "$RC"
assert_contains "no file: says never rebuild" "$OUT" "never rebuild"
RC=0; bash "$CHECK_PROGRESS" >/dev/null 2>&1 || RC=$?
assert_eq "no argument: exit 2" 2 "$RC"
write_progress "$P" 2 PAUSED pr-confirm crlf; F="$P/.linqx/dev-loop/2/progress.md"; run_cp
assert_eq "CRLF file is valid" 0 "$RC"
finish
