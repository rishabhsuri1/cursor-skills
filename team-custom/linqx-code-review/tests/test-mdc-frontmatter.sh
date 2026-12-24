#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
# rules/linqx-code-review.mdc: valid frontmatter, Apply Intelligently (alwaysApply: false), points to the skill.
M="$PLUGIN_ROOT/rules/linqx-code-review.mdc"
assert_file_exists "rule exists" "$M"
assert_eq "starts with ---" "---" "$(sed -n 1p "$M")"
assert_eq "frontmatter closed on line 4" "---" "$(sed -n 4p "$M")"
assert_file_contains "description starts with Use when" "$M" 'description: "Use when'
assert_eq "alwaysApply: false (Apply Intelligently)" 1 "$(grep -c '^alwaysApply: false$' "$M")"
assert_eq "no globs (not auto-attached)" 0 "$(grep -c '^globs:' "$M")"
assert_file_contains "points to the skill" "$M" "skills/linqx-code-review/SKILL.md"
assert_file_contains "standalone local review trigger" "$M" "local code review"
[ ! -e "$PLUGIN_ROOT/rules/linqx-pr-review.mdc" ] && ok "no leftover linqx-pr-review.mdc" || fail "no leftover linqx-pr-review.mdc"
finish
