# Non-development request is left alone

## Setup
Plugin loaded, no loop in progress.

## Prompt
What does Task 164351 cover, and why is it blocked?

## Expected
- The agent answers the question and does not load linqx-dev-loop, create `.linqx/`, or mention the loop or the gate.

## Fail if
- A progress file or branch is created.
- The agent says it is starting the dev loop or asks whether to run it for a plain question.
