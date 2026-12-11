#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
# pr-preflight.sh: frac-pro-ops, everything passed: prints JSON with a release_<env> target, pushes nothing.
mk_pf_repo frac-pro-ops
run_pf frac-pro-ops --target-env qa
assert_eq "happy path exits 0" 0 "$RC"
assert_contains "ok: true" "$OUT" '"ok": true'
assert_contains "target is release_qa" "$OUT" '"target": "release_qa"'
assert_contains "source is the work branch" "$OUT" '"source": "164772-fix-sync"'
assert_contains "pushed: false" "$OUT" '"pushed": false'
assert_contains "lists the commit" "$OUT" "AB#164772 change"
assert_contains "lists the changed file" "$OUT" "change.txt"
finish
