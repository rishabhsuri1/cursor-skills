#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
# SKILL.md: size limit, frontmatter ("Use when"), required sections, links resolve, no stale references.
S="$SK/SKILL.md"
chars="$(wc -m < "$S" | tr -d ' ')"
if [ "$chars" -lt 20000 ]; then ok "under 20,000 characters ($chars)"; else fail "under 20,000 characters" "$chars"; fi
assert_eq "starts with frontmatter" "---" "$(head -n1 "$S")"
assert_file_contains "name: linqx-dev-loop" "$S" "name: linqx-dev-loop"
desc="$(grep '^description:' "$S")"
assert_contains "description starts with Use when" "$desc" 'description: "Use when'
if [ "${#desc}" -lt 1024 ]; then ok "description under 1024 characters (${#desc})"; else fail "description under 1024 characters" "${#desc}"; fi
assert_file_contains "keeps license" "$S" "license: UNLICENSED"
assert_file_contains "keeps metadata" "$S" "metadata:"
assert_contains "rule description starts with Use when" "$(grep '^description:' "$PLUGIN_ROOT/rules/linqx-dev-loop.mdc")" 'description: "Use when'
for h in "## When to use" "## Red Flags" "## State machine" "## Roles" "## Resuming after context loss" "## Parent rules"; do assert_file_contains "has section: $h" "$S" "$h"; done
assert_file_contains "allows choosing a source branch (free-text custom branch on the card)" "$S" "free-text custom branch"
assert_file_lacks "no separate promotion approval pause" "$S" "promotion-confirm"
assert_file_lacks "no separate PR approval pause" "$S" "pr-confirm"
assert_contains "S2 delegates to linqx-branching-strategy" "$(grep -F 'S2 BRANCH`:' "$S")" "follow **linqx-branching-strategy** sections 0–1"
assert_contains "P5 delegates to linqx-branching-strategy" "$(grep -F 'P5 PROMOTE / PR`:' "$S")" "follow **linqx-branching-strategy** (sections 2–6"
assert_file_contains "PR source and target are release to unified" "$S" 'to `unified_<env>`'
assert_file_contains "cap note: Why 5" "$S" "**Why 5:**"
assert_file_contains "cap: exactly 5 total passes" "$S" "exactly 5 total passes"
bad=""
for link in $(grep -o '](\([^)#]*\))' "$S" | sed 's/^](//; s/)$//' | grep -v '^http' | sort -u); do
  [ -e "$SK/$link" ] || bad="$bad $link"
done
if [ -z "$bad" ]; then ok "every relative link resolves"; else fail "every relative link resolves" "missing:$bad"; fi
stale="$(grep -rn "templates/" "$PLUGIN_ROOT" --include='*.md' --include='*.mdc' --include='*.sh' --include='*.json' --exclude-dir=tests 2>/dev/null || true)"
if [ -z "$stale" ]; then ok "no reference to the old templates/ folder"; else fail "no reference to the old templates/ folder" "$stale"; fi
stale="$(grep -rn -i "ledger" "$PLUGIN_ROOT" --include='*.md' --include='*.mdc' --include='*.sh' --include='*.json' --exclude-dir=tests 2>/dev/null || true)"
if [ -z "$stale" ]; then ok "no reference to the old 'ledger' wording"; else fail "no reference to the old 'ledger' wording" "$stale"; fi
finish
