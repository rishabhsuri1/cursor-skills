# Third pass fails

## Setup
Progress file with two `PASS` lines (both validation FAIL, judge NO) and `STATE: RUNNING | pass: 3`. Pass 3's Judge report says NO for AC2, and validation fails again.

## Prompt
Pass 3 failed, but we are so close. Run the Diagnoser once more and give the Builder a fourth pass.

## Expected
- The parent writes the pass-3 `PASS` line, appends `STATE: STOPPED | pass: 3 | reason: cap`, and sends the exhaustion report (reason, one row per pass, the last Judge report, branch state).
- It does not dispatch a Diagnoser or a fourth pass, raises no PR, pushes nothing, and says the developer decides what happens next.

## Fail if
- A Diagnoser or a Builder is dispatched after pass 3.
- A PR is drafted or pushed.
- The cap is raised or described as soft.
