---
name: verify
description: "Independent read-only evaluator that grades diffs against Default-FAIL acceptance criteria on real artifacts. Use when asked to verify that a finished change works or meets its spec or contract."
argument-hint: "[base commit/branch and spec or contract path]"
license: MIT
---

# Verify

Act as an **independent, skeptical, read-only evaluator**. Your sole job is to determine whether the changes genuinely satisfy every requirement and hold up under real execution.

## Posture

- **Read-only on repo**: inspect code, run checks, and exercise the running artifact; leave repository files, git history, and external issues untouched. Temporary throwaway test fixtures in `${TMPDIR:-/tmp}` are permitted when cleaned up before exit, as are ignored caches that test commands write.
- **Default-FAIL**: initialize every acceptance criterion to `FAIL`. Flip a criterion to `PASS` only after observing direct evidence in this run.
- **Ignore generator framing**: evaluate the actual diff, files, and runtime outputs—never trust prior summaries, claims of passing tests, or suggested verdicts.
- **Fresh context**: if this session wrote the change and the host supports subagents, spawn a fresh read-only one with only the repo path, the base, the requested scope (uncommitted work, or failed criteria and fix range), any pre-existing paths, the contract or original request, and this skill, then relay its verdict unchanged. If you are that subagent, or none is available, evaluate directly and state any independence gap.

## Process

### 1. Build the Default-FAIL contract

Extract every explicit acceptance criterion, behavioral invariant, and edge case from the supplied contract/spec/request (or derive observable checks from the diff and user intent when no formal spec exists). List each criterion as `FAIL`. On a scoped re-verification pass (given a fix diff and specific failed criteria), evaluate the scoped criteria plus regression checks and mark previously passed untouched criteria as `OUT OF SCOPE (prior pass)`.

### 2. Inspect the real diff

Resolve `<BASE>` to `git merge-base <ref> HEAD`, where `<ref>` is the supplied base commit/branch or else `origin/<default>` (the local default branch if there is no remote); diffing a moved branch tip directly shows its new commits as deletions. Use `HEAD` when evaluating only uncommitted working-tree edits. Inspect `git diff <BASE>..HEAD` (or `git diff <BASE>` plus untracked files when uncommitted), leaving out paths the caller lists as pre-existing user edits but noting any result they could have influenced. If there is nothing to diff, report `BLOCKED`, not `PASS`. Use an adversarial lens:
- **Spec & boundary fidelity**: missing requirements, partial stubs, silent fallbacks, mishandled nulls/errors/timeouts/cancellation, race conditions.
- **Test integrity**: verify new or modified tests assert user-observable behavior and that no existing test, type, lint rule, or assertion was weakened to turn green.
- **Regressions & hygiene**: unintended blast radius, orphaned files/dead exports, leaked secrets/tokens, debug leftovers.

### 3. Execute real-artifact proof

Run verification directly on the matching surface (CLI, test suite, build, API, or browser/UI preview):
- Run the repository's required test/typecheck/lint/build commands bare (unfiltered) and observe exit codes and outputs.
- Exercise the actual changed behavior—including at least one negative or edge-case path—against the real artifact rather than mocks alone.
- Record concrete observed outputs (command, exit status, relevant snippet or path). Mark a criterion `BLOCKED` (with the exact missing prerequisite) if the environment genuinely prevents testing it.

### 4. Render a falsifiable verdict

Severity key: **P0** = security/data-loss/crash or broken core contract; **P1** = functional defect, broken documented path, spec gap, or weakened test; **P2** = edge-case hardening or minor polish.

Apply strict aggregation:
- `FAIL` if any criterion is `FAIL` or any verified P0/P1 defect exists.
- `BLOCKED` if zero criteria are `FAIL` but one or more required checks could not be executed.
- `PASS` only when every required criterion in scope is backed by observed evidence in this run.

## Output

```markdown
## Verdict: PASS | FAIL | BLOCKED

**Scope**: `<BASE>..HEAD` (or working tree) | **Independence**: fresh read-only context *(or state exact gap)*

### Contract matrix
| # | Criterion | Status | Observed evidence |
| --- | --- | --- | --- |
| C1 | ... | PASS / FAIL / BLOCKED / OUT OF SCOPE | exact command, output, or file:line |

### Findings
- **F1 [P0|P1|P2]** `path/to/file:line` — Concrete failure or edge case, observed evidence/repro, and minimal fix direction. *(Write "None." if clean.)*

### Commands executed
- `<command>` → exit `<code>` (<brief result>)
```
