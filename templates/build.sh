#!/usr/bin/env bash
# build.sh — run the ONE pinned build command. Loud success, loud failure.
# If this fails, fix BUILD_CMD in loop.config.sh — not the agent's memory.
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$DIR/loop.config.sh"

if [[ "$BUILD_CMD" == TODO* || "$PROJECT_ROOT" == TODO* ]]; then
  echo "BUILD FAIL: fill in PROJECT_ROOT and BUILD_CMD in loop.config.sh" >&2
  exit 2
fi

cd "$PROJECT_ROOT"
echo ">> build: $BUILD_CMD"
if eval "$BUILD_CMD"; then
  echo "BUILD OK"
else
  echo "BUILD FAIL: '$BUILD_CMD' returned non-zero. Fix it in loop.config.sh." >&2
  exit 1
fi
