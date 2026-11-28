#!/usr/bin/env bash
# wide.sh ref|crop X,Y,W,H|paint|strip: the hall seen whole (frame 84, T2063): plain draft still, painted close-up, painted frame,
# the same view painted at half size with the cut at w 1.6, 3.2, 4.8 (W=w: any stage at that w)
set -euo pipefail
cd "$(dirname "$0")"
E=${HALL_ENGINE:-$HOME/agents/skills/painted-film/scripts}
export OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 PYTHONPATH=$E
PY=$HOME/.local/opt/inkwash/bin/python
LOOK=looks/${LOOK:-hall-wide}.json
case "$1" in
  ref) rm -f "$HOME/agent-work/motion/T2063/wide/draft/ref/f_0084.json"; exec heavy run --ticket T2063 -- "$PY" -m atelier.cli ref wide --frames 84 --scale ${SCALE:-0.5} --out "$HOME/agent-work/motion/T2063/wide/draft/ref" ;;
  crop) exec heavy run --ticket T2063 -- "$PY" -m atelier.cli qa crop wide --frame 84 --window "$2" --look "$LOOK" -j 1 "${@:3}" ;;
  strip) for w in 1.6 3.2 4.8; do W=$w heavy run --ticket T2063 -- "$PY" -m atelier.cli paint wide --frames 84 --draft --look "$LOOK" -j 1 --work "$HOME/agent-work/motion/T2063/w$w"; done ;;
  paint) exec heavy run --ticket T2063 -- "$PY" -m atelier.cli paint wide --frames 84 --look "$LOOK" -j 1 ;;
esac
