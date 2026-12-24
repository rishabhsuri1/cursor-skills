#!/usr/bin/env bash
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
for f in \
  .cursor-plugin/plugin.json hooks/hooks.json hooks/run-hook.cmd hooks/session-start.sh \
  rules/linqx-pr-review.mdc skills/linqx-pr-review/SKILL.md \
  skills/linqx-pr-review/roles/reviewer.md skills/linqx-pr-review/roles/resolver.md \
  skills/linqx-pr-review/references/progress-file.md skills/linqx-pr-review/references/config.example.json \
  skills/linqx-pr-review/scripts/check-progress.sh README.md; do
  [ -f "$ROOT/$f" ] || { echo "missing $f"; exit 1; }
done
grep -q 'read-only' "$ROOT/skills/linqx-pr-review/roles/reviewer.md" || exit 1
grep -q 'autoApproval.*false' "$ROOT/skills/linqx-pr-review/references/config.example.json" || exit 1
grep -q 'Never force-push' "$ROOT/skills/linqx-pr-review/SKILL.md" || exit 1
grep -q '"autoApproval": false' "$ROOT/skills/linqx-pr-review/references/config.example.json" || exit 1
echo "plugin files and config defaults: pass"
