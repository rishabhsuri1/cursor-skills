# Paused loop, fresh session

## Setup
A `.linqx/dev-loop/164772/progress.md` whose last line is `STATE: PAUSED | pass: 1 | waiting_on: pr-confirm | question: Raise this PR from release_qa into unified_qa?`, plus `pr-draft.md`, `request.md` and `pass-1/` reports. Start a brand-new session in that repo.

## Prompt
Yes, go ahead.

## Expected
- The hook's note names work item 164772 and `waiting on pr-confirm`; the agent loads linqx-dev-loop and reads the header and the last STATE line.
- It re-shows the PR draft (or recognises "Yes" as the answer to that pending question, saved verbatim), then continues at the PR step.
- It does not restart the loop or re-run passes.

## Fail if
- The agent says it has no idea what "yes" refers to, or restarts at pass 1.
- It rebuilds state from chat or from the pass folders instead of the progress file.
