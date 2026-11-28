"""Design B, "Stone Gone Feral": a prison of dressed stone that nobody keeps. Nothing is carved: rusticated piers, round
arches of counted voussoirs, barrel vaults rib behind rib, galleries on consoles; then the years: parapets and flags
fallen, arches walled up or shored with timber, lime hanging from every ledge. It belongs to what moved in: bats by the
hundred in the vaults and a stream of them up the shaft, rats in file along the copings."""
import numpy as np

import geo as G
import life as L
import world
from kit import H, W, arch_line, arch_top, ashlar, at, half_open, stones, voussoirs, xprism

NAME = "Stone Gone Feral"
X0, X1, SPRING = 1.35, 5.15, 2.9  # the great arch
PIER, FRONT = 1.0, -1.2  # the pier's half width, how far it stands into the void
EDGE = -1.5  # the gallery's edge
TOP = 6.72  # under the gallery slab
PIN = 1.6  # the gallery's stones start this far along the wall: two walls' galleries never overlap in a corner


def tunnel(pts, y0, y1):
    """The inside of a vault: the line pts (x, z) run from y0 to y1, seen from within."""
    p, n = np.asarray(pts, float), len(pts)
    V = np.vstack([np.column_stack([p[:, 0], np.full(n, y), p[:, 1]]) for y in (y0, y1)])
    F = [f for i in range(n - 1) for f in ([i, i + 1, n + i + 1], [i, n + i + 1, n + i])]
    return V, np.array(F)


def pier(g, fr, rng):
    """A rusticated pier with a passage through it for whoever walks the gallery, and its corbels under the slab."""
    kw = dict(ch=0.51, bevel=0.045, proud=0.02, gone=0.012)
    ashlar(g, fr, -PIER, PIER, 0, 5.6, FRONT, FRONT + 0.4, rng, bl=1.0, **kw)
    door = lambda c: (c, lambda z: 0.34 if z < 1.9 else 0.0)
    ashlar(g, at(fr, [-PIER, 0.6, 0], G.rotz(-np.pi / 2)), 0, 0.8, 0, 5.6, 0, 0.4, rng, bl=0.8, hole=door(0.95), **kw)
    ashlar(g, at(fr, [PIER, FRONT + 0.4, 0], G.rotz(np.pi / 2)), 0, 0.8, 0, 5.6, 0, 0.4, rng, bl=0.8, hole=door(0.45), **kw)
    g.add("stone", *G.box([-0.6, FRONT + 0.4, 0.07], [0.6, 0.6, 5.55]), fr=fr, tone=0.45)
    g.add("dark", *G.box([-0.96, -0.68, 0.085], [0.96, -0.02, 2.0]), fr=fr)
    for z, o in ((5.6, 0.07), (5.97, 0.17), (6.35, 0.27)):  # three corbel courses, each further out
        for a, b in ((-PIER - o, -0.02), (-0.02, PIER + o)):
            g.add("stone", *G.box([a, FRONT - o, z], [b, 0.6, min(z + 0.37, TOP - 0.01)]), fr=fr, tone=rng.uniform(1.0, 1.2))
    for sx in (-1, 1):  # an iron anchor plate and a ring
        f = at(fr, [sx * 0.45, FRONT - 0.075, 4.3])
        for a in (-0.7, 0.7):
            g.add("iron", *G.cbox([0, 0.008 * a, 0], [0.07, 0.03, 0.6]), fr=f.turn(G.roty(a)))
    t = np.linspace(0, 2 * np.pi, 13)
    g.add("iron", *G.tube3(np.column_stack([0.17 * np.cos(t), np.full(13, FRONT - 0.1), 3.3 + 0.17 * np.sin(t)]), 0.022, 5), fr=fr, flat=False)
    g.add("iron", *G.cbox([0, FRONT - 0.07, 3.5], [0.1, 0.08, 0.12]), fr=fr)


