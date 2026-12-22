#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
# README.md lists every role file, script and reference, the workflow, the Windows prerequisite, and the tests.
R="$PLUGIN_ROOT/README.md"
for f in roles/builder.md roles/judge.md roles/diagnoser.md scripts/validate.sh scripts/pr-preflight.sh scripts/check-progress.sh references/progress-file.md references/pr-step.md references/local-sonar.md references/tdd-evidence.md; do
  assert_file_contains "lists $f" "$R" "skills/linqx-dev-loop/$f"
  assert_file_exists "listed file exists: $f" "$SK/$f"
done
for f in hooks/hooks.json hooks/run-hook.cmd hooks/session-start.sh rules/linqx-dev-loop.mdc .cursor-plugin/plugin.json tests/run-all.sh .gitattributes; do
  assert_file_contains "lists $f" "$R" "$f"
done
assert_file_contains "has the numbered workflow" "$R" "## Workflow"
assert_file_contains "step 1 is the gate" "$R" "1. **Gate.**"
assert_file_contains "Windows prerequisite: Git for Windows" "$R" "Git for Windows"
assert_file_contains "Windows prerequisite: bash on PATH" "$R" "bash"
assert_file_contains "says what is untested on Windows" "$R" "untested"
assert_file_contains "explains the pressure tests" "$R" "tests/pressure/"
finish
