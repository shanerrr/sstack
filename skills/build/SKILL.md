---
name: build
description: "Execute engineering work from a goal, grill contract, or ticket with lean principles, verifiable slices, compaction-safe state, and independent skeptical verification."
argument-hint: "[goal, contract/spec path, or issue reference]"
disable-model-invocation: true
license: MIT
---

# Build

Autonomous daily-driver execution harness. Works directly from a 1-sentence goal, a `brief` prompt, a `grill` contract, or an issue reference. When given a ticket, PR, or parent issue, read [`references/trackers.md`](references/trackers.md) first; otherwise skip it.

## Operating principles

Apply these judgment levers without ceremonial overhead:

- **Data-shape-first**: settle core types, state transitions, and boundary schemas before branching logic; validate at boundaries and trust internal types.
- **Subtract-first**: delete dead code and collapse needless layers before adding; prefer the smallest diff that cleanly resolves the root cause.
- **Root-cause**: reproduce defects and trace symptoms to the first invalid state instead of papering over them with guards.
- **Spike-to-settle**: resolve empirical tradeoffs (API behavior, tooling, perf) by running a quick check instead of guessing or asking the user.
- **Attack-the-premise**: after two failed attempts sharing an assumption, write that assumption down and test it directly before writing a third fix.
- **Build-the-lever**: for repetitive sweeps or non-trivial proof, write a small runnable check or script that any reviewer can rerun.
- **Prove-on-real-artifact**: verify the running behavior on its matching surface, not proxies or "it compiles".

## Autonomy & guardrails

- Proceed autonomously on reversible internal choices (file layout, helper boundaries, test seams, local commands). Surface your decision and rationale in the final report.
- Pause for explicit human approval before irreversible actions (deploys, live data deletion, force-pushes to shared branches, external messages), breaking external contracts, or when two spec criteria directly contradict each other.
- Match model effort to the job when delegating: use a **fast** tier for mechanical scans/edits, a **reasoning** tier for subtle design/logic/fixes, and a **cross-family** model when running an external peer review if configured.

## Process

### 1. Frame, baseline, and contracts

1. Restate the goal, lane, and smallest plan in 3–5 lines:
   - **Investigate**: read-only diagnosis (make zero code edits; skip Phases 2–3 and report root cause + evidence).
   - **Build / Fix**: behavior addition or defect fix.
   - **Refactor**: behavior-preserving restructuring.
2. For code-changing lanes (`Build / Fix`, `Refactor`):
   - Record `BASE_SHA` (`git rev-parse HEAD`). When on the default branch, create a clean feature branch matching repo conventions first.
   - Keep the **Verification Contract** cleanly separated from generator state so no implementation framing leaks to the evaluator:
     - **Contract**: reuse the supplied spec/`grill` contract path directly, or write an immutable contract at `${TMPDIR:-/tmp}/build-<slug>-contract.md` preserving `Goal`, `Non-goals`, `Constraints`, `Default-FAIL acceptance checks`, and `Proof surface`.
     - **Generator state**: write `${TMPDIR:-/tmp}/build-<slug>-state.md` holding `BASE_SHA`, branch, lane, contract path, settled decisions, and a slice checklist. Update it after each slice for compaction recovery.

*Done when*: lane and plan are stated (and for code-changing lanes, `BASE_SHA`, branch, contract path, and state file exist).

### 2. Verifiable slice loop

Break non-trivial work into small, independently verifiable slices (a trivial single-file mechanical or doc edit may land in one slice after running required repo checks bare):

- **TDD / Characterization**: write failing behavioral tests at the affected seam for new behavior or bug fixes (`tdd` if installed). For refactors without coverage, pin current behavior with characterization tests in a dedicated `test:` commit first, then commit structural edits as `refactor:` with existing tests untouched.
- **Adaptive delegation**: keep tightly coupled single-slice edits in one owner; spawn **fresh subagents** for parallel disjoint slices, bulky reads/investigations, or heavy logs—pass only the goal, file pointers, contract path, and slice scope.
- **Docs alignment**: when integrating fast-moving frameworks, SDKs, or APIs, load and follow `canonical` (if installed) to verify current primary-source patterns before finalizing.
- **Slice gate & commit**: run focused checks during iteration; run the repository's required gate bare and chain the commit with `&&` so a red check stops it. Land small, logical commits referencing any active issue (`#N`, `TEAM-123`).

*Done when*: every slice in the state file is committed, the required repo gate passes bare, and `git status --short` is clean.

### 3. Independent skeptical verification

For non-trivial changes, never self-certify in the same context that wrote the code (for a trivial single-file mechanical/doc fix where repo checks pass bare, you may skip subagent verification and note why in Phase 4).

1. Spawn a fresh, read-only subagent with `BASE_SHA`, the **Contract path** (not the generator state file), and any running preview URL/startup command—with **no implementation summary and no suggested verdict**. Have it load and follow `verify` via the host's skill mechanism (or read sibling `../verify/SKILL.md`); if `verify` is unavailable, instruct it inline to run Default-FAIL read-only evaluation on real artifacts. (If the host lacks subagents, run `verify` yourself and state the independence gap.)
2. For high-risk, multi-module, or security-sensitive diffs, also run independent `qa` and `code-review` passes when installed.
3. **Disposition every finding**:
   - Verified defect or spec gap → fix test-first, commit, and re-run `verify` (passing `BASE_SHA` for full re-check, or the failed criteria + fix diff range for a scoped re-check).
   - If two verification rounds fail on the same premise, stop patching, invoke **Attack-the-premise**, and reassess (or escalate to the user if blocked).
   - Finding contradicting the spec, caused externally, or judged intentionally deferred → ask the user with crisp options (`O1`, `O2`, ... + recommendation & tradeoff), then record the accepted decision in `${TMPDIR:-/tmp}/build-<slug>-state.md` (and on the issue if one exists).

*Done when*: `verify` returns `PASS` with zero unresolved P0/P1 findings—or any remaining `BLOCKED` criterion or waived finding has explicit user acknowledgement recorded in the state file.

### 4. Handoff

Report concisely in short declarative sentences (lead with what changed for the user):
- **Goal & commits**: branch, `BASE_SHA..HEAD`, and slice commits
- **Verification**: `verify` verdict line + observed evidence per check (and any `qa`/`code-review` verdicts or trivial-skip note)
- **Decisions, artifacts & open items**: notable tradeoffs, temp contract/state paths created (so `ship-clean` can remove them), and any blocked checks or user questions
- **Next step**: leave tracker issues open until merged; suggest invoking `ship-clean` using the host's skill syntax when ready to PR and merge.
