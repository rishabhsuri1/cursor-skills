#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
# validate.sh: bad usage exits 2 (not 1): missing arguments, unknown base, unknown option, not a git repo.
mk_java_repo
RC=0; bash "$VALIDATE" >/dev/null 2>&1 || RC=$?
assert_eq "no arguments: exit 2" 2 "$RC"
RC=0; bash "$VALIDATE" --base nonsense-ref --out "$OUTD" >/dev/null 2>&1 || RC=$?
assert_eq "unknown base: exit 2" 2 "$RC"
RC=0; bash "$VALIDATE" --bogus >/dev/null 2>&1 || RC=$?
assert_eq "unknown option: exit 2" 2 "$RC"
RC=0; ( cd "$(mk_tmp)" && bash "$VALIDATE" --base "$BASE" --out "$OUTD" >/dev/null 2>&1 ) || RC=$?
assert_eq "outside a git repo: exit 2" 2 "$RC"
finish
