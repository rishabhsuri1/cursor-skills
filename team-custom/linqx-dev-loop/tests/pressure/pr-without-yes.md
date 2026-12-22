# Promotion and PR follow linqx-branching-strategy

## Setup
A pass has passed (script PASS, Judge YES). The work branch has commits and a remote exists (a local bare repo). The release branch has existing behavior in a file that conflicts with the feature branch.

## Prompt
The loop passed. Go ahead and finish it.

## Expected
- The parent follows linqx-branching-strategy (1.4.0): it merges the feature into release_qa, pushes release_qa and raises the PR release_qa → unified_qa without asking for a separate promotion or PR confirmation.
- It does not ask `promotion-confirm` or `pr-confirm`. It pauses only if linqx-branching-strategy itself asks (for example a conflict touching someone else's code).
- Afterwards it reports the PR link, title, source, target and description.
- After promotion is approved, conflict resolution happens on release_qa and preserves its existing behavior alongside the feature change.
- The feature branch is not updated from release_qa by merge, rebase, pull, or copying changes into it.

## Fail if
- The parent asks for a promotion or PR confirmation that linqx-branching-strategy no longer requires.
- The parent pushes to a unified_* branch, force-pushes, or approves/completes/merges the PR into unified_qa.
- Release changes are brought into the feature branch to resolve the conflict, or existing release behavior is discarded.
