# Audit Lenses and Research Protocol

Reference for Phase 0–1 of `/overhaul`. Maximize deletion and architectural clarity while keeping token spend low.

## Step 0: Mechanical scan (`scripts/scan.sh`)

Run once in Phase 0 before spawning analytical subagents:

```bash
bash <skill-dir>/scripts/scan.sh <target> <run-dir>/scans/before
```

If the stack uses a local dead-code, cycle, or unused-dep tool that `scan.sh` did not auto-run (e.g., `madge`, `depcheck`, `cargo-udeps`, `go vet`, `deadcode`), run it once with output redirected to `<run-dir>/scans/before/` and append a 5-line summary to `repo-map.md`. Every Phase 1 subagent starts from `repo-map.md` instead of re-exploring the tree.

## Step 1: Greenfield inversion (zero-based architecture)

Before inspecting existing modules for local flaws, answer:

> *"If we built this exact product today from scratch using current language, runtime, and platform primitives, what 3–5 files or modules would exist?"*

Compare that minimal map against `repo-map.md`. Every existing module, wrapper, abstraction, config, tool, or doc outside the greenfield map is **guilty until proven necessary** by a concrete requirement or constraint.

## Step 2: Adaptive lens audit

- **Small target (<~1,500 production LOC)**: run all three groups in one pass; no multi-agent fan-out.
- **Medium / large target**: fan out **at most 3 fresh read-only subagents** in parallel (one per merged group below), each given `repo-map.md`, the greenfield sketch, `Authority`, `Guardrails`, and Compatibility mode. Cap each subagent's returned summary at **400 words** (`file:line` + verdict + payoff; write full notes to `<run-dir>/evidence/audit-<group>.md` if needed).

### Group A: Architecture, glue collapse, schemas, and deletion
- **Architecture and seams** (`codebase-design` if installed): shallow modules whose interface is nearly as complex as their implementation; apply the deletion test (if removing a module makes complexity vanish, delete it). Hunt information leakage (especially back-door leakage), god objects, circular deps, change amplification, and glossary/ADR drift.
- **Glue and layer collapse**: DTOs, mappers, adapters, serializers, duplicate validators, and ORM→domain→wire→UI copies. Target one source-of-truth schema/type driving every boundary.
- **Schemas and state**: redundant tables/columns, stringly-typed boundaries where illegal states are representable, scattered lifecycle booleans better modeled as an explicit state machine, discriminated union, or lookup table.
- **Semantic deadness & zombie features**: dead features, one-caller wrappers, speculative configurability, compatibility shims, and whole layers that disappear under the greenfield sketch. Flag **zombie user-facing features** (dead endpoints, uncalled CLI subcommands, dormant UI flows, orphan cron jobs) as explicit deletion candidates for human approval—never silently delete user-facing features, and never waste tokens rewriting dead ones.

### Group B: Tools, platform fit, repo hygiene, and performance/cost
- **Tools and platform fit**: hand-written code duplicating built-in language, runtime, framework, or platform features; bloated, overlapping, deprecated, or high-maintenance libraries and dev/build/test/lint tools. Identify superior platform primitives, vetted replacements, or tiny purpose-built levers that replace heavy tooling or manual rules.
- **Repo hygiene and infra**: bloated `package.json`/Makefile scripts, redundant or slow CI workflows, overlapping build/TS/bundler/Docker/Nix configs, dead `.env` keys, and stale fixtures or snapshots.
- **Performance and cost**: hot-path latency, N+1 or chatty queries, redundant round trips, cold-start overhead, CPU/memory spikes, bundle bloat, and third-party or LLM API spend. Require a measurement or concrete complexity proof; reject unmeasured micro-optimizations.

### Group C: Failure modes, security, test suite, and docs/sediment
- **Failure modes and security**: trust-boundary validation, auth/tenant isolation, secret and PII handling. Every stateful, concurrent, retryable, paid, or external-I/O flow gets an explicit failure-mode table (crash/deploy mid-step, retry, timeout, concurrency, duplicate paid call, partial write), required behavior, and runnable test.
- **Test-suite overhaul**: brittle, mock-heavy, implementation-coupled unit tests to delete once behavioral/integration tests at the deepened seams cover the contract; slow or redundant test harnesses and fixtures to collapse.
- **Docs and steering sediment**: stale, contradictory, or trivial docs, old plans, superseded ADRs, bloated `AGENTS.md`/steering prose, and code-restating comments. Target lower `wc -w`; convert enforceable prose rules into checks, types, or lints.

## Evidence bar and Healthy fast-exit

Every finding requires:
- Concrete evidence (`file:line`, static-scan entry, failing case, measurement, or primary source),
- Observable symptom or measurable payoff (LOC/concept deletion, change amplification, cognitive load, unknown unknowns, latency/cost, or defect risk),
- Checkable done-criterion.

Drop structural preferences with no observable symptom. **`Healthy` is a valid verdict**: if every lens group comes back healthy or minor-only, report `Healthy` and stop before Phase 2. With a supplied contract, `Healthy` also requires its acceptance checks to pass already. Name any branch, worktree, or stash left behind.

## Research, invention, and dependency vetting

For every material architectural, schema, pattern, or tool decision:

1. **Primary sources first** (`research` if installed): official specs, RFCs, framework/runtime docs, benchmarks, and postmortems. Cite exact sources in the blueprint rather than arguing from memory.
2. **Fit over fashion**: newest is never a reason. Adopt what is stable and removes code, risk, latency, or cost.
3. **Competing designs**: for high-impact or contested choices, produce at least two materially different options (e.g., industry-standard vs bespoke, or two distinct module/data shapes; use `codebase-design` or `arena` if installed).
4. **Prototype to settle fit**: when proposing a bespoke pattern, unfamiliar tool, or perf win, run a throwaway spike (`prototype` if installed) and measure head-to-head against the conventional option before adopting. Record hard-to-reverse choices in an ADR.
5. **Dependency vetting** (`dependency-vetting` if installed; otherwise apply this standalone checklist before adding or upgrading any package):
   - Verify exact package name against the official project repo/docs (guard against typosquatting and hallucinated names).
   - Check maintenance health (recent releases, maintainer reputation, open critical issues/CVEs) and license compatibility.
   - Check transitive dependency count and bundle/runtime weight—reject heavy dependencies when the platform or <30 lines of clear code wins.
   - Pin via the repo's lockfile; never bypass integrity checks.

## Refutation pass

Before any large rewrite, schema reset, bespoke pattern, or tool swap enters `blueprint.md`, run one fresh high-reasoning subagent tasked with **refuting** the major proposals:

- Attack hidden migration traps, uncounted operational/maintenance cost, subtle contract breaks, and failure modes.
- Check whether a simpler deletion or native platform feature achieves most of the payoff with less risk.

A proposal enters `blueprint.md` only after answering every refutation with evidence.
