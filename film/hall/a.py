"""Design A, "Roots Took Hold": the hall is a ruin a tree is eating. A deep arcade (arch behind arch, an aisle, a blind
arcade behind) stands plain and broken; trunks as thick as a man come down the shaft, fork into the walls, wrap the
flights and hang in veils from every edge. Bats roost in the heads of the arches, rats use the roots as roads."""
import numpy as np

import geo as G
import world
import life as L
from kit import H, W, arch_line, ashlar, at, half_open, shaft, stones, voussoirs, xprism, zprism

NAME = "Roots Took Hold"
S, R1 = 2.2, 3.0  # the arcade's springing, its outer order's radius
ORDERS = ((0.8, -0.05, 0.26, 0.26, 9), (1.0, 0.27, 0.58, 0.24, 8), (1.2, 0.59, 0.95, 0.22, 7))  # inset, front, back, ring, stones a side
BACK = 3.4  # the aisle's back wall
PIN = 0.57  # projecting courses start this far along the wall: two walls' never overlap in a corner
CX = W / 2
TRUNKS = ((-4.5, 4.0, 0.55), (4.0, 6.5, 0.45), (7.5, -3.0, 0.4), (-8.5, -4.5, 0.35), (0.5, -1.5, 0.3), (-9.5, 9.5, 0.5), (10.0, 10.0, 0.4))  # x, y, radius


def pier(g, fr, rng):
    """The pier between two bays: plinth, core, the vaulting shaft and its cap."""
    c = at(fr, [0, 0.45, 0])
    g.add("stone", *G.lathe([(0, -0.015), (0.8, -0.015), (0.8, 0.4), (0.7, 0.56), (0, 0.56)], 8), fr=c.turn(G.rotz(np.pi / 8)), tone=1.0)
    g.add("stone", *G.lathe([(0, 0.47), (0.62, 0.47), (0.62, 5.7), (0, 5.7)], 4), fr=c, tone=0.95)
    f = at(fr, [0, -0.22, 0.56])
    g.add("stone", *shaft(0.13, 3.3, 8, base=0.3, cap=0.4, ring=S - 0.56), fr=f, flat=False, tone=1.15)
    g.add("stone", *G.lathe([(0, 3.3), (0.36, 3.3), (0.36, 3.42), (0.3, 3.5), (0, 3.5)], 8), fr=f, tone=1.2)


def jamb(g, fr, rng, s):
    """One side of the arch below its springing (s = 1 the left, -1 the right): stepped plinth, a nook shaft to each
    order, the stepped wall behind them, the abacus."""
    mx = (lambda x: x) if s > 0 else (lambda x: W - x)
    plan = [(mx(x), y) for x, y in ((0.5, -0.32), (0.98, -0.32), (1.45, 0.32), (1.45, 0.97), (0.5, 0.97))]
    g.add("stone", *zprism(plan, 0, 0.5, 0.06), fr=fr, tone=1.0)
    g.add("stone", *zprism(plan, S - 0.13, S + 0.015, -0.05), fr=fr, tone=1.2)
    x0 = 0.5
    for ins, y0, y1, w, n in ORDERS:
        a, b = sorted((mx(x0), mx(ins)))
        g.add("stone", *G.box([a, y0, 0.49], [b, 0.96, S - 0.13]), fr=fr, tone=0.9)
        g.add("stone", *shaft(0.1, S - 0.642, 8, base=0.26, cap=0.3), fr=at(fr, [mx(ins - 0.09), y0 - 0.13, 0.5]), flat=False, tone=1.15)
        x0 = ins


