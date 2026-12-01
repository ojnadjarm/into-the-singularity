"""Writes game/pack/rig.json: the approved hall's lights at frame 84 (hall/wide/scene.py) and its lit air, as game data."""
import importlib.util
import json
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
sys.path.insert(0, HERE)
OUT = os.path.join(HERE, "..", "..", "game", "pack", "rig.json")
T = 84 / 24.0


def way(rot):
    """Where a light with Euler XYZ rot looks (its -z)."""
    (cx, cy, cz), (sx, sy, sz) = np.cos(rot), np.sin(rot)
    return [-(cz * sy * cx + sz * sx), -(sz * sy * cx - cz * sx), -(cy * cx)]


def name(L, seen):
    """What the wide scene calls it."""
    if L.kind == "point":
        n = "own" if L.shadow and L.radius < 0.05 else "lamp" if L.shadow else "flame"
    elif L.kind == "area":
        n = "sky" if L.pos[2] > 10 else "back" if L.pos[1] > 0 else "fill"
    elif L.only:
        n = {"step": "rake", "stone": "wall", "cloak": "rim"}[L.only[0]]
    else:
        n = "shaft" if L.haze else "moon" if L.color[2] > L.color[0] else "beam"
    seen[n] = seen.get(n, 0) + 1
    return n if n not in ("lamp", "flame") else "%s%d" % (n, seen[n])


def main():
    spec = importlib.util.spec_from_file_location("wide_scene", os.path.join(HERE, "wide", "scene.py"))
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    sc = m.scene()
    seen, r = {}, lambda v: [round(float(x), 4) for x in v]
    lights = [dict(name=name(L, seen), kind=L.kind, pos=r(L.pos), way=r(way(L.rot)), color=r(L.color), watts=float(L.watts), radius=L.radius,
                   shadow=bool(L.shadow), haze=float(L.haze), cone=round(float(L.cone), 5), blend=L.blend, only=list(L.only))
              for L in sc.residents.lights(T) if L.kind != "sun" and L.watts]
    air = dict(sc.residents.world, breach=r(m.S.BREACH), shaft_at=r(m.S.SHAFT_AT), shaft_r=m.S.SHAFT_R, dust_r=m.DUST_R)
    air = {k: r(v) if isinstance(v, (tuple, list, np.ndarray)) else v for k, v in air.items()}
    with open(OUT, "w") as f:
        json.dump({"lights": lights, "air": air, "flames": [r(p) for _, _, _, p, _ in sc.lamps]}, f, indent=1)
    print("rig: %d lights (%s)" % (len(lights), ", ".join(L["name"] for L in lights)))


if __name__ == "__main__":
    main()
