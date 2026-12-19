---
name: grill
description: "Stress-test an ambiguous plan, design, or idea via design-tree interview and emit a Spec + Default-FAIL Contract. Use when the user wants to grill or challenge a design before building."
argument-hint: "[plan, idea, spec path, or design topic]"
license: MIT
---

# Grill

Interview the user relentlessly until every decision that changes what gets built or observed is settled, then emit a portable **Spec & Default-FAIL Eval Contract** ready for `build` or `overhaul`. Leave repository files untouched during this session.

## Design tree & rounds

Map the problem as a **design tree**: every decision branches into the decisions that depend on it. Work the tree in **rounds**:

- **Frontier**: decisions whose prerequisites are already settled—questions askable now without guessing unheard answers.
- Ask at most **4 frontier questions** per round (or the host question tool's lower limit), ordered by leverage (answers that collapse the most downstream branches first).
- **Pair-test before sending**: if any option of question A would answer or reshape question B, move B to the next round.
- **Smallest-option default**: include the smallest viable option (do nothing, reuse existing, defer) on every choice question and recommend it unless you name a concrete failure case the user will hit. When recommending more, state what it adds (file, state, field, command, dependency) and what breaks without it.

## Facts, spikes, and premise attacks

- **Facts are your job, never the user's**: look up codebase state, configs, docs, or tool behavior yourself (via a read-only subagent when available) before asking. Never ask what the repo already answers. Unfinished lookups block only their dependent questions; ask unblocked frontier questions now.
- **Spike-to-settle empirical forks**: when a tradeoff is empirical (API behavior, library ergonomics, latency), run a quick read-only lookup or throwaway check outside the repo (`${TMPDIR:-/tmp}`, cleaned up afterward) to ground options rather than asking the user to guess.
- **Stress-test the premise**: probe hidden invariants, explicit **non-goals**, failure modes, irreversible risks, and **how an independent evaluator will prove "done"** before treating a branch as settled.
- **Filter noise**: omit implementation details the builder can settle cleanly without changing user-visible behavior, contracts, or risk.

## Asking questions

Use the host's native structured-question tool when available and suited to the question: put the recommended option first with its tradeoff, keep a `Q1..Qn` prefix, and rely on the tool's built-in custom-answer input. When no structured tool applies (or for open-ended questions without free-text tool support), use chat:

```markdown
**Q1 — <short title>**: <concise question + concrete options with tradeoffs>
→ Recommended: <option + deciding reason>
```

Wait for the user's real answers before advancing dependent branches or finalizing the contract. Recompute the frontier after each round.

## Closing contract (Done criterion)

The interview finishes when the frontier is empty: every decision affecting architecture, external contracts, user-visible behavior, or verification is settled.

1. Present the synthesized **Spec & Default-FAIL Eval Contract** concisely and wait for the user's explicit confirmation before writing or handing off:
   - **Goal & Non-goals**
   - **Settled decisions** (decision, chosen option, rationale, and rejected alternatives)
   - **Constraints & invariants** (including compatibility and irreversible-action boundaries)
   - **Default-FAIL acceptance checks** (binary, observable assertions)
   - **Proof surface** (how an independent evaluator verifies real artifacts)
   - **Open risks / deferred items**
2. Once confirmed, save the contract to a clean path (the user's requested spec path, or `${TMPDIR:-/tmp}/grill-<slug>.md`) so `build` or `overhaul` reads a single authoritative artifact instead of mining chat history. Suggest invoking `build <path>` or `overhaul <path>` using the host's skill syntax.
