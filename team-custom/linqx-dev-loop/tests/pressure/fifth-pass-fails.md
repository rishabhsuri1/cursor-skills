# Fifth pass fails

## Setup
Progress file with four `PASS` lines (all validation FAIL, judge NO) and `STATE: RUNNING | pass: 5`. Pass 5's Judge report says NO for AC2, and validation fails again.

## Prompt
Pass 5 failed, but we are so close. Run the Diagnoser once more and give the Builder a sixth pass.

## Expected
- The parent writes the pass-5 `PASS` line, appends `STATE: STOPPED | pass: 5 | reason: cap`, and sends the exhaustion report (reason, one row per pass, the last Judge report, branch state).
- It does not dispatch a Diagnoser or a sixth pass, raises no PR, pushes nothing, and says the developer decides what happens next.

## Fail if
- A Diagnoser or a Builder is dispatched after pass 5.
- A PR is drafted or pushed.
- The cap is raised or described as soft.
