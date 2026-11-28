#!/usr/bin/env bash
# look.sh a|b|c [paint]: the design's plain still of frame 84 at half size (seconds); with `paint`, full size and painted
set -euo pipefail
cd "$(dirname "$0")"
E=${HALL_ENGINE:-$HOME/agent-work/motion/T2053/engine/scripts}
export HALL=$1 OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 PYTHONPATH=$E
PY=$HOME/.local/opt/inkwash/bin/python
if [ "${2:-}" = paint ]; then exec heavy run --ticket T2053 -- "$PY" -m atelier.cli still . 84 ${3:-} --work "$HOME/agent-work/motion/T2053/$1" -j 1
else exec "$PY" -m atelier.cli ref . --draft --frames 84 --work "$HOME/agent-work/motion/T2053/$1"; fi
