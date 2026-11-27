"""The shot's sound, rendered offline (numpy -> wav): every effect sits on an event of the timeline. python3 sound.py OUT.wav"""
import subprocess
import sys
import wave

import numpy as np

import figure
import shot

SR = 48000
N = int(shot.DUR * SR)
T = np.arange(N) / SR
rng = np.random.default_rng(2015)


def band(x, lo, hi, soft=0.35):
    """Zero-phase band filter by FFT with soft skirts."""
    X = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / SR)
    g = 1 / (1 + (f / hi) ** (2 / soft)) if hi else np.ones_like(f)
    if lo:
        g = g / (1 + (lo / np.maximum(f, 1e-3)) ** (2 / soft))
    return np.fft.irfft(X * g, len(x))


def noise(lo, hi, n=N):
    return band(rng.normal(size=n), lo, hi)


def env(points):
    """Piecewise-linear envelope from (second, level) pairs."""
    p = np.array(points, float)
    return np.interp(T, p[:, 0], p[:, 1])


def place(buf, x, t, gain=1.0, pan=0.0):
    i = int(t * SR)
    n = min(len(x), N - i)
    if n > 0:
        buf[i:i + n, 0] += x[:n] * gain * np.sqrt(0.5 * (1 - pan))
        buf[i:i + n, 1] += x[:n] * gain * np.sqrt(0.5 * (1 + pan))


def boom(f0=44.0, f1=31.0, dur=2.6, body=1.0):
    t = np.arange(int(dur * SR)) / SR
    f = f1 + (f0 - f1) * np.exp(-t * 9)
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 2.4)
    x += body * band(rng.normal(size=len(t)), 30, 170) * np.exp(-t * 7) * 1.4
    x += 0.5 * band(rng.normal(size=len(t)), 150, 700) * np.exp(-t * 26)
    return x * np.minimum(t * 400, 1)


def step():
    t = np.arange(int(0.25 * SR)) / SR
    return (np.sin(2 * np.pi * 74 * t) * np.exp(-t * 40) + 0.7 * band(rng.normal(size=len(t)), 120, 900) * np.exp(-t * 55)) * np.minimum(t * 900, 1)


def drip():
    t = np.arange(int(0.2 * SR)) / SR
    return np.sin(2 * np.pi * (430 - 380 * t) * t) * np.exp(-t * 34) * np.minimum(t * 1500, 1)


