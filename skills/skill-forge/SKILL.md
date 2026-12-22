---
name: skill-forge
description: "Create, audit, modernize, or prune agent skills using eval-driven patterns, mechanical linting, and progressive disclosure."
argument-hint: "[create <topic> | audit <skill-or-skills-dir> | prune <skills-dir>]"
disable-model-invocation: true
license: MIT
---

# Skill Forge

Author, modernize, and prune portable Agent Skills (`SKILL.md` + optional `references/`, `scripts/`, `assets/`) so every token earns its place on frontier models.

Let `<skill-dir>` be the directory containing this `SKILL.md` (with linter [`scripts/lint-skill.sh`](scripts/lint-skill.sh) and authoring rubric [`references/rubric.md`](references/rubric.md)).

## Modes

Classify the request into one of three modes:
- **Create**: build a new skill from a repeated workflow or observed model failure mode.
- **Audit / Modernize**: inspect an existing skill or skills directory for scaffolding debt, bloat, over-triggering, or host lock-in; report findings without editing, and refactor in place only when asked.
- **Prune (post-model-upgrade)**: test an existing skill against a newer model's baseline and delete rules that became no-ops.

A target with no verb ("all my skills", a path) means a read-only **Audit** of it. With no target, or an unspecific one, audit the current repo's skills directory (`skills/`, or the host's project skills folder); if there is none, ask. State which skills were covered.

## Process

### 1. Mechanical pre-scan (Audit / Prune) or Reverse-interview (Create)

- **Audit / Prune**: run `bash <skill-dir>/scripts/lint-skill.sh <target-path>` first to surface structural issues, bloat, broken links, shouting density, hardcoded model slugs, and invocation-policy drift before spending tokens on prose review.
- **Create**: gather ground truth from the repo and ask 3–6 focused questions (using the host's native structured-question tool when available) to surface hidden edge cases, non-obvious conventions, invocation policy (model-invoked vs user-invoked), and what real failure occurs without the skill.

### 2. Baseline & eval scenarios (eval-driven loop)

For any skill being created, refactored, or pruned (optional for read-only multi-skill directory audits), define **3 realistic eval prompts**:
1. **Typical trigger**: an authentic user prompt where the skill should fire and change behavior.
2. **Edge / failure case**: a prompt where baseline models typically cut corners, hallucinate, or miss a domain invariant.
3. **Negative / non-trigger** *(for model-invoked skills)*: an adjacent prompt where the skill should stay dormant.

For **Create** and **Prune**, establish the **baseline without the skill** (run a fresh subagent without loading the skill when practical, or inspect recent transcripts). Write or keep instructions **only** for capability gaps that actually fail baseline.

### 3. Apply the rubric

Read [`references/rubric.md`](references/rubric.md) in full as the sole authoring authority, then draft, audit, or refactor the target skill(s) against every rule in it.

### 4. Validate & verify delta

A read-only audit skips this step: it is done when the lint results and evidence-backed findings are reported.

1. Run `bash <skill-dir>/scripts/lint-skill.sh <target-path>` until zero errors remain (and resolve or justify every warning).
2. Verify behavior against your 3 eval scenarios (ideally in a fresh subagent context) to confirm the skill improves over baseline without over-triggering.

*Done when* (for any run that edits skills): `lint-skill.sh` exits 0, every rule in the skill maps to a real non-baseline behavior, and the lint/eval results are reported concisely.

## Output

- **Lint summary**: exit status and resolved warnings from `lint-skill.sh`
- **Findings** (audit): most severe first, each with `file:line`, evidence (reproduced, or from reading only), and the smallest fix; then a one-line verdict per skill, including healthy ones
- **Design / pruning delta** (edits only): what was added, moved to `references/` or `scripts/`, or deleted as dead-weight scaffolding
- **Eval scenarios** (optional for multi-skill audits): the 3 prompts (typical, edge, negative) and baseline vs. skill result (or how to run them if offline/unrun)
