# Blueprint and Scoreboard Templates

Reference for Phase 2 and Phase 5 of `/overhaul`. Keep the blueprint scannable in ~2 minutes; put lengthy benchmarks, research notes, and scan logs in `<run-dir>/evidence/`.

## Phase 2: `<run-dir>/blueprint.md`

```markdown
# Overhaul Blueprint: <target>

- **Base commit**: `<BASE_SHA>`
- **Compatibility mode**: `Clean-break` | `Production-safe`
- **External consumers**: none | `<repos/clients>`
- **Greenfield sketch (3–5 modules)**: <one-line list of target modules and single owners>

## 1. Exit predicate (falsifiable)
- [ ] Functional: <real-artifact checks that must pass>
- [ ] Structural: <seams collapsed, schemas unified, dead layers gone>
- [ ] Deletion target: <net negative code LOC, deps, configs, doc words>
- [ ] Perf / cost: <measured before -> target after, if applicable>

## 2. Deletions, resets, and zombie features
- **Delete outright**: <files, layers, glue/DTOs, obsolete tests, tools/deps, CI/configs, stale docs>
- **Zombie features (confirm delete vs keep)**: <dead endpoints, unused CLI commands, dormant UI flows, or "none">
- **Schema / contract resets**: <tables, types, wire shapes reset or migrated>

## 3. Target architecture, tools, and failure modes
- **Chosen design**: <concise shape + why it beats rejected alternative(s), citing primary sources>
- **Tool / dependency swaps**: <removed -> replaced with (vetted) or platform primitive>
- **ADRs**: <new or superseded ADR numbers/titles>
- **Fault boundaries & failure modes** (if stateful, concurrent, retryable, or external I/O):
  | Flow / Failure mode | Required behavior | Proving test |
  | --- | --- | --- |
  | <e.g., crash mid-write> | <idempotent recovery> | `<test path/name>` |

## 4. Surviving contracts vs intentional breaks
- **Surviving (must remain equivalent to `<BASE_SHA>`)**: <behaviors, APIs, CLI flags, data invariants>
- **Intentional breaks (QA/Spec verify new behavior)**: <changed routes, schemas, flags, removed legacy paths>

## 5. Sequenced verifiable waves
- [ ] Wave 1 (Subtract): <deletions, dead code/deps/docs>
- [ ] Wave 2 (Schemas & boundaries): <single-source-of-truth types, schemas, ADRs>
- [ ] Wave 3 (Rewrite & migrate): <core rewrite, glue collapse, caller migration, legacy deletion>
- [ ] Wave 4 (Test overhaul): <deepened-seam behavioral tests, then delete superseded brittle tests>
- [ ] Wave 5 (Post-rewrite subtraction & hygiene): <re-scan `scan.sh`, delete newly orphaned code/configs/docs>

## 6. Irreversible operations and restore points
- <none | explicit prod/data step + required backup/PITR check + separate approval gate>
```

## Phase 5: Before / After Scoreboard

```markdown
| Metric | Before (`<BASE_SHA>`) | After (`<HEAD>`) | Delta | Notes |
| --- | ---: | ---: | ---: | --- |
| Required gate | pass/fail (`Xs`) | pass (`Ys`) | `...` | |
| Production code (files / LOC) | `...` | `...` | `...` | |
| Test suite (files / LOC / count / time) | `...` | `...` | `...` | |
| Doc & steering words (`wc -w`) | `...` | `...` | `...` | |
| Manifest deps / scripts / CI-configs | `...` | `...` | `...` | |
| Bundle / perf / cost (if applicable) | `...` | `...` | `...` | <what limits it> |
```