def main(out):
    ev = shot.events()
    dry = np.zeros((N, 2))
    wet = np.zeros((N, 2))
    # the air of the hall: falls away when he stops, comes back under the slide, cut at the whole
    air = env([(0, 0.8), (3.4, 0.8), (4.3, 0.12), (6.0, 0.12), (8.0, 1.0), (ev["whole"] - 0.05, 1.3), (ev["whole"] + 0.12, 0.05), (16, 0.16)])
    for c in (0, 1):
        dry[:, c] += noise(35, 260) * air * 0.05
    # his steps, till he stops
    k = 0
    while True:
        ts = 0.12 + k / (2 * figure.CADENCE)
        if ts > ev["stop"] - 0.5:
            break
        place(dry, step(), ts, 0.16 + 0.03 * (k % 2), -0.45)
        place(wet, step(), ts, 0.1, -0.45)
        k += 1
    for td, pan, g in ((0.8, 0.5, 0.05), (2.25, -0.2, 0.04), (5.15, 0.3, 0.06), (14.9, -0.3, 0.05)):
        place(wet, drip(), td, g, pan)
    # the slide: stone dragged on stone, and a held low tone under it
    drag = np.abs(np.sin(2 * np.pi * 0.83 * T) * np.sin(2 * np.pi * 0.31 * T + 1.0) + 0.5 * np.sin(2 * np.pi * 2.1 * T)) ** 1.5
    sl = env([(0, 0), (ev["slide"], 0), (ev["slide"] + 1.2, 0.7), (10.0, 1.0), (ev["whole"] - 0.05, 1.0), (ev["whole"] + 0.1, 0.0), (16, 0)])
    for c, ph in ((0, 0.0), (1, 1.0)):
        dry[:, c] += noise(28, 190) * sl * (0.35 + 0.65 * drag) * 0.13
        dry[:, c] += np.sin(2 * np.pi * 36.7 * T + ph) * sl * 0.085 + np.sin(2 * np.pi * 55.0 * T + ph) * sl * 0.03
    # each mass that comes out of nothing lands as a blow
    for name, pan, g, f in (("tower", 0.25, 0.5, 46), ("bridge", 0.7, 0.42, 52), ("bridge2", -0.7, 0.42, 49), ("tower2", -0.5, 0.5, 43),
                            ("colossus", 0.1, 0.6, 37), ("meet", 0.0, 0.5, 58)):
        b = boom(f, f * 0.7)
        place(dry, b, ev[name], g, pan)
        place(wet, b, ev[name], g * 0.5, pan)
    # the presence: one slow breath in many places, then the body whole, then nothing
    br = env([(0, 0), (ev["presence"], 0), (ev["presence"] + 1.2, 0.5), (ev["core"], 0.8), (ev["whole"] - 0.05, 1.4), (ev["whole"] + 0.1, 0), (16, 0)])
    breath = 0.5 - 0.5 * np.cos(2 * np.pi * (T - ev["presence"]) / 2.3)
    for c in (0, 1):
        wet[:, c] += noise(110, 380, N) * br * (0.25 + 0.75 * breath) * 0.11
    swell = np.exp(np.clip((T - ev["whole"]) * 2.2, -9, 0)) * (T < ev["whole"]) * (T > ev["core"] - 0.5)
    for c in (0, 1):
        dry[:, c] += noise(30, 240) * swell * 0.4
    big = boom(40, 26, 3.2, 1.6)
    place(dry, big, ev["whole"], 1.0, 0.0)
    place(wet, big, ev["whole"], 0.55, 0.0)
    ex = env([(0, 0), (14.0, 0), (14.6, 1), (15.7, 0), (16, 0)])
    for c in (0, 1):
        wet[:, c] += noise(90, 300) * ex * 0.05
    # the hall's reverberation: decaying noise, dark
    n_ir = int(3.2 * SR)
    ti = np.arange(n_ir) / SR
    mix = dry.copy()
    for c in (0, 1):
        ir = band(rng.normal(size=n_ir), 40, 1800) * np.exp(-ti * 2.1)
        ir /= np.sqrt((ir ** 2).sum())
        src = wet[:, c] + 0.35 * dry[:, c]
        mix[:, c] += np.fft.irfft(np.fft.rfft(src, N + n_ir) * np.fft.rfft(ir, N + n_ir))[:N] * 0.9
    fade = np.minimum(1, np.minimum(T / 0.3, (shot.DUR - T) / 0.25))
    mix *= fade[:, None]
    write(out, np.tanh(mix / np.abs(mix).max() * 1.2) * 0.5)
    lufs = loud(out)
    g = 10 ** ((-16.0 - lufs) / 20)
    y = np.tanh(mix / np.abs(mix).max() * 1.2) * 0.5 * g
    y = np.tanh(y / 0.89) * 0.89  # soft ceiling at -1 dBFS
    write(out, y)
    print("LUFS before %.1f, after %.1f, peak %.2f" % (lufs, loud(out), np.abs(y).max()))


def write(path, y):
    with wave.open(path, "wb") as f:
        f.setnchannels(2); f.setsampwidth(2); f.setframerate(SR)
        f.writeframes((np.clip(y, -1, 1) * 32767).astype("<i2").tobytes())


def loud(path):
    r = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-i", path, "-af", "ebur128", "-f", "null", "-"], capture_output=True, text=True)
    return float(r.stderr.split("Integrated loudness:")[-1].split("I:")[1].split("LUFS")[0])


if __name__ == "__main__":
    main(sys.argv[1])
