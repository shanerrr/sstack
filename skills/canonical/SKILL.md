---
name: canonical
description: "Refine or review code to the canonical, performant pattern from live official docs. Use when integrating fast-moving frameworks, packages, or APIs, or when asked to modernize code or match current best practice."
argument-hint: "[file, diff, symbol, or 'review']"
license: MIT
---

# Canonical

1. **Pin scope, mode, and versions**: Resolve target (files, diff, or recent edits) and mode — **Apply** (default) or **Review** (read-only when asked to review). Read manifests/lockfiles to pin exact installed runtime, framework, and package versions.
2. **Ground in primary sources**: Verify every non-trivial framework, package, or API usage against live **primary sources** (official docs, specs, changelogs) for its pinned version, plus installed types/source. Cite only sources read in this run; if live lookup is unavailable, state the **offline gap**.
3. **Audit four axes** (within repo conventions and ADRs):
   - **Modern native**: replace deprecated APIs, legacy patterns, and hand-rolled glue with current language, platform, or framework primitives.
   - **Performant**: eliminate avoidable round trips, N+1s, waterfalls, redundant work, hot-path allocations, blocking I/O, or excess bundle/payload weight.
   - **Minimal**: collapse needless wrappers and indirection into direct, readable control flow.
   - **Boundary-safe**: align types, validation, timeouts/cancellation, error handling, concurrency, and cleanup with official guidance.

   Keep only **material** doc-backed, performance, structural, or correctness gains; if none exist, report **Canonical** with verified versions and stop.
4. **Apply and verify (or report)**:
   - **Apply**: edit within scope and run relevant typecheck, lint, test, or benchmark checks until **green** (undo only your own edits that fail checks, never a whole file the user may have changed; keep existing tests/types intact, and state any verification gap). Pause for approval before breaking external contracts, altering schemas/migrations, adding dependencies, or widening into a multi-module rewrite.
   - **Review**: output concrete replacement code and leave files untouched.

## Output

- **Verdict**: `Canonical` | `Refined` | `Findings (review)`
- **Versions & sources**: pinned versions and primary doc URLs/files read (or `offline gap`)
- **Changes / findings**: file/symbol, improvement, and doc or perf basis
- **Verification**: commands run and pass/fail (Apply mode)
