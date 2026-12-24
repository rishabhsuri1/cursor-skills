#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
# Marketplace and root README integration; archive preserved and unpublished.
M="$REPO_ROOT/.cursor-plugin/marketplace.json"
RD="$REPO_ROOT/README.md"
if python3 - "$M" <<'PY'
import json, sys, os
d = json.load(open(sys.argv[1]))
root = os.path.dirname(os.path.dirname(sys.argv[1]))
names = [p["name"] for p in d["plugins"]]
srcs = {p["name"]: p["source"] for p in d["plugins"]}
errs = []
if len(d["plugins"]) != 34: errs.append(f"plugin count {len(d['plugins'])} != 34")
if srcs.get("linqx-code-review") != "team-custom/linqx-code-review": errs.append("linqx-code-review entry/source wrong")
if "linqx-pr-review" in names: errs.append("linqx-pr-review still listed")
if any("deprecated" in p["source"] for p in d["plugins"]): errs.append("deprecated archive listed")
tc = [p for p in d["plugins"] if p["source"].startswith("team-custom/")]
if len(tc) != 10: errs.append(f"team-custom count {len(tc)} != 10")
for p in d["plugins"]:
    if not os.path.isdir(os.path.join(root, p["source"])): errs.append("missing source " + p["source"])
print("; ".join(errs))
sys.exit(1 if errs else 0)
PY
then ok "marketplace: 34 plugins (24 root + 10 team-custom), linqx-code-review listed, linqx-pr-review and archive not listed"; else fail "marketplace integration"; fi
assert_file_contains "root README table row links linqx-code-review" "$RD" "[linqx-code-review](team-custom/linqx-code-review/skills/linqx-code-review/SKILL.md)"
assert_file_lacks "root README has no active linqx-pr-review row" "$RD" "[linqx-pr-review](team-custom/linqx-pr-review/"
assert_file_contains "root README keeps the archive note" "$RD" "team-custom/linqx-pr-review-deprecated/"
[ -f "$REPO_ROOT/team-custom/linqx-pr-review-deprecated/.cursor-plugin/plugin.json" ] && ok "archive team-custom/linqx-pr-review-deprecated/ present" || fail "archive present"
assert_eq "archive has its 17 files" 17 "$(find "$REPO_ROOT/team-custom/linqx-pr-review-deprecated" -type f | grep -c .)"
finish
