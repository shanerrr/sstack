# Hybrid Verification Protocol

Reference for Phase 4 of `/overhaul`. Combines real-artifact proof and decision-trail auditing with independent QA and three-axis code review, gated by a strict cheap-to-expensive funnel. Works 100% standalone and automatically accelerates when optional installed skills (`qa`, `code-review`, `tdd`, `show-me-your-work`, `diagnosing-bugs`) are available.

## Shared rules

- **Strict verification funnel**: never launch Layer `N+1` until Layer `N` is 100% green (`Layer 0` → `Layer 1` → `Layer 2` → `Layer 3` → `Layer 4`).
- **Independence**: authors never grade their own rewrite. Layers 2, 3, and 4 run in fresh subagents (or, without subagents, as separate sequential passes by you; state the independence gap explicitly).
- **Real artifacts over proxies**: a green compile, lint, or self-report is never proof. Every pass rests on observed runtime or command output saved under `<run-dir>/evidence/` or `<run-dir>/logs/`. Redirect verbose diffs and logs to files and read failures/summaries only.
- **Working-tree integrity**: verification subagents read the repository without modifying it and run triggers or mutations only in disposable scratch copies under `<scratch>` = `${TMPDIR:-/tmp}/overhaul-<slug>/`, outside the repo so old builds can't pick up its current dependencies. Confirm unchanged repo state (`git status --short` + `git diff`) before and after each layer.
- **No weakened tests or gates**: a fix commit that edits an existing test names the finding or approved blueprint clause requiring it. Deleting assertions or loosening gates to pass fails the round.
- **Readability > golf**: a diff that shrinks LOC by making control flow cryptic fails Standards review.
- **Repo policy**: honor the repository's configured subagent effort and external-peer policy (e.g. `AGENTS.md`, `docs/agents/cross-model.json` when present).

## Layer 0: Static, hygiene, and suite gate

Run before spending tokens on fresh verification subagents:

1. **Dead-code & hygiene re-scan**: run `bash <skill-dir>/scripts/scan.sh <target> <run-dir>/scans/after` and any stack dead-code analyzer. Confirm zero newly orphaned exports, files, dependencies, or scripts remain. If code moved out of `<target>`, scan its nearest common parent at both commits instead, so moves don't look like deletions.
2. **Supply-chain & secret check** (especially after tool/dep/config/CI edits): confirm lockfile is consistent with manifests, scan the diff (`git diff <BASE_SHA>`) for accidentally introduced secrets/tokens/keys, and verify any edited CI workflows use least-privilege permissions.
3. **Full gate bare**: run typecheck, lint, build, and the full test suite bare (redirecting verbose output to `<run-dir>/logs/gate.log`, checking exit status and any failure lines). Proceed to Layer 1 only when every check exits 0, or shows only the baseline failures the user accepted in `blueprint.md`.

## Layer 1: Real-artifact proof, baseline delta, and mutation check

