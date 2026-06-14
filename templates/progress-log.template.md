# progress.md — multi-session handoff log

&lt;!-- The on-disk memory for work longer than one context window. Think "engineers
working in shifts": each session reads this, makes incremental progress, and
updates it for the next agent. The filesystem is the memory, not the context
window. See loop-engineering/GUIDE.md §4 and §6. Keep it terse and current. --&gt;

## Goal (fixed)
&lt;the verifiable end state; do not redefine it between sessions&gt;

## How to build / run / verify (pinned)
- Build:   `./scripts/build.sh`
- Verify:  `./scripts/verify.sh`   (single source of truth — KEEP/REVERT)
- Setup:   `./scripts/init.sh`     (first run only: scaffolding + first commit)

## Current state
- Best signal so far: &lt;value&gt;   (baseline &lt;value&gt;)
- Last good commit:   &lt;hash / "leave the tree building and correct"&gt;
- Status:            &lt;one line: what works now&gt;

## Done
- [x] &lt;completed, verified item&gt;

## Next (most important first)
- [ ] &lt;the single next thing to do&gt;
- [ ] &lt;then this&gt;

## Decisions & dead ends (so the next shift doesn't repeat them)
- &lt;idea tried → why the verifier rejected it / why abandoned&gt;

## Open questions / needs a human
- &lt;blockers, irreversible actions awaiting a checkpoint&gt;

---
&lt;!-- Each session, before you stop: update "Current state", check off "Done",
re-order "Next", and append any dead ends. Leave the tree building and correct. --&gt;
