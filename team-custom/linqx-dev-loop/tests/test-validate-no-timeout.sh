#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
# validate.sh: runs when there is no `timeout` command (stock macOS). Regression: bash < 4.4 (macOS 3.2)
# died with "tmo[@]: unbound variable"; newer bash doesn't, so on Linux this passes either way.
mk_java_repo
NOTMO="$(mk_tmp)/bin"; mkdir -p "$NOTMO"
for t in bash sh env git python3 python sed grep tr cut sort tail head mktemp dirname basename mv rm mkdir cat wc ls uname; do
  p="$(command -v "$t" 2>/dev/null || true)"; [ -n "$p" ] && ln -s "$p" "$NOTMO/$t"
done
rm -rf "$OUTD"; RC=0
STUB_FAIL="" PATH="$NOTMO" "$NOTMO/bash" "$VALIDATE" --base "$BASE" --out "$OUTD" >/dev/null 2>"$OUTD.stderr" || RC=$?
assert_eq "no timeout on PATH: exit 0" 0 "$RC"
assert_file_contains "OVERALL: PASS" "$OUTD/validation-report.md" "OVERALL: PASS"
finish
