"""The hero shot's timeline: slice, camera, bearer, as pure functions of time (seconds)."""
import numpy as np

import figure
import world

FPS, DUR = 24, 16.0
T_STILL, T_SLIDE, T_WHOLE = 4.0, 6.0, 14.0


def ease(u):
    u = np.clip(u, 0.0, 1.0)
    return u * u * (3 - 2 * u)


def w_at(t):
    """The slice stays at w 0, then slides ana to the body's whole."""
    return float(world.W_END * ease((t - T_SLIDE) / (T_WHOLE - T_SLIDE)))


def t_of_w(w):
    ts = np.linspace(T_SLIDE, T_WHOLE, 4001)
    return float(np.interp(w, [w_at(t) for t in ts], ts))


def hero(t):
    """Where he stands, his walk phase and amount, and how high he holds the lamp."""
    n = max(int(round(min(t, 5.0) * 240)), 1)
    ts = np.linspace(0, min(t, 5.0), n + 1)
    walk = 1 - ease((ts - 2.9) / 0.9)
    dist = float(np.trapezoid(walk, ts)) * figure.CADENCE * figure.STRIDE if t > 0 else 0.0
    f = world.HERO["fwd"] / np.linalg.norm(world.HERO["fwd"])
    lift = ease((t - 4.1) / 1.2) * 0.75 + 0.25 * ease((t - 9.0) / 1.5)
    look = ease((t - 9.5) / 2.0)
    return dict(pos=world.HERO["start"] + f * dist, fwd=f, phase=dist / figure.STRIDE, walk=float(walk[-1]), lift=float(lift), look=float(look))


def camera(t):
    """Position, aim, roll (rad), lens (mm): settles by T_STILL, holds till the slide, then rises into the hall."""
    a = ease(t / T_STILL)
    b = ease((t - T_SLIDE) / (DUR - T_SLIDE))
    pos = np.array([2.3, -12.3, 2.6]) + a * np.array([-0.5, 0.25, 0.0]) + b * np.array([-0.5, 0.3, 0.5])
    aim = np.array([-1.2, 5.0, 2.6]) + a * np.array([0.3, 0, 0.2]) + b * np.array([1.2, 0.0, 1.2])
    return pos, aim, np.radians(-1.5 - 4.5 * b), 22.0


EVENTS = None


def events():
    """Seconds of each thing that happens, from the slice's w."""
    global EVENTS
    if EVENTS is None:
        ev = dict(tower=0.35, bridge=1.0, bridge2=1.3, tower2=1.7, colossus=2.5, meet=2.8, presence=3.0, core=5.3, whole=6.3)
        EVENTS = {k: round(t_of_w(v), 3) for k, v in ev.items()}
        EVENTS.update(stop=3.6, lift=4.1, slide=T_SLIDE)
    return EVENTS


if __name__ == "__main__":
    print(events())
