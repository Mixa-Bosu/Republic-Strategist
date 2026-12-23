#!/usr/bin/env python3
"""The Z-6's motor (v0.150), ours: its six barrels winding up before a burst
and running out after it. Written into assets/audio/sfx/.
    python3 tools/gun_sfx.py
"""
import wave
import numpy as np

RATE = 44100
OUT = "assets/audio/sfx/%s.wav"
rng = np.random.default_rng(6)


def whir(speed, loud, seconds):
    """speed and loud: functions of time in seconds (turns a second; 0 to 1)."""
    t = np.arange(int(seconds * RATE)) / RATE
    v = speed(t)
    turn = np.cumsum(v) / RATE                      # turns so far
    out = np.zeros_like(t)
    # The motor's own note, a few harmonics of a gear with 23 teeth, and the
    # six barrels going past.
    for k, a in ((1, 0.5), (2, 0.34), (3, 0.16), (5, 0.07)):
        out += a * np.sin(2 * np.pi * 23 * k * turn + 0.4 * np.sin(2 * np.pi * turn))
    tick = np.maximum(0.0, np.sin(2 * np.pi * 6 * turn)) ** 6
    noise = rng.normal(size=t.size)
    spec = np.fft.rfft(noise)
    f = np.fft.rfftfreq(t.size, 1 / RATE)
    spec *= np.exp(-((np.log2(np.maximum(f, 1) / 2300)) / 0.9) ** 2)
    air = np.fft.irfft(spec, t.size)
    air /= np.abs(air).max()
    out = out * (0.55 + 0.45 * tick) + air * (0.35 + 0.5 * tick) * np.clip(v / 20, 0, 1)
    return out * loud(t)


def save(name, x, peak):
    x = x / np.abs(x).max() * peak
    n = int(0.004 * RATE)
    x[:n] *= np.linspace(0, 1, n)
    x[-n:] *= np.linspace(1, 0, n)
    with wave.open(OUT % name, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes((x * 32767).astype("<i2").tobytes())


def smooth(t, a, b):
    x = np.clip((t - a) / (b - a), 0, 1)
    return x * x * (3 - 2 * x)


save("z6_spin", whir(lambda t: 3 + 27 * smooth(t, 0.0, 0.55), lambda t: smooth(t, 0.0, 0.3) * (1 - smooth(t, 0.95, 1.35)), 1.4), 0.33)
save("z6_stop", whir(lambda t: 30 * np.exp(-t * 2.4) + 1, lambda t: np.exp(-t * 2.1) * (1 - smooth(t, 1.2, 1.6)), 1.6), 0.30)
