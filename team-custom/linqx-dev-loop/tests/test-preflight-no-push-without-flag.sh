#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
# pr-preflight.sh: nothing is pushed without --push; with --push the release source is pushed (never forced).
mk_pf_repo frac-pro-ops
BARE="$(mk_tmp)/origin.git"; git init -q --bare "$BARE"; git remote add origin "$BARE"
run_pf frac-pro-ops --target-env qa
assert_eq "no --push: exit 0" 0 "$RC"
assert_eq "origin has no branches" "" "$(git ls-remote --heads "$BARE")"
run_pf frac-pro-ops --target-env qa --push
assert_eq "--push: exit 0" 0 "$RC"
assert_contains "pushed: true" "$OUT" '"pushed": true'
assert_contains "the release branch is on origin" "$(git ls-remote --heads "$BARE")" "refs/heads/release_qa"
assert_file_lacks "the script never uses --force" "$PREFLIGHT" "--force"
finish
