# Loop pre-flight checklist

One page. Run through it before you build (or trust) any agent loop. Each item
links to the relevant section of [`GUIDE.md`](GUIDE.md).

## Should this even be a loop?
- [ ] The task is **open-ended** (steps can't be predicted/hardcoded). If not, use
      a workflow or a single call. *(GUIDE §1, §4)*
- [ ] You started with the simplest shape and are adding autonomy only because a
      simpler version demonstrably fell short. *(GUIDE §1)*

## The verifier (the part that matters most)
- [ ] There is a verifier, and it checks the **actual environment state**, not the
      agent's claim of success. *(GUIDE §3)*
- [ ] It's **objective and low-noise** (a number / pass-fail; reduced over N runs
      if noisy). *(GUIDE §3)*
- [ ] It's **independent of the builder** — ideally a separate read-only evaluator
      from a fresh context. *(GUIDE §3)*
- [ ] It's **tamper-proof**: the agent cannot edit the verifier, its inputs, or its
      scoring. Verifier and inputs are read-only to the agent. *(GUIDE §3, §5)*
- [ ] **"Done" is structural**, not "the prompt asked nicely." *(GUIDE §3)*
- [ ] **Correctness is checked separately from the optimized metric** (wrong-but-fast
      / wrong-but-pretty = regression). *(GUIDE §5)*

## The loop control
- [ ] Goal / stop condition defined **up front** and verifiable. *(GUIDE §2)*
- [ ] **Keep-or-revert**: changes that don't beat the recorded best beyond noise are
      reverted; one small change per measured iteration. *(GUIDE §3)*
- [ ] Guardrails: iteration cap **and** no-progress cap **and** a token/time/dollar
      **budget**, checked every iteration. *(GUIDE §2, §5, §6)*
- [ ] Human checkpoints before irreversible actions. *(GUIDE §2)*

## Reward-hacking defense
- [ ] Verifier + inputs are read-only; file access is restricted (environmental
      hardening). *(GUIDE §5)*
- [ ] The verifier checks the real thing, not a shallow proxy (no "valid JSON but
      empty"). *(GUIDE §5)*

## Context & cost
- [ ] Run state lives **on disk**, not in the context window. *(GUIDE §6)*
- [ ] Observations fed back are **terse/structured** (one-line verdict; extracted
      error, not full logs). *(GUIDE §6)*
- [ ] For work beyond one window: structured handoff / progress log; a deliberate
      choice of compaction vs. reset (measured for your model). *(GUIDE §4, §6)*

## Observability & evals
- [ ] Per-iteration log of action + verdict + cost. *(GUIDE §7)*
- [ ] Evals assess **multi-turn** behavior; transcript and outcome both measured.
      *(GUIDE §7)*
