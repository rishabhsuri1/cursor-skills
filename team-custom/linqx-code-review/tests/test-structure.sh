#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
# Plugin structure: manifest, rule, skill, role, checklist, tests, push review gate hook (v1.1.0); no resolver, no scripts.
for f in .cursor-plugin/plugin.json README.md rules/linqx-code-review.mdc skills/linqx-code-review/SKILL.md skills/linqx-code-review/roles/code-reviewer.md skills/linqx-code-review/references/review-checklist.md tests/run-all.sh tests/lib.sh; do
  assert_file_exists "exists: $f" "$PLUGIN_ROOT/$f"
done
if command -v python3 >/dev/null 2>&1; then
  if python3 -c "import json,sys; d=json.load(open(sys.argv[1])); sys.exit(0 if d['name']=='linqx-code-review' and d['version']=='1.1.0' and d.get('hooks')=='./hooks/hooks.json' else 1)" "$PLUGIN_ROOT/.cursor-plugin/plugin.json"; then ok "plugin.json valid: name linqx-code-review, version 1.1.0, hooks ./hooks/hooks.json"; else fail "plugin.json valid: name linqx-code-review, version 1.1.0, hooks ./hooks/hooks.json"; fi
else ok "python3 not available: plugin.json check skipped"; fi
for h in hooks/hooks.json hooks/run-hook.cmd hooks/before-push-review-gate.sh; do assert_file_exists "exists: $h" "$PLUGIN_ROOT/$h"; done
[ ! -e "$SK/roles/resolver.md" ] && ok "no roles/resolver.md" || fail "no roles/resolver.md"
[ ! -e "$SK/scripts" ] && ok "no scripts/ folder (no controller loop or progress checker)" || fail "no scripts/ folder"
[ ! -e "$SK/references/config.example.json" ] && ok "no config.example.json" || fail "no config.example.json"
[ ! -e "$REPO_ROOT/team-custom/linqx-pr-review" ] && ok "temporary team-custom/linqx-pr-review/ removed" || fail "temporary team-custom/linqx-pr-review/ removed"
assert_file_contains "SKILL.md frontmatter name" "$SK/SKILL.md" "name: linqx-code-review"
assert_file_contains "SKILL.md version 1.1.0" "$SK/SKILL.md" "version: 1.1.0"
R="$SK/roles/code-reviewer.md"
for sec in Overview "When to Use" Process "Red Flags" Integration Example; do
  if grep -q "^## $sec\$" "$R"; then ok "code-reviewer.md has section: $sec"; else fail "code-reviewer.md has section: $sec"; fi
done
first="$(grep -v '^<!--' "$R" | head -n1)"
case "$first" in ---*) fail "code-reviewer.md has no frontmatter (it must never auto-trigger)" ;; *) ok "code-reviewer.md has no frontmatter (it must never auto-trigger)" ;; esac
for ph in '{{ROUND}}' '{{MAX_ROUNDS}}' '{{MODE}}' '{{BASE}}' '{{HEAD}}' '{{TARGET_ENV}}' '{{REVIEW_DIR}}' '{{PRIOR_REPORT}}'; do
  assert_file_contains "code-reviewer.md uses $ph" "$R" "$ph"
done
assert_file_contains "code-reviewer.md: fresh every round" "$R" "NEW read-only Code Reviewer sub-agent every round"
assert_file_contains "code-reviewer.md: read-only" "$R" "read-only and local-only"
# relative links resolve
bad=""
for src in "$PLUGIN_ROOT/README.md" "$SK/SKILL.md" "$R"; do
  for link in $(grep -o '](\([^)#]*\))' "$src" | sed 's/^](//; s/)$//' | grep -v '^http' | sort -u); do
    [ -e "$(dirname "$src")/$link" ] || bad="$bad $src->$link"
  done
done
[ -z "$bad" ] && ok "every relative link resolves" || fail "every relative link resolves" "missing:$bad"
finish
