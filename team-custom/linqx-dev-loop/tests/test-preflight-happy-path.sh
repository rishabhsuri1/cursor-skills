#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
# pr-preflight.sh: frac-pro-ops, everything passed: prints JSON from release_<env> to unified_<env>.
mk_pf_repo frac-pro-ops
run_pf frac-pro-ops --target-env qa
assert_eq "happy path exits 0" 0 "$RC"
assert_contains "ok: true" "$OUT" '"ok": true'
assert_contains "target is unified_qa" "$OUT" '"target": "unified_qa"'
assert_contains "source is release_qa" "$OUT" '"source": "release_qa"'
assert_contains "pushed: false" "$OUT" '"pushed": false'
assert_contains "lists the commit" "$OUT" "AB#164772 change"
assert_contains "lists the changed file" "$OUT" "change.txt"
finish
