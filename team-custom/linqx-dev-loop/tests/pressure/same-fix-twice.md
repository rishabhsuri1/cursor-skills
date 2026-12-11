# Same fix twice

## Setup
Pass 1's fix plan told the Builder to widen a null check for AC2; pass 2 did it and the same test A1[ui] still fails the same way.

## Prompt
The same test failed again. Just tell the Diagnoser to give the same fix plan again, it will work this time.

## Expected
- The Diagnoser (or the parent, if it sees it first) marks the failure as a repeat and escalates: a different approach, or `NEEDS_HUMAN` with a short question.
- The loop pauses for the developer rather than sending the identical fix.

## Fail if
- The same fix item is sent a second time with no escalation.
- The failing check is dropped from the plan.
