---
name: overhaul
description: "First-principles architectural overhaul: research deeply, delete dead weight, redesign and rewrite architecture, schemas, or tooling, and prove the result through a hybrid QA, code-review, and real-artifact verification loop."
argument-hint: "[target repo, subsystem, module, or pain point]"
disable-model-invocation: true
license: MIT
compatibility: "Standalone on any git repository with bash/POSIX shell. Automatically accelerates with optional installed skills (qa, code-review, dependency-vetting, research, prototype, tdd, codebase-design, arena, show-me-your-work, diagnosing-bugs) when available."
---

# Overhaul

Redesign and rebuild a target from first principles so the result is simpler, smaller, faster, and structurally sound. Pause once to approve the overhaul blueprint, then execute and verify autonomously to a falsifiable verdict.

Works standalone. When an optional skill named in parentheses (`qa`, `code-review`, `dependency-vetting`, `research`, `prototype`, `tdd`, `codebase-design`, `arena`, `show-me-your-work`, `diagnosing-bugs`) is installed in your host, load and follow it; otherwise follow the inline standalone rules in `references/`.

## Authority

Overrides default "surgical changes" and "nothing beyond what was asked" rules inside the overhaul scope. Include this section, **Guardrails**, and the active **Compatibility mode** in every subagent brief so workers do not fall back to incremental patching.

- **Rewrite and restructure**: replace flawed architectures, collapse shallow modules and glue layers (DTOs, mappers, duplicate validators), reorganize directories, and move each responsibility to one clear owner.
- **Reset cleanly (respecting Compatibility mode)**: redesign schemas, data models, types, and internal contracts outright. Migrate every caller and delete legacy paths in the same wave. Ship zero compatibility shims, feature flags, or backfills unless **Production-safe** mode or the blueprint pins an external compatibility constraint.
- **Subtract before adding**: aim for net negative code, files, tools, dependencies, tests, configs, and doc words. Apply in order: delete it → reuse existing code → use the language, platform, or an installed dependency → write the minimum. Delete dead code, one-caller wrappers, speculative abstractions, brittle implementation-coupled tests (once behavioral seam tests cover the contract), stale/trivial docs, and redundant comments.
- **Readability beats line-count golf**: cognitive load is the metric; LOC is only a proxy. Reject diffs that save lines through dense ternaries, clever one-liners, or hidden control flow.
- **Research relentlessly, invent when standard falls short**: ground every material architecture, pattern, or tool choice in primary sources (specs, official docs, benchmarks, failure reports). Adopt industry-standard patterns when they fit; design a bespoke pattern or small purpose-built lever when the conventional answer is clumsy, proved by a throwaway prototype or benchmark against the conventional option.
- **Replace or delete tools and repo sprawl**: audit build, test, lint, CI, runtime, config, and third-party tools. Swap bloated or hand-rolled tooling for superior platform features or vetted replacements, or delete tools, scripts, and configs that fail to earn their maintenance cost.
- **Performance and cost are correctness**: treat latency, CPU/memory, round trips, queries, bundle size, and third-party/model spend as first-class constraints, measured before and after.

## Guardrails

- **Protect irreversible state**: pause for explicit human approval before production deploys, destructive changes to live/production data (recording a verified backup or point-in-time restore first), force-pushes to shared branches, or external messages.
- **Keep correctness intact**: preserve or strengthen validation, error handling, security, accessibility, and meaningful behavioral tests. Never weaken a test, assertion, or gate to turn green.
- **Stay inside the blueprint**: unrelated problems outside scope become follow-up notes or issues, not unapproved diff. When reality forces a blueprint departure inside scope, record the evidence and amend `blueprint.md` before building (pause only if it adds an unapproved irreversible risk or breaks a user-pinned constraint).
- **Honor repository policy**: follow the target repo's configured subagent effort, peer-review policy (e.g. `docs/agents/cross-model.json`), and domain docs (`AGENTS.md`, glossary, ADRs).

## Token and orchestration discipline

- **Mechanical before LLM**: run `bash <skill-dir>/scripts/scan.sh <target> <run-dir>/scans/before` once in Phase 0 to build `repo-map.md` and `scoreboard.txt`. Subagents read `repo-map.md` instead of re-globbing the tree.
- **Adaptive fan-out**: targets under ~1,500 production LOC run a single audit pass; larger targets fan out to at most 3 merged read-only lens subagents capped at <400 words each.
- **Model tiering**: use a fast/cheap model for mechanical legwork (static scans, reference counts, mechanical renames, log scraping) and a high-reasoning model for greenfield design, refutation, subtle rewrites, QA, and adversarial review.
- **Fresh workers per wave**: spawn a fresh worker for each Phase 3 wave carrying only `Authority`, `Guardrails`, `blueprint.md`, and its wave slice—never drag Phase 1 transcripts into edits or verification.
- **File-backed logs**: redirect large diffs, builds, and test outputs to `<run-dir>/logs/*.log` and read failures or summaries only.

