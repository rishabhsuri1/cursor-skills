#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
# Dual use (in-loop + standalone) and zero-duplication references by name.
S="$SK/SKILL.md"; R="$SK/roles/code-reviewer.md"
assert_file_contains "skill: in-loop mode" "$S" "In-loop mode"
assert_file_contains "skill: in-loop is linqx-dev-loop Post-Loop Gate A" "$S" "Post-Loop Gate A (P4B CODE REVIEW)"
assert_file_contains "skill: standalone local mode" "$S" "Standalone local mode"
assert_file_contains "role: in-loop mode value" "$R" "\`in-loop\`"
assert_file_contains "role: standalone mode value" "$R" "\`standalone\`"
assert_file_contains "role: reads diff.patch" "$R" "diff.patch"
assert_file_contains "role: HEAD input" "$R" "{{HEAD}}"
assert_file_contains "role: target env input" "$R" "{{TARGET_ENV}}"
assert_file_contains "role: prior report input" "$R" "{{PRIOR_REPORT}}"
assert_file_contains "role: fresh Code Reviewer" "$R" "never resume one"
assert_file_contains "rule: standalone trigger" "$PLUGIN_ROOT/rules/linqx-code-review.mdc" "standalone local mode"
for ref in linqx-dev-loop linqx-dev-self-check verification-before-completion; do
  assert_file_contains "references $ref by name" "$S" "$ref"
done
for d in "$REPO_ROOT"/team-custom/linqx-dev-loop/skills/linqx-dev-loop/roles/*.md; do
  b="$(basename "$d")"
  [ -e "$SK/roles/$b" ] && fail "does not copy $b" || ok "does not copy $b"
done
finish