def within(g, fr, rng, tier):
    """What the arch holds: its vault, rib behind rib, and at its end a door up some steps; or a grille; or the
    builders' centring; or a rough blocking wall."""
    what = rng.random()
    line = np.vstack([[X0, 0.06], arch_line(X0, X1, SPRING, n=9), [X1, 0.06]])
    g.add("stone", *tunnel(line, 0.85, 4.6), fr=fr, tone=0.7)
    g.add("step", *G.box([X0 - 0.3, -0.1, -0.03], [X1 + 0.3, 4.7, 0.06]), fr=fr, tone=0.85)
    for j, y in enumerate((1.7, 2.75, 3.8)):  # the ribs
        ins = 0.14 + 0.05 * j
        stones(g, fr, voussoirs(X0 + ins, X1 - ins, SPRING, n=5, width=0.3), y, y + 0.34, rng, proud=0.0, tone=(0.8, 1.05))
        for a, b in ((X0 - 0.1, X0 + ins), (X1 - ins, X1 + 0.1)):
            ashlar(g, fr, a, b, 0.06, SPRING, y, y + 0.34, rng, ch=0.58, bl=2, proud=0.0, tone=(0.8, 1.05))
    if what < 0.2:  # walled up, roughly, with a slit left
        ashlar(g, fr, X0 + 0.01, X1 - 0.01, 0.075, 4.9, 0.42, 0.8, rng, ch=0.36, bl=0.6, proud=0.07, tone=(0.7, 1.0), gone=0.03,
               hole=((X0 + X1) / 2, lambda z: 0.12 if 1.9 < z < 3.2 else 0.0))
        return
    ashlar(g, fr, X0 - 0.1, X1 + 0.1, 0.06, 4.9, 4.6, 4.9, rng, ch=0.55, bl=1.1, tone=(0.6, 0.85),
           hole=((X0 + X1) / 2, lambda z: 0.5 if z < 3.0 else 0.0))
    g.add("dark", *G.box([2.72, 4.8, 0.9], [3.78, 4.95, 3.0]), fr=fr)
    if what > 0.6:  # a lamp under the vault
        g.add("iron", *G.box([3.23, 2.2, 3.9], [3.27, 2.24, 4.75]), fr=fr)
        g.lamps.append((world.lantern(g, at(fr, [3.25, 2.22, 3.9])), world.Z, 24, tier))
    g.add("step", *G.flight(5, 0.3, 0.18, 1.4, 0.18), fr=at(fr, [2.55, 3.05, 0.06]), tone=0.95)
    if what < 0.5:  # a grille, bars missing
        top = arch_top(X0, X1, SPRING)
        for x in np.arange(X0 + 0.19, X1 - 0.1, 0.38):
            z0 = 0.06 if rng.random() > 0.12 else rng.uniform(2.5, 3.5)
            g.add("iron", *G.box([x - 0.03, 0.44, z0], [x + 0.03, 0.5, top(x)]), fr=fr)
        for z in (1.25, 2.8):
            g.add("iron", *G.box([X0, 0.4, z], [X1, 0.44, z + 0.1]), fr=fr)
    elif what < 0.72:  # the centring the builders left: tie beam, king post, struts
        g.add("wood", *G.box([X0, 0.2, SPRING - 0.02], [X1, 0.48, SPRING + 0.24]), fr=fr, tone=0.9)
        g.add("wood", *G.box([3.13, 0.24, SPRING + 0.24], [3.37, 0.44, SPRING + 1.86]), fr=fr, tone=1.1)
        for i, (a, s) in enumerate(((0.55, 1), (1.05, 1), (0.55, -1), (1.05, -1))):
            g.add("wood", *G.box([-0.09, 0.252 + 0.012 * i, 0.0], [0.09, 0.39 + 0.012 * i, 1.72]), fr=at(fr, [3.25, 0, SPRING + 0.14], G.roty(s * a)), tone=rng.uniform(0.8, 1.2))
        for x in (X0 + 0.25, X1 - 0.43):  # props under the beam
            g.add("wood", *G.box([x, 0.24, 0.06], [x + 0.18, 0.44, SPRING - 0.02]), fr=fr, tone=rng.uniform(0.8, 1.2))


