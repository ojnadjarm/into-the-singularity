"""The slicer now lives in the painted-film engine (atelier.four.slicer, B1): this module re-exports it."""
import os
import sys

sys.path.insert(0, os.path.expanduser("~/agents/skills/painted-film/scripts"))

from atelier.four.slicer import *  # noqa: E402,F401,F403
from atelier.four.slicer import _QUAD, _TRI  # noqa: E402,F401
