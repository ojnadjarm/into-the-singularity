"""Design C, "Stepwell Turned Sixways": the walls themselves are stairs. Each bay is a field of a stepwell (terraces
that rake back, paired flights on every riser) held in a frame of pillars and bracketed beams, and the field is turned
to another gravity from bay to bay; where the wall is someone's floor it sinks into a square stepped pit. Each field's
roots, lime and sleeping bats hang along that field's own down, so the air shows six gravities at once. Flights across
the void are stairs on both faces and down both flanks."""
import numpy as np

import geo as G
import life as L
import world
from kit import H, W, ashlar, at, xprism, zprism

NAME = "Stepwell Turned Sixways"
F = 5.7  # the field's side
Z0 = 0.25  # the field stands on a kerb
T = F / 4  # a terrace's height
PIN = 1.0  # projecting courses start this far along the wall: two walls' never overlap in a corner
CX = W / 2


def pair(u0, v0, d0, d1, n, r):
    """Two flights of n steps (tread and rise r) that meet at a landing, from u0, standing on v0, between d0 and d1."""
    parts = []
    for j in range(n):
        for a in (u0 + j * r, u0 + (2 * n - 1 - j) * r):
            parts.append(G.box([a, d0, v0], [a + r, d1, v0 + (j + 1) * r]))
    return G.join(*parts)


def raked(g, f, rng, tier):
    """Four terraces that rake back, two pairs of flights on each riser, a niche where two pairs meet."""
    r = T / 6
    for i in range(4):
        d = 0.35 + 0.72 * i
        g.add("stone", *G.box([0, d + 0.3, i * T], [F, d + 1.0, (i + 1) * T]), fr=f, tone=0.6)
        ashlar(g, f, 0, F, i * T, (i + 1) * T, d, d + 0.3, rng, ch=T / 3, bl=0.95, proud=0.02, tone=(0.7, 0.98), gone=0.02)
        for u0 in (0.0, F / 2):
            if rng.random() > 0.05:
                g.add("step", *pair(u0, i * T, d - 0.5, d, 6, r), fr=f, tone=rng.uniform(0.9, 1.2))
            else:  # a pair fallen: its stones lie on the terrace
                for _ in range(4):
                    s = rng.uniform(0.2, 0.4)
                    g.add("step", *G.cbox([0, 0, 0], [s * 1.5, s, s * 0.8]),
                          fr=at(f, [u0 + rng.uniform(0.4, 2.4), d - 0.25, i * T + s * 0.36], G.rotz(rng.uniform(0, 3)) @ G.roty(rng.uniform(-0.3, 0.3))), tone=rng.uniform(0.8, 1.2))
        g.add("dark", *G.box([F / 2 - 0.2, d - 0.03, i * T + 0.5], [F / 2 + 0.2, d + 0.1, i * T + 1.1]), fr=f)
        g.add("stone", *G.box([F / 2 - 0.3, d - 0.08, i * T + 1.1], [F / 2 + 0.3, d + 0.1, i * T + 1.22]), fr=f, tone=1.2)
    if rng.random() < 0.3:
        g.add("iron", *G.box([F / 2 - 0.02, -0.02, 4.3], [F / 2 + 0.02, 0.02, F]), fr=f)
        g.lamps.append((world.lantern(g, at(f, [F / 2, 0.0, 4.3])), world.Z, 24, tier))


