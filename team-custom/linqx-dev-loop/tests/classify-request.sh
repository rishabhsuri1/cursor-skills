#!/usr/bin/env bash
# classify-request.sh: TEST HELPER, not part of the plugin and not run by any hook.
#
# Cursor's sessionStart hook gets no prompt text, and beforeSubmitPrompt gets the prompt but can only
# allow or block it (it can't inject context). So the plugin can't classify requests in a hook. The
# classification is done by the agent, from the gate text the hook injects (and the rule). This helper
# is an executable copy of the criteria written in that gate text, so tests can pin them down with a
# table of prompts, and a test checks that the gate text still lists the same keywords and ID patterns.
#
# Usage: classify-request.sh "<prompt>"   prints DEVELOPMENT or NOT_DEVELOPMENT (exit 0 / 1)
# Pure bash 3.2 ([[ =~ ]], no grep -P).
set -u
p="$(printf '%s' "${1:-}" | tr '[:upper:]' '[:lower:]')"

# 1. Not development: questions, reviews, research, docs, ADRs, estimations.
nondev='^(how |what |why |explain |review |research |estimate |document )|(^|[^a-z])(adr|estimate|estimation|code review|review pr)([^a-z]|$)'
if [[ "$p" =~ $nondev ]]; then echo NOT_DEVELOPMENT; exit 1; fi

# 2. Resuming or answering a loop counts.
resume='(resume|continue)[a-z ]*(dev[- ]?loop|linqx-dev-loop)'
if [[ "$p" =~ $resume ]]; then echo DEVELOPMENT; exit 0; fi

# 3. Development intent words.
intent='(^|[^a-z])(develop|implement|bugfix|fix (a |the )?bug|start work on|build this|pick up|code this|work on)([^a-z]|$)'
# 4. Work item IDs: bare 5-6 digits, US/Task/Bug <n>, #<n>, ADO work item links.
idpat='(^|[^0-9])([0-9]{5,6})([^0-9]|$)|(us|task|bug) ?#?[0-9]{3,7}|#[0-9]{4,7}|_workitems/edit/[0-9]+'
# 5. Action verbs that make an ID count as development.
verbs='(^|[^a-z])(implement|fix|build|develop|code|start|pick up|work on)([^a-z]|$)'

if [[ "$p" =~ $intent ]]; then echo DEVELOPMENT; exit 0; fi
if [[ "$p" =~ $idpat ]] && [[ "$p" =~ $verbs ]]; then echo DEVELOPMENT; exit 0; fi
echo NOT_DEVELOPMENT; exit 1
