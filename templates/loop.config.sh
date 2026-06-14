#!/usr/bin/env bash
# loop.config.sh — the ONLY file with your project's specifics. Fill in the TODOs.
# Sourced by build.sh and verify.sh. Vendor-neutral; works for any "make a signal
# better without breaking correctness" loop (speed, error count, score, ...).

# --- where the work lives -------------------------------------------------------
PROJECT_ROOT="TODO: /absolute/path/to/your/project"

# --- pinned build (capture the ONE command that works; fix it HERE, not in the
#     agent's memory) -----------------------------------------------------------
BUILD_CMD="TODO: your build command (or 'true' if nothing to build)"

# --- run the thing under test; print its result to stdout so correctness can be
#     checked --------------------------------------------------------------------
RUN_CMD="TODO: command that exercises the target and prints its result to stdout"

# --- the metric the loop optimizes ----------------------------------------------
# How verify.sh turns a run into a number. "time" uses wall-clock; "command" runs
# METRIC_CMD which must print a single number to stdout (lower is better).
METRIC="time"                 # "time" | "command"
METRIC_CMD="TODO: prints one number, lower=better (only if METRIC=command)"
LOWER_IS_BETTER=1             # 1 if smaller numbers are better, 0 if larger
N_RUNS=5                      # repetitions per measurement (noise reduction)
WARMUP=1                      # untimed warmups before measuring
AGG="min"                    # "min" or "median"
NOISE_FRAC=0.02              # must beat best by > this fraction to KEEP

# --- correctness (kept separate from the metric, on purpose) --------------------
# A command that exits 0 iff the current output is still correct. Default compares
# stdout of RUN_CMD against a recorded reference; replace with your own check.
CORRECTNESS_CMD="diff -q \"$STATE_DIR/last.out\" \"$REF_DIR/reference.out\" >/dev/null"

# --- goal & guardrails ----------------------------------------------------------
TARGET=""                     # optional: stop when best is at/below (or above) this
ITER_CAP=40                   # stop after this many verify.sh runs
NOPROGRESS_CAP=8              # stop after this many consecutive REVERTs

# --- COST / TOKEN BUDGET (a real guardrail, not just iteration count) -----------
# Wall-clock budget for the whole loop, in seconds. verify.sh refuses to run once
# exceeded. If your runtime reports token/$ spend, mirror that here and check it.
TIME_BUDGET_SECONDS=3600      # e.g. 1 hour; set "" to disable
# TOKEN_BUDGET=500000         # if your harness can report tokens, enforce it too
# DOLLAR_BUDGET=5.00

# --- internal paths (don't change) ----------------------------------------------
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
STATE_DIR="$HERE/state"
REF_DIR="$HERE/ref"
