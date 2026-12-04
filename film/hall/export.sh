#!/usr/bin/env bash
# export.sh: the game's packs (game/pack: chamber.glb, hall.glb from the approved hall; the rooms' boxes, their dressed
# packs, growth and the fortress about them), then their tests (T2113, T2322)
set -euo pipefail
cd "$(dirname "$0")"
export OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 PYTHONPATH=${HALL_ENGINE:-$HOME/agents/skills/painted-film/scripts}
PY=$HOME/.local/opt/inkwash/bin/python
heavy run --ticket T2113 -- "$PY" export.py
heavy run --ticket T2113 -- "$PY" -m unittest test_export
heavy run --ticket T2113 -- godot --headless --path ../../game res://tools/room_boxes.tscn
for step in dress growth fortress; do
	heavy run --ticket T2113 -- "$PY" $step.py
done
heavy run --ticket T2113 -- "$PY" -m unittest test_dress test_breach test_fortress
