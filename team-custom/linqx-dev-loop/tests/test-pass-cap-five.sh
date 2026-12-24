#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
# linqx-dev-loop pass cap is 5 across SKILL.md, roles, references, README, plugin.json, pressure tests, and check-progress.sh.
assert_file_contains "SKILL.md: exactly 5 total passes" "$SK/SKILL.md" "exactly 5 total passes"
assert_file_contains "SKILL.md: Why 5" "$SK/SKILL.md" "**Why 5:**"
assert_file_contains "SKILL.md: P0 heading covers passes 1..5" "$SK/SKILL.md" "**Inner Dev Loop: each pass (N = 1..5)**"
assert_file_contains "SKILL.md: P0 stops at cap when N > 5" "$SK/SKILL.md" "If N > 5 → \`STOP cap\`"
assert_file_contains "placeholders: PASS placeholder is 1-5" "$SK/references/placeholders.md" "from the progress file (1–5)"
assert_file_lacks "SKILL.md: no leftover N > 3" "$SK/SKILL.md" "N > 3"
assert_file_lacks "SKILL.md: no leftover passes 1, 2, 3" "$SK/SKILL.md" "N = 1, 2, 3"
assert_file_lacks "SKILL.md: no leftover (1–3)" "$SK/SKILL.md" "(1–3)"
assert_file_contains "README.md: P0 stops at cap when N > 5" "$PLUGIN_ROOT/README.md" "N > 5 means stop at the cap"
assert_file_lacks "README.md: no leftover N > 3" "$PLUGIN_ROOT/README.md" "N > 3"
assert_file_contains "SKILL.md: N = 5 stops at cap" "$SK/SKILL.md" "N = 5"
assert_file_contains "placeholders: PASSES_LEFT is 5 - PASS" "$SK/references/placeholders.md" "5 - PASS"
assert_file_contains "builder.md: pass {{PASS}} of 5" "$SK/roles/builder.md" "pass {{PASS}} of 5"
assert_file_contains "diagnoser.md: after pass {{PASS}} of 5" "$SK/roles/diagnoser.md" "after pass {{PASS}} of 5"
assert_file_contains "diagnoser.md: never after pass 5" "$SK/roles/diagnoser.md" "Never after pass 5"
assert_file_contains "judge.md: pass {{PASS}} of 5" "$SK/roles/judge.md" "pass {{PASS}} of 5"
assert_file_contains "progress-file.md: cap is 5 total passes" "$SK/references/progress-file.md" "Why the cap is 5 total passes"
assert_file_contains "README.md: capped at 5 passes" "$PLUGIN_ROOT/README.md" "capped at 5 passes"
assert_file_contains "plugin.json: 5-pass cap" "$PLUGIN_ROOT/.cursor-plugin/plugin.json" "5-pass cap"
assert_file_exists "pressure scenario fifth-pass-fails.md exists" "$TESTS_DIR/pressure/fifth-pass-fails.md"
assert_file_contains "fifth-pass-fails.md stops at pass 5" "$TESTS_DIR/pressure/fifth-pass-fails.md" "STATE: STOPPED | pass: 5 | reason: cap"

# check-progress.sh accepts a 5-pass cap exhaustion progress file
tmp="$(mk_tmp)/progress.md"
cat > "$tmp" <<'EOF'
WORK_ITEM: 164772
REPO: frac-pro-ops
BRANCH: feature/164772-test
BASE_BRANCH: release_25.03
BASE: abc1234
STARTED: 2026-12-22T10:00:00Z
STATE: RUNNING | pass: 1
PASS 1: builder=DONE | validation=FAIL | judge=NO | diagnosis=FIXABLE
STATE: RUNNING | pass: 2
PASS 2: builder=DONE | validation=FAIL | judge=NO | diagnosis=FIXABLE
STATE: RUNNING | pass: 3
PASS 3: builder=DONE | validation=FAIL | judge=NO | diagnosis=FIXABLE
STATE: RUNNING | pass: 4
PASS 4: builder=DONE | validation=FAIL | judge=NO | diagnosis=FIXABLE
STATE: RUNNING | pass: 5
PASS 5: builder=DONE | validation=FAIL | judge=NO | diagnosis=n/a
STATE: STOPPED | pass: 5 | reason: cap
EOF
out="$(bash "$CHECK_PROGRESS" "$tmp" 2>&1)"; rc=$?
assert_eq "check-progress.sh accepts 5-pass cap stop" 0 "$rc"
assert_contains "reports state=STOPPED pass=5 passes=5" "$out" "state=STOPPED pass=5 passes=5"
finish
