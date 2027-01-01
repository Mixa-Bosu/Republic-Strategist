"""The mess hall's drinks machine (PlayerDrink): a relay, the motor that grinds
ice, slush running into a beaker, and the beaker dropping behind the flap. And
an empty one crushed in a hand. Made here from noise and sines.

    python3 tools/vend_sfx.py        writes assets/audio/sfx/*.wav
"""
import os
import wave

import numpy as np

RATE = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio", "sfx")
rng = np.random.default_rng(88)


def save(name, x, peak):
    x = np.asarray(x) / max(np.abs(x).max(), 1e-6) * peak
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes((x * 32767).astype("<i2").tobytes())


def band(x, lo, hi):
    f = np.fft.rfftfreq(len(x), 1.0 / RATE)
    k = 1.0 / (1.0 + (lo / np.maximum(f, 1.0)) ** 6) / (1.0 + (f / hi) ** 6)
    return np.fft.irfft(np.fft.rfft(x) * k, len(x))


def times(secs):
    return np.arange(int(secs * RATE)) / RATE


def noise(n):
    return rng.standard_normal(n)


def put(y, x, at, k=1.0):
    i = int(at * RATE)
    m = min(len(x), len(y) - i)
    y[i:i + m] += k * x[:m]


def knock(low, high, fast):
    t = times(0.16)
    return np.sin(2 * np.pi * (low - low * 0.8 * t) * t) * np.exp(-34 * t) + 0.7 * band(noise(len(t)), 200, high) * np.exp(-fast * t)


def swell(t, a, b, soft=0.12):
    return np.clip((t - a) / soft, 0, 1) * np.clip((b - t) / soft, 0, 1)


def vend():
    t = times(2.3)
    y = np.zeros(len(t))
    put(y, knock(210, 3200, 130), 0.02, 0.35)
    # the motor: a low hum that sags as the ice goes in, with its gears on top
    speed = 1 - 0.07 * swell(t, 0.45, 1.25, 0.2) - np.exp(-7 * t) * 0.5 - 0.5 * np.clip((t - 1.45) / 0.25, 0, 1)
    turn = 2 * np.pi * np.cumsum(speed) / RATE
    hum = sum(a * np.sin(f * turn + p) for f, a, p in [(49, 1.0, 0), (98, 0.8, 1), (147, 0.35, 2), (294, 0.16, 3), (441, 0.08, 4)])
    y += 0.16 * hum * swell(t, 0.05, 1.62, 0.08)
    # ice in the grinder: many small cracks
    grit = np.zeros(len(t))
    for at in np.sort(rng.uniform(0.28, 1.3, 120)):
        q = times(0.025)
        f = rng.uniform(900, 3400)
        put(grit, np.sin(2 * np.pi * f * q) * np.exp(-rng.uniform(160, 420) * q), at, rng.uniform(0.1, 1.0) ** 2)
    y += 0.34 * band(grit, 500, 4200) + 0.10 * band(noise(len(t)), 300, 1700) * (0.6 + 0.4 * np.sin(2 * np.pi * 24 * t)) * swell(t, 0.3, 1.35, 0.15)
    # slush running down a pipe into the beaker
    wet = band(noise(len(t)), 250, 1100) * (0.5 + 0.5 * np.clip(band(noise(len(t)), 3, 11) * 9, -1, 1))
    y += 0.22 * wet * swell(t, 0.62, 1.6, 0.2)
    # it drops into the slot, settles, and the flap claps to a little later
    put(y, knock(150, 1500, 60), 1.66, 0.62)
    put(y, knock(190, 1900, 90), 1.74, 0.22)
    save("vend", y * np.minimum(1, (t[-1] - t) * 20), 0.5)


def crush():
    t = times(0.55)
    y = np.zeros(len(t))
    for at in np.sort(np.r_[rng.uniform(0.0, 0.16, 26), rng.uniform(0.16, 0.42, 16)]):
        q = times(rng.uniform(0.006, 0.03))
        put(y, band(noise(len(q)), 700, 5200) * np.exp(-90 * q), at, rng.uniform(0.15, 1.0))
    save("cup_crush", band(y, 350, 5000), 0.5)


vend()
crush()
