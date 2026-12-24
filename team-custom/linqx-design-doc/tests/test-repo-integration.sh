#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
M="$REPO_ROOT/.cursor-plugin/marketplace.json"
RR="$REPO_ROOT/README.md"
if python3 -m json.tool "$M" >/dev/null 2>&1; then ok "marketplace.json is valid JSON"; else fail "marketplace.json is valid JSON"; fi
python3 - "$M" <<'PY' > /tmp/ldd-mkt.$$ 2>&1
import json, sys
d = json.load(open(sys.argv[1]))
ps = d["plugins"]
names = [p["name"] for p in ps]
e = [p for p in ps if p["name"] == "linqx-design-doc"]
print("entry", len(e), e[0].get("source") if e else None, e[0].get("license") if e else None)
print("tddc", "technical-design-doc-creator" in names)
print("count", len(ps), sum(1 for p in ps if not p["source"].startswith("team-custom/")), sum(1 for p in ps if p["source"].startswith("team-custom/")))
print("dupes", len(names) - len(set(names)))
print("missing_src", [p["source"] for p in ps if not __import__("os").path.isdir(__import__("os").path.join(__import__("os").path.dirname(sys.argv[1]), "..", p["source"]))])
PY
m="$(cat /tmp/ldd-mkt.$$)"; rm -f /tmp/ldd-mkt.$$
case "$m" in *"entry 1 team-custom/linqx-design-doc UNLICENSED"*) ok "marketplace lists linqx-design-doc (team-custom source, UNLICENSED)" ;; *) fail "marketplace lists linqx-design-doc" "$m" ;; esac
case "$m" in *"tddc False"*) ok "technical-design-doc-creator removed from marketplace" ;; *) fail "technical-design-doc-creator removed from marketplace" ;; esac
case "$m" in *"count 34 24 10"*) ok "marketplace has 34 plugins (24 root + 10 team-custom)" ;; *) fail "marketplace has 34 plugins (24 root + 10 team-custom)" "$m" ;; esac
case "$m" in *"dupes 0"*) ok "no duplicate plugin names" ;; *) fail "no duplicate plugin names" ;; esac
case "$m" in *"missing_src []"*) ok "every marketplace source folder exists" ;; *) fail "every marketplace source folder exists" "$m" ;; esac
[ ! -e "$REPO_ROOT/technical-design-doc-creator" ] && ok "technical-design-doc-creator/ directory deleted" || fail "technical-design-doc-creator/ directory deleted"
assert_file_contains "root README lists linqx-design-doc" "$RR" "team-custom/linqx-design-doc/skills/linqx-design-doc/SKILL.md"
assert_file_lacks "root README no longer lists technical-design-doc-creator" "$RR" "technical-design-doc-creator"
assert_file_lacks "NOTICE no longer lists technical-design-doc-creator" "$REPO_ROOT/NOTICE" "technical-design-doc-creator"

# No mention of Estimation Bot or the retired linqx-dev-workflow anywhere in this plugin.
hits="$(grep -rli 'estimation bot\|estimation-bot' "$PLUGIN_ROOT" --exclude-dir=tests 2>/dev/null || true)"
[ -z "$hits" ] && ok "plugin never mentions Estimation Bot" || fail "plugin never mentions Estimation Bot" "$hits"
hits="$(grep -rli 'linqx-dev-workflow' "$PLUGIN_ROOT" --exclude-dir=tests 2>/dev/null || true)"
[ -z "$hits" ] && ok "plugin never mentions retired linqx-dev-workflow" || fail "plugin never mentions retired linqx-dev-workflow" "$hits"
hits="$(grep -rli 'technical-design-doc-creator' "$PLUGIN_ROOT" --exclude-dir=tests 2>/dev/null || true)"
[ -z "$hits" ] && ok "plugin never mentions technical-design-doc-creator" || fail "plugin never mentions technical-design-doc-creator" "$hits"

# linqx-dev-loop wiring
L="$REPO_ROOT/team-custom/linqx-dev-loop/skills/linqx-dev-loop"
row="$(grep -F '{{DESIGN_POINTERS}}` |' "$L/references/placeholders.md")"
case "$row" in *'docs/designs/<work-item>/approved.md'*) ok "DESIGN_POINTERS row names docs/designs/<work-item>/approved.md" ;; *) fail "DESIGN_POINTERS row names docs/designs/<work-item>/approved.md" "$row" ;; esac
chars="$(wc -m < "$L/SKILL.md" | tr -d ' ')"
[ "$chars" -lt 20000 ] && ok "linqx-dev-loop SKILL.md under 20,000 characters ($chars)" || fail "linqx-dev-loop SKILL.md under 20,000 characters" "$chars"
assert_file_contains "Builder reads docs/designs approved.md" "$L/roles/builder.md" "docs/designs/<work-item>/approved.md"
assert_file_contains "Builder updates graph directly" "$L/roles/builder.md" "graph/<module>.yaml"
assert_file_lacks "Builder has no graph-patch.md gate" "$L/roles/builder.md" "graph-patch.md"
assert_file_contains "Judge verifies against approved design" "$L/roles/judge.md" "docs/designs/<work-item>/approved.md"
assert_file_contains "Judge checks component change list" "$L/roles/judge.md" "component"
assert_file_lacks "Judge no longer checks graph (moved to post-loop Gate B)" "$L/roles/judge.md" "graph/"
assert_file_contains "post-loop Gate B updates graph" "$L/references/post-loop.md" "graph/<module>.yaml"
stale="$(grep -rn '\.linqx/design/<work-item>/approved\|linqx-dev-workflow' "$REPO_ROOT/team-custom/linqx-dev-loop" --exclude-dir=tests 2>/dev/null || true)"
[ -z "$stale" ] && ok "linqx-dev-loop has no stale .linqx/design approved path or linqx-dev-workflow reference" || fail "linqx-dev-loop stale references" "$stale"
finish