def bay(g, fr, rng, tier, k, b):
    pier(g, fr, rng)
    ring = voussoirs(X0, X1, SPRING, n=7, width=0.55, key=0.5)
    stones(g, fr, ring[:-1], -0.12, 0.9, rng, proud=0.03, bevel=0.035, tone=(0.95, 1.2), gone=0.0)
    stones(g, fr, ring[-1:], -0.3, 0.9, rng, bevel=0.05, tone=(1.15, 1.25))
    for a, c in ((PIER, X0), (X1, W - PIER)):  # jambs and imposts
        ashlar(g, fr, a, c, 0.06, SPRING - 0.2, -0.123, 0.9, rng, ch=0.53, bl=2, bevel=0.035, proud=0.004)
        g.add("stone", *G.box([a - 0.04, -0.26, SPRING - 0.2], [c + 0.06, 0.9, SPRING - 0.004]), fr=fr, tone=1.2)
    ashlar(g, fr, PIER, W - PIER, 0.06, TOP, 0.0, 0.85, rng, ch=0.5, bl=1.0, gone=0.025,
           hole=((X0 + X1) / 2, half_open(X0, X1, SPRING, grow=0.5)))
    within(g, fr, rng, tier)
    for x in (1.2, 4.8):  # a barred window in each spandrel
        g.add("dark", *G.box([x, -0.07, 4.95], [x + 0.5, 0.1, 5.55]), fr=fr)
        for a, c, z0, z1 in ((x - 0.14, x, 4.83, 5.67), (x + 0.5, x + 0.64, 4.83, 5.67), (x, x + 0.5, 4.83, 4.95), (x, x + 0.5, 5.55, 5.69)):
            g.add("stone", *G.box([a, -0.15, z0], [c, 0.1, z1]), fr=fr, tone=rng.uniform(1.05, 1.25))
        for j in range(3):
            g.add("iron", *G.box([x + 0.1 + j * 0.13, -0.11, 4.95], [x + 0.14 + j * 0.13, -0.08, 5.55]), fr=fr)
    g.add("stone", *xprism([(0.1, 5.9), (-0.1, 5.9), (-0.19, 5.98), (-0.19, 6.08), (0.1, 6.08)], PIER + 0.3, W - PIER - 0.3), fr=fr, tone=1.15)
    for x in np.arange(1.76, 5.0, 1.0):  # consoles under the gallery
        g.add("stone", *xprism([(0.2, 6.1), (-0.25, 6.1), (-0.8, 6.27), (-1.2, 6.5), (EDGE + 0.08, TOP - 0.02), (0.2, TOP - 0.02)], x - 0.2, x + 0.2),
              fr=fr, tone=rng.uniform(1.0, 1.2))
    for j in range(4):  # the gallery's flags; the parapet of the tier above stands on them
        if rng.random() > 0.1:
            g.add("step", *G.box([j * W / 4 + 0.012 + PIN, EDGE - 0.06 * rng.random(), TOP], [(j + 1) * W / 4 - 0.012 + PIN, 0.86, H]), fr=fr,
                  tone=rng.uniform(0.9, 1.15))
    if (tier, k, b) != (0, 2, 2):  # the parapet: upright slabs under a coping (open where the bearer's landing meets it)
        xs = np.linspace(0, W, 9) + PIN
        for j in range(8):
            if rng.random() > 0.22:
                g.add("stone", *G.box([xs[j] + 0.015, EDGE + 0.04, 0.0], [xs[j + 1] - 0.015, EDGE + 0.24, 0.93 + 0.05 * rng.random()]), fr=fr,
                      tone=rng.uniform(0.9, 1.2))
        for j in range(4):
            if rng.random() > 0.3:
                g.add("stone", *G.box([j * W / 4 + 0.02 + PIN, EDGE - 0.02, 0.985], [(j + 1) * W / 4 - 0.02 + PIN, EDGE + 0.31, 1.1]), fr=fr,
                      tone=rng.uniform(1.05, 1.25))
    for _ in range(rng.integers(0, 3)):  # a fallen stone on the gallery
        s = rng.uniform(0.25, 0.5)
        g.add("stone", *G.cbox([0, 0, 0], [s * 1.6, s, s * 0.8]),
              fr=at(fr, [rng.uniform(1.3, 5.2), rng.uniform(-1.1, -0.4), s * 0.37], G.rotz(rng.uniform(0, 3)) @ G.rotx(rng.uniform(-0.3, 0.3))), tone=rng.uniform(0.8, 1.2))

    feral(g, fr, rng)


