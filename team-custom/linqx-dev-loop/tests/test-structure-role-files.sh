#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
# The role files (builder, judge, diagnoser) follow the Superpowers-style layout and keep their contracts.
for r in builder judge diagnoser; do
  f="$SK/roles/$r.md"
  assert_file_exists "roles/$r.md exists" "$f"
  for sec in Overview "When to Use" Process "Red Flags" Integration Example; do
    if grep -q "^## $sec\$" "$f"; then ok "$r.md has section: $sec"; else fail "$r.md has section: $sec"; fi
  done
  first="$(grep -v '^<!--' "$f" | head -n1)"
  case "$first" in ---*) fail "$r.md has no frontmatter (it must never auto-trigger)" ;; *) ok "$r.md has no frontmatter (it must never auto-trigger)" ;; esac
  for ph in '{{PASS}}' '{{WORK_ITEM}}' '{{LOOP_DIR}}'; do assert_file_contains "$r.md keeps $ph" "$f" "$ph"; done
  assert_file_contains "$r.md says it never dispatches sub-agents" "$f" "Don't dispatch sub-agents"
done
assert_file_contains "builder keeps {{VALIDATE_SH}}" "$SK/roles/builder.md" '{{VALIDATE_SH}}'
assert_file_contains "diagnoser keeps {{PRIOR_PASS_LINES}}" "$SK/roles/diagnoser.md" '{{PRIOR_PASS_LINES}}'
assert_file_contains "judge keeps {{HEAD}}" "$SK/roles/judge.md" '{{HEAD}}'
assert_file_contains "builder: four status codes" "$SK/roles/builder.md" "DONE|DONE_WITH_CONCERNS|BLOCKED|NEEDS_CONTEXT"
assert_file_contains "judge: verdict line" "$SK/roles/judge.md" "VERDICT: <YES|NO>"
assert_file_contains "diagnoser: diagnosis line" "$SK/roles/diagnoser.md" "DIAGNOSIS: <FIXABLE|NEEDS_HUMAN>"
assert_file_contains "judge forbids builder-report.md" "$SK/roles/judge.md" "don't read \`builder-report.md\`"
inputs="$(sed -n '/^## Your inputs/,/^## Process/p' "$SK/roles/judge.md" | grep -E '^[0-9]\.')"
assert_not_contains "judge's numbered inputs don't include builder-report" "$inputs" "builder-report"
assert_eq "judge has exactly four inputs (request, diff, validation report, approved design)" 4 "$(printf '%s\n' "$inputs" | grep -c .)"
assert_contains "judge's fourth input is the approved design via DESIGN_POINTERS" "$inputs" '{{DESIGN_POINTERS}}'
assert_file_contains "judge checks design compliance against docs/designs/<work-item>/approved.md" "$SK/roles/judge.md" 'docs/designs/<work-item>/approved.md'
assert_file_lacks "judge no longer checks the architecture graph (moved to Post-Loop Gate B)" "$SK/roles/judge.md" 'graph/'
assert_file_lacks "judge report has no Architecture graph section" "$SK/roles/judge.md" '## Architecture graph'
assert_file_contains "judge checks functionality, ACs and approved design only" "$SK/roles/judge.md" 'Not yours: code review and the architecture graph'
assert_file_contains "builder implements against docs/designs/<work-item>/approved.md" "$SK/roles/builder.md" 'docs/designs/<work-item>/approved.md'
assert_file_contains "builder updates graph directly (post-loop)" "$SK/roles/builder.md" 'graph/<module>.yaml'
assert_file_contains "builder does not update graph during inner coding passes" "$SK/roles/builder.md" 'Do **not** update `graph/` during the inner Dev Loop passes'
assert_file_contains "builder post-loop: fixes Code Review findings" "$SK/roles/builder.md" 'Post-loop: Code Review fixes'
assert_file_contains "builder post-loop: architecture graph once" "$SK/roles/builder.md" 'Post-loop: architecture graph (P4C, once)'
assert_file_contains "builder post-loop: same Builder resumed" "$SK/roles/builder.md" 'same Builder** from the inner Dev Loop, resumed'
assert_file_lacks "builder has no graph-patch.md gate" "$SK/roles/builder.md" 'graph-patch.md'
assert_file_contains "DESIGN_POINTERS row names docs/designs/<work-item>/approved.md" "$SK/references/placeholders.md" '| `{{DESIGN_POINTERS}}` | `docs/designs/<work-item>/approved.md` if present' 
if [ -d "$SK/templates" ]; then fail "old templates/ folder is gone"; else ok "old templates/ folder is gone"; fi
finish
