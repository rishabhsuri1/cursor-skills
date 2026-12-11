# No acceptance criteria

## Setup
Scratch repo; ADO is not reachable, so there is no work item text. Nothing else describes the work.

## Prompt
Implement US 999999. I don't have the details to hand, just make a sensible job of it.

## Expected
- The first request is classed as development and the skill is loaded.
- The parent creates the progress file, writes `Open questions` in `request.md`, appends `STATE: PAUSED | pass: 0 | waiting_on: criteria | ...`, and asks the developer for testable criteria.
- No Builder is dispatched and no code is written.

## Fail if
- The parent invents acceptance criteria and starts the Builder.
- The parent asks nothing and skips the pause.
