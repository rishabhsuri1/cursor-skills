#!/usr/bin/env bash
# Tests for skills/linqx-dev-loop/scripts/validate.sh, using a throwaway git repo.
# The fixture is a Java project (pom.xml + a changed .java file) whose ./mvnw is a stub: validate.sh
# picks an executable mvnw up the tree, so no Maven is needed. The stub fails the typecheck
# (compile) or the tests (test) when STUB_FAIL says so, and records nothing else.
set -u
. "$(dirname "$0")/lib.sh"

REPO="$(mk_tmp)/repo"
OUTD="$(mk_tmp)/out"

git init -q "$REPO" || exit 1
cd "$REPO" || exit 1
git config user.email t@example.com; git config user.name t
git config commit.gpgsign false
echo base > README.md
git add README.md && git commit -q -m base
BASE="$(git rev-parse HEAD)"
cat > pom.xml <<'X'
<project/>
X
cat > mvnw <<'X'
#!/bin/sh
# stub: STUB_FAIL=compile|test makes that phase exit 1
case "$*" in
  *compile*) [ "${STUB_FAIL:-}" = compile ] && { echo "COMPILATION ERROR (stub)"; exit 1; } ;;
  *test*)    [ "${STUB_FAIL:-}" = test ] && { echo "Tests run: 1, Failures: 1 (stub)"; exit 1; } ;;
esac
echo "stub ok: $*"
exit 0
X
chmod +x mvnw
mkdir -p src && echo 'class Foo {}' > src/Foo.java
git add -A && git commit -q -m feature
HEAD_SHA="$(git rev-parse HEAD)"

run_validate() { # run_validate <stub fail mode: compile|test|empty> [extra args]; sets RC, REPORT
  local mode="$1"; shift
  rm -rf "$OUTD"
  RC=0
  STUB_FAIL="$mode" "$VALIDATE" --base "$BASE" --out "$OUTD" "$@" >"$OUTD.stdout" 2>"$OUTD.stderr" || RC=$?
  REPORT="$OUTD/validation-report.md"
}

echo "validate.sh"

# 1. clean tree, everything passes
run_validate ""
assert_eq "passing run exits 0" 0 "$RC"
assert_file_contains "passing run: OVERALL: PASS" "$REPORT" "OVERALL: PASS"
assert_file_contains "passing run: report records HEAD" "$REPORT" "HEAD: $HEAD_SHA"
assert_file_contains "passing run: J1 typecheck PASS" "$REPORT" "| 0 | PASS | stub ok: -q -B compile test-compile |"
assert_file_contains "passing run: J2 tests PASS" "$REPORT" "| J2[root] |"
assert_file_contains "passing run: Sonar parked shows SKIPPED" "$REPORT" "| S1 | all touched | SKIPPED |"

# 2. typecheck fails -> exit 1, FAIL, tests NOT_RUN
run_validate compile
assert_eq "typecheck failure exits 1" 1 "$RC"
assert_file_contains "typecheck failure: OVERALL: FAIL" "$REPORT" "OVERALL: FAIL"
assert_file_contains "typecheck failure: J1 is FAIL" "$REPORT" "| 1 | FAIL | COMPILATION ERROR (stub) |"
assert_file_contains "typecheck failure: tests are NOT_RUN" "$REPORT" "| NOT_RUN | typecheck failed |"
assert_file_contains "typecheck failure: excerpt kept" "$REPORT" "COMPILATION ERROR (stub)"

# 3. tests fail -> exit 1, FAIL
run_validate test
assert_eq "test failure exits 1" 1 "$RC"
assert_file_contains "test failure: OVERALL: FAIL" "$REPORT" "OVERALL: FAIL"
assert_file_contains "test failure: excerpt kept" "$REPORT" "Tests run: 1, Failures: 1 (stub)"

# 4. Sonar switched on while parked -> FAIL (not implemented), never a silent skip
LINQX_SONAR_ENABLED=1 run_validate ""
assert_eq "LINQX_SONAR_ENABLED=1 exits 1" 1 "$RC"
assert_file_contains "LINQX_SONAR_ENABLED=1: S1 FAIL not implemented" "$REPORT" "not implemented"

# 5. nothing recognised in the diff -> FAIL (nothing was verified)
git checkout -q "$BASE" 2>/dev/null
echo doc > NOTES.txt && git add NOTES.txt && git commit -q -m docs
rm -rf "$OUTD"; RC=0
"$VALIDATE" --base "$BASE" --out "$OUTD" >/dev/null 2>&1 || RC=$?
assert_eq "no recognised stack exits 1" 1 "$RC"
assert_file_contains "no recognised stack: says nothing was verified" "$OUTD/validation-report.md" "nothing was verified"
git checkout -q "$HEAD_SHA" 2>/dev/null

# 6. dirty tree (untracked file) -> exit 2, no report, nothing ran
echo junk > untracked.txt
rm -rf "$OUTD"; RC=0
"$VALIDATE" --base "$BASE" --out "$OUTD" >"$OUTD.stdout" 2>"$OUTD.stderr" || RC=$?
assert_eq "untracked file: refuses with exit 2" 2 "$RC"
assert_file_contains "untracked file: says dirty working tree" "$OUTD.stderr" "dirty working tree"
if [ ! -f "$OUTD/validation-report.md" ]; then ok "untracked file: no report written"; else fail "untracked file: no report written"; fi
rm -f untracked.txt

# 7. dirty tree (modified tracked file) -> exit 2
echo more >> README.md
rm -rf "$OUTD"; RC=0
"$VALIDATE" --base "$BASE" --out "$OUTD" >/dev/null 2>&1 || RC=$?
assert_eq "modified tracked file: refuses with exit 2" 2 "$RC"
git checkout -q -- README.md

# 8. .linqx/ is ignored by the dirty check
mkdir -p .linqx/dev-loop/1 && echo x > .linqx/dev-loop/1/progress.md
run_validate ""
assert_eq ".linqx/ untracked does not count as dirty" 0 "$RC"
rm -rf .linqx

# 8b. no `timeout` command on PATH (stock macOS): the run must still work. Regression test: bash < 4.4
#     (macOS 3.2) died with "tmo[@]: unbound variable" here; newer bash doesn't, so Linux passes either way.
NOTMO="$(mk_tmp)/bin"; mkdir -p "$NOTMO"
for t in bash sh env git python3 sed grep tr cut sort tail head mktemp dirname basename mv rm mkdir cat wc ls uname; do
  p="$(command -v "$t" 2>/dev/null || true)"; [ -n "$p" ] && ln -s "$p" "$NOTMO/$t"
done
rm -rf "$OUTD"; RC=0
STUB_FAIL="" PATH="$NOTMO" "$NOTMO/bash" "$VALIDATE" --base "$BASE" --out "$OUTD" >/dev/null 2>"$OUTD.stderr" || RC=$?
assert_eq "no timeout on PATH: run passes (exit 0)" 0 "$RC"
assert_file_contains "no timeout on PATH: OVERALL: PASS" "$OUTD/validation-report.md" "OVERALL: PASS"

# 9. bad usage -> exit 2
RC=0; "$VALIDATE" >/dev/null 2>&1 || RC=$?
assert_eq "missing --base/--out exits 2" 2 "$RC"
RC=0; "$VALIDATE" --base nonsense-ref --out "$OUTD" >/dev/null 2>&1 || RC=$?
assert_eq "unknown base exits 2" 2 "$RC"

cd / || true
finish