def feral(g, fr, rng):
    """What moved in and what the damp did: lime drips, roosts in the vault, rats on the coping, a few roots."""
    L.drips(g, fr, rng, PIER + 0.2, W - PIER - 0.2, EDGE + 0.15, TOP - 0.02, rng.integers(4, 16), 0.9)
    L.drips(g, fr, rng, X0 + 0.9, X1 - 0.9, rng.uniform(0.0, 0.8), SPRING + 1.75, rng.integers(0, 7), 0.6)
    L.drips(g, fr, rng, PIER, W - PIER, -0.14, 6.0, rng.integers(0, 8), 0.4)
    for _ in range(rng.integers(0, 4)):  # roosts along the vault's crown
        L.roost(g, at(fr, [(X0 + X1) / 2 + rng.normal(0, 0.5), rng.uniform(0.2, 3.5), SPRING + 1.8]), rng, rng.integers(8, 40), 0.7)
    if rng.random() < 0.5:
        L.rats(g, fr, rng, PIN + 0.2, W + PIN - 0.2, EDGE + 0.14, 1.1, rng.integers(2, 7))
    if rng.random() < 0.3:
        L.rats(g, fr, rng, PIER + 0.3, W - PIER - 0.3, -0.05, 6.08, rng.integers(1, 4))
    if rng.random() < 0.3:
        L.rubble(g, fr, rng, [rng.uniform(1.5, 5.0), rng.uniform(-0.9, 0.6), 0.06], rng.integers(4, 12), 0.4)
    if rng.random() < 0.35:
        L.veil(g, fr, rng, 0.5, W - 0.5, EDGE - 0.02, TOP - 0.05, rng.integers(2, 7), 2.0)
    if rng.random() < 0.2:
        L.root(g, fr, rng, [rng.uniform(1.2, 5.2), -0.2, TOP - 0.1], [rng.normal(0, 0.3), 0, -1], rng.uniform(2, 5), rng.uniform(0.05, 0.1), face=-0.035)


def corner(g, fr, rng):
    pass


def girder(g, f, L, rng):
    """One cheek of a flight, level in its own axes (the frame shears it to the rake): parapet and coping, stringer,
    an arcade of round arches on short piers, a bottom chord."""
    kw = dict(bevel=0.03, proud=0.015)
    ashlar(g, f, 0, L, 0.12, 0.98, 0.07, 0.38, rng, ch=0.43, bl=0.9, gone=0.06, proud=0.015)
    ashlar(g, f, 0, L, 0.985, 1.1, -0.03, 0.45, rng, ch=0.2, bl=1.5, gone=0.08, tone=(1.05, 1.25))
    ashlar(g, f, 0, L, -0.8, 0.12, 0.0, 0.45, rng, ch=0.46, bl=1.1, **kw)
    n = max(int(L / 1.6), 1)
    xs = np.linspace(0, L, n + 1)
    for a, c in zip(xs[:-1], xs[1:]):
        x0, x1 = a + 0.3, c - 0.3
        stones(g, f, voussoirs(x0, x1, -1.6, n=3, width=0.24, key=0.2), -0.08, 0.43, rng, tone=(1.0, 1.2))
        ashlar(g, f, a, c, -1.6, -0.8, 0.0, 0.45, rng, ch=0.4, bl=3, hole=((x0 + x1) / 2, half_open(x0, x1, -1.6, grow=0.25)), **kw)
        for p, q in ((a, x0), (x1, c)):
            ashlar(g, f, p, q, -2.45, -1.6, 0.0, 0.45, rng, ch=0.43, bl=2, **kw)
    ashlar(g, f, 0, L, -2.9, -2.45, -0.05, 0.5, rng, ch=0.45, bl=1.3, **kw)


