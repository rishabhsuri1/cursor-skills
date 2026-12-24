#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
# check-progress.sh: review-cap stop reason, post-loop stage/round fields, REVIEW/GRAPH lines not counted as passes.
P="$(mk_tmp)"; write_progress "$P" 1 RUNNING none; F="$P/.linqx/dev-loop/1/progress.md"
run_cp() { RC=0; OUT="$(bash "$CHECK_PROGRESS" "$F" 2>&1)" || RC=$?; }
add() { printf '%s\n' "$1" >> "$F"; run_cp; }
add "STATE: STOPPED | pass: 2 | reason: review-cap"
assert_eq "STOPPED reason review-cap: valid" 0 "$RC"
assert_contains "review-cap reports STOPPED" "$OUT" "state=STOPPED"
add "STATE: STOPPED | pass: 2 | reason: reviewcap"
assert_eq "unknown reason still invalid" 1 "$RC"
add "STATE: RUNNING | pass: 2 | stage: code-review | round: 2"
assert_eq "RUNNING with stage and round: valid" 0 "$RC"
add "STATE: RUNNING | pass: 2 | stage: arch-graph"
assert_eq "RUNNING with stage arch-graph: valid" 0 "$RC"
add "REVIEW 1: c3d4e5f | verdict: ACTIONABLE_FINDINGS | high: 1 | medium: 1 | low: 2 | note: x"
add "REVIEW 2: d4e5f6a | verdict: CLEAN | high: 0 | medium: 0 | low: 1 | note: low advisory"
add "GRAPH: updated | note: graph/billing.yaml"
assert_eq "REVIEW/GRAPH lines: valid" 0 "$RC"
assert_contains "REVIEW/GRAPH lines not counted as passes" "$OUT" "passes=1"
printf '%s\r\n' "STATE: STOPPED | pass: 2 | reason: review-cap" >> "$F"; run_cp
assert_eq "CRLF review-cap: valid" 0 "$RC"
finish