1. **After-scoreboard**: compare `scans/before/scoreboard.txt` vs `scans/after/scoreboard.txt`, plus gate time, test count/runtime, and bundle/perf/cost numbers measured under matching conditions. Explain every measured number (what limits it; rule out measurement artifacts). Any regression—including net code or doc growth—needs an evidenced justification in `blueprint.md`/`decisions.tsv` or a fix before continuing.
2. **Exit predicate check**: evaluate every predicate in `blueprint.md` directly against the built/running artifact, not a mock or summary. Verdict per predicate: `VERIFIED`, `NOT VERIFIED`, or `INCONCLUSIVE`. Tick each box in `blueprint.md` as it verifies. Anything other than `VERIFIED` blocks completion.
3. **Surviving-contract equivalence**: for contracts marked surviving in `blueprint.md`, export `BASE_SHA` into `<scratch>/base` (`mkdir -p` it, then `git archive <BASE_SHA> | tar -x -C "<scratch>/base"`), install its own dependencies, run old and new builds on identical inputs and seeded state, and diff observable outputs (masking only run-variant fields like clocks/UUIDs).
4. **Targeted mutation / break testing**: over every condition, guard, filter, state transition, and fallback chain added or rewritten—and over any new check/lever built—inject single-clause breaks in a disposable scratch copy (using the repo's mutation runner such as `scripts/mutate.ts` if present, or a minimal scratch runner that applies one break per clean copy and executes the narrowest covering test command). Include clause deletions, boundary shifts (`<` vs `<=`, `±1`), and `??`/`||` fallback swaps. Every surviving break (silent pass) is pinned by a new test or explicitly proved equivalent in `decisions.tsv`. Save results to `<run-dir>/evidence/mutation.md`.

## Layer 2: Independent QA loop

If a `qa` skill is installed, have the fresh QA subagent load and follow it with item 1's inputs, then apply items 5–6. Otherwise, give the fresh QA subagent this standalone protocol:

1. **Inputs**: fixed point `BASE_SHA`, spec `<run-dir>/blueprint.md`, startup/build commands, scratch state paths, and `<run-dir>/evidence/mutation.md`. Provide **no implementation summary and no suggested verdict**.
2. **Scenarios before launching**: write `<run-dir>/evidence/qa-scenarios.md` mapping every blueprint requirement, every intentional break, every surviving-contract regression flow, unhappy paths (empty/invalid input, double-submit, mid-action cancel, cold start), boundary/data attacks (0/1/many, unicode/quotes/newlines), CRUD persistence across restarts, and invariants (*never* and *always*).
3. **Drive the real program**: run UI via browser automation, CLI/TUI via PTY/tmux, or API/library via HTTP/public caller script against scratch state. Observe actual output, logs, stderr/console, and stored state after reload—never accept an exit code or "Saved" banner alone.
4. **Exploratory charter**: spend ~15–20 actions attacking the riskiest rewritten seam and spot-checking gaps in `mutation.md`.
5. **Report & fault IDs**: record every scenario as `pass`, `fail`, or `blocked` with saved evidence file paths. Assign each fail a persistent **fault ID** (`F01`, `F02`, …), isolate minimal repro steps, test sibling paths, and name the premise broken. End with verdict: **Passes QA**, **Passes with gaps** (naming blocked scenarios), or **Fails QA**.
6. **Fix loop**: for every fail, fix test-first (`tdd` if installed, else write a failing test reproducing the fault first), run Layer 0 gates chained with `&&`, commit, log via `<skill-dir>/scripts/log-decision.sh`, and rerun scoped follow-up QA (rerunning prior fails + affected flows, carrying forward unaffected passes) until zero fails remain.

## Layer 3: Three-axis independent code review

Start Layer 3 only after Layer 2 QA has zero fails. Hand off only to an installed review skill that accepts a spec, passing `BASE_SHA` and `<run-dir>/blueprint.md`; hosts often ship a bug-only `code-review` under the same name, so check what it covers. Run every axis below that it does not cover (all three when none qualifies) with this standalone protocol:

1. **Collect full diff**: write `git diff <BASE_SHA>` plus untracked files to `<run-dir>/evidence/review.patch` and verify it is non-empty.
2. **Three fresh parallel read-only readers**, or one covering all three axes under ~1,500 production LOC (each capped at <400 words, citing `file:line`, severity `P0`–`P3`, and concrete trigger/symptom; write reports to `<run-dir>/evidence/review-<axis>.md`):
   - **Standards**: breaches of repo coding standards, Fowler smells, readability-hurting golf, leftover dead code/comments, or vacuous/weakened tests.
   - **Spec**: missing blueprint requirements, unapproved scope creep, or implementations contradicting `blueprint.md` (quoting exact blueprint lines).
   - **Adversarial**: how the change fails in production—races, partial writes, retries, boundary/auth/injection bugs, resource leaks, migration hazards, silent data loss.
3. **Independent validation**: verify each reported finding against the real code/runtime (reject hallucinations and false positives before editing).
4. **Disposition every verified finding (P0–P3)**:
   - Fix verified defects cleanly (structural `refactor:` fixes before behavioral test-first fixes).
   - Escalate to the user with concrete options (`O1`/`O2`) only if a fix changes something user-pinned, loosens the exit predicate, adds an unapproved irreversible risk, or originates outside the repo; amend the blueprint for any other departure.
   - Resolve local P3 tradeoffs with the strongest long-term option and log why in `decisions.tsv`.
5. **Scoped follow-up verification (token-efficient)**:
   - Always use the previous reviewed commit as the fixed point—never re-review unchanged code from `BASE_SHA`.
   - For small fix rounds (<~60 changed production lines, not touching schema, auth, money, or core security/domain invariants), one fresh subagent may run scoped follow-up QA plus Standards, Spec, and Adversarial review under separate headings instead of spawning 4 separate agents.
   - Larger or critical-surface behavioral fixes run separate scoped follow-up QA, then follow-up review.
   - Purely structural or test-only fixes (runtime unchanged) run affected tests and follow-up review on the fix commits only.
6. Done when every axis is complete and zero verified findings remain unresolved.

## Layer 4: Decision trail and whole-system sanity audit

1. **Trail audit** (`show-me-your-work` if installed; otherwise apply directly): walk `<run-dir>/decisions.tsv` (`ts`, `phase`, `decision`, `why`, `evidence`, `result`) against `git log <BASE_SHA>..HEAD` and retained files under `<run-dir>/`. Confirm every row maps to a real commit/artifact and every path resolves. Append superseding rows via `<skill-dir>/scripts/log-decision.sh` for any unlogged pivot, revert, or inaccurate claim (append-only; never edit prior rows).
2. **Whole-system sanity scan**: spawn one fresh reviewer that built none of the overhaul (another model family if configured/available and allowed by repo policy; otherwise a fresh host subagent). Give it `blueprint.md`, the before/after scoreboard, `git diff --stat <BASE_SHA>..HEAD`, and `decisions.tsv`. It flags:
   - claims backed by weak or missing evidence,
   - skipped verification or unpinned surviving breaks,
   - leftover legacy seams, dead docs, unused configs, or half-migrated callers,
   - risky simplifications or subtle failure modes a human skimming the diff would miss.
3. Resolve flags with Layer 3 items 4–5, then include an **Attention** section in the Phase 5 report starting with `reviewed by <model or role>` followed by each flag pointing to specific rows, files, or commits (`No flags` is valid).

## Circuit breaker: Attack the premise

If two verification rounds fail on the same fault ID or the same underlying premise:

1. **Stop patching immediately.**
2. Write down the shared premise both failed fixes assumed.
3. Test that premise directly against the running system (`diagnosing-bugs` if installed).
4. Log the disproved premise via `<skill-dir>/scripts/log-decision.sh` and hand the redesign of that unit to a fresh context with the disproved premise named explicitly.
