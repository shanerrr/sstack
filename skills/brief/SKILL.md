---
name: brief
description: "Transform a rough idea, prompt, or messy thread into a concise, context-engineered Agent Brief with ground-truth pointers and Default-FAIL done checks."
argument-hint: "[rough prompt, idea, or thread]"
disable-model-invocation: true
license: MIT
---

# Brief

Turn the user's rough request into a crisp, context-engineered **Agent Brief** ready to send to `build`, `overhaul`, or any coding agent. Do not implement the task itself.

## Process

1. **Ground in pointers, not guesses**: When the input mentions files, symbols, issues, logs, or URLs, inspect them directly to pull exact paths, error lines, and real constraints. Leave lookup details as pointers rather than pasting large blobs.
2. **Strip legacy prompting drag**:
   - Replace *how* recipes and step-by-step micromanagement with the desired outcome and observable invariants.
   - Convert prohibition lists (`NEVER`, `DO NOT`) into positive target behaviors paired with a brief *why* when non-obvious.
   - Drop an unverified cause theory from investigation prompts so the agent diagnoses from evidence (keep observed symptoms, job IDs, and repro steps).
   - Remove no-ops frontier models already do by default ("think carefully", "be thorough", "double-check your work").
3. **Sharpen the verification contract**: Define 2–5 binary, **Default-FAIL** done checks and name the **proof surface** (exact command output, test suite, API response, UI flow, or before/after metric) an independent evaluator can verify.
4. **Separate facts from choices**: Put empirical forks that the executing agent should settle with a quick spike under `## Empirical forks` inside the brief. Surface only genuine product or scope ambiguities under **Open choices** outside the brief (suggest invoking `grill` first when three or more interdependent design choices remain).

*Done when*: the rewritten brief is immediately copy-pasteable, every cited path or symbol was verified, and every done check is falsifiable.

## Output

Produce a clean fenced brief block followed by a short delta note:

```markdown
## Goal
<1–2 sentences stating the concrete outcome and why it matters.>

## Non-goals
- <Explicit scope boundaries kept untouched>

## Context pointers
- <Exact file paths, symbols, commands, or URLs to inspect just-in-time>

## Constraints
- <Only real constraints that change the output or behavior, with brief rationale>

## Empirical forks (spike to settle)  <!-- omit if none -->
- <Technical tradeoff to settle via quick experiment rather than asking>

## Done checks (Default-FAIL)
- [ ] <Binary, observable check 1>
- [ ] <Binary, observable check 2>

## Proof surface
<Exact artifact or command output required to mark the checks passing.>
```

- **Open choices** *(omit if none)*: 1–3 product/scope decisions worth answering before running (or suggest invoking `grill`).
- **What changed**: 2–4 bullets naming the ambiguity resolved or legacy prompting anti-patterns removed.
- **Suggested next step**: invoke `build`, `grill`, or `overhaul` using the host's skill syntax.