def aisle(g, fr, rng, tier):
    """Behind the arcade: the aisle's floor, its ribs, the back wall with a blind arcade, a door or a lamp."""
    g.add("step", *G.box([PIN - 0.03, -0.42, -0.03], [W + PIN - 0.03, BACK - 0.02, 0.05]), fr=fr, tone=0.85)
    g.add("stone", *G.box([0, BACK, 0.0], [W, BACK + 0.3, 5.5]), fr=fr, tone=0.7)
    g.add("stone", *G.box([0, 0.97, 5.3], [W, BACK, 5.5]), fr=fr, tone=0.45)
    d, L = BACK - 0.95, np.hypot(W, BACK - 0.95)
    rib = lambda span, top, n: (lambda p: np.column_stack([p[:, 0], S + (p[:, 1] - S) * top / (span / 2)]))(arch_line(0, span, S, None, n))
    g.add("stone", *G.band(rib(d, 2.2, 6), 0.2, 0.2, 0.1), fr=at(fr, [0, 0.95, 0], G.rotz(np.pi / 2)), tone=1.1)
    for o, a in (([0, 0.95, 0], np.arctan2(d, W)), ([W, 0.95, 0], np.pi - np.arctan2(d, W))):
        g.add("stone", *G.band(rib(L, 2.75, 9), 0.16, 0.2, 0.08 + 0.01 * (a > 1)), fr=at(fr, o, G.rotz(a)), tone=1.05)
    g.add("stone", *G.band(arch_line(0.1, W - 0.1, S, 3.2, 9), 0.18, 0.12, BACK - 0.012), fr=fr, tone=1.0)
    what = rng.random()
    for j, x in enumerate((1.3, CX, W - 1.3)):  # the blind arcade
        g.add("stone", *G.band(np.vstack([[x - 0.62, 0.03], arch_line(x - 0.62, x + 0.62, 2.0, 1.0, 6), [x + 0.62, 0.03]]), 0.14, 0.12, BACK), fr=fr, tone=1.15)
        door = j == 1 and what < 0.4
        g.add("wood" if door else "dark", *prismed(arch_line(x - 0.55, x + 0.55, 2.0, 1.0, 6), BACK - 0.03 - 0.01 * j), fr=fr, tone=0.9)
        g.add("stone", *shaft(0.06, 1.95, 6, base=0.15, cap=0.18), fr=at(fr, [x - 0.62, BACK - 0.115, 0.05]), flat=False, tone=1.15)
    g.add("stone", *shaft(0.06, 1.95, 6, base=0.15, cap=0.18), fr=at(fr, [W - 0.68, BACK - 0.115, 0.05]), flat=False, tone=1.15)
    g.add("stone", *xprism([(BACK - 0.14, 3.5), (BACK, 3.42), (BACK, 3.62), (BACK - 0.14, 3.62)], 0.2, W - 0.2), fr=fr, tone=1.1)
    if what > 0.62:  # a lamp at the crossing of the ribs
        g.add("iron", *G.box([CX - 0.02, 2.15, 3.8], [CX + 0.02, 2.19, 4.9]), fr=fr)
        g.lamps.append((world.lantern(g, at(fr, [CX, 2.17, 3.8])), world.Z, 24, tier))


def prismed(line, y):
    """A thin panel under an arch line, standing on the floor."""
    p = np.vstack([[line[0, 0], 0.05], line, [line[-1, 0], 0.05]])
    c = np.array([p[:, 0].mean(), 0.05])
    V = np.vstack([[c[0], y, c[1]], np.column_stack([p[:, 0], np.full(len(p), y), p[:, 1]])])
    return V, np.array([[0, i + 1, i] for i in range(1, len(p))])


def parapet(g, f, x0, x1, rng, y=-0.52, gone=0.2):
    """A parapet from x0 to x1: rails, posts, a slab in each panel, many gone."""
    g.add("stone", *G.box([x0, y, 0.025], [x1, y + 0.16, 0.13]), fr=f, tone=1.05)
    g.add("stone", *xprism([(y - 0.04, 0.9), (y + 0.2, 0.9), (y + 0.16, 1.02), (y, 1.02)], x0, x1), fr=f, tone=1.2)
    xs = np.linspace(x0, x1, max(int(round((x1 - x0) / 0.8)), 1) + 1)
    for a, b in zip(xs[:-1], xs[1:]):
        g.add("stone", *G.box([a - 0.05, y + 0.02, 0.13], [a + 0.05, y + 0.14, 0.9]), fr=f, tone=1.1)
        if rng.random() > gone:
            g.add("stone", *G.box([a + 0.09, y + 0.05, 0.13], [b - 0.09, y + 0.11, 0.9 - 0.3 * (rng.random() < 0.15)]), fr=f, tone=rng.uniform(0.85, 1.1))


def bay(g, fr, rng, tier, k, b):
    pier(g, fr, rng)
    for s in (1, -1):
        jamb(g, fr, rng, s)
    for i, (ins, y0, y1, w, n) in enumerate(ORDERS):
        stones(g, fr, voussoirs(ins, W - ins, S, R1 - (ins - 0.8), n, w), y0, y1, rng, proud=0.012, tone=(1.0 - 0.07 * i, 1.2 - 0.07 * i),
               gone=0.012)
    g.add("stone", *G.band(arch_line(0.8, W - 0.8, S, R1, 12, grow=0.33), 0.14, 0.13, -0.05), fr=fr, tone=1.25)
    ashlar(g, fr, 0, W, 0.012, 5.72, 0.0, 0.5, rng, ch=0.44, bl=0.85, proud=0.012, gone=0.01, hole=(CX, half_open(0.8, W - 0.8, S, R1, grow=0.2)))
    aisle(g, fr, rng, tier)
    g.add("stone", *G.box([0, 0.0, 5.72], [W, 0.615, H - 0.01]), fr=fr, tone=0.9)
    g.add("stone", *xprism([(0.05, 5.73), (-0.06, 5.73), (-0.1, 5.8), (0.05, 5.8)], PIN, W + PIN), fr=fr, tone=1.15)
    xs = np.linspace(0, W, 14)
    for a, c in zip(xs[:-1], xs[1:]):  # the frieze: small arches on corbels
        g.add("stone", *xprism([(0.012, 5.84), (-0.07, 5.9), (-0.13, 5.99), (0.012, 5.99)], a - 0.05, a + 0.05), fr=fr, tone=1.2)
    for prof, t in (([(0.05, 6.34), (-0.1, 6.34), (-0.36, 6.6), (0.05, 6.6)], 1.05), ([(0.05, 6.6), (-0.42, 6.6), (-0.42, 6.78), (0.05, 6.78)], 1.15),
                    ([(0.05, 6.78), (-0.46, 6.78), (-0.6, 6.9), (-0.6, H), (0.05, H)], 1.25)):
        g.add("stone", *xprism(prof, PIN, W + PIN), fr=fr, tone=t)
    parapet(g, fr, PIN, W + PIN, rng)
    grown(g, fr, rng)


