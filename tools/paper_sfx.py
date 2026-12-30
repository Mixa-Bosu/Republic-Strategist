"""The sounds of the pages Rook reads on his way to command (RunPapers), made
from noise: a sheet that is lifted and opens out, one that is put away, a map
that unfolds, and a pencil on paper that goes round for as long as it draws.

    python3 tools/paper_sfx.py        writes assets/audio/sfx/paper_*.wav and pencil_line.wav
"""
import os
import wave

import numpy as np

RATE = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio", "sfx")
rng = np.random.default_rng(38)


def save(name, x, peak):
    x = np.asarray(x) / max(np.abs(x).max(), 1e-6) * peak
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes((x * 32767).astype("<i2").tobytes())


def band(x, lo, hi):
    """Only what lies between two pitches, with soft edges."""
    f = np.fft.rfftfreq(len(x), 1.0 / RATE)
    k = 1.0 / (1.0 + (lo / np.maximum(f, 1.0)) ** 4) / (1.0 + (f / hi) ** 4)
    return np.fft.irfft(np.fft.rfft(x) * k, len(x))


def slow(n, hz):
    """A line that wanders, so many times a second, from 0 to 1."""
    m = int(n / RATE * hz) + 3
    return np.interp(np.linspace(0, m - 1, n), np.arange(m), rng.random(m))


def crackle(n, shape, many, bright):
    """What makes it paper: little snaps as it bends, thick where it moves most."""
    x = np.zeros(n)
    odds = shape / shape.sum()
    for at in rng.choice(n, many, p=odds):
        long = int(RATE * rng.uniform(0.0006, 0.0065))
        hz = rng.uniform(1300, 6800) * bright
        t = np.arange(min(long * 4, n - at)) / RATE
        ping = np.sin(2 * np.pi * hz * t + rng.random() * 6) + 0.9 * rng.standard_normal(len(t))
        x[at:at + len(t)] += ping * np.exp(-t / (long / RATE)) * rng.pareto(2.6) * shape[at]
    return x


def bump(u, at, wide):
    return np.exp(-((u - at) / wide) ** 2)


def sheet(name, secs, moves, many, bright, peak):
    n = int(RATE * secs)
    u = np.linspace(0, 1, n)
    shape = sum(k * bump(u, at, wide) for at, wide, k in moves) * np.minimum(1.0, (1 - u) * 14) * np.minimum(1.0, u * 40)
    air = band(rng.standard_normal(n), 700, 5200) * shape * (0.45 + 0.55 * slow(n, 26))
    body = band(rng.standard_normal(n), 160, 620) * shape ** 2
    x = 0.42 * air / air.std() + 0.30 * body / body.std() + 1.35 * (lambda c: c / c.std())(crackle(n, shape + 1e-6, many, bright))
    save(name, band(x, 180, 9500), peak)


def pencil():
    """Lead dragged over the grain, with the table under it. It runs round without a seam."""
    n = int(RATE * 1.6)
    long = n + RATE // 4
    grain = rng.standard_normal(long) * (0.35 + 0.65 * slow(long, 190)) * (0.6 + 0.4 * slow(long, 23))
    x = band(grain, 1500, 6200) + 0.55 * band(grain, 260, 900)
    ticks = np.zeros(long)
    for at in rng.integers(0, long - 400, 90):
        ticks[at:at + 400] += rng.standard_normal(400) * np.exp(-np.arange(400) / 60.0) * rng.uniform(0.3, 1.0)
    x = x / x.std() + 0.5 * band(ticks, 900, 4200) / max(band(ticks, 900, 4200).std(), 1e-6) * 0.6
    fade = RATE // 4
    k = np.sin(np.linspace(0, np.pi / 2, fade))
    y = x[:n].copy()
    y[:fade] = y[:fade] * k + x[n:n + fade] * k[::-1]
    save("pencil_line", y, 0.42)


if __name__ == "__main__":
    sheet("paper_up_1", 0.62, [(0.16, 0.09, 0.8), (0.46, 0.13, 1.0), (0.74, 0.07, 0.45)], 210, 1.0, 0.62)
    sheet("paper_up_2", 0.58, [(0.12, 0.07, 0.7), (0.38, 0.10, 1.0), (0.66, 0.10, 0.6)], 190, 1.08, 0.62)
    sheet("paper_down_1", 0.46, [(0.14, 0.10, 1.0), (0.52, 0.16, 0.6)], 120, 0.86, 0.5)
    sheet("paper_down_2", 0.50, [(0.18, 0.12, 0.9), (0.58, 0.12, 0.7)], 130, 0.82, 0.5)
    sheet("paper_map", 1.05, [(0.08, 0.05, 0.8), (0.26, 0.08, 1.0), (0.48, 0.07, 0.9), (0.70, 0.10, 0.8)], 430, 0.80, 0.72)
    pencil()
