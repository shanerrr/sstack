# sstack

Personal collection of standalone agent skills for Claude Code, Antigravity, Cursor, and Codex.

## Skills

| Skill | Invocation | What it does |
| --- | --- | --- |
| [`brief`](skills/brief/SKILL.md) | `/brief`, `/sstack:brief`, `$brief` | Transforms a rough idea, prompt, or messy thread into a context-engineered Agent Brief with ground-truth pointers, Default-FAIL done checks, and a clear proof surface. |
| [`grill`](skills/grill/SKILL.md) | `/grill`, `/sstack:grill`, `$grill` *(also model-invoked)* | Dependency-ordered design-tree interview with empirical spike-before-asking, smallest-option defaults, and premise stress-testing—closing with a portable Spec & Default-FAIL Eval Contract. |
| [`build`](skills/build/SKILL.md) | `/build`, `/sstack:build`, `$build` | Autonomous daily driver: zero-ceremony entry from a goal, grill contract, or ticket (`references/trackers.md`), tight inline principles, compaction-safe state file, verifiable slice commits, and independent skeptical verification. |
| [`verify`](skills/verify/SKILL.md) | `/verify`, `/sstack:verify`, `$verify` *(also model-invoked)* | Standalone read-only skeptical Evaluator that grades diffs against Default-FAIL acceptance criteria using real-artifact proof to eliminate self-evaluation bias. |
| [`overhaul`](skills/overhaul/SKILL.md) | `/overhaul`, `/sstack:overhaul`, `$overhaul` | First-principles architectural overhaul: mechanical pre-scan, greenfield inversion, deep primary-source research, aggressive deletion & schema/tool resets, single blueprint approval gate, and a five-layer hybrid verification loop. |
| [`canonical`](skills/canonical/SKILL.md) | `/canonical`, `/sstack:canonical`, `$canonical` *(also model-invoked)* | Lightweight audit & refinement pass ensuring code uses the canonical, modern, optimal, and performant pattern for its exact installed language, framework, package, and API versions—grounded in live primary docs. |
| [`ship-clean`](skills/ship-clean/SKILL.md) | `/ship-clean`, `/sstack:ship-clean`, `$ship-clean` | End-to-end PR shipping with post-ship cleanup: scans outgoing history for secrets, commits and pushes, opens a PR, repairs CI within bounded attempts, squash merges on green, verifies post-merge workflows, and cleans up session temp/scratch files, untracked worktree throwaways, and merged local branches once fully shipped. |
| [`skill-forge`](skills/skill-forge/SKILL.md) | `/skill-forge`, `/sstack:skill-forge`, `$skill-forge` | Eval-driven skill authoring, legacy-scaffolding auditing, mechanical linting (`scripts/lint-skill.sh`), and post-model-upgrade pruning aligned with frontier agent patterns. |

## Recommended workflow

```text
rough idea ─▶ /brief (emits Agent Brief)
          or ─▶ /grill (emits Spec + Default-FAIL Contract)
                 │
                 ▼
              /build  (internally runs optional canonical + independent verify)
                 │
                 ▼
            /ship-clean

big rewrite:  /grill ─▶ /overhaul ─▶ /ship-clean
maintenance:  /skill-forge audit skills/
```

## Install

### Claude Code (plugin)

```bash
/plugin marketplace add shanerrr/sstack
/plugin install sstack@sstack
```

### Antigravity

Clone and link into `~/.gemini/config/plugins/`:

```bash
git clone https://github.com/shanerrr/sstack.git ~/sstack
mkdir -p ~/.gemini/config/plugins
ln -sfn ~/sstack ~/.gemini/config/plugins/sstack
```

### Direct symlink (Claude Code / Cursor / Codex / per-repo)

```bash
git clone https://github.com/shanerrr/sstack.git ~/sstack

# Claude Code (global)
mkdir -p ~/.claude/skills
for s in ~/sstack/skills/*; do ln -sfn "$s" ~/.claude/skills/"$(basename "$s")"; done

# Or inside a single repo (Antigravity / Codex)
mkdir -p .agents/skills
for s in ~/sstack/skills/*; do ln -sfn "$s" .agents/skills/"$(basename "$s")"; done
```

## Design principles

- **Standalone & harness-agnostic**: every skill works with zero third-party plugins and avoids hardcoded host tool names or vendor model slugs, while accelerating automatically when complementary skills (`canonical`, `verify`, `qa`, `code-review`, `tdd`, `dependency-vetting`, `research`, `prototype`) are installed.
- **Progressive disclosure & lean context**: core `SKILL.md` files stay short and scannable; branch-only rules live one level deep in `references/` and deterministic work lives in zero-dependency `scripts/`.
- **Generator vs. Evaluator separation**: execution skills (`build`, `overhaul`) verify work in fresh, read-only contexts against Default-FAIL real-artifact criteria rather than self-certifying.
- **Explicit human invocation**: high-authority skills set `disable-model-invocation: true` (and `policy.allow_implicit_invocation: false`) so agents never trigger sweeping or shipping workflows unprompted.

## License

MIT
