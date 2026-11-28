#!/usr/bin/env bash
# view.sh a|b|c: look.sh, then a head-lit clay picture of the same frame beside it (to read the geometry)
set -euo pipefail
cd "$(dirname "$0")"
./look.sh "$1" 2>&1 | grep -E "CUT|REF f_|Error|error|Traceback" || true
D=$HOME/agent-work/motion/T2053/$1/draft/ref
PYTHONPATH=$HOME/agent-work/motion/T2053/engine/scripts $HOME/.local/opt/inkwash/bin/python $HOME/agent-work/research/2026-11-28/T2053/clay.py $D/f_0084 $D/clay.png
