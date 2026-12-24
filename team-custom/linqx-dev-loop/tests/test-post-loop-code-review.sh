#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
# Post-loop gates: P4B Code Review (linqx-code-review, max 3 rounds, High/Medium block, Low advisory, same Builder fixes)
# and P4C Architecture Graph (once), both outside the inner Dev Loop, before P5.
S="$SK/SKILL.md"; PL="$SK/references/post-loop.md"; PF="$SK/references/progress-file.md"
assert_file_exists "references/post-loop.md exists" "$PL"
assert_file_contains "SKILL links post-loop.md" "$S" "references/post-loop.md"
assert_file_contains "SKILL: inner loop heading" "$S" "**Inner Dev Loop: each pass (N = 1..5)**"
assert_file_contains "SKILL: passing inner pass goes to P4B" "$S" 'P4B (post-loop Code Review)'
assert_file_contains "SKILL: P4B step" "$S" 'P4B CODE REVIEW'
assert_file_contains "SKILL: P4C step" "$S" 'P4C ARCH GRAPH'
assert_file_contains "SKILL: four sub-agents incl. Code Reviewer" "$S" "exactly four sub-agents"
assert_file_lacks "SKILL: no 'exactly three sub-agents'" "$S" "exactly three sub-agents"
assert_file_contains "SKILL: Code Reviewer fresh each round" "$S" "Code Reviewer starts fresh every round"
assert_file_contains "SKILL: review-cap stop reason" "$S" 'review-cap'
order="$(grep -E '^[0-9]+\. `(P4 JUDGE|P4B CODE REVIEW|P4C ARCH GRAPH|P5 PROMOTE / PR)' "$S" | sed -E 's/^[0-9]+\. `([^ ]+).*/\1/' | tr '\n' ' ')"
assert_eq "order: P4 JUDGE, P4B, P4C, P5" "P4 P4B P4C P5 " "$order"
for f in "$S" "$PL"; do
  assert_file_contains "$(basename "$f"): High and Medium both block" "$f" "High and Medium both block"
  assert_file_contains "$(basename "$f"): Low is advisory" "$f" "Low is advisory"
  assert_file_contains "$(basename "$f"): same Builder resumed" "$f" "exact same Builder"
  assert_file_contains "$(basename "$f"): never builder-report.md to Code Reviewer" "$f" '`builder-report.md`'
done
assert_file_contains "post-loop: fresh read-only Code Reviewer" "$PL" "fresh read-only Code Reviewer"
assert_file_contains "post-loop: model auto" "$PL" 'model `auto`'
assert_file_contains "post-loop: linqx-code-review role" "$PL" "linqx-code-review"
assert_file_contains "post-loop: prior round report on round 2+" "$PL" 'review-(R-1)/code-review-report.md'
assert_file_contains "post-loop: max 3 rounds" "$PL" "at most 3 rounds"
assert_file_contains "post-loop: round 3 still High/Medium -> review-cap" "$PL" 'ACTIONABLE_FINDINGS` on round 3'
assert_file_contains "post-loop: review-cap" "$PL" 'STOP review-cap'
assert_file_contains "post-loop: agent restarted fallback" "$PL" 'agent restarted'
assert_file_contains "post-loop: NO_CHANGE/BLOCKED never CLEAN" "$PL" 'never `CLEAN`'
assert_file_contains "post-loop: P4C once" "$PL" "Post-Loop Gate B, once"
assert_file_contains "post-loop: P4C only if graph/ exists" "$PL" "doesn't exist in the repo"
assert_file_contains "post-loop: P4C zero secrets" "$PL" 'zero secrets in `graph/`'
assert_file_contains "post-loop: P4C _modules.yaml" "$PL" 'graph/_modules.yaml'
assert_file_contains "post-loop: P4C graph validator" "$PL" "graph validator"
assert_file_contains "progress: REVIEW line" "$PF" 'REVIEW <R>:'
assert_file_contains "progress: GRAPH line" "$PF" 'GRAPH: <updated|skipped>'
assert_file_contains "progress: review-cap reason" "$PF" 'review-cap'
assert_file_contains "progress: stage field" "$PF" 'stage: <code-review|arch-graph>'
assert_file_contains "README: P4B" "$PLUGIN_ROOT/README.md" "P4B CODE REVIEW"
assert_file_contains "README: P4C" "$PLUGIN_ROOT/README.md" "P4C ARCH GRAPH"
assert_file_exists "linqx-code-review role exists" "$PLUGIN_ROOT/../linqx-code-review/skills/linqx-code-review/roles/code-reviewer.md"
finish