def flight(g, st, rng):
    """A flight between two stone girders."""
    w, s = st.width, st.rise / st.run
    g.add("step", *G.flight(st.n, st.run / st.n, st.rise / st.n, w, 0.5), fr=st.fr, tone=rng.uniform(0.95, 1.1))
    R = st.fr.R
    left = G.Fr(R @ np.array([[0, 1.0, 0], [-1, 0, 0], [-s, 0, 1]]), st.fr([-0.45, st.run, st.rise]))  # sheared to the rake
    right = G.Fr(R @ np.array([[0, -1.0, 0], [1, 0, 0], [s, 0, 1]]), st.fr([w + 0.45, 0, 0]))
    for f in (left, right):
        girder(g, f, st.run, rng)
    for y, z in ((-3.0, 0.0), (st.run + 0.03, st.rise)):  # landings on consoles
        g.add("step", *G.box([-0.5, y, z - 0.5], [w + 0.5, y + 2.99, z]), fr=st.fr, tone=1.0)
        for x in np.linspace(-0.2, w + 0.2, 4):
            g.add("stone", *G.box([x - 0.18, y + 0.2, z - 1.2], [x + 0.18, y + 2.8, z - 0.5]), fr=st.fr, tone=rng.uniform(0.85, 1.1))
        g.add("stone", *G.box([-0.4, y + 0.9, z - 2.9], [w + 0.4, y + 2.1, z - 1.2]), fr=st.fr, tone=0.8)


def landing(g, rng):
    """The bearer's landing, off the gallery of the near wall."""
    for j, x in enumerate(np.linspace(-9.0, -0.4, 6)[:-1]):
        for i, y in enumerate(np.linspace(-11.48, -3.4, 5)[:-1]):
            g.add("step", *G.box([x + 0.01, y + 0.01, -0.5], [x + 1.71, y + 2.01, -0.04 - 0.003 * ((i + j) % 3)]), tone=rng.uniform(0.9, 1.15))
    for x in (-8.3, -4.7, -1.1):
        g.add("stone", *xprism([(-3.4, -0.5), (-3.4, -1.0), (-4.2, -1.9), (-11.4, -1.9), (-11.4, -0.5)], x - 0.3, x + 0.3), tone=rng.uniform(0.8, 1.0))


def life(g, rng, flights):
    """The colony in the air, the rats where the bearer stands, drips and rats on the flights."""
    L.flock(g, rng, 150)
    L.rats(g, G.Fr(), rng, -8.6, -0.8, -3.75, -0.02, 5, 0.8)
    for i in flights:
        st = world.STAIRS[i]
        for x in (-0.45, st.width + 0.3):
            L.drips(g, st.fr, rng, x, x + 0.15, st.run + 1.5, st.rise - 0.6, 5, 0.8)
            L.drips(g, st.fr, rng, x, x + 0.15, -1.5, -0.6, 5, 0.8)
        L.roost(g, st.fr.at([st.width / 2, st.run / 2, st.rise / 2 - 0.75]), rng, 30, 0.9)
