#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
# pr-preflight.sh: chat-ai requires --base-branch and PRs back into it (no release_* flow).
mk_pf_repo chat-ai
run_pf chat-ai
assert_eq "chat-ai without --base-branch: exit 2" 2 "$RC"
assert_contains "asks for --base-branch" "$ERR" "--base-branch"
run_pf chat-ai --base-branch xena-qa
assert_eq "chat-ai with --base-branch: exit 0" 0 "$RC"
assert_contains "target is the base branch" "$OUT" '"target": "xena-qa"'
assert_not_contains "no release_* target" "$OUT" '"target": "release_'
finish
