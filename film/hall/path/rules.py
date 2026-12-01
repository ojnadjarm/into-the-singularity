"""The game's rules on one flight (T2074), numpy only: every step is a body with a span in w; the player has a place
(s along the flight in steps, w); he walks only on steps that are whole in his cut, and slides w as he likes.
The flight here runs askew through w, so no single cut holds it: the route is planned in (s, w)."""
import numpy as np

N = 23  # steps of the flight
S0, S1, PACE = 11.2, 22.25, 1.7  # where the play starts and ends (steps); steps a second
SLOPE, HALF, RAMP = 0.07, 0.16, 0.06  # w a step up the flight; half a step's span in w; w over which it thins out at each end
THICK = 21  # from this step up they stay for good
REACH_W = 0.3  # how far beside the cut the lamp's light still finds a step's dust
FEET = 0.55  # steps before and behind him a foot is set


def span(i):
    """(a, b): the w between which step i is in the cut at all."""
    c = SLOPE * (i + 0.5 - S0)
    return c - HALF, (60.0 if i >= THICK else c + HALF)


def present(i, w):
    """How much of step i is in the cut at w: 0 none, 1 whole."""
    a, b = span(i)
    return float(np.clip(min(w - a, b - w) / RAMP, 0.0, 1.0))


def dust(i, w):
    """How much of step i's dust the lamp's light finds at w: 1 in its span, none past REACH_W beside it."""
    a, b = span(i)
    return float(np.clip(1.0 - max(a - w, w - b, 0.0) / REACH_W, 0.0, 1.0))


def under(s):
    """The steps he stands on at s: under him and under each foot."""
    return sorted({int(np.floor(np.clip(s + d, 0, N - 1e-9))) for d in (-FEET, 0.0, FEET)})


def room(s):
    """(lo, hi): the w he may be at on s, every step under him whole."""
    spans = [span(i) for i in under(s)]
    return max(a for a, _ in spans) + RAMP, min(b for _, b in spans) - RAMP


def plan(n=400):
    """The route: w at n places from S0 to S1, the middle of the room smoothed over a step and kept inside it."""
    s = np.linspace(S0, S1, n)
    lo, hi = np.array([room(x) for x in s]).T
    k = max(int(n / (S1 - S0)), 1)
    mid = np.convolve(np.pad((lo + np.minimum(hi, lo + 2 * (HALF - RAMP))) / 2, k, mode="edge"), np.ones(2 * k + 1) / (2 * k + 1), "valid")
    return s, np.maximum.accumulate(np.clip(mid, lo, hi))


ROUTE = plan()
DUR = (S1 - S0) / PACE


def place(t):
    """(s, w) of the player t seconds into the play."""
    s = min(S0 + PACE * t, S1)
    return s, float(np.interp(s, *ROUTE))
