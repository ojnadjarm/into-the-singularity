#!/usr/bin/env bash
# path.sh ref FRAMES|loop NAME|clip OUT.mp4: the wide hall played (T2074, M1): plain stills at half size; a 1 s loop of
# a loupe of path/shot.json (480x270, frames 48-71) with its flicker map; the 3 s clip at 960x540 (frames 36-107)
set -euo pipefail
cd "$(dirname "$0")"
E=${HALL_ENGINE:-$HOME/agents/skills/painted-film/scripts}
export OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 PYTHONPATH=$E
PY=$HOME/.local/opt/inkwash/bin/python
LOOK=looks/${LOOK:-hall-wide}.json
M=$HOME/agent-work/motion/T2074
case "$1" in
  ref) exec heavy run --ticket T2074 -- "$PY" -m atelier.cli ref path --frames "$2" --scale ${SCALE:-0.5} --out "$M/${NAME:-plain}" ;;
  loop) exec heavy run --ticket T2074 -- "$PY" -m atelier.cli qa strip path --loupe "$2" --n 24 --look "$LOOK" -j 3 --out "$M/loop/$2" ;;
  clip) exec heavy run --ticket T2074 -- "$PY" -m atelier.cli encode path --frames 36-107 --draft --look "$LOOK" -j 3 --preset av1-10 --crf 16 "$2" ;;
esac