def grown(g, fr, rng):
    """What the tree did to a bay: roots down its face and out of its arch, veils, a roost, fallen stone."""
    for _ in range(rng.integers(1, 4)):  # down the face from the cornice
        L.root(g, fr, rng, [rng.uniform(0.3, W - 0.3), -0.6, H - 0.05], [rng.normal(0, 0.3), 0, -1], rng.uniform(3, 9), rng.uniform(0.07, 0.2), face=-0.02, wild=0.55)
    if rng.random() < 0.5:  # out of the aisle, over the sill, down into the void
        x = rng.uniform(1.4, W - 1.4)
        L.root(g, fr, rng, [x, BACK - 0.1, rng.uniform(0.6, 3.0)], [0, -1, -0.1], rng.uniform(5, 9), rng.uniform(0.12, 0.26), wild=0.4, grip=0.16)
    if rng.random() < 0.3:  # round the pier
        t = np.linspace(0, 1, 26)
        a = 2.5 * np.pi * t + rng.uniform(0, 6)
        g.add("root", *G.tube3(np.column_stack([0.74 * np.cos(a), 0.45 + 0.74 * np.sin(a), 5.6 - 5.2 * t]), 0.13 * (1 - 0.5 * t), 6), fr=fr, flat=False,
              tone=rng.uniform(1.3, 2.2))
    L.veil(g, fr, rng, 0.2, W - 0.2, -0.58, H - 0.12, rng.integers(3, 12), 3.2)
    if rng.random() < 0.6:
        L.veil(g, fr, rng, 2.0, W - 2.0, 0.1, 4.9, rng.integers(3, 8), 2.2)
    if rng.random() < 0.4:
        L.roost(g, at(fr, [CX + rng.normal(0, 0.4), 0.45, 5.0]), rng, rng.integers(6, 22), 0.6)
    if rng.random() < 0.35:
        L.rubble(g, fr, rng, [rng.uniform(1.5, W - 1.5), rng.uniform(0.2, 2.4), 0.05], rng.integers(3, 9))
    if rng.random() < 0.3:
        L.rats(g, fr, rng, 0.4, W - 0.4, -0.44, 1.02, rng.integers(1, 4))


def corner(g, fr, rng):
    pass


def girder(g, f, L, rng):
    """One cheek of a flight, level in its own axes (the frame shears it to the rake): pierced parapet, moulded
    stringer, a hanging arcade on colonnettes down to a rib."""
    parapet(g, at(f, [0, 0, 0.1]), 0, L, rng, y=0.1)
    g.add("stone", *G.box([0, 0.0, -0.55], [L, 0.4, 0.1]), fr=f, tone=1.0)
    g.add("stone", *xprism([(-0.07, -0.1), (0.0, -0.18), (0.0, 0.14), (-0.07, 0.14)], 0.02, L - 0.02), fr=f, tone=1.2)
    g.add("stone", *xprism([(-0.05, -0.6), (0.0, -0.66), (0.3, -0.66), (0.3, -0.5), (-0.05, -0.5)], 0.03, L - 0.03), fr=f, tone=1.15)
    xs = np.linspace(0, L, max(int(L / 1.3), 1) + 1)
    for a, c in zip(xs[:-1], xs[1:]):
        g.add("stone", *G.band(np.vstack([[a + 0.08, -1.75], arch_line(a + 0.08, c - 0.08, -1.5, 0.9, 6), [c - 0.08, -1.75]]), 0.12, 0.22, 0.26), fr=f, tone=1.1)
        g.add("stone", *shaft(0.07, 0.62, 6, base=0.12, cap=0.16), fr=at(f, [a, 0.15, -2.37]), flat=False, tone=1.15)
    g.add("stone", *G.box([0.04, 0.03, -2.6], [L - 0.04, 0.27, -2.37]), fr=f, tone=1.05)


