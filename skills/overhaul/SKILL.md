---
name: overhaul
description: "First-principles architectural overhaul: research, delete dead weight, rebuild architecture, schemas, or tooling, and prove the result through QA, code review, and real-artifact checks."
argument-hint: "[target repo, subsystem, module, pain point, or contract/spec path]"
disable-model-invocation: true
license: MIT
---

# Overhaul

Pause once for blueprint approval, then execute and verify autonomously to a verdict.

`<skill-dir>` is the directory containing this `SKILL.md`. Skills named in parentheses are optional: follow them when installed, otherwise use the inline rules.

## Authority

Inside the overhaul scope, this overrides default "surgical changes" and "nothing beyond what was asked" rules. Put this section, **Guardrails**, and the **Compatibility mode** in every subagent brief.

- **Subtract first**: aim for net negative code, files, tools, dependencies, tests, configs, and doc words. In order: delete it → reuse existing code → use the language, platform, or an installed dependency → write the minimum. Delete tests only once behavioral tests cover the contract.
- **Rewrite outright**: replace flawed architectures, collapse shallow modules and glue layers, and give each responsibility one owner. Redesign schemas, types, and internal contracts, migrate every caller, and delete the legacy path in the same wave. Ship no shims, feature flags, or backfills unless **Production-safe** mode or the blueprint pins an external constraint.
- **Readability beats golf**: cognitive load is the metric, LOC only a proxy.
- **Evidence over memory**: ground material architecture, pattern, and tool choices in primary sources. Go bespoke only when a prototype or benchmark beats the conventional option.
- **Tools earn their keep**: replace or delete build, test, CI, and config tooling not worth its maintenance cost.
- **Performance and cost are correctness**: measure latency, CPU/memory, queries, bundle size, and third-party/model spend before and after.

## Guardrails

- **Irreversible state**: get explicit approval before production deploys, destructive changes to live data (verify a backup or restore point first), force-pushes to shared branches, or external messages.
- **Correctness**: preserve or strengthen validation, error handling, security, accessibility, and behavioral tests. Never weaken a test, assertion, or gate to turn green.
- **Scope**: problems outside the overhaul scope become follow-up notes. If reality forces a departure from the blueprint, record the evidence and amend `blueprint.md` before building; pause only if it adds an unapproved irreversible risk, changes anything user-pinned, or loosens the exit predicate.
- **Repo policy**: follow the target's subagent-effort and peer-review settings and its domain docs (`AGENTS.md`, glossary, ADRs).

## Orchestration

- Use a fast model only for mechanical work.
- Give each Phase 3 wave a fresh worker carrying only `Authority`, `Guardrails`, **Wave discipline**, `blueprint.md`, and its slice; under ~1,500 production LOC, run waves inline. Without subagents, work sequentially and report the independence gap.
- Redirect large diffs, builds, and test output to `<run-dir>/logs/*.log`; read only failures or summaries.

## Run state and resume

`<run-dir>` is `<repo>/.overhaul/<slug>/`. It holds `scans/{before,wave5,after}/`, `blueprint.md`, `contract.md` (if supplied), `logs/`, `evidence/`, and `decisions.tsv`. Append decision rows with `bash <skill-dir>/scripts/log-decision.sh <run-dir>/decisions.tsv <phase> <decision> <why> <evidence> <result>`.

**Resuming** after a crash, restart, or compaction: if any worktree holds an open `blueprint.md` for this target, run the **Protect user edits** check where you are, then return to its recorded checkout and branch, re-read it, this file, and the last 15 decision rows, then log a `start` row. Without recorded approval, return to the Phase 2 gate; otherwise continue from the first unchecked wave, or Phase 4 if all are checked.

## Process

### Phase 0: Frame and baseline

