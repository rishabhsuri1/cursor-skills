#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
# validate.sh T1 reverse-tree TDD proof: real RED-PROVEN pass, weak test fail, missing test fail,
# newly-added prod file, auto-exempt files, human-only refactor exemption, worktree cleanup, and docs.

# Helper: create a scratch repo with a Java Maven stub whose test behavior can be customized.
mk_tdd_repo() {
  local root; root="$(mk_tmp)"
  REPO="$root/repo"; OUTD="$root/out"
  git_quiet_init "$REPO"
  cd "$REPO" || exit 1
  echo '<project/>' > pom.xml
  cat > mvnw <<'X'
#!/bin/sh
dir="$(dirname "$0")"
case "$*" in
  *compile*) echo "stub compile ok"; exit 0 ;;
  *test*)
    if [ -f "$dir/src/CalcTest.java" ] && grep -q "EXPECT_FIXED" "$dir/src/CalcTest.java" 2>/dev/null; then
      if grep -q "FIXED_IMPL" "$dir/src/Calc.java" 2>/dev/null; then
        echo "CalcTest PASSED"; exit 0
      else
        echo "CalcTest FAILED: expected FIXED_IMPL"; exit 1
      fi
    fi
    if [ -f "$dir/src/NewFeatTest.java" ]; then
      if [ -f "$dir/src/NewFeat.java" ]; then
        echo "NewFeatTest PASSED"; exit 0
      else
        echo "NewFeatTest FAILED: NewFeat.java missing"; exit 1
      fi
    fi
    echo "stub tests ok"; exit 0
    ;;
esac
exit 0
X
  chmod +x mvnw
  mkdir -p src
  echo 'class Calc { /* OLD_IMPL */ }' > src/Calc.java
  echo 'class CalcTest {}' > src/CalcTest.java
  git add -A && git commit -q -m base
  BASE="$(git rev-parse HEAD)"
}

# --- Case 1: Prod logic + real test (fails on BASE, passes on HEAD) -> T1 PASS (RED-PROVEN) ---
mk_tdd_repo
echo 'class Calc { /* FIXED_IMPL */ }' > src/Calc.java
echo 'class CalcTest { /* EXPECT_FIXED */ }' > src/CalcTest.java
git add -A && git commit -q -m "fix calc with test"
run_validate ""
assert_eq "case 1 (real test): exit 0" 0 "$RC"
assert_file_contains "case 1: T1 PASS RED-PROVEN" "$REPORT" "| T1 | all touched | PASS | RED-PROVEN:"
assert_file_contains "case 1: OVERALL PASS" "$REPORT" "OVERALL: PASS"
wt_count="$(git worktree list --porcelain | grep -c "^worktree ")"
assert_eq "case 1: no leaked worktrees after PASS" "1" "$wt_count"

# --- Case 2: Prod logic + weak/tautological test (passes on both BASE and HEAD) -> T1 FAIL ---
mk_tdd_repo
echo 'class Calc { /* FIXED_IMPL */ }' > src/Calc.java
echo 'class CalcTest { /* tautology */ }' > src/CalcTest.java
git add -A && git commit -q -m "weak test"
run_validate ""
assert_eq "case 2 (weak test): exit 1" 1 "$RC"
assert_file_contains "case 2: T1 FAIL weak test" "$REPORT" "| T1 | all touched | FAIL | tests passed without production change"
assert_file_contains "case 2: OVERALL FAIL" "$REPORT" "OVERALL: FAIL"
wt_count="$(git worktree list --porcelain | grep -c "^worktree ")"
assert_eq "case 2: no leaked worktrees after FAIL" "1" "$wt_count"

# --- Case 3: Prod logic changed with NO test file changed -> T1 FAIL ---
mk_tdd_repo
echo 'class Calc { /* FIXED_IMPL */ }' > src/Calc.java
git add -A && git commit -q -m "prod only no test"
run_validate ""
assert_eq "case 3 (no test): exit 1" 1 "$RC"
assert_file_contains "case 3: T1 FAIL missing test" "$REPORT" "| T1 | all touched | FAIL | production logic changed without test changes |"
assert_file_contains "case 3: excerpt names src/Calc.java" "$REPORT" "src/Calc.java"
assert_file_contains "case 3: OVERALL FAIL" "$REPORT" "OVERALL: FAIL"

# --- Case 4: Newly-added production file (absent in BASE) + test using it -> T1 PASS (RED-PROVEN) ---
mk_tdd_repo
echo 'class NewFeat {}' > src/NewFeat.java
echo 'class NewFeatTest {}' > src/NewFeatTest.java
git add -A && git commit -q -m "add new feature and test"
run_validate ""
assert_eq "case 4 (new prod file): exit 0" 0 "$RC"
assert_file_contains "case 4: T1 PASS RED-PROVEN" "$REPORT" "| T1 | all touched | PASS | RED-PROVEN:"
assert_file_contains "case 4: OVERALL PASS" "$REPORT" "OVERALL: PASS"

