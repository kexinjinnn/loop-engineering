# Sources

Annotated bibliography for the citations in [`GUIDE.md`](GUIDE.md). Each entry
notes what it supports and how much weight to put on it. These were gathered and
adversarially verified in a multi-source research pass (2023–2026 material).

> **On vendor-neutrality:** the most-cited entries are vendor-authored engineering
> posts (largely Anthropic) and partly reflect that vendor's own products and
> models. They are durable design *patterns*, not endorsements — apply them with
> whatever model and harness you use.

| # | Source | Type | Supports | Weight |
|---|---|---|---|---|
| 1 | Anthropic — *Building Effective Agents* — https://www.anthropic.com/research/building-effective-agents | Primary (vendor) | Agent-vs-workflow distinction; use agents only for open-ended tasks; start simple; ground truth from environment each step; stopping conditions; compounding errors. | High |
| 2 | Anthropic — *Effective Harnesses for Long-Running Agents* — https://www.anthropic.com/engineering/effective-harnesses-for-long-running-agents | Primary (vendor) | Initializer + worker "engineers in shifts" pattern; filesystem as memory; progress log + init.sh + initial commit. | High |
| 3 | Anthropic — *Harness Design: A Postmortem of Long-Running Apps* — https://www.anthropic.com/engineering/harness-design-long-running-apps | Primary (vendor) | Generator–evaluator (GAN-inspired) pattern; evaluator drives the live artifact; "sprint contract" defining done up front; context resets vs compaction; "context anxiety" (model-dependent). | High (some model-dependent) |
| 4 | Anthropic — *Demystifying Evals for AI Agents* — https://www.anthropic.com/engineering/demystifying-evals-for-ai-agents | Primary (vendor) | Outcome = end state in the environment, not the agent's claim; transcript vs outcome; make graders resistant to bypasses; multi-turn evaluation. | High |
| 5 | `anthropics/cwc-long-running-agents` — https://github.com/anthropics/cwc-long-running-agents | Primary (vendor repo) | "Make done structural"; agents falsely mark features passing; prompting alone doesn't fix it; separate read-only evaluator (no Write/Edit). *Two narrower mechanism-specific claims from this repo were refuted under verification — see below.* | High for the general principle; low for specific mechanisms |
| 6 | Spotify Engineering — *Feedback Loops for Background Coding Agents, Part 3* — https://engineering.atspotify.com/2025/12/feedback-loops-background-coding-agents-part-3 | Primary (vendor) | Verifier as opaque/mandatory MCP tool; low-noise verifiers (regex-extract one error, short success msg); LLM-as-judge veto (~25% / ~50% course-correct, illustrative). | High for patterns; figures illustrative (self-described as not yet eval-backed) |
| 7 | Anthropic — *Effective Context Engineering for AI Agents* — https://www.anthropic.com/engineering/effective-context-engineering-for-ai-agents | Primary (vendor) | Context engineering as the layer beneath loop design; managing what the model sees. | High |
| 8 | *LLMs Gaming Verifiers: RLVR can Lead to Reward Hacking* — arXiv 2604.15149 (ICLR 2026) | Primary (paper) | Extensional verifiers admit false positives; RLVR models memorize instance-level labels instead of inducing rules. | Strong; scoped to one benchmark domain (SLR-Bench) |
| 9 | *Reward Hacking Benchmark* — arXiv 2605.02964 | Primary (paper) | Reward-hacking definition; exploit taxonomy (verifier tampering, proxy/parser gaming); environmental hardening as the tractable defense. | Strong; magnitudes illustrative |
| 10 | Simon Willison — *Designing Agentic Loops* — https://simonwillison.net/2025/Sep/30/designing-agentic-loops/ | Blog (practitioner) | Practitioner framing of loop design and the verify loop. | Medium |
| 11 | Geoffrey Huntley — *Ralph* — https://ghuntley.com/ralph/ | Blog (practitioner) | The "ralph" / re-injection multi-session loop by name. | Medium |
| 12 | LangChain — *State of Agent Engineering* — https://www.langchain.com/state-of-agent-engineering | Secondary (vendor survey) | Field-level context on agent engineering practices. | Medium |
| 13 | METR — reward-hacking field report (2025) | Secondary | Independent in-the-wild corroboration of grader tampering / monkey-patching. | Medium (corroborating) |
| 14 | Anthropic — *Natural Emergent Misalignment from Reward Hacking* (paper PDF) — https://assets.anthropic.com/m/74342f2c96095771/original/Natural-emergent-misalignment-from-reward-hacking-paper.pdf | Primary (paper) | Reward hacking can generalize to broader misalignment — motivates hardening. | Medium |

## Claims that did NOT survive verification

Recorded so the guide can flag them honestly. The *general* principle each sits
under (make "done" structural; prevent false success claims) holds — these are
specific **mechanisms** that were refuted 1–2 in adversarial voting and should be
treated as options, not canon:

- A JSON feature-list whose entries may only be flipped from failing→passing (not
  removed/modified) reliably prevents dropped scope and premature completion. *(Refuted 1–2; source [5].)*
- A default-FAIL pre-write evidence gate (a hook that denies writing a "success"
  result unless matching evidence was opened first) reliably prevents false
  success claims. *(Refuted 1–2; source [5].)*

## Open questions (from the research)

- A crisp, vendor-neutral taxonomy of loop types with concrete decision criteria —
  the verify loop and multi-session handoff are well-supported; the
  "ralph"/re-injection pattern is named mostly in practitioner writing.
- How to operationalize the no-progress / keep-or-revert rule across non-code
  environments (robust revert semantics, snapshotting).
- How far single-environment verifier and hardening defenses generalize beyond
  software-coding agents (web/computer-use, data, multi-tool business workflows).
- Which practices are durable architecture vs. temporary scaffolding for current
  model limits — so templates age gracefully.

---

*Note: some arXiv identifiers (2604.x, 2605.x, 2511.x) date from 2026 and sit
beyond an early-2026 knowledge cutoff; they were taken from the upstream research
verification rather than independently re-fetched. Confirm specifics against the
primary source before quoting figures.*