def pit(g, f, rng):
    """A square stepped pit sunk in the wall: the stepwell of whoever stands on this wall. Three rings of treads,
    paired flights down every riser, the shaft dark at its middle."""
    e, n = 0.8, 4
    r = e / n
    for q in range(4):
        fq = at(f, [F / 2, 0, F / 2], G.roty(q * np.pi / 2)).at([-F / 2, 0, -F / 2])
        for j in range(3):
            d = 0.15 + e * j
            g.add("stone", *G.box([e * j, d, e * j], [F - e * (j + 1), 3.2, e * (j + 1)]), fr=fq, tone=rng.uniform(0.85, 1.1))
            side = F - 2 * e * (j + 1)
            for m in range(int(side // (2 * n * r + 0.2))):  # pairs of flights down to the next ring
                k = int(side // (2 * n * r + 0.2))
                u0 = e * (j + 1) + (side - k * 2 * n * r) / (k + 1) * (m + 1) + m * 2 * n * r
                parts = []
                for s in range(n):
                    for a in (u0 + s * r, u0 + (2 * n - 1 - s) * r):
                        parts.append(G.box([a, d + e - (s + 1) * r, e * (j + 1)], [a + r, d + e, e * (j + 1) + 0.28]))
                g.add("step", *G.join(*parts), fr=fq, tone=rng.uniform(0.95, 1.2))
    g.add("dark", *G.box([3 * e, 0.15 + 3 * e, 3 * e], [F - 3 * e, 3.2, F - 3 * e]), fr=f)


def pavilion(g, f, rng):
    """Three storeys of small pillared halls: someone lives in the wall."""
    g.add("stone", *G.box([0, 1.3, 0], [F, 1.6, F]), fr=f, tone=0.6)
    xs = np.linspace(0.2, F - 0.2, 5)
    for s in range(3):
        z = s * F / 3
        g.add("step", *G.box([0, -0.3 + 0.02 * s, z], [F, 1.3, z + 0.14]), fr=f, tone=1.0)
        g.add("stone", *G.box([0, -0.12, z + 1.52], [F, 0.2, z + 1.72]), fr=f, tone=1.1)
        g.add("stone", *xprism([(0.2, z + 1.72), (-0.2, z + 1.72), (-0.62, z + 1.8), (-0.62, z + 1.85), (0.2, z + 1.9 - 0.001 * s)], 0, F), fr=f, tone=1.2)
        for j, x in enumerate(xs):
            g.add("stone", *G.lathe([(0, 0.14), (0.16, 0.14), (0.16, 0.34), (0.1, 0.4), (0.1, 1.2), (0.14, 1.26), (0.1, 1.32), (0.2, 1.5), (0.2, 1.52), (0, 1.52)], 4),
                  fr=at(f, [x, 0.04, z], G.rotz(np.pi / 4)), tone=rng.uniform(1.0, 1.2))
            if j < 4 and rng.random() < 0.8:
                g.add("dark", *G.box([x + 0.4, 1.26 - 0.01 * j, z + 0.14], [xs[j + 1] - 0.4, 1.32, z + 1.3]), fr=f)


def pillar(g, fr, rng):
    """The pillar between two bays: base, square shaft, band, eight-sided shaft, brackets stepping out to the beam."""
    c = at(fr, [0, -0.05, 0])
    g.add("stone", *zprism([(-0.5, -0.5), (0.5, -0.5), (0.5, 0.5), (-0.5, 0.5)], -0.03, 0.6, 0.08), fr=c, tone=1.0)
    g.add("stone", *G.box([-0.4, -0.4, 0.6], [0.4, 0.4, 2.4]), fr=c, tone=rng.uniform(0.95, 1.1))
    g.add("stone", *zprism([(-0.47, -0.47), (0.47, -0.47), (0.47, 0.47), (-0.47, 0.47)], 2.4, 2.62, 0.05), fr=c, tone=1.2)
    g.add("stone", *G.lathe([(0, 2.6), (0.43, 2.6), (0.43, 4.9), (0, 4.9)], 8), fr=c.turn(G.rotz(np.pi / 8)), tone=rng.uniform(0.95, 1.1))
    for i, o in enumerate((0.5, 0.85, 1.17)):  # brackets
        z = 4.9 + 0.347 * i
        g.add("stone", *G.box([-o, -0.42 - 0.12 * i, z], [o, 0.37 + 0.008 * i, z + 0.347 - 0.001 * i]), fr=c, tone=1.05 + 0.07 * i)
        g.add("stone", *G.box([-0.3, -0.5 - 0.2 * i, z + 0.02], [0.3, -0.4, z + 0.33]), fr=c, tone=1.1 + 0.05 * i)


def bay(g, fr, rng, tier, k, b):
    pillar(g, fr, rng)
    g.add("stone", *G.box([PIN, -0.45, 0], [W + PIN, 0.4, Z0]), fr=fr, tone=1.0)  # kerb
    what = rng.random()
    turn = rng.integers(0, 4) if 0.33 < what < 0.86 else 0
    f = at(fr, [CX, 0, Z0 + F / 2], G.roty(turn * np.pi / 2)).at([-F / 2, 0, -F / 2])
    if what < 0.33:
        pit(g, f, rng)
    elif what < 0.86:
        raked(g, f, rng, tier)
    else:
        pavilion(g, f, rng)
    fallen(g, fr, f, rng, what)
    z = Z0 + F
    g.add("stone", *G.box([0, 0.0, z], [W, 0.5, H - 0.01]), fr=fr, tone=0.8)
    for x in np.arange(1.45, W - 1.3, 0.6):  # brackets under the beam
        g.add("stone", *xprism([(0.0, z), (-0.1, z), (-0.3, z + 0.14), (-0.42, z + 0.35), (0.0, z + 0.35)], x - 0.11, x + 0.11), fr=fr, tone=1.15)
    g.add("stone", *G.box([1.2, -0.46, z + 0.35], [W - 1.2, 0.0, z + 0.75]), fr=fr, tone=1.05)
    for x in np.arange(1.45, W - 1.3, 0.4):  # nail-heads along the beam
        g.add("stone", *G.lathe([(0, 0), (0.13, 0), (0, 0.08)], 4), fr=at(fr, [x, -0.46, z + 0.55], G.rotx(np.pi / 2)), tone=1.25)
    g.add("stone", *xprism([(0.3, 6.7), (-0.4, 6.7), (-0.95, 6.84), (-0.95, 6.9), (-0.3, H), (0.3, H)], PIN, W + PIN), fr=fr, tone=1.2)  # the eave



def fallen(g, fr, f, rng, what):
    """Age and tenants: along the field's own down (f's -z) hang roots, lime and bats; rats and fallen steps keep to it."""
    if what < 0.33:  # the pit's down is into the wall: roots come out of its shaft and take the hall's down
        if rng.random() < 0.6:
            for _ in range(rng.integers(1, 4)):
                L.root(g, f, rng, [F / 2 + rng.normal(0, 0.4), 2.2, F / 2 + rng.normal(0, 0.4)], [rng.normal(0, 0.3), -1, rng.normal(0, 0.3)], rng.uniform(4, 9),
                       rng.uniform(0.1, 0.22), pull=[0, -0.25, -1], wild=0.4, grip=0.12)
        L.rats(g, f, rng, 0.9, F - 0.9, 0.9, 0.8, rng.integers(0, 4))
        return
    for i in range(4):  # under each terrace's lip, in the field's gravity
        z, y = (i + 1) * T - 0.02, 0.3 + 0.72 * i if what < 0.86 else -0.2
        if rng.random() < 0.7:
            L.veil(g, f, rng, 0.2, F - 0.2, y - 0.45, z, rng.integers(4, 16), 2.4)
        if rng.random() < 0.5:
            L.drips(g, f, rng, 0.2, F - 0.2, y - 0.45, z - 0.02, rng.integers(3, 12), 0.9)
        if rng.random() < 0.3:
            L.rats(g, f, rng, 0.3, F - 0.3, y - 0.8, i * T, rng.integers(1, 4))
    if rng.random() < 0.5:
        L.roost(g, at(f, [rng.uniform(1, F - 1), -0.25, F + 0.2]), rng, rng.integers(10, 40), 0.8)
    if rng.random() < 0.45:  # a root across the field, down its own down
        L.root(g, f, rng, [rng.uniform(0.5, F - 0.5), 0.0, F], [rng.normal(0, 0.3), 0, -1], rng.uniform(3, 7), rng.uniform(0.07, 0.16), face=0.3, wild=0.5)
    L.veil(g, fr, rng, PIN + 0.3, W + PIN - 0.3, -0.9, 6.82, rng.integers(0, 6), 2.4)

def corner(g, fr, rng):
    pass


def flight(g, st, rng):
    """A flight that is a stair on its upper face, a stair for the opposite gravity on its lower, stepped down both
    flanks; a stepped finial above and below each landing's corners."""
    w, n = st.width, st.n
    run, rise = st.run / n, st.rise / n
    for i in range(n):
        parts = [G.box([0, i * run, (i + 1) * rise - 1.3], [w, (i + 1) * run, (i + 1) * rise])]
        for kk, th in ((1, 0.8), (2, 0.3)):
            for a in (-0.3 * kk, w + 0.3 * (kk - 1)):
                parts.append(G.box([a, i * run, (i + 1) * rise - 0.65 - th / 2], [a + 0.3, (i + 1) * run, (i + 1) * rise - 0.65 + th / 2]))
        g.add("step", *G.join(*parts), fr=st.fr, tone=rng.uniform(0.88, 1.15))
    for y, z in ((-3.0, 0.0), (st.run + 0.03, st.rise)):
        g.add("step", *G.box([-0.6, y, z - 1.3], [w + 0.6, y + 2.99, z]), fr=st.fr, tone=1.0)
        for x in (-0.35, w + 0.35):
            for yy in (y + 0.25, y + 2.74):
                for s in (1, -1):
                    g.add("stone", *G.lathe([(0, 0), (0.25, 0), (0.25, 0.25), (0.18, 0.25), (0.18, 0.5), (0.11, 0.5), (0.11, 0.75), (0, 0.75)], 4),
                          fr=at(st.fr, [x, yy, z if s > 0 else z - 1.3], G.rotz(np.pi / 4) @ np.diag([1.0, s, s])), tone=1.15)


def landing(g, rng):
    """The bearer's landing: its edge goes down into the void in steps."""
    g.add("step", *G.box([-9.0, -12.5, -1.3], [-0.4, -4.0, -0.04]), tone=1.05)
    for j in range(3):
        g.add("step", *G.box([-9.0 + 0.3 * j, -4.0 + 0.3 * j, -1.3 + 0.15 * j], [-0.4 - 0.3 * j, -3.7 + 0.3 * j, -0.27 - 0.25 * j]), tone=rng.uniform(0.9, 1.15))


def life(g, rng, flights):
    """Each flight's lime, roots and bats hang along that flight's down; the bats in the air; rats by the bearer."""
    for i in flights:
        st = world.STAIRS[i]
        s = st.rise / st.run
        for x in (-0.55, st.width + 0.4):
            for y in rng.uniform(0, st.run, 7):
                L.root(g, st.fr, rng, [x, y, y * s - 1.3], [0, 0, -1], rng.uniform(0.6, 3.5), rng.uniform(0.025, 0.06), kids=1, wild=0.15, grip=0.5)
            L.drips(g, st.fr, rng, x, x + 0.15, st.run + 1.5, st.rise - 1.3, 5, 0.8)
        L.roost(g, st.fr.at([st.width / 2, st.run / 2, st.rise / 2 - 1.5]), rng, 24, 0.9)
    L.flock(g, rng, 60)
    L.rats(g, G.Fr(), rng, -8.6, -0.8, -3.9, -0.02, 4, 0.8)
