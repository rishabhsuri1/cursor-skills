#!/usr/bin/env bash
# Structure checks: role files have the Superpowers-style sections and no skill frontmatter, SKILL.md
# stays under 20,000 characters and links only to files that exist, the Judge's inputs stay clean.
set -u
. "$(dirname "$0")/lib.sh"

SK="$PLUGIN_ROOT/skills/linqx-dev-loop"
echo "structure"

for r in builder judge diagnoser; do
  f="$SK/roles/$r.md"
  if [ ! -f "$f" ]; then fail "roles/$r.md exists"; continue; fi
  for sec in Overview "When to Use" Process "Red Flags" Integration Example; do
    if grep -q "^## $sec\$" "$f"; then ok "$r.md has section: $sec"; else fail "$r.md has section: $sec"; fi
  done
  # a skill would start with --- frontmatter; a role file must never auto-trigger
  first="$(grep -v '^<!--' "$f" | head -n1)"
  case "$first" in ---*) fail "$r.md has no frontmatter" ;; *) ok "$r.md has no frontmatter" ;; esac
  for ph in '{{PASS}}' '{{WORK_ITEM}}' '{{LOOP_DIR}}'; do
    assert_file_contains "$r.md keeps placeholder $ph" "$f" "$ph"
  done
done
assert_file_contains "builder.md keeps {{VALIDATE_SH}}" "$SK/roles/builder.md" '{{VALIDATE_SH}}'
assert_file_contains "diagnoser.md keeps {{PRIOR_PASS_LINES}}" "$SK/roles/diagnoser.md" '{{PRIOR_PASS_LINES}}'
assert_file_contains "judge.md keeps {{HEAD}}" "$SK/roles/judge.md" '{{HEAD}}'
assert_file_contains "builder.md has the four status codes" "$SK/roles/builder.md" "DONE|DONE_WITH_CONCERNS|BLOCKED|NEEDS_CONTEXT"
assert_file_contains "judge.md has the verdict line" "$SK/roles/judge.md" "VERDICT: <YES|NO>"
assert_file_contains "diagnoser.md has the diagnosis line" "$SK/roles/diagnoser.md" "DIAGNOSIS: <FIXABLE|NEEDS_HUMAN>"

# the Judge is never given the Builder's report: its input list names three files and forbids that one
assert_file_contains "judge.md forbids builder-report.md" "$SK/roles/judge.md" "don't read \`builder-report.md\`"
inputs="$(sed -n '/^## Your inputs/,/^## Process/p' "$SK/roles/judge.md")"
assert_not_contains "judge inputs list does not include builder-report.md as an input" "$(printf '%s' "$inputs" | grep -E '^[0-9]\.')" "builder-report"

# SKILL.md: size, links, frontmatter
chars="$(wc -m < "$SK/SKILL.md" | tr -d ' ')"
if [ "$chars" -lt 20000 ]; then ok "SKILL.md is under 20,000 characters ($chars)"; else fail "SKILL.md is under 20,000 characters" "$chars"; fi
assert_eq "SKILL.md starts with frontmatter" "---" "$(head -n1 "$SK/SKILL.md")"
assert_file_contains "SKILL.md has a Red Flags section" "$SK/SKILL.md" "## Red Flags"
assert_file_contains "SKILL.md explains why the cap is 3" "$SK/SKILL.md" "**Why 3:**"
bad=""
for link in $(grep -o '](\([^)#]*\))' "$SK/SKILL.md" | sed 's/^](//; s/)$//' | grep -v '^http' | sort -u); do
  [ -e "$SK/$link" ] || bad="$bad $link"
done
if [ -z "$bad" ]; then ok "every relative link in SKILL.md resolves"; else fail "every relative link in SKILL.md resolves" "missing:$bad"; fi

# no stale references to the old templates/ folder
stale="$(grep -rn "templates/" "$PLUGIN_ROOT" --include='*.md' --include='*.mdc' --include='*.sh' --include='*.json' --exclude-dir=tests 2>/dev/null || true)"
if [ -z "$stale" ]; then ok "no reference to the old templates/ folder"; else fail "no reference to the old templates/ folder" "$stale"; fi
if [ ! -d "$SK/templates" ]; then ok "templates/ folder is gone"; else fail "templates/ folder is gone"; fi

# README lists every role file, script and reference
for f in roles/builder.md roles/judge.md roles/diagnoser.md scripts/validate.sh scripts/pr-preflight.sh references/progress-file.md references/pr-step.md references/local-sonar.md; do
  assert_file_contains "README.md lists $f" "$PLUGIN_ROOT/README.md" "skills/linqx-dev-loop/$f"
done
finish
