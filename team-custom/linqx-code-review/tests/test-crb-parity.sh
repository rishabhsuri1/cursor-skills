#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
# 100% parity with Code Review Bot's review brain (review_pr.py + PR-Review-Guide.md), checked against the sources when present.
C="$SK/references/review-checklist.md"
R="$SK/roles/code-reviewer.md"
S="$SK/SKILL.md"
BT='`'

# Diff: changed + lines only, whitespace ignored.
assert_file_contains "in-loop diff is git diff -w BASE..HEAD" "$C" 'git diff -w <BASE>..HEAD'
assert_file_contains "role: review only + lines" "$R" "lines the change adds or modifies"
assert_file_contains "standalone includes staged changes" "$C" 'git diff -w --cached'
assert_file_contains "standalone includes the working tree" "$S" 'BASE to the working tree'
assert_file_contains "standalone includes untracked files" "$S" '--no-index'

# 42 excluded-file patterns, verbatim and in Code Review Bot's order.
EXPECTED_EXCL='*.lock **/package-lock.json package-lock.json **/yarn.lock **/pnpm-lock.yaml **/poetry.lock **/Pipfile.lock **/go.sum **/vendor/** **/node_modules/** **/__snapshots__/** *.snap *.min.js *.min.css *.map **/dist/** **/build/** **/generated/** *.generated.* *_pb2.py *_pb2_grpc.py *.pb.go **/migrations/*.Designer.cs *.designer.cs *.png *.jpg *.jpeg *.gif *.ico *.pdf *.zip *.gz *.jar *.dll *.exe *.woff *.woff2 *.ttf *.parquet *.pkl *.bin *.svg'
line="$(grep -F 'Git pathspecs (42' "$C" | head -n1)"
got="$(printf '%s' "$line" | grep -o "$BT[^$BT]*$BT" | tr -d "$BT" | tr '\n' ' ' | sed 's/ $//')"
assert_eq "checklist lists exactly the 42 excluded patterns in order" "$EXPECTED_EXCL" "$got"
assert_eq "42 patterns counted" 42 "$(printf '%s\n' $got | grep -c .)"
lo_src=""; ri_src=""
if [ -f "$CRB_PY" ]; then
  src="$(awk '/^EXCLUDES = /{f=1} f{print} f && /svg"\)\]$/{exit}' "$CRB_PY" | grep -o '"[^"]*"' | tr -d '"' | grep -v '^:(exclude)$' | tr '\n' ' ' | sed 's/ $//')"
  assert_eq "excluded patterns identical to review_pr.py EXCLUDES" "$src" "$got"
  lo_src="$(sed -n '/^LOW_RISK = /,/re.I)/p' "$CRB_PY" | grep -o 'r"[^"]*"' | sed 's/^r"//; s/"$//' | tr -d '\n')"
  ri_src="$(sed -n '/^RISKY = /,/re.I)/p' "$CRB_PY" | grep -o 'r"[^"]*"' | sed 's/^r"//; s/"$//' | tr -d '\n')"
else
  ok "review_pr.py not present: source comparison skipped"
fi
lo_doc="$(sed -n '/^Low-risk pattern/,/^A file is low-risk/p' "$C" | grep -v '^```' | grep -v '^Low-risk pattern' | grep -v '^A file is low-risk' | grep -v '^$' | tr -d '\n')"
ri_doc="$(sed -n '/^Risky pattern/,/^So a one-line/p' "$C" | sed -n '/^```$/,/^```$/p' | grep -v '^```' | tr -d '\n')"
assert_eq "low-risk regex present" 1 "$(printf '%s' "$lo_doc" | grep -c 'docs?')"
assert_eq "risky regex present" 1 "$(printf '%s' "$ri_doc" | grep -c 'auth|security')"
[ -z "$lo_src" ] || assert_eq "low-risk regex identical to review_pr.py" "$lo_src" "$lo_doc"
[ -z "$ri_src" ] || assert_eq "risky regex identical to review_pr.py" "$ri_src" "$ri_doc"
assert_file_contains "low-risk: risky-path override" "$C" "risky-path override"
assert_file_contains "low-risk: summary only, no line comments" "$C" "no line comments"

# Categories and impact areas.
for cat in bug security correctness lean promotion; do assert_file_contains "category $cat" "$C" "$BT$cat$BT"; done
assert_file_contains "impact areas listed separately" "$C" "Impact areas are listed separately"
assert_file_contains "role lists categories" "$R" "bug$BT, ${BT}security$BT, ${BT}correctness$BT, ${BT}lean$BT or ${BT}promotion"

# Severity rubric and gating.
for s in '| **High** |' '| **Medium** |' '| **Low** |'; do assert_file_contains "rubric row $s" "$C" "$s"; done
assert_file_contains "High and Medium both block" "$C" "High and Medium both block"
assert_file_contains "Low stays advisory" "$C" "Low stays advisory"
assert_file_contains "blocking verdict ACTIONABLE_FINDINGS / FAIL" "$C" "→ $BT""ACTIONABLE_FINDINGS$BT (reported as $BT""FAIL$BT by the gate)"
assert_file_contains "CLEAN may carry advisory Low notes" "$R" "Low findings may exist; they are advisory"
assert_file_contains "skill: Low never blocks" "$S" "Low never blocks"
assert_file_contains "no style nits" "$C" "Skip style nits"
assert_file_contains "every finding cites file:line" "$C" "$BT<file>:<line>$BT"

# The 17 common issues, verbatim from PR-Review-Guide.md.
issues="$(sed -n '/^## 6\. The 17 common issues/,/^## 7\./p' "$C" | grep -E '^[0-9]+\. \*\*')"
assert_eq "checklist has 17 common issues" 17 "$(printf '%s\n' "$issues" | grep -c .)"
if [ -f "$CRB_GUIDE" ]; then
  g="$(sed -n '/^## 7\. Most common issues/,/^## 8\./p' "$CRB_GUIDE" | grep -E '^[0-9]+\. \*\*')"
  if [ "$g" = "$issues" ]; then ok "17 common issues verbatim from PR-Review-Guide.md"; else fail "17 common issues verbatim from PR-Review-Guide.md" "$(diff <(printf '%s\n' "$g") <(printf '%s\n' "$issues") | head -5)"; fi
else ok "PR-Review-Guide.md not present: verbatim comparison skipped"; fi

# Prior-round verification.
assert_file_contains "prior round: receives prior code-review-report.md" "$C" "prior round's ${BT}code-review-report.md$BT"
assert_file_contains "prior round: never builder-report.md" "$C" "never ${BT}builder-report.md$BT"
assert_file_contains "prior round: verified against code at HEAD" "$C" "directly against the actual code at ${BT}HEAD$BT"
assert_file_contains "prior round: never take claims at face value" "$C" "Never take any claim at face value"
assert_file_contains "role: prior-round section" "$R" "Verify prior-round findings (round 2+)"
assert_file_contains "role: not given builder-report.md" "$R" "not** given ${BT}builder-report.md$BT"

# Blocked / empty is not clean.
assert_file_contains "blocked/empty rule heading" "$C" "Blocked or empty is not clean"
assert_file_contains "NO_CHANGE never CLEAN" "$C" "**$BT""NO_CHANGE$BT**, never $BT""CLEAN$BT"
assert_file_contains "BLOCKED never CLEAN" "$C" "**$BT""BLOCKED$BT**, never $BT""CLEAN$BT"
assert_file_contains "skill: blocked or empty never CLEAN" "$S" "Blocked or empty is never $BT""CLEAN$BT"
assert_file_contains "role verdicts include NO_CHANGE and BLOCKED" "$R" 'VERDICT: CLEAN | ACTIONABLE_FINDINGS | NO_CHANGE | BLOCKED'
finish
