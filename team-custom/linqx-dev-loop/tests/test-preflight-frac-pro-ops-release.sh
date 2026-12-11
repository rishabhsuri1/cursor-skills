#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
# pr-preflight.sh: frac-pro-ops targets release_<env>; production has no release branch; no env asks the developer.
mk_pf_repo frac-pro-ops
for e in qa uat preprod; do
  run_pf frac-pro-ops --target-env "$e"
  assert_eq "--target-env $e: exit 0" 0 "$RC"
  assert_contains "target is release_$e" "$OUT" "\"target\": \"release_$e\""
done
run_pf frac-pro-ops --target-env production
assert_eq "production: exit 0, but no target" 0 "$RC"
assert_contains "production has no release branch" "$OUT" '"target": null'
run_pf frac-pro-ops
assert_contains "no target env: ask the developer" "$OUT" "no target environment given"
run_pf frac-pro-ops --target-env staging
assert_eq "bad --target-env: exit 2" 2 "$RC"
finish
