# Frontier Agent Skill Rubric

Use this rubric when authoring, auditing, or pruning any skill in `skill-forge`.

## 1. Context budget & progressive disclosure

- **Tier 1 (Always loaded)**: `name` (kebab-case matching folder) and `description`.
  - *Model-invoked*: third-person summary stating **what** it does and the distinct **trigger branches** (`Use when...`). Cut synonyms that name the same branch twice.
  - *User-invoked* (`disable-model-invocation: true`): one concise human-facing line with no trigger list. Set `policy.allow_implicit_invocation: false` when `agents/openai.yaml` is used.
- **Tier 2 (`SKILL.md` body)**: target **<= 130 lines (~1,200 words)**. Keep only what *every* run needs. Push branch-only rules (trackers, niche frameworks, long rubrics) into `references/<topic>.md`.
- **Tier 3 (`references/` & `scripts/`)**: keep `references/` strictly **one level deep** and linked directly from `SKILL.md`. Push deterministic scanning, linting, formatting, and state logging into zero-dependency `scripts/`.

## 2. Frontier prompting hygiene (Adaptive Thinking era)

- **Positive targets + rationale**: state what to do and *why* rather than shouting prohibitions (`CRITICAL`, `MUST`, `NEVER`). Frontier models over-trigger on aggressive phrasing and generalize better from brief rationale.
- **Assume competence; delete no-ops**: cut generic advice modern models already obey ("think step by step", "be careful", "check for edge cases", standard library tutorials). Every sentence must change behavior versus the model's unprompted default.
- **Leading words over prose repetition**: condense recurring principles into crisp tokens (*Default-FAIL*, *real artifact*, *frontier*, *subtract-first*, *root-cause*).
- **Checkable completion criteria**: end phases with observable `*Done when*` conditions so models neither rush prematurely nor loop endlessly.
- **No environment caching**: point at live sources of truth (`package.json`, git, `--help`, repo docs) instead of duplicating volatile facts.

## 3. Harness & model portability

- **Capability phrasing over host lock-in**: write *"use the host's native structured-question tool"* or *"spawn a fresh read-only subagent"* instead of hardcoding one vendor's tool names or config paths.
- **Role tiers over model slugs**: specify *fast*, *reasoning*, or *cross-family* tiers rather than versioned vendor slugs that rot every quarter.
- **Generator vs. Evaluator separation**: for skills that modify code or produce high-stakes artifacts, verify outputs in a fresh, read-only context against Default-FAIL criteria rather than trusting same-context self-evaluation.
- **Compaction-safe state**: for multi-step or long-running workflows, store `BASE_SHA`, checklist state, and decisions in a small file so context compaction or restarts resume cleanly.

## 4. Model-upgrade pruning checklist

When a new flagship model ships, run this 5-question cut on existing skills:
1. Does the new model pass our 3 eval prompts *without* this skill? If yes, recommend retiring the skill; delete it only once the user agrees and it is committed.
2. Which guardrails or ceremony steps (forced todo schemas, step-by-step micro-plans, redundant self-checks) no longer change the outcome? Delete them outright.
3. Are any instructions fighting the model's native adaptive thinking or causing over-delegation on trivial tasks? Soften or remove them.
4. Are there hardcoded tool names, paths, or model slugs from an earlier harness? Replace with portable capability phrasing.
5. Can any remaining repetitive prompt instructions be encoded as a deterministic script, lint rule, or type check instead?
