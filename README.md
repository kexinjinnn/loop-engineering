# loop-engineering

A vendor-neutral guide and reusable templates for **loop engineering** — designing
the outer loop that runs a model against an environment, the layer where most of
an agent's reliability actually lives.

> Three layers of leverage, each containing the last: **prompt ⊂ context ⊂ loop.**
> Prompt engineering tunes the wording. Context engineering tunes everything the
> model sees. Loop engineering designs the machinery that runs the model against
> the world and feeds reality back. This repo is about the outer layer.

It is deliberately tool- and vendor-agnostic. The principles are distilled from
recent public engineering writing and research (2023–2026) — see
[`SOURCES.md`](SOURCES.md) — and framed as patterns you can apply with any model
or harness, not endorsements of any one stack.

## What's here

| File | What it is |
|---|---|
| [`GUIDE.md`](GUIDE.md) | The guide. The mental model, the anatomy of a reliable loop, why the verifier matters most, loop types, failure modes, and the context/cost layer. Cited inline. |
| [`WHY-NOT-JUST-LOOP.md`](WHY-NOT-JUST-LOOP.md) | Regular agent-in-a-loop vs. engineered loop, side by side — and why "just set a target" or a self-chosen check (the proxy-verifier trap) isn't the same thing. |
| [`CHECKLIST.md`](CHECKLIST.md) | A one-page pre-flight checklist for any loop you're about to build. |
| [`SOURCES.md`](SOURCES.md) | Annotated bibliography for every `[n]` citation in the guide. |
| [`templates/`](templates/) | Fill-in-the-blank scaffolding: an `AGENTS.md` template, a loop config (with budgets), build/verify scripts, a read-only evaluator agent, and a multi-session handoff log. |

## How to use it

1. Read [`GUIDE.md`](GUIDE.md) once. It's the model and the checklist combined.
2. Decide whether you even need an agent loop ([§4](GUIDE.md#4-loop-types-and-when-to-use-each)) — most tasks don't.
3. If you do, copy `templates/` into your project, fill in the config, and write
   your project's `AGENTS.md` from the template.
4. Keep all project-specific code, paths, and data in your own environment. This
   repo wraps your work through commands; it never needs to see it.

## A companion

This is the *general* repo. For a worked, concrete instance — a verify loop that
makes slow C++ faster without breaking it — see the sibling project this was
written alongside (`cpp-perf-loop`). This repo is the theory and the templates;
that one is one filled-in application.
