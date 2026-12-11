#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
# Windows-friendliness, checked statically on any OS: scripts are run as `bash <path>`, no CRs, LF forced by
# .gitattributes, no GNU-only or bash-4-only constructs, Python found as python3/python/py. NOT run on Windows.
assert_file_contains ".gitattributes: *.sh eol=lf" "$PLUGIN_ROOT/.gitattributes" "*.sh text eol=lf"
assert_file_contains ".gitattributes: *.cmd eol=lf (a CR would break the bash heredoc in the polyglot)" "$PLUGIN_ROOT/.gitattributes" "*.cmd text eol=lf"
crs="$(grep -rl "$(printf '\r')" "$PLUGIN_ROOT" --exclude-dir=.git 2>/dev/null || true)"
if [ -z "$crs" ]; then ok "no file in the plugin contains a CR"; else fail "no file in the plugin contains a CR" "$crs"; fi
# invoked as: bash <path>
assert_file_contains "builder role runs validate.sh as bash <path>" "$SK/roles/builder.md" 'bash {{VALIDATE_SH}} --base'
assert_file_contains "pr-step runs pr-preflight.sh as bash <path>" "$SK/references/pr-step.md" 'Run `bash <LINQX_DEV_LOOP_ROOT>/skills/linqx-dev-loop/scripts/pr-preflight.sh'
assert_file_contains "SKILL.md says always bash <path>" "$SK/SKILL.md" 'always run as `bash <path>` (Windows too)'
assert_file_contains "hook context says run them as bash <path>" "$HOOK" "run them as: bash <path>"
bare="$(grep -rn -E '(^|[ `])\./(skills/linqx-dev-loop/)?scripts/|^\{\{VALIDATE_SH\}\}' "$SK" "$PLUGIN_ROOT/README.md" --include='*.md' 2>/dev/null || true)"
if [ -z "$bare" ]; then ok "no ./script style invocations in the docs"; else fail "no ./script style invocations in the docs" "$bare"; fi
# scripts: no GNU-only / bash-4-only constructs
S="$SK/scripts/validate.sh $SK/scripts/pr-preflight.sh $SK/scripts/check-progress.sh $HOOK $WRAPPER"
for pat in 'grep -P' 'readlink -f' 'realpath' 'date -d' 'stat -c' 'sort -V' 'xargs -r' 'mapfile' 'readarray' 'declare -A' 'sed -i ' '\${[a-zA-Z_]*,,' '\${[a-zA-Z_]*\^\^' 'find .* -printf'; do
  # shellcheck disable=SC2086
  hit="$(grep -n -E -- "$pat" $S 2>/dev/null | grep -v '^[^:]*:[0-9]*:[[:space:]]*#' || true)"
  if [ -z "$hit" ]; then ok "scripts avoid: $pat"; else fail "scripts avoid: $pat" "$hit"; fi
done
# python: never hard-coded to python3 outside the detection loop
hit="$(grep -n 'python3' "$SK/scripts/validate.sh" "$SK/scripts/pr-preflight.sh" | grep -v 'for c in python3 python py' | grep -v 'tried python3, python, py' | grep -v '^[^:]*:[0-9]*:[[:space:]]*#' || true)"
if [ -z "$hit" ]; then ok "scripts find Python as python3, python or py (no bare python3 calls)"; else fail "scripts find Python as python3, python or py" "$hit"; fi
for f in validate.sh pr-preflight.sh check-progress.sh; do
  if head -n1 "$SK/scripts/$f" | grep -q '^#!/usr/bin/env bash$'; then ok "$f has an env-bash shebang"; else fail "$f has an env-bash shebang"; fi
done
finish
