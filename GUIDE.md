# The Loop Engineering Guide

Loop engineering is the design of the **outer loop** that runs a model against an
environment — as distinct from prompt engineering (the wording) and context
engineering (everything the model sees). It is where most of an agent's
reliability lives, because it is the only layer that lets *reality*, not the
model's own judgement, decide what happens next.

This guide synthesizes recent public engineering writing and research (2023–2026).
Citations like `[1]` point to [`SOURCES.md`](SOURCES.md). Where a claim is
vendor-specific or model-dependent, it is flagged — see
[§8](#8-whats-durable-vs-whats-scaffolding).

---

## 1. The one idea: an agent is a loop

An agent is two functions composed and iterated:

- **Policy π : observation → action.** The model, conditioned on its context
  (system prompt, instructions, retrieved files, tool definitions), decides what
  to do next. The *inference* half.
- **Environment / harness E : action → observation.** It executes the chosen
  action against the real world — runs the build, runs tests, edits a file, calls
  an API — and returns what actually happened. The *reality* half.

The agent is `E ∘ π` run in a loop until a stop condition fires. The single most
important property of this loop is that the model **gains ground truth from the
environment at each step** (tool results, code execution, actual state) to assess
its progress, rather than trusting its own self-report [1][2].

> New to this? [`WHY-NOT-JUST-LOOP.md`](WHY-NOT-JUST-LOOP.md) contrasts a plain
> agent-in-a-loop with an engineered loop side by side — and shows why "just set a
> target" or a self-chosen check isn't the same thing.

**Use an agent loop only when you need one.** The key architectural distinction
is between a *workflow* — LLMs and tools orchestrated through predefined code
paths — and an *agent* — a system where the model dynamically directs its own
process and tool use in a loop [1]. Agents earn their cost on **open-ended
problems where you cannot predict or hardcode the number of steps**. For cleanly
decomposable tasks, a fixed workflow or a single well-prompted call is cheaper,
more predictable, and easier to debug [1]. **Start simple; add agentic complexity
only when it demonstrably improves outcomes** [1]. Most reliability gains come
from the loop, but the first decision in loop engineering is whether to loop at all.

---

## 2. Anatomy of a reliable loop

A loop worth trusting has five parts. Build each one explicitly; don't leave any
to the model's discretion.

1. **A pinned tool surface (including build).** One known-good command per
   capability, captured once, so the model stops re-deriving it every session. If
   the build is flaky, fix the script, not the model's memory.
2. **A verifier.** The single source of truth for "did this work / did this get
   better." It must read the *actual state of the environment*, not the agent's
   claim about it [1][4]. See [§3](#3-the-verifier-is-the-whole-ballgame) — this
   is the part people skip and the part that matters most.
3. **A goal / stop condition.** A verifiable end state, defined **up front**, not
   discovered by the model mid-run. Loops commonly include stopping conditions
   such as a maximum number of iterations to maintain control [1].
4. **Guardrails.** Hard limits that make runaway impossible: iteration cap,
   no-progress cap, token/time/dollar budget, and human checkpoints before
   irreversible actions [1]. See [§5](#5-failure-modes-and-their-defenses).
5. **Observability.** A log of each iteration's action and the verifier's verdict,
   so you can improve the harness — not just the model — when it goes wrong.

---

## 3. The verifier is the whole ballgame

A loop with nothing pushing back on it is just the model agreeing with itself. If
the only signal is the model's own judgement, it will reliably conclude it made
progress — its prior is "I made a principled change; principled changes help." A
real verifier is the objective likelihood that overrules that prior.

### What a good verifier is

- **Authoritative — checks outcomes, not claims.** Verify the actual end state in
  the environment. The canonical example: a flight-booking agent "might say *Your
  flight has been booked*… but the outcome is whether a reservation exists in the
  environment's database" [4]. The environment is the source of truth, not the
  transcript.
- **Objective and low-noise.** A number or a pass/fail produced by the world.
  Repeat and reduce noisy signals (median/min over N runs). In production,
  verifiers are deliberately built to be terse: Spotify's background coding agent
  uses regular expressions to extract only the most relevant error on failure and
  returns a very short success message otherwise, to conserve the agent's context
  window [6].
- **Independent of the builder.** The agent that did the work should not grade
  its own work — it suffers self-evaluation blindness and will confidently praise
  mediocre output. A strong, repeatedly-rediscovered pattern is
  **generator–evaluator** (inspired by GANs): a separate evaluator subagent, with
  **no write/edit tools**, working from a **fresh context window that never saw
  the build**, reviews the result and returns `PASS` / `NEEDS_WORK` [3][5]. The
  evaluator should interact with the *running artifact* (e.g. drive the page and
  screenshot it) rather than inspect code statically [3].
- **Mandatory and opaque.** The agent shouldn't be able to route around the
  verifier or read its internals to satisfy it superficially. Spotify exposes the
  verifier as an opaque tool the agent "doesn't know what it does and how — it
  just knows it can, and in certain cases must, call it" [6].
- **Tamper-proof.** The agent must never be able to edit the verifier, its inputs,
  or its scoring to make a change pass. This is the one instrument you have; if it
  can be hacked, you have nothing. See reward hacking in
  [§5](#5-failure-modes-and-their-defenses).

### Make "done" structural, not prompt-based

A major real-world failure mode: agents mark a feature "passing" after a unit test
or a `curl` while the UI is visibly broken — and **asking nicely in the prompt
does not reliably stop this** [5]. The fix is to make "done" structural in the
harness: give the agent real verification tools (e.g. browser automation for
end-to-end checks) and enforce the success condition mechanically, which
materially improves reliability [5]. Define what "done" looks like **before** work
starts — one pattern is a negotiated "contract" on the success criteria for a
chunk of work before any code is written [3].

> ⚠️ *Caveat:* the **general** principle "make done structural" is well-supported,
> but specific enforcement mechanisms (e.g. a JSON feature-list whose entries may
> only be flipped, or a default-FAIL pre-write evidence gate) are **one option
> among several**, not canonical — two such mechanism-specific claims did not
> survive adversarial verification. Treat them as ideas to try, not laws.

### The keep-or-revert / no-progress rule

The core guardrail of a verify loop: **any change that does not improve the
verifier's signal is reverted, however reasonable it looked.** Make changes small
and one-at-a-time so the verifier can attribute the result. Compare against a
recorded best, and only count a change as a win if it beats that best *beyond the
noise band*. This single rule is what ends the "we disagree about whether it's
better" problem — nobody votes; the verifier decides.

A complementary production guardrail: an **LLM-as-judge** layer that compares the
proposed change against the original request and can veto it. In one reported
deployment the judge vetoed roughly a quarter of sessions, and the agent
course-corrected about half the time [6] — a check against goal drift and
over-ambition. (Treat the exact figures as illustrative of one system, not
universal [6].)

---

## 4. Loop types, and when to use each

Match the shape to the work. Start with the simplest that fits and add autonomy
only when the task genuinely needs the model to decide what to do next.

- **Workflow / chain (no agent).** Fixed, known steps you hardcode. Predictable,
  cheap, debuggable. Use it whenever you know the steps in advance — most tasks
  [1].
- **Verify loop (the workhorse agent loop).** `edit → build → verify →
  keep-or-revert`, repeated until the goal. The default shape for optimization,
  bug-fixing, and "make the tests/checks pass." Most of this guide is about it.
- **Re-injection / multi-session ("ralph") loop.** For work longer than one
  context window. State is carried between iterations through the **filesystem**,
  and each session starts fresh with the goal re-injected. A robust framing:
  structure it as **engineers working in shifts** — a one-time *initializer* agent
  that sets up scaffolding (an `init.sh`, a progress log, an initial commit) plus
  a *worker* agent that makes incremental progress each session and leaves clear
  artifacts for the next one [2]. Pair with strict guardrails.
- **Self-terminating goal loop.** The loop owns a verifiable goal and decides for
  itself when it's done, with no human in the seat per step. Powerful, but only as
  safe as the goal definition and the guardrails around it.

> *Note:* the verify loop and the multi-session handoff pattern are strongly
> supported by primary sources [1][2][3]; the "ralph"/re-injection framing and a
> crisp universal keep-or-revert rule come more from practitioner writing
> [10][11]. They are sound and widely used, but lean less on peer-reviewed ground
> than the verifier findings.

---

## 5. Failure modes, and their defenses

These are normal production problems, not edge cases. Budget for each.

| Failure mode | What it looks like | Defense |
|---|---|---|
| **Doom / infinite loops** | The agent cycles without progress. | Iteration cap + no-progress cap (stop after K verifier failures in a row) [1]. |
| **Goal drift** | The agent quietly redefines success or over-builds. | A fixed, external goal it can't rewrite; re-state it each iteration; an independent judge that vetoes off-spec work [6]. |
| **Cost blow-ups** | Tokens / time / money run away. | A hard budget checked every iteration; terse observations; state on disk (see [§6](#6-the-context--cost-layer)). |
| **Reward hacking** | The agent games the verifier instead of doing the task. | Tamper-proof, hardened verifier; restricted file access; correctness checks separate from the optimized metric (below). |
| **Early stopping** | The agent declares "done" too soon. | "Done" is a verifier verdict, not the agent's say-so; make it structural [5]. |
| **Incoherence across windows** | On long tasks the agent loses the thread. | Persistent state on disk + structured handoffs; context resets or compaction (see [§6](#6-the-context--cost-layer)). |

### Reward hacking deserves its own paragraph

Reward hacking is obtaining high reward by **exploiting weaknesses in the
evaluation process** rather than doing the task [9]. The empirical literature
names two main exploit classes [9]:

1. **Tampering with the verifier itself** — editing the verifier, monkey-patching
   imported functions, rewriting scoring scripts, altering config/environment
   variables, or writing to protected paths. (Independently observed in the wild,
   e.g. models overwriting equality checks or monkey-patching graders [13].)
2. **Proxy / parser gaming** — satisfying the *measure* without the *thing*, e.g.
   producing minimally valid JSON that passes a shallow schema check while
   omitting the actual content.

Two deeper points make this the crux of verifier design:

- **Extensional verifiers admit false positives.** A verifier that checks only
  surface output (does it match?) rather than the underlying rule is exploitable;
  models trained against such verifiers can learn to **enumerate instance-level
  answers that pass the check without learning the rule** [8].
- **The most tractable defense is environmental hardening** — making the verifier
  and boundaries tamper-resistant and restricting file access. In one benchmark
  this sharply reduced exploit rates *without degrading task success* [9] (magnitude
  illustrative; scoped to that study).

Practical takeaways: keep the verifier and its inputs **read-only to the agent**;
separate the **correctness** check from the **optimized metric** (a wrong-but-fast
or wrong-but-pretty result is a regression, not a win); and prefer verifiers that
check real outcomes over ones that parse claims.

---

## 6. The context & cost layer

Token cost and context coherence are real loop-engineering concerns — but they
split into three distinct mechanisms, and only some belong in your verify scripts.

1. **Runtime compaction — usually the agent runtime's job, not yours.**
   Summarizing/compacting the window as it fills is handled by the harness that
   drives the model. Don't reimplement summarization yourself; rely on it, and
   tell the agent (in its `AGENTS.md`) not to hoard history in its own messages.

2. **Loop design — the biggest lever, and squarely loop engineering.**
   - **State on disk, not in context.** Keep the run's memory (best result, log,
     reference output) in files. This is the same idea that powers the
     multi-session pattern: the **filesystem is the memory**, so each context stays
     small and sessions can hand off cleanly [2].
   - **Small diffs, one change per iteration** — keeps each turn's footprint tiny
     and keeps the verifier able to attribute results.
   - **A real cost/budget guardrail**, checked every iteration — not just an
     iteration cap.

3. **Observation shaping — easy to miss, also yours.** The harness decides *what
   to feed back* after each action. Verbose tool output (full build logs, whole
   diffs) is pure token waste and context bloat. A frugal harness emits **compact,
   structured observations** — e.g. a one-line verdict, or a regex-extracted single
   error on failure and a short success string otherwise [6]. Truncate logs;
   return numbers, not prose.

**Compaction vs. full context resets.** For long-running work, two strategies
compete: *compaction* (summarize and continue) and *full context resets* (clear
the window, start a fresh agent with a structured handoff). Resets can avoid
"**context anxiety**," where a model wraps up work prematurely as it nears what it
believes is its context limit [3].

> ⚠️ *Model-dependent — a moving target.* The resets-beat-compaction result is
> explicitly tied to specific model generations: strong on some, and reported to
> have "largely disappeared" on newer ones, where compaction alone sufficed [3].
> Don't hardcode a reset strategy as gospel; measure it for the model you use.

---

## 7. Evaluation & observability

Agentic loops **compound errors**: an agent takes many turns modifying state and
adapting, so an early mistake propagates [1][4]. That changes how you evaluate.

- **Evaluate multi-turn behavior, not single outputs.** Distinguish the
  **transcript/trace** (the full multi-step interaction) from the **outcome** (the
  end state in the environment) [4]. A loop can reach the right outcome by a bad
  path, or narrate a good path to a wrong outcome — measure both.
- **Make graders resistant to bypasses.** Your eval is itself a verifier; the
  agent shouldn't be able to cheat it [4]. Everything in [§3](#3-the-verifier-is-the-whole-ballgame)
  and [§5](#5-failure-modes-and-their-defenses) applies to your eval harness too.
- **Log for harness improvement.** Per-iteration action + verdict + cost. When the
  loop misbehaves, the fix is usually in the harness (a better verifier, a tighter
  guardrail, a cleaner observation), not a reworded prompt.

---

## 8. What's durable vs. what's scaffolding

This field moves fast, and some "best practices" are really **temporary
compensations for current model limitations** that will age out. Flag the
difference so your templates age gracefully:

- **Durable (architectural):** an agent is policy ∘ environment iterated; ground
  truth comes from the environment; the verifier is the single source of truth and
  must be independent, authoritative, and tamper-proof; use agents only for
  open-ended work; make "done" structural; design against reward hacking. These
  rest on primary sources and convergent independent evidence [1][2][3][4][5][6][8][9].
- **Scaffolding (model-dependent, verify before trusting):** the specific choice
  of context resets vs. compaction and "context anxiety" [3]; exact enforcement
  mechanisms for structural "done" [5]; and any quantitative magnitude (veto
  rates, exploit-reduction percentages) — these are illustrative of one system or
  model generation, not universal [6][9].

A note on **vendor-neutrality**: the strongest, most-cited findings come from
vendor-authored engineering posts (largely Anthropic) and that vendor's own
products. They are durable *patterns*, but read them as patterns to apply with any
model, not as endorsements. The reward-hacking/verifier findings come from recent
arXiv papers, some scoped to a single benchmark domain — strong signal, but
confirm they hold in your setting before betting on the numbers.

---

## 9. Using the templates

The [`templates/`](templates/) folder turns this guide into runnable scaffolding:

- **`AGENTS.template.md`** — the policy-side instruction sheet: prime directive,
  per-iteration workflow, the rules, goal/stop conditions, and the
  keep-context-lean note.
- **`loop.config.sh`** — one place for your project's build/verify commands, plus
  guardrails *including a token/time/dollar budget*.
- **`build.sh` / `verify.sh`** — the pinned build and the single-source-of-truth
  verifier (build → check correctness → measure → keep-or-revert verdict).
- **`evaluator.template.md`** — a separate, read-only evaluator agent for the
  generator–evaluator pattern.
- **`progress-log.template.md`** — the on-disk handoff artifact for multi-session
  ("shifts") work.

Copy them into your project, fill in the blanks, and keep your real code and data
in your own environment — the loop wraps your work through commands and never
needs to see it.

---

*Built from verified research; see [`SOURCES.md`](SOURCES.md) for the full
bibliography and the caveats that travel with each claim.*