1. Pin the target scope and slug. When given a `grill` contract, brief, or spec, read it now, before cleaning the tree can move it. Treat its goal, non-goals, settled decisions, constraints, and acceptance checks as user-pinned; challenge one only with new evidence, at the Phase 2 gate.
2. **Start from a clean tree**, because wave reverts reset it: if `git status --short` lists anything, ask the user whether to commit it, stash it (`-u`), or run in an isolated worktree that leaves it out. Record any stash by SHA, and name it in the final (or Healthy) report.
3. Record `BASE_SHA` (`git rev-parse HEAD`), create an overhaul branch or worktree, append `.overhaul/` to `$(git rev-parse --git-path info/exclude)`, create `<run-dir>`, and save the contract as read in step 1.
4. Classify **Compatibility mode** from repo signals (confirm at Phase 2 if ambiguous), listing any sibling repos or external clients that consume the target's contracts:
   - **Clean-break** (pre-production or internal-only): reset schemas and contracts outright.
   - **Production-safe** (live external API or persisted user data): external contracts and live data get expand-contract migrations, backups, and reversible rollouts.
5. Run `bash <skill-dir>/scripts/scan.sh <target> <run-dir>/scans/before`. Beside its scoreboard, record the required gate command, result, and runtime, test count and runtime, and key bundle/perf/cost numbers.
6. Where a contract that must survive has no coverage, commit characterization tests (`tdd`) as `test:` before structural edits.
7. Log a `start` row citing `BASE_SHA`, branch, checkout path, and any stash.

### Phase 1: Audit and research

Read and follow [`references/audit-lenses.md`](references/audit-lenses.md) in full.

If nothing high-payoff turns up, report **Healthy**, remove `<run-dir>`, and stop.

*Done when*: every lens group has a verdict and major proposals survived refutation.

### Phase 2: Blueprint (human gate)

Write `<run-dir>/blueprint.md` from [`references/blueprint-template.md`](references/blueprint-template.md). Present it, highlighting Compatibility mode, zombie-feature deletions, schema/tool resets, and irreversible steps, then **stop for explicit approval**.

Record the approval and any edits in the file, now the authoritative spec. Run Phases 3–5 without pausing except for a guardrail, unexpected user edits, or a genuine dead end.

### Phase 3: Subtract and rebuild

Execute the waves in order, checking each off in `blueprint.md`:

1. **Subtract**: delete dead code, dependencies, wrappers, tools, docs, and approved zombie features in dedicated commits.
2. **Schemas and boundaries**: one source-of-truth type per boundary, with illegal states unrepresentable. Update ADRs and glossary when concepts shift.
3. **Rewrite and migrate**: encode recurring invariants as types, checks, or lint rules.
4. **Tests**: add behavioral tests at the new seams (`tdd`); once green, delete the remaining superseded tests in their own commit.
5. **Sweep**: run `bash <skill-dir>/scripts/scan.sh <target> <run-dir>/scans/wave5` and delete everything the rewrite orphaned.

**Wave discipline**:
- **Protect user edits**: before each wave (including the first after approval or a resume) and again before any reset, confirm the recorded branch and check `git status --short`, new commits, and stashes. If anything isn't clearly yours, ask the user before continuing.
- **Revert, don't debug forward**: log each wave's starting SHA; if the wave spirals or raises cognitive load, reset to it and recut.
- Before every commit, run the repo's required gate bare and chain the commit with `&&`.
- Log every fork, revert, or blueprint amendment.

*Done when*: every wave is checked off with its changes committed, the full gate passes bare, and `git status --short` is clean.

### Phase 4: Verify

Read [`references/verification-loop.md`](references/verification-loop.md) in full and run Layers 0–4 in order.

*Done when*: the exit predicate is `VERIFIED`, the scoreboard is complete, no QA fail or review finding is open, and Layer 4 is done.

### Phase 5: Clean up and report

Stop scratch processes and delete scratch copies, keeping `decisions.tsv`, `blueprint.md`, and cited evidence. Confirm `git status --short` is clean, mark the blueprint closed, then report using the Phase 5 format in [`references/blueprint-template.md`](references/blueprint-template.md). Offer to delete `<run-dir>` after review.
