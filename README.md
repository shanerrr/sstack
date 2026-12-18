# sstack

Personal collection of standalone agent skills for Claude Code, Antigravity, Cursor, and Codex.

## Skills

| Skill | Invocation | What it does |
| --- | --- | --- |
| [`overhaul`](skills/overhaul/SKILL.md) | `/overhaul`, `/sstack:overhaul`, `$overhaul` | First-principles architectural overhaul: mechanical pre-scan, greenfield inversion, deep primary-source research, aggressive deletion & schema/tool resets, single blueprint approval gate, and a 4-layer hybrid verification loop (real-artifact proof, mutation/equivalence checks, independent QA, 3-axis code review, decision trail audit). |
| [`canonical`](skills/canonical/SKILL.md) | `/canonical`, `/sstack:canonical`, `$canonical` *(also model-invoked)* | Lightweight audit & refinement pass ensuring code uses the canonical, modern, optimal, and performant pattern for its exact installed language, framework, package, and API versions—grounded in live primary docs. |
| [`ship-clean`](skills/ship-clean/SKILL.md) | `/ship-clean`, `/sstack:ship-clean`, `$ship-clean` | End-to-end PR shipping with post-ship cleanup: scans outgoing history for secrets, commits and pushes, opens a PR, repairs CI within bounded attempts, squash merges on green, verifies post-merge workflows, and cleans up session temp/scratch files, untracked worktree throwaways, and merged local branches once fully shipped. |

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
ln -sfn ~/sstack/skills/overhaul ~/.claude/skills/overhaul
ln -sfn ~/sstack/skills/canonical ~/.claude/skills/canonical
ln -sfn ~/sstack/skills/ship-clean ~/.claude/skills/ship-clean

# Or inside a single repo (Antigravity / Codex)
mkdir -p .agents/skills
ln -sfn ~/sstack/skills/overhaul .agents/skills/overhaul
ln -sfn ~/sstack/skills/canonical .agents/skills/canonical
ln -sfn ~/sstack/skills/ship-clean .agents/skills/ship-clean
```

## Design principles

- **Standalone by default**: every skill works with zero third-party plugins installed, and automatically accelerates when complementary skills (e.g. `qa`, `code-review`, `dependency-vetting`, `research`, `tdd`) are available.
- **Mechanical before LLM**: zero-dependency shell helpers handle deterministic scans and logging so model tokens go to judgment and design.
- **Explicit human invocation**: high-authority skills set `disable-model-invocation: true` so agents never trigger destructive or sweeping workflows unprompted.

## License

MIT
