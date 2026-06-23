#!/usr/bin/env bash
set -euo pipefail
MACHIN="${MACHIN:-machin}"
"$MACHIN" encode signal.src > signal.mfl
"$MACHIN" build signal.mfl -o machin-signal
echo "built ./machin-signal"