def flight(g, st, rng):
    """A flight between two open Gothic girders; pinnacles at its landings."""
    w, s = st.width, st.rise / st.run
    g.add("step", *G.flight(st.n, st.run / st.n, st.rise / st.n, w, 0.5), fr=st.fr, tone=rng.uniform(0.95, 1.1))
    R = st.fr.R
    girder(g, G.Fr(R @ np.array([[0, 1.0, 0], [-1, 0, 0], [-s, 0, 1]]), st.fr([-0.4, st.run, st.rise])), st.run, rng)  # sheared to the rake
    girder(g, G.Fr(R @ np.array([[0, -1.0, 0], [1, 0, 0], [s, 0, 1]]), st.fr([w + 0.4, 0, 0])), st.run, rng)
    for y, z in ((-3.0, 0.0), (st.run + 0.03, st.rise)):
        g.add("step", *G.box([-0.5, y, z - 0.4], [w + 0.5, y + 2.99, z]), fr=st.fr, tone=1.0)
        g.add("stone", *xprism([(y - 0.08, z - 0.4), (y + 0.4, z - 1.0), (y + 2.6, z - 1.0), (y + 3.07, z - 0.4)], -0.58, w + 0.58), fr=st.fr, tone=0.85)
        for x in (-0.35, w + 0.35):
            for yy in (y + 0.14, y + 2.85):
                g.add("stone", *G.lathe([(0, -1.5), (0.1, -1.3), (0.17, -1.0), (0.17, 1.05), (0.24, 1.1), (0.24, 1.2), (0, 1.2)], 4),
                      fr=at(st.fr, [x, yy, z], G.rotz(np.pi / 4)), tone=1.15)


def landing(g, rng):
    """The bearer's landing, off the near wall's aisle."""
    g.add("step", *G.box([-9.0, -12.5, -0.45], [-0.4, -3.4, -0.04]), tone=1.05)
    g.add("stone", *xprism([(-3.3, -0.45), (-4.0, -1.1), (-12.5, -1.1), (-12.5, -0.45)], -9.1, -0.3), tone=0.85)
    for x in (-8.85, -0.55):
        g.add("stone", *G.lathe([(0, -1.6), (0.12, -1.3), (0.2, -1.0), (0.2, 1.05), (0.28, 1.1), (0.28, 1.2), (0, 1.2)], 4),
              fr=G.Fr(G.rotz(np.pi / 4), [x, -3.55, -0.02]), tone=1.15)


def life(g, rng, flights):
    """The tree's trunks down the shaft, their arms out to the walls and round the flights; the bats in the air."""
    for x, y, r in TRUNKS:
        t = np.linspace(0, 1, 60)
        ph = rng.uniform(0, 6, 2)
        path = np.column_stack([x + 0.9 * np.sin(5 * t + ph[0]) + 0.3 * np.sin(17 * t), y + 0.9 * np.sin(4 * t + ph[1]) + 0.3 * np.cos(13 * t), 20.5 - 37 * t])
        g.add("root", *G.tube3(path, r * (1 - 0.6 * t), 8), flat=False, tone=rng.uniform(1.3, 2.0))
        for i in rng.choice(np.arange(3, 56), 13, replace=False):  # arms: out and down
            d = np.array([*rng.normal(0, 1, 2), -0.3])
            L.root(g, G.Fr(), rng, path[i], d, rng.uniform(4, 11), 0.55 * r * (1 - 0.6 * t[i]), kids=2, wild=0.35, grip=0.1)
    for i in flights:  # along the flights' cheeks, and hanging off them
        st = world.STAIRS[i]
        s = st.rise / st.run
        for x in (-0.45, st.width + 0.45):
            if rng.random() < 0.75:
                y = np.linspace(-2.5, st.run + 2.5, 30)
                z = np.clip(y, 0, st.run) * s + 0.15 + 0.12 * np.sin(2.1 * y + rng.uniform(0, 6))
                g.add("root", *G.tube3(np.column_stack([x + 0.12 * np.sin(1.3 * y + rng.uniform(0, 6)), y, z]), rng.uniform(0.08, 0.16), 6), fr=st.fr, flat=False,
                      tone=rng.uniform(1.3, 2.2))
            for y in rng.uniform(0, st.run, rng.integers(4, 12)):
                L.root(g, st.fr, rng, [x, y, y * s - 0.5], [0, 0, -1], rng.uniform(0.8, 4.5), rng.uniform(0.025, 0.06), kids=1, wild=0.15, grip=0.5)
    L.flock(g, rng, 26)
    L.rats(g, G.Fr(), rng, -8.6, -0.8, -3.75, -0.02, 3, 0.8)
