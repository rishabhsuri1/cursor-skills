#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
# pr-preflight.sh: frac-pro-ops creates PRs from release_<env> into unified_<env>.
mk_pf_repo frac-pro-ops
for e in qa uat preprod; do
  run_pf frac-pro-ops --target-env "$e"
  assert_eq "--target-env $e: exit 0" 0 "$RC"
  assert_contains "source is release_$e" "$OUT" "\"source\": \"release_$e\""
  assert_contains "target is unified_$e" "$OUT" "\"target\": \"unified_$e\""
done
run_pf frac-pro-ops --target-env production
assert_eq "production: exit 0, but no target" 0 "$RC"
assert_contains "production has no release branch" "$OUT" '"target": null'
run_pf frac-pro-ops
assert_contains "no target env: ask the developer" "$OUT" "no target environment given"
run_pf frac-pro-ops --target-env staging
assert_eq "bad --target-env: exit 2" 2 "$RC"
run_pf frac-pro-ops --target-env qa --source "$PF_WORK"
assert_eq "feature branch cannot be used as the release PR source" 2 "$RC"
assert_contains "requires matching release source" "$ERR" "source must be release_qa"
finish
