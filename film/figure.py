"""The lantern bearer: a hooded, cloaked walker built per frame from a pose (numpy; local z up, facing +y)."""
import numpy as np

import geo as G

CADENCE, STRIDE = 0.85, 1.15  # cycles a second, metres a cycle


def _leg(hip, foot, l1=0.46, l2=0.46):
    """Knee of a two-bone leg in the y-z plane, bending forward."""
    d = foot - hip
    L = min(np.linalg.norm(d), (l1 + l2) * 0.999)
    a = np.arccos(np.clip((l1 * l1 + L * L - l2 * l2) / (2 * l1 * L), -1, 1))
    base = np.arctan2(d[1], -d[2])
    ang = base + a
    return hip + l1 * np.array([0, np.sin(ang), -np.cos(ang)])


def _foot(p, walk):
    p = p % 1.0
    if p < 0.55:
        return np.array([0.0, (0.3 - 0.6 * p / 0.55) * walk, 0.0])
    u = (p - 0.55) / 0.45
    return np.array([0.0, (-0.3 + 0.6 * (u * u * (3 - 2 * u))) * walk, 0.11 * np.sin(np.pi * u) * walk])


def figure(phase=0.0, walk=1.0, lift=0.0, t=0.0, look=0.0):
    """Meshes by material, the lamp's place and the flame's; phase 0..1 the walk cycle, lift 0..1 raises the lamp."""
    out = []
    bob = 0.025 * np.cos(4 * np.pi * phase) * walk
    hipz = 0.9 + bob
    legs = []
    for sx, ph in ((-0.1, phase), (0.1, phase + 0.5)):
        hip = np.array([sx, 0.0, hipz])
        foot = _foot(ph, walk) + [sx, 0, 0.09]
        knee = _leg(hip, foot)
        legs.append((hip, knee, foot))
        out.append(("cloak", *G.tube3([hip, knee, foot], [0.09, 0.075, 0.055], 7), False, 0.55))
        boot = G.ball([sx, foot[1] + 0.07, foot[2] - 0.035], 0.07, 1, (0.85, 1.9, 0.75))
        out.append(("cloak", *boot, False, 0.4))
    # the cloak: rings from the neck to the hem, folds deepening downward, pushed out by the legs, trailing when he walks
    M, Rn = 48, 24
    phi = np.linspace(0, 2 * np.pi, M, endpoint=False)
    V = []
    for k in range(Rn):
        h = k / (Rn - 1)
        z = 1.5 + bob - h * (1.38 + bob)
        rx = 0.11 + 0.14 * min(h * 6, 1) + 0.16 * h ** 1.3
        ry = 0.10 + 0.07 * min(h * 6, 1) + 0.2 * h ** 1.3
        fold = 1 + 0.085 * h ** 0.8 * np.cos(7 * phi + 1.3 * np.sin(2 * np.pi * phase) * h * walk + 0.4) + 0.04 * h * np.cos(3 * phi + 1)
        r = fold / np.sqrt((np.cos(phi) / rx) ** 2 + (np.sin(phi) / ry) ** 2)
        for hip, knee, foot in legs:  # the leg's place at this height
            if z < hipz:
                a, b = (hip, knee) if z > knee[2] else (knee, foot)
                u = np.clip((a[2] - z) / max(a[2] - b[2], 1e-6), 0, 1)
                c = a + (b - a) * u
                r = np.maximum(r, c[0] * np.cos(phi) + c[1] * np.sin(phi) + 0.125)
        x, y = r * np.cos(phi), r * np.sin(phi)
        y = y - 0.16 * h * h * walk + 0.02 * h * h * np.sin(2 * np.pi * t * 0.31)
        x = x + 0.035 * h * h * np.sin(2 * np.pi * phase) * walk
        zz = z - 0.07 * h * (np.sin(phi) < 0) * np.abs(np.sin(phi))
        V.append(np.column_stack([x, y, np.full(M, zz) if np.isscalar(zz) else zz]))
    V = np.vstack(V)
    F = []
    for k in range(Rn - 1):
        for i in range(M):
            a, b, c, d = k * M + i, k * M + (i + 1) % M, (k + 1) * M + i, (k + 1) * M + (i + 1) % M
            F += [[a, b, d], [a, d, c]]
    uv = np.column_stack([np.tile(phi, Rn) * 0.5, np.repeat(np.linspace(0, 1.4, Rn), M), np.zeros(M * Rn)])
    hh = np.repeat(np.linspace(0, 1, Rn), M)
    tone = 1.0 + 0.45 * hh ** 0.8 * np.cos(7 * np.tile(phi, Rn) + 1.3 * np.sin(2 * np.pi * phase) * hh * walk + 0.4)
    out.append(("cloak", V, np.array(F), False, tone, uv))
    mantle = [(0.0, 1.55), (0.13, 1.54), (0.2, 1.47), (0.29, 1.36), (0.33, 1.2), (0.31, 1.17), (0.0, 1.3)]
    Vm, Fm = G.lathe([(r, z + bob) for r, z in mantle], 14, 0.72)
    out.append(("cloak", Vm, Fm, False, 1.25))
    # hood with a peak, and the dark where a face would be
    hd = np.array([0.02 * look, 0.03, 1.66 + bob])
    Vh, Fh = G.ball(hd, 0.145, 2, (0.98, 1.14, 1.12))
    back = np.clip(-(Vh[:, 1] - hd[1]) / 0.18, 0, 1)
    Vh[:, 2] += 0.05 * back * np.clip((Vh[:, 2] - hd[2]) / 0.18, 0, 1)
    Vh[:, 1] -= 0.07 * back ** 2
    front = Vh[:, 1] - hd[1] > 0.1
    Vh[front, 1] = hd[1] + 0.1 - (Vh[front, 1] - hd[1] - 0.1) * 0.7  # the opening folds inward
    out.append(("cloak", Vh, Fh, False, 1.1))
    out.append(("dark", *G.ball(hd + [0, 0.085, -0.01], 0.105, 1, (0.9, 0.5, 1.15)), False, 1.0))
    # the arm that carries the lamp
    sh = np.array([0.2, 0.02, 1.4 + bob])
    hand = np.array([0.42, 0.26 + 0.1 * lift, 1.02 + 0.5 * lift + bob + 0.012 * np.sin(4 * np.pi * phase) * walk])
    el = (sh + hand) / 2 + np.array([0.07, -0.1, -0.1 + 0.05 * lift])
    out.append(("cloak", *G.tube3([sh, el, hand - (hand - el) * 0.12], [0.085, 0.08, 0.1], 8), False, 1.15))
    out.append(("skin", *G.ball(hand, 0.047, 1), False, 1.0))
    # the staff in the other hand, planted with the steps
    grip = np.array([-0.36, 0.22 + 0.06 * np.sin(2 * np.pi * phase) * walk, 1.12 + bob])
    foot_s = np.array([-0.4, 0.3 + 0.16 * np.sin(2 * np.pi * phase) * walk, 0.0])
    tip = grip + (grip - foot_s) * 0.62
    out.append(("wood", *G.tube3([foot_s, grip, tip], [0.016, 0.02, 0.024], 6), False, 1.3))
    out.append(("wood", *G.ball(tip, 0.045, 1, (1, 1, 1.4)), False, 1.1))
    sh2 = np.array([-0.2, 0.02, 1.4 + bob])
    el2 = (sh2 + grip) / 2 + np.array([-0.08, -0.08, -0.08])
    out.append(("cloak", *G.tube3([sh2, el2, grip - (grip - el2) * 0.1], [0.085, 0.08, 0.095], 8), False, 1.15))
    out.append(("skin", *G.ball(grip, 0.045, 1), False, 1.0))
    sw = 0.1 * np.sin(2 * np.pi * phase + 0.6) * walk
    hang = np.array([0.0, np.sin(sw), -np.cos(sw)])
    top = hand + hang * 0.1
    R = G.basis(-hang, [1, 0, 0])
    fr = G.Fr(R, top)
    out.append(("iron", *G.tube3([hand, top], 0.008, 4), True, 1.0))
    out.append(("iron", *G.lathe([(0.0, -0.0), (0.085, -0.05), (0.07, -0.07), (0.0, -0.07)], 6), True, 1.0, None, fr))
    for a in range(4):
        c, s = np.cos(a * np.pi / 2 + np.pi / 4) * 0.065, np.sin(a * np.pi / 2 + np.pi / 4) * 0.065
        out.append(("iron", *G.cbox([c, s, -0.16], [0.014, 0.014, 0.19]), True, 1.0, None, fr))
    out.append(("iron", *G.cbox([0, 0, -0.26], [0.15, 0.15, 0.022]), True, 1.0, None, fr))
    lamp = fr([0, 0, -0.17])
    return out, lamp


def flame(t, k=0, s=1.0):
    """A flame standing along local z, breathing on fixed sines (no random)."""
    f = 1 + 0.12 * np.sin(2 * np.pi * (1.7 * t + 0.37 * k)) + 0.07 * np.sin(2 * np.pi * (4.3 * t + 0.11 * k))
    lean = 0.012 * np.sin(2 * np.pi * (1.1 * t + 0.23 * k))
    V, F = G.lathe([(0.0, -0.05), (0.032, -0.02), (0.04, 0.01), (0.022, 0.06 * f), (0.0, 0.11 * f)], 6)
    V[:, 0] += lean * (V[:, 2] + 0.05) / 0.1
    return V * s, F, f


def add(geo, parts, fr):
    """Place a figure's parts in a Geo under a frame."""
    for p in parts:
        mat, V, F, flat, tone = p[:5]
        uv = p[5] if len(p) > 5 else None
        if len(p) > 6:
            V = p[6](V)
        geo.add(mat, V, F, fr=fr, flat=flat, tone=tone, uv=uv)
