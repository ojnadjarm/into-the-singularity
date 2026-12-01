"""Hold fast's room, the barred door (dress.py's worked example): a hood mould over each face of the doorway's arch,
a ring of thin stones round its voussoirs standing out 3 cm, above his head as the arch is.
A room's file may set RULE (dress.RULE's keys it changes) and dress(room, kit): room.boxes, room.arches (face, a0, a1,
spring, R or Rs, width, span), room.span, room.kind and room.face (what the next pieces get), room.add (kit's g.add)."""
import numpy as np


def dress(room, kit):
    rng = np.random.default_rng(1)
    for d in room.arches:
        if d["kind"] == "segmental":
            continue
        w = d["width"]
        ring = kit.voussoirs(d["a0"] - w, d["a1"] + w, d["spring"], d["R"] + w, n=4, width=0.09)
        room.span, room.face, room.kind = d["span"], d["face"], "arch"
        kit.stones(room, d["face"], ring, -0.03, 0.1, rng, proud=0.0, bevel=0.008, tone=(1.0, 1.15))
