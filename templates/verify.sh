#!/usr/bin/env bash
# verify.sh — THE SINGLE SOURCE OF TRUTH. Run after every change.
#
# Pipeline: budget check -> build -> run+measure -> correctness -> beat-best?
# Prints exactly one verdict line and sets the exit code:
#   VERDICT: KEEP    (exit 0)  faster/better AND correct; best updated
#   VERDICT: REVERT  (exit 1)  build broke / wrong / not better beyond noise
#
# The agent must obey the verdict and may NOT edit this file (tamper-proofing).
set -uo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$DIR/loop.config.sh"
mkdir -p "$STATE_DIR"

ITER=$(( $(wc -l < "$STATE_DIR/log.tsv" 2>/dev/null || echo 1) ))
START_FILE="$STATE_DIR/loop_start_epoch"
[[ -f "$START_FILE" ]] || date +%s > "$START_FILE"

verdict() { # $1=KEEP/REVERT $2=value $3=note $4=exit
  local best; best="$(cat "$STATE_DIR/best.txt" 2>/dev/null || echo NA)"
  printf "%s\t%s\t%s\t%s\t%s\n" "$ITER" "$1" "${2:-NA}" "$best" "$3" >> "$STATE_DIR/log.tsv"
  echo; echo "  reason: $3"; echo "VERDICT: $1"; exit "$4"
}

# 0) budget guardrail
if [[ -n "${TIME_BUDGET_SECONDS:-}" ]]; then
  spent=$(( $(date +%s) - $(cat "$START_FILE") ))
  if (( spent > TIME_BUDGET_SECONDS )); then
    echo "BUDGET EXHAUSTED: ${spent}s > ${TIME_BUDGET_SECONDS}s. Stop and report." >&2
    exit 3
  fi
fi
if [[ ! -f "$STATE_DIR/best.txt" ]]; then
  echo "no baseline. Record one first (build, measure, write state/best.txt + ref)." >&2
  exit 2
fi

# 1) build
"$DIR/build.sh" || verdict REVERT "" "build failed — does not compile" 1

# 2) run + measure
cd "$PROJECT_ROOT"
GOT="$STATE_DIR/last.out"
if [[ "$METRIC" == "time" ]]; then
  best_t=""; for ((i=0;i<WARMUP;i++)); do eval "$RUN_CMD" >/dev/null 2>&1; done
  vals=()
  for ((i=0;i<N_RUNS;i++)); do
    s=$(date +%s.%N); eval "$RUN_CMD" > "$GOT" 2>/dev/null || verdict REVERT "" "run failed" 1
    e=$(date +%s.%N); vals+=("$(echo "$e - $s" | bc)")
  done
  VALUE=$(printf "%s\n" "${vals[@]}" | sort -g | { if [[ "$AGG" == min ]]; then head -1; else awk '{a[NR]=$1} END{print a[int((NR+1)/2)]}'; fi; })
else
  for ((i=0;i<WARMUP;i++)); do eval "$RUN_CMD" >/dev/null 2>&1; done
  eval "$RUN_CMD" > "$GOT" 2>/dev/null || verdict REVERT "" "run failed" 1
  VALUE=$(eval "$METRIC_CMD") || verdict REVERT "" "metric command failed" 1
fi

# 3) correctness — separate from the metric, on purpose
if ! eval "$CORRECTNESS_CMD"; then
  verdict REVERT "$VALUE" "output no longer correct — regression" 1
fi

# 4) beat the recorded best beyond noise?
BEST="$(cat "$STATE_DIR/best.txt")"
KEEP=$(awk -v v="$VALUE" -v b="$BEST" -v n="$NOISE_FRAC" -v low="$LOWER_IS_BETTER" 'BEGIN{
  if (low==1) print (v < b*(1-n)) ? "KEEP":"REVERT";
  else        print (v > b*(1+n)) ? "KEEP":"REVERT";
}')
echo; echo "  value=$VALUE  best=$BEST  (lower_is_better=$LOWER_IS_BETTER, noise=$NOISE_FRAC)"
if [[ "$KEEP" == KEEP ]]; then
  echo "$VALUE" > "$STATE_DIR/best.txt"
  verdict KEEP "$VALUE" "beats best beyond noise and is correct — new best $VALUE" 0
else
  verdict REVERT "$VALUE" "does not beat best beyond noise ($VALUE vs $BEST)" 1
fi
