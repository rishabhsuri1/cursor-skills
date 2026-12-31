#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"

for f in \
  ".cursor-plugin/plugin.json" \
  "README.md" \
  "rules/linqx-design-doc.mdc" \
  "skills/linqx-design-doc/SKILL.md" \
  "skills/linqx-design-doc/roles/design-builder.md" \
  "skills/linqx-design-doc/roles/design-judge.md" \
  "skills/linqx-design-doc/roles/design-diagnoser.md" \
  "skills/linqx-design-doc/references/template.md" \
  "skills/linqx-design-doc/references/output-files.md" \
  "skills/linqx-design-doc/references/packs/ui-change.md" \
  "skills/linqx-design-doc/references/packs/backend-service.md" \
  "skills/linqx-design-doc/references/packs/cross-repo-integration.md" \
  "skills/linqx-design-doc/references/packs/ai-prompt-mcp.md" \
  "skills/linqx-design-doc/scripts/check-design.sh" \
  "skills/linqx-design-doc/scripts/publish-design.sh"; do
  [ -f "$PLUGIN_ROOT/$f" ] && ok "exists: $f" || fail "exists: $f"
done

[ -x "$CHECK" ] && ok "check-design.sh is executable" || fail "check-design.sh is executable"
[ -x "$SK/scripts/publish-design.sh" ] && ok "publish-design.sh is executable" || fail "publish-design.sh is executable"

python3 -c '
import json, sys
d = json.load(open(sys.argv[1]))
assert d["name"] == "linqx-design-doc", d["name"]
assert d["version"] == "0.3.0", d["version"]
' "$PLUGIN_ROOT/.cursor-plugin/plugin.json" && ok "plugin.json valid & version 0.3.0" || fail "plugin.json valid & version 0.3.0"

R="$PLUGIN_ROOT/rules/linqx-design-doc.mdc"
assert_file_contains "rule has alwaysApply: false" "$R" "alwaysApply: false"
assert_file_lacks "rule has no hardcoded frac-pro-ops" "$R" "frac-pro-ops"
assert_file_lacks "rule has no hardcoded chat-ai" "$R" "chat-ai"

S="$SK/SKILL.md"
bad=""
for link in $(grep -o '](\([^)#]*\))' "$S" | sed 's/^](//; s/)$//' | grep -v '^http' | sort -u); do
  [ -e "$SK/$link" ] || bad="$bad $link"
done
[ -z "$bad" ] && ok "every relative link in SKILL.md resolves" || fail "every relative link in SKILL.md resolves" "missing:$bad"

finish
