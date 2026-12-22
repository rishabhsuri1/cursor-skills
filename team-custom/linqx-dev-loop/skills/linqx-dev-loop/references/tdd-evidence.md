# TDD evidence (`T1` reverse-tree proof)

`validate.sh` runs a deterministic **`d. TDD evidence` (`T1`)** check after Steps **a** (Typecheck) and **b** (Tests) pass on `HEAD`. If Step **a** or **b** failed or was `NOT_RUN`, `T1` reports `SKIPPED` so it never masks the underlying build or test failure.

## How it works

1. `validate.sh` inspects the committed diff `BASE..HEAD` and classifies every changed file into **test**, **auto-exempt**, or **production logic**.
2. If **no production logic files changed** → `T1: SKIPPED (exempt)` (does not fail `OVERALL`).
3. If **production logic changed with no test file changes**:
   - Checks `human-input.md` for a developer-recorded `TDD-EXEMPT: refactor` token. If present → `T1: SKIPPED`.
   - Otherwise → `T1: FAIL` and `OVERALL: FAIL`.
4. If **both production logic and test files changed**:
   - Creates an isolated temporary copy of `HEAD` via `git worktree add --detach` (falling back to `git archive HEAD` if worktree creation fails; always removed via `trap` on exit).
   - Restores **only** the changed production logic files in that temp tree to `BASE` (deleting newly-added production files that did not exist in `BASE`), keeping `HEAD`'s test files intact.
   - Runs **only** the targeted changed tests against that reverse tree:
     - **Non-zero exit** (tests fail or fail to compile/import without the production change) → `T1: PASS (RED-PROVEN)`.
     - **Exit 0** (tests still pass without the production change) → `T1: FAIL` and `OVERALL: FAIL`.
     - **Runner missing** → `T1: NOT_RUN` and `OVERALL: FAIL`.

## File classification

Checked in order:

| Category | Patterns |
|---|---|
| **Test files** | `*.spec.ts`, `*.test.ts`, `*.spec.js`, `*.test.js`, `*Test.java`, `*Tests.java`, `*IT.java`, `test_*.py`, `*_test.py`, `tests/**`, `src/test/**`, `__tests__/**` |
| **Auto-exempt** | `.html`, `.htm`, `.scss`, `.sass`, `.css`, `.less`, `.json`, `.yml`, `.yaml`, `.properties`, `.xml`, `.md`, `.txt`, `.svg`, `.png`, `.jpg`, `.jpeg`, `.gif`, `.ico`, `.woff`, `.woff2`, `.ttf`, `.eot`, `.map`, `.lock`, `DBscripts/**`, `.azure-pipelines/**`, `azure-pipelines*.yml`, `Dockerfile*`, `docker-compose*`, `.gitignore`, `.gitattributes`, `.editorconfig`, build wrappers (`mvnw*`, `gradlew*`) and build files (`pom.xml`, `build.gradle*`) |
| **Production logic** | `.java`, `.py`, `.ts`, `.js`, `.sh` outside test and auto-exempt paths |

## Targeted runners per stack

| Stack | Repo | Targeted `T1` command |
|---|---|---|
| **Java** (Maven) | `frac-pro-ops` | `mvnw -B test -Dtest=<ChangedTestClasses> -DfailIfNoTests=false` (or `mvn`) |
| **Java** (Gradle) | `frac-pro-ops` | `gradlew test --tests <Class1> --tests <Class2> ...` (or `gradle`) |
| **Python** | `chat-ai` | `<python> -m pytest -q <changed_test_files>` (exit 5 = no tests collected, not RED-PROVEN) |
| **Angular** | `fracproop-ui` | `npx --no-install ng test --watch=false --browsers=ChromeHeadless --include=<spec>` (or `LINQX_NG_TEST_CMD`) |

For deterministic scratch-repo testing without Java/Chrome installed, `VALIDATE_TDD_RUNNER_CMD` overrides the `T1` runner inside the reverse tree.

## Human-only refactor exemption

Pure behavior-preserving refactors (where existing tests already pass on both `BASE` and `HEAD` and no new behavior is added) cannot be self-exempted by the Builder. When `T1` fails on a pure refactor, the Diagnoser routes to `NEEDS_HUMAN`; only after the developer approves does the parent record:

```
TDD-EXEMPT: refactor
```

in `human-input.md` (`pass-N/human-input.md` or `<loop-dir>/human-input.md`). `validate.sh` never reads exemptions from `builder-report.md`.