# --- Case 5: Auto-exempt files only (.html, .scss, .yml, .md) -> T1 SKIPPED (exempt), OVERALL PASS ---
mk_tdd_repo
echo '<div>ok</div>' > template.html
echo '.btn { color: red; }' > style.scss
echo 'key: val' > config.yml
echo '# Notes' > NOTES.md
git add -A && git commit -q -m "exempt files only"
run_validate "" --stacks java
assert_eq "case 5 (exempt only): exit 0" 0 "$RC"
assert_file_contains "case 5: T1 SKIPPED exempt" "$REPORT" "| T1 | all touched | SKIPPED | exempt: no production logic files changed |"
assert_file_contains "case 5: OVERALL PASS" "$REPORT" "OVERALL: PASS"

# --- Case 6: Prod logic with no test + human TDD-EXEMPT: refactor -> T1 SKIPPED, OVERALL PASS ---
mk_tdd_repo
echo 'class Calc { /* REFACTORED */ }' > src/Calc.java
git add -A && git commit -q -m "pure refactor"
# First verify builder-report.md cannot self-exempt:
mkdir -p "$OUTD"
echo 'TDD-EXEMPT: refactor' > "$OUTD/builder-report.md"
RC=0; bash "$VALIDATE" --base "$BASE" --out "$OUTD" >/dev/null 2>"$OUTD.stderr" || RC=$?
assert_eq "case 6a (builder-report cannot self-exempt): exit 1" 1 "$RC"
assert_file_contains "case 6a: T1 still FAIL" "$OUTD/validation-report.md" "| T1 | all touched | FAIL | production logic changed without test changes |"
# Now record developer exemption in human-input.md:
echo 'Developer approved: TDD-EXEMPT: refactor' > "$OUTD/human-input.md"
RC=0; bash "$VALIDATE" --base "$BASE" --out "$OUTD" >/dev/null 2>"$OUTD.stderr" || RC=$?
assert_eq "case 6b (human refactor exemption): exit 0" 0 "$RC"
assert_file_contains "case 6b: T1 SKIPPED human refactor" "$OUTD/validation-report.md" "| T1 | all touched | SKIPPED | human refactor exemption (TDD-EXEMPT: refactor) |"
assert_file_contains "case 6b: OVERALL PASS" "$OUTD/validation-report.md" "OVERALL: PASS"

# --- Case 7: VALIDATE_TDD_RUNNER_CMD override hook works deterministically ---
mk_tdd_repo
echo 'class Calc { /* FIXED_IMPL */ }' > src/Calc.java
echo 'class CalcTest { /* custom runner test */ }' > src/CalcTest.java
git add -A && git commit -q -m "custom runner check"
VALIDATE_TDD_RUNNER_CMD='grep -q FIXED_IMPL src/Calc.java' run_validate ""
assert_eq "case 7 (VALIDATE_TDD_RUNNER_CMD fails on BASE -> RED-PROVEN): exit 0" 0 "$RC"
assert_file_contains "case 7: T1 PASS RED-PROVEN" "$REPORT" "| T1 | all touched | PASS | RED-PROVEN:"

# --- Case 8: Structural checks for TDD docs and zero SKILL.md bloat ---
chars="$(wc -m < "$SK/SKILL.md" | tr -d ' ')"
if [ "$chars" -lt 20000 ]; then ok "SKILL.md stays under 20,000 chars ($chars)"; else fail "SKILL.md stays under 20,000 chars" "$chars"; fi
assert_file_exists "references/tdd-evidence.md exists" "$SK/references/tdd-evidence.md"
assert_file_contains "tdd-evidence.md documents RED-PROVEN" "$SK/references/tdd-evidence.md" "RED-PROVEN"
assert_file_contains "tdd-evidence.md documents TDD-EXEMPT: refactor" "$SK/references/tdd-evidence.md" "TDD-EXEMPT: refactor"
assert_file_contains "builder.md has Risk-Tiered TDD" "$SK/roles/builder.md" "Risk-Tiered TDD"
assert_file_contains "builder.md has Tier A" "$SK/roles/builder.md" "**Tier A**"
assert_file_contains "builder.md has Tier B" "$SK/roles/builder.md" "**Tier B**"
assert_file_contains "builder.md has Tier C" "$SK/roles/builder.md" "**Tier C**"
assert_file_contains "builder.md references test-driven-development" "$SK/roles/builder.md" "test-driven-development"
assert_file_contains "diagnoser.md covers validation:T1 triage" "$SK/roles/diagnoser.md" "validation:T1"
assert_file_contains "diagnoser.md references TDD-EXEMPT: refactor" "$SK/roles/diagnoser.md" "TDD-EXEMPT: refactor"
WORKFLOW_SK="$PLUGIN_ROOT/../linqx-dev-workflow/skills/linqx-dev-workflow/SKILL.md"
SELFCHECK_SK="$PLUGIN_ROOT/../linqx-dev-self-check/skills/linqx-dev-self-check/SKILL.md"
assert_file_contains "linqx-dev-workflow references test-driven-development" "$WORKFLOW_SK" "test-driven-development"
assert_file_contains "linqx-dev-self-check references test-driven-development" "$SELFCHECK_SK" "test-driven-development"
finish
