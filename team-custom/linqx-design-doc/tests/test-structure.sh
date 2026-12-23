#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
for f in .cursor-plugin/plugin.json README.md rules/linqx-design-doc.mdc skills/linqx-design-doc/SKILL.md skills/linqx-design-doc/references/template.md skills/linqx-design-doc/references/output-files.md skills/linqx-design-doc/scripts/check-design.sh tests/run-all.sh; do
  assert_file_exists "exists: $f" "$PLUGIN_ROOT/$f"
done
P="$PLUGIN_ROOT/.cursor-plugin/plugin.json"
if python3 -m json.tool "$P" >/dev/null 2>&1; then ok "plugin.json is valid JSON"; else fail "plugin.json is valid JSON"; fi
for kv in '"name": "linqx-design-doc"' '"version": "0.1.0"' '"license": "UNLICENSED"'; do assert_file_contains "plugin.json has $kv" "$P" "$kv"; done
[ -x "$CHECK" ] && ok "check-design.sh is executable" || fail "check-design.sh is executable"

R="$PLUGIN_ROOT/rules/linqx-design-doc.mdc"
if [ "$(head -n1 "$R")" = "---" ]; then ok "rule starts with frontmatter"; else fail "rule starts with frontmatter"; fi
assert_file_contains "rule has description" "$R" "description:"
assert_file_contains "rule is not always applied" "$R" "alwaysApply: false"
assert_file_lacks "rule is not alwaysApply true" "$R" "alwaysApply: true"
assert_file_contains "rule points to the skill" "$R" "skills/linqx-design-doc/SKILL.md"

S="$SK/SKILL.md"
chars="$(wc -m < "$S" | tr -d ' ')"
if [ "$chars" -lt 20000 ]; then ok "SKILL.md under 20,000 characters ($chars)"; else fail "SKILL.md under 20,000 characters" "$chars"; fi
if [ "$(head -n1 "$S")" = "---" ]; then ok "skill starts with frontmatter"; else fail "skill starts with frontmatter"; fi
assert_file_contains "skill name" "$S" "name: linqx-design-doc"
case "$(grep '^description:' "$S")" in 'description: "Use when'*) ok "skill description starts with Use when" ;; *) fail "skill description starts with Use when" ;; esac
for h in "### 1. ADO intake" "### 2. Pin branch and commit" "### 3. Read-only architecture graph lookup" "### 4. Optional C4 diagram" "### 5. Write the draft" "### 6. Revisions" "### 7. Human sign-off gate"; do
  assert_file_contains "skill has $h" "$S" "$h"
done
bad=""
for link in $(grep -o '](\([^)#]*\))' "$S" | sed 's/^](//; s/)$//' | grep -v '^http' | sort -u); do
  [ -e "$SK/$link" ] || bad="$bad $link"
done
[ -z "$bad" ] && ok "every relative link in SKILL.md resolves" || fail "every relative link in SKILL.md resolves" "missing:$bad"
finish