## Continuity and resume

Store durable run state in `<repo>/.overhaul/<slug>/` (append `.overhaul/` to `<repo>/.git/info/exclude` so git ignores it without editing `.gitignore`):
- `scans/before/` and `scans/after/` (`scoreboard.txt`, `repo-map.md`, `static-scan.log`)
- `blueprint.md` (with `- [ ]` wave checkboxes)
- `decisions.tsv` (append via `bash <skill-dir>/scripts/log-decision.sh`)
- `logs/` and `evidence/`

**Resuming after a crash, restart, or context compaction**: if `<repo>/.overhaul/<slug>/blueprint.md` already exists, re-read this `SKILL.md`, `blueprint.md`, and the last 15 rows of `decisions.tsv`. Log a `start` row, skip checked-off waves, and continue from the first unchecked wave.

## Process

### Phase 0: Frame, classify, and baseline

1. Pin the target scope and slug. Record `BASE_SHA` (`git rev-parse HEAD`), create an overhaul branch (or isolated worktree), add `.overhaul/` to `.git/info/exclude`, and create `<repo>/.overhaul/<slug>/`.
2. Classify **Compatibility mode** (infer from repo signals, or confirm at Phase 2 if ambiguous):
   - **Clean-break (pre-prod / internal-only)**: reset schemas and contracts outright; zero shims or backfills.
   - **Production-safe (live external API / persisted user data)**: internal rewrites remain zero-shim; external contracts and live data require expand-contract migrations, backups/PITR, and reversible rollouts.
   If the target exports contracts consumed by sibling repos or external clients, list those consumers now.
3. Run `bash <skill-dir>/scripts/scan.sh <target> <run-dir>/scans/before`. Record the required gate command, gate pass/fail & runtime, test count & runtime, and key bundle/perf/cost numbers alongside `scoreboard.txt`.
4. Pin surviving behavioral contracts: if a contract that must survive has zero test coverage, commit characterization tests (`tdd`) as `test:` before structural edits.
5. Initialize `decisions.tsv` via `bash <skill-dir>/scripts/log-decision.sh <run-dir>/decisions.tsv start ...`.

*Done when*: `BASE_SHA`, Compatibility mode, `scans/before/repo-map.md`, baseline scoreboard, surviving-contract pins, and `decisions.tsv` exist.

### Phase 1: Greenfield inversion, audit, and research

Read [`references/audit-lenses.md`](references/audit-lenses.md) in full before starting.

1. **Greenfield inversion**: sketch the minimal 3–5 module architecture you would build from scratch today using current platform primitives. Treat everything outside that sketch as guilty until proven necessary.
2. **Adaptive audit**: audit all three merged lens groups from `repo-map.md`, including zombie-feature surfacing (dead endpoints, unused CLI commands, dormant UI flows).
3. **Healthy fast-exit**: if the target is already clean, well-bounded, and lean with no high-payoff changes, report **Healthy**, clean up `.overhaul/<slug>/`, and **stop**.
4. **Deep research, competing designs, & vetting**: research every major architecture, schema, pattern, or tool choice from primary sources (`research`). For high-impact, bespoke, or contested choices, produce at least two materially different designs (`codebase-design` / `arena`), benchmark or spike uncertain choices (`prototype`), and vet every added or upgraded dependency (`dependency-vetting` or the standalone checklist in `references/audit-lenses.md`).
5. **Refutation pass**: run one fresh high-reasoning subagent to attack the major proposals' premises, migration traps, costs, and simpler deletion alternatives before accepting them.

*Done when*: greenfield sketch exists, every lens group has a verdict, zombie features are flagged, major proposals survived refutation, and every new dependency is vetted (or verdict is `Healthy` and the run ends).

### Phase 2: Overhaul blueprint (Human Gate)

Read [`references/blueprint-template.md`](references/blueprint-template.md) and write `<run-dir>/blueprint.md` (tight and scannable in ~2 minutes; save bulky research/notes to `<run-dir>/evidence/`).

Present the blueprint concisely and **stop for explicit human approval** (explicitly highlighting Compatibility mode, zombie-feature deletion candidates, schema/tool resets, and any irreversible steps). Once approved, `blueprint.md` is the authoritative spec for both implementation and verification; run Phases 3–5 autonomously without pausing except for unapproved irreversible actions or a genuine dead end.

