#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
# The example in references/progress-file.md is itself valid, and so is each prefix of it that ends on a STATE line.
EXF="$(mk_tmp)/progress.md"
sed -n '/^## 6\. Example/,$p' "$SK/references/progress-file.md" | sed -n '/^```$/,/^```$/p' | sed '1d;$d' | sed -n '1,/STATE: PASSED/p' > "$EXF"
assert_file_contains "example extracted" "$EXF" "WORK_ITEM: 164772"
RC=0; OUT="$(bash "$CHECK_PROGRESS" "$EXF" 2>&1)" || RC=$?
assert_eq "complete example is valid" 0 "$RC"
assert_contains "ends PASSED with 2 finished passes" "$OUT" "state=PASSED pass=2 passes=2"
n=0
while IFS= read -r ln; do
  n=$((n + 1))
  case "$ln" in STATE:*) ;; *) continue ;; esac
  head -n "$n" "$EXF" > "$EXF.cut"
  RC=0; bash "$CHECK_PROGRESS" "$EXF.cut" >/dev/null 2>&1 || RC=$?
  assert_eq "prefix ending at line $n ($ln) is valid" 0 "$RC"
done < "$EXF"
finish
