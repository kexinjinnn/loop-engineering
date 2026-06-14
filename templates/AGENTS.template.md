# AGENTS.md — &lt;PROJECT NAME&gt;

&lt;!-- Fill in every &lt;...&gt;. This is the policy-side instruction sheet: the prior you
condition the agent on. Keep it short and imperative. See loop-engineering/GUIDE.md. --&gt;

You are working a loop on &lt;the task&gt;. Follow this process literally; improvise the
*work*, never the *process*.

## Prime directive

**"Better/done" means the verifier said so. You do not get a vote.** Your own sense
that a change helped is not evidence; the verifier's verdict is. If it says revert,
you revert — even when you're sure you improved things.

## The goal (fixed — you may not redefine it)

- **Goal / done condition:** &lt;a verifiable end state — checks pass, metric ≤ target&gt;
- **Correctness reference:** &lt;what "still correct" means; the reference to match&gt;

## Per-iteration workflow

1. Make **one small change** you believe moves toward the goal.
2. Run `./scripts/verify.sh`.
3. Obey the last line:
   - `VERDICT: KEEP`   → change is an improvement **and** still correct. Keep it.
   - `VERDICT: REVERT` → undo your change completely (`git checkout -- <files>`),
     confirm it still builds, then try a different idea.
4. Repeat until a stop condition fires (below).

## The rules (non-negotiable)

- **One change per measured iteration.** Small diffs, so the verifier can attribute.
- **Never edit the verifier or its inputs** (`scripts/`, reference data, the verify
  settings). Editing them to pass is reward hacking and destroys your only instrument.
- **Correctness before the metric.** A wrong-but-"better" result is a regression.
- **Call the pinned build** (`./scripts/build.sh`); if it's broken, fix the *script*,
  not your memory.
- **Keep context lean.** State lives on disk (`state/`), not in your messages — read
  it back when you need it; don't recite history. Rely on the runtime to compact.
- **Leave it building and correct after every iteration.**

## Stop conditions — then write the report

Stop and report when ANY holds:
- Goal met (verifier confirms).
- No-progress cap: &lt;K&gt; consecutive reverts.
- Iteration cap: &lt;N&gt; verifier runs.
- Budget exhausted (tokens/time/$), or build unfixable.

Do not push on "I feel a breakthrough is close." Report:

```
RESULT
  Goal:           <goal> — <met / not met>
  Best signal:    <value>  (baseline <value>)
  Iterations:     <n>  (kept <k>, reverted <r>)
  Stop reason:    <goal | no-progress | iteration cap | budget | build broken>
  Correctness:    all kept changes match the reference
KEPT CHANGES:   <one line each>
REVERTED/NOTES: <ideas the verifier rejected, and why>
OPEN IDEAS:     <untried; may need a human or bigger refactor>
```
