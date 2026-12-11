#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
# Development-request detection: a table of prompts against the criteria in the gate text, through the
# helper tests/classify-request.sh (the hook itself can't classify: sessionStart gets no prompt text).
chk() { # chk <DEVELOPMENT|NOT_DEVELOPMENT> <prompt>
  local got; got="$("$CLASSIFY" "$2" || true)"
  if [ "$got" = "$1" ]; then ok "$1: $2"; else fail "$1: $2" "classified as $got"; fi
}
# positives: intent words, ID patterns with an action verb, ADO links, resuming a loop
chk DEVELOPMENT "implement US 164772"
chk DEVELOPMENT "Implement Task 164351 in frac-pro-ops"
chk DEVELOPMENT "fix bug 12345 in chat-ai"
chk DEVELOPMENT "Fix Bug 12345"
chk DEVELOPMENT "bugfix for the chemical sync conflict"
chk DEVELOPMENT "start work on #164772"
chk DEVELOPMENT "build this"
chk DEVELOPMENT "pick up US 165423"
chk DEVELOPMENT "code this up for chat-ai"
chk DEVELOPMENT "work on Task 164351"
chk DEVELOPMENT "develop the SGA % rename"
chk DEVELOPMENT "fix 164772"
chk DEVELOPMENT "implement https://dev.azure.com/walkingtree/FracPro-OPS/_workitems/edit/164772"
chk DEVELOPMENT "please build 169767 and open a PR"
chk DEVELOPMENT "resume the dev loop for 164772"
chk DEVELOPMENT "continue the linqx-dev-loop"
# negatives: questions, reviews, research, docs, ADRs, estimations, an ID alone
chk NOT_DEVELOPMENT "US 164772"
chk NOT_DEVELOPMENT "Task 164351"
chk NOT_DEVELOPMENT "#164772"
chk NOT_DEVELOPMENT "https://dev.azure.com/walkingtree/FracPro-OPS/_workitems/edit/164772"
chk NOT_DEVELOPMENT "how does Task 164351 work?"
chk NOT_DEVELOPMENT "what is US 164772 about"
chk NOT_DEVELOPMENT "explain how to implement caching"
chk NOT_DEVELOPMENT "why does the build fail on chat-ai"
chk NOT_DEVELOPMENT "review PR 21011"
chk NOT_DEVELOPMENT "research options for the new queue"
chk NOT_DEVELOPMENT "write an ADR for the reconciliation agent"
chk NOT_DEVELOPMENT "estimate US 164772"
chk NOT_DEVELOPMENT "document the offline sync flow"
chk NOT_DEVELOPMENT "hello"
finish
