#!/usr/bin/env bash
# loft_fixture.sh: the loft cut fixtures (test/fixtures) from film/hall/pack.py; needs pack/chamber.glb (film/hall/export.sh)
set -euo pipefail
cd "$(dirname "$0")"
PYTHONPATH=${HALL_ENGINE:-$HOME/agents/skills/painted-film/scripts} OPENBLAS_NUM_THREADS=1 "$HOME/.local/opt/inkwash/bin/python" loft_fixture.py
