"""The small sounds of a dinner in the mess hall (PlayerMeal): a tray put
down, a ladle of stew, a spoon in a bowl, a sip. All made here from noise and
sines.

    python3 tools/meal_sfx.py        writes assets/audio/sfx/*.wav
"""
import os
import wave

import numpy as np

RATE = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio", "sfx")
rng = np.random.default_rng(505)


def save(name, x, peak=0.6):
    x = np.asarray(x) / max(np.abs(x).max(), 1e-6) * peak
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes((x * 32767).astype("<i2").tobytes())


def band(x, lo, hi):
    """Only what lies between two pitches, with soft edges."""
    f = np.fft.rfftfreq(len(x), 1.0 / RATE)
    k = 1.0 / (1.0 + (lo / np.maximum(f, 1.0)) ** 6) / (1.0 + (f / hi) ** 6)
    return np.fft.irfft(np.fft.rfft(x) * k, len(x))


def times(secs):
    return np.arange(int(secs * RATE)) / RATE


def ring(t, parts):
    """Something hard, struck: [(pitch, how loud, how fast it dies)]."""
    return sum(a * np.sin(2 * np.pi * f * t + rng.uniform(0, 6)) * np.exp(-d * t) for f, a, d in parts)


def late(x, secs, by, k):
    """The same again a moment later, softer."""
    n = int(by * RATE)
    y = np.zeros(int(secs * RATE))
    y[:len(x)] += x[:len(y)]
    m = min(len(x), len(y) - n)
    y[n:n + m] += k * x[:m]
    return y


def tray():
    t = times(0.3)
    knock = 0.9 * np.sin(2 * np.pi * (190 - 160 * t) * t) * np.exp(-34 * t) + 0.8 * band(rng.standard_normal(len(t)), 250, 2400) * np.exp(-70 * t)
    knock += 0.12 * ring(t, [(1320, 1.0, 40), (2210, 0.7, 48), (3480, 0.4, 60)])
    # (one edge, then the other, and the mug settles)
    save("tray", late(late(knock, 0.36, 0.055, 0.6), 0.45, 0.12, 0.22) * np.minimum(1, times(0.45) * 700), 0.55)


def spoon():
    t = times(0.28)
    x = ring(t, [(2480, 1.0, 26), (3950, 0.6, 34), (5630, 0.35, 44), (7320, 0.2, 60)]) + 0.5 * band(rng.standard_normal(len(t)), 2000, 8000) * np.exp(-160 * t)
    scrape = band(rng.standard_normal(len(t)), 2600, 6500) * np.exp(-((t - 0.13) / 0.05) ** 2) * 0.09
    save("spoon", (late(x, 0.28, 0.09, 0.3) + scrape) * np.minimum(1, t * 1500), 0.4)


def ladle():
    t = times(0.62)
    x = np.zeros(len(t))
    # Thick stuff falling: a few low gulps of air, each a little lower.
    for at, f, a in ((0.02, 330, 1.0), (0.11, 250, 0.8), (0.2, 290, 0.5), (0.31, 215, 0.45)):
        u = np.maximum(0.0, t - at)
        x += a * np.sin(2 * np.pi * (f + 240 * u) * u) * np.exp(-24 * u) * np.minimum(1, u * 160)
    wet = band(rng.standard_normal(len(t)), 350, 2200) * (np.exp(-9 * t) * np.minimum(1, t * 60)) * (0.6 + 0.4 * np.sin(2 * np.pi * 13 * t))
    x += 0.35 * wet
    n = int(0.44 * RATE)
    x[n:] += 0.12 * ring(t[:-n], [(1740, 1.0, 26), (2890, 0.6, 34)])   # (against the rim)
    save("ladle", x, 0.6)


def sip():
    t = times(0.42)
    shape = np.sin(np.pi * np.minimum(1, t / 0.3)) ** 1.5 * (t < 0.3)
    x = band(rng.standard_normal(len(t)), 900, 4200) * shape * (0.7 + 0.3 * np.sin(2 * np.pi * 27 * t))
    u = np.maximum(0.0, t - 0.31)
    x = 0.5 * x / np.abs(x).max() + 0.5 * np.sin(2 * np.pi * (170 + 260 * u) * u) * np.exp(-40 * u) * np.minimum(1, u * 200)
    save("sip", x, 0.4)


if __name__ == "__main__":
    tray()
    spoon()
    ladle()
    sip()
