---
name: build
description: "Execute engineering work from a goal, grill contract, or ticket with lean principles, verifiable slices, compaction-safe state, and independent skeptical verification."
argument-hint: "[goal, contract/spec path, or issue reference]"
disable-model-invocation: true
license: MIT
---

# Build

Works from a goal, a `brief` prompt, a `grill` contract, or an issue reference. When given a ticket, PR, or parent issue, read [`references/trackers.md`](references/trackers.md) first.

## Operating principles

Apply without ceremony:

- **Data-shape-first**: settle core types, state transitions, and boundary schemas before branching logic; validate at boundaries and trust internal types.
- **Subtract-first**: delete dead code and collapse needless layers before adding; prefer the smallest diff that cleanly resolves the root cause.
- **Root-cause**: reproduce defects and trace symptoms to the first invalid state instead of papering over them with guards.
- **Spike-to-settle**: resolve empirical tradeoffs (API behavior, tooling, perf) by running a quick check instead of guessing or asking the user.
- **Attack-the-premise**: after two failed attempts sharing an assumption, write that assumption down and test it directly before writing a third fix.
- **Build-the-lever**: for repetitive sweeps or non-trivial proof, write a small runnable check.
- **Prove-on-real-artifact**: verify running behavior, not proxies or "it compiles".

## Autonomy & guardrails

- Proceed autonomously on reversible internal choices (file layout, helper boundaries, test seams, local commands).
- Pause for explicit human approval before irreversible actions (deploys, live data deletion, force-pushes to shared branches, external messages), breaking external contracts, or when two spec criteria directly contradict each other.
- When delegating, use a **fast** tier for mechanical scans/edits, a **reasoning** tier for subtle design and fixes, and a **cross-family** model for any configured external peer review.

## Process

### 1. Frame, baseline, and contracts

**Resuming** (after compaction or a restart): look for an unfinished `.sstack/build/*/state.md` at the repo root naming this branch and goal. If one matches, follow [`references/resume.md`](references/resume.md). With no match, start fresh:

1. Restate the goal, lane, and smallest plan in 3–5 lines:
   - **Investigate**: read-only diagnosis (make zero code edits; skip Phases 2–3 and report root cause + evidence).
   - **Build / Fix**: behavior addition or defect fix.
   - **Refactor**: behavior-preserving restructuring.
2. For code-changing lanes (`Build / Fix`, `Refactor`):
   - On the default branch or a detached HEAD, create a feature branch matching repo conventions (`git switch -c` carries uncommitted edits over); on another goal's branch, ask whether to stack. Then record `BASE_SHA` (`git rev-parse HEAD`).
   - Record any paths already dirty in `git status --short --untracked-files=all` as **pre-existing**: the user's work, left exactly as it is, staged or not. If a slice must edit one, ask first, including whether their edits may be committed with it; once approved, drop it from the list.
   - Append `.sstack/` to `$(git rev-parse --git-path info/exclude)` and create `<run-dir>` = `<repo>/.sstack/build/<slug>/`. Keep the contract separate from generator state:
     - **Contract**: reuse a spec already in the repo; otherwise copy the supplied contract unchanged to `<run-dir>/contract.md`, or write an immutable one there with `Goal`, `Non-goals`, `Constraints`, `Default-FAIL acceptance checks`, and `Proof surface`.
     - **Generator state**: write `<run-dir>/state.md` holding the goal, `BASE_SHA`, branch, pre-existing dirty paths, lane, contract path, settled decisions, a slice checklist, and the current phase and verification round. Update it after each slice and round; mark it finished at handoff. If another goal owns the folder, change the slug.

*Done when*: lane and plan are stated (and for code-changing lanes, `BASE_SHA`, branch, contract path, and state file exist).

### 2. Verifiable slice loop

Break work into small, independently verifiable slices:

- **TDD / Characterization**: for new behavior or bug fixes, load and follow `tdd` (if installed): write a behavioral test at the affected seam, watch it fail for the expected reason, and record that command and failure in the state file before implementing. Docs, config, mechanical, and behavior-preserving edits are exempt; if a test is impractical, record why and the substitute check. For refactors without coverage, pin current behavior with characterization tests in a dedicated `test:` commit first, then commit structural edits as `refactor:` with existing tests untouched.
- **Adaptive delegation**: keep tightly coupled single-slice edits in one owner; spawn **fresh subagents** for parallel disjoint slices, bulky reads/investigations, or heavy logs—pass only the goal, file pointers, contract path, slice scope, pre-existing paths to leave alone, and the TDD rule above. They edit, run focused checks, and return the failing and passing runs; you record, gate, and commit.
- **Docs alignment**: when integrating fast-moving frameworks, SDKs, or APIs, load and follow `canonical` (if installed) to verify current patterns before finalizing.
- **Slice gate & commit**: run focused checks during iteration; run the repository's required gate bare and chain the commit with `&&` so a red check stops it. If the user had paths staged, commit only yours: `git add` new files, `git commit … -- <slice paths>`, then `git add` them again in case a hook reformatted them. Land small, logical commits referencing any active issue (`#N`, `TEAM-123`).

*Done when*: every slice in the state file is committed with its failing run or exemption recorded, the required repo gate passes bare, and `git status --short --untracked-files=all` lists only pre-existing paths or new user edits.

### 3. Independent skeptical verification

Never self-certify a non-trivial change in the context that wrote it. A trivial mechanical or doc fix may skip this phase once repo checks pass; note why in Phase 4.

1. Spawn a fresh, read-only subagent with the repo path, `BASE_SHA`, the **Contract path** (not the generator state file), any pre-existing dirty paths (as out of scope), and any running preview URL/startup command—with **no implementation summary and no suggested verdict**. Have it load and follow `verify` via the host's skill mechanism (or read sibling `../verify/SKILL.md`); if `verify` is unavailable, instruct it inline to run Default-FAIL read-only evaluation on real artifacts. (If the host lacks subagents, run `verify` yourself and state the independence gap.)
2. For high-risk, multi-module, or security-sensitive diffs, also run independent `qa` and `code-review` passes when installed; `verify` still owns spec fidelity.
3. **Disposition every finding**:
   - Verified defect or spec gap → fix test-first, commit, and re-run `verify` (passing `BASE_SHA` and any user-approved criterion changes, plus the failed criteria and fix range for a scoped re-check).
   - If two verification rounds fail on the same premise, stop patching, invoke **Attack-the-premise**, and reassess (or escalate to the user if blocked).
   - Finding contradicting the spec, showing a criterion is wrong, caused externally, or judged intentionally deferred → ask the user with crisp options (`O1`, `O2`, ... + recommendation & tradeoff), then record the accepted decision in the state file (and on any issue).

*Done when*: `verify` returns `PASS` with zero unresolved P0/P1 findings—or any remaining `BLOCKED` criterion or waived finding has explicit user acknowledgement recorded in the state file.

### 4. Handoff

Report briefly (lead with what changed for the user):
- **Goal & commits**: branch, `BASE_SHA..HEAD`, and slice commits
- **Verification**: `verify` verdict line + observed evidence per check (and any `qa`/`code-review` verdicts or trivial-skip note)
- **Decisions, artifacts & open items**: notable tradeoffs, `<run-dir>` and pre-existing uncommitted paths (`ship-clean` needs both), and any blocked checks or user questions
- **Next step**: leave tracker issues open until merged; suggest invoking `ship-clean` using the host's skill syntax.