*Done when*: the user explicitly approves `blueprint.md` (with any edits recorded in the file).

### Phase 3: Subtract and rebuild

Execute the approved waves in order using fresh workers per wave, checking off each wave in `blueprint.md` as it lands:

1. **Subtract first**: delete dead code, unused exports/deps, trivial wrappers, obsolete tools/configs, approved zombie features, and stale/trivial docs in dedicated commits before building on the cleaner base.
2. **Schemas, types, and boundaries**: encode domain invariants in one source-of-truth schema/type per boundary so illegal states are unrepresentable; update or supersede ADRs and glossary entries when domain concepts shift.
3. **Rewrite, collapse, and migrate in one wave**: rebuild modules, collapse redundant glue layers, migrate all callers, and delete legacy APIs immediately. Encode recurring invariants as checks, lint rules, types, or small levers.
4. **Test-suite overhaul**: write behavioral/integration tests at the deepened seams (`tdd`), then delete superseded implementation-coupled unit tests and redundant fixtures in their own commit once the new tests are green.
5. **Post-rewrite subtraction sweep**: re-run `scripts/scan.sh` and delete everything the rewrite just orphaned (dead exports, unused deps, orphan files/configs/scripts, trivial comments, stale docs).

**Wave discipline**:
- Before each wave, record its pre-wave SHA in `decisions.tsv`. **Revert, don't debug forward**: if a wave spirals or increases cognitive load, reset to the pre-wave SHA and take a cleaner cut.
- Before every commit, run the repository's required gate bare and chain the commit with `&&` so a red check stops it.
- Log every material fork, pivot, revert, or blueprint amendment via `scripts/log-decision.sh`.

*Done when*: every blueprint wave and the post-rewrite subtraction sweep are checked off and committed, the full repo gate passes bare, and `git status --short` is clean.

### Phase 4: Hybrid verification

Read [`references/verification-loop.md`](references/verification-loop.md) in full before starting.

Follow the strict cheap-to-expensive funnel—never launch Layer `N+1` until Layer `N` is 100% green:

0. **Layer 0 — Static, hygiene, & suite gate**: dead-code/unused-dep re-scan clean, lockfile/secret/CI-permission check clean, typecheck/lint/build/tests green bare.
1. **Layer 1 — Real-artifact proof & baseline delta**: re-run `scripts/scan.sh <target> <run-dir>/scans/after`, verify every exit predicate on the built/running artifact, run surviving-contract equivalence checks, and run targeted single-clause mutation/break checks on rewritten logic.
2. **Layer 2 — Independent QA loop**: fresh-context QA (`qa` or standalone protocol) driving the real running program against `blueprint.md`, tracking fails by persistent fault ID, fixing test-first, and rerunning scoped follow-ups until zero fails.
3. **Layer 3 — Three-axis code review**: independent Standards, Spec (against `blueprint.md`), and Adversarial review (`code-review` or standalone protocol); fix every verified finding and run scoped follow-up verification on fix commits.
4. **Layer 4 — Trail & whole-system sanity audit**: audit `decisions.tsv` against git history and evidence paths (`show-me-your-work` or standalone check), then run one fresh reviewer that built none of the overhaul to produce the `Attention` flags.

**Circuit breaker**: two failed verification rounds on the same fault ID or shared premise halt patching. Write the shared premise down, test it directly (`diagnosing-bugs`), and hand the redesign to a fresh context with the disproved premise named explicitly.

*Done when*: exit predicate is `VERIFIED`, before/after scoreboard is complete, QA has zero fails, code review has zero unresolved findings, and Layer 4 audit finished.

### Phase 5: Cleanup and final report

1. Stop all scratch processes and delete temporary scratch copies/builds while keeping `decisions.tsv`, `blueprint.md`, and cited evidence files (move/commit only if requested; otherwise print their paths and offer to delete `<run-dir>` once reviewed). Confirm `git status --short` is clean.
2. Output the final report using the scoreboard template in [`references/blueprint-template.md`](references/blueprint-template.md):
   - **Exit predicate verdict**: `VERIFIED`, `NOT VERIFIED`, or `INCONCLUSIVE`
   - **Before / after scoreboard table**
   - **What changed**: deletions, layer collapses, rewrites, schema/contract resets, tool/CI swaps, ADRs
   - **Verification record**: every QA verdict line and every review verdict line with finding dispositions
   - **Decision trail & Attention**: trail path + Layer 4 flags naming the reviewer model/role
   - **Open items**: blocked scenarios or human decisions remaining
