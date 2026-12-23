"""Two sounds of the clones at work aboard the Mixoo-1 (CrewJob): a cloth, and
a slow tune on six strings. Made here from noise and sines. (The torch, the
hammer, the broom and the crates are recordings now, v0.129.)

    python3 tools/job_sfx.py        writes assets/audio/sfx/job_*.wav
"""
import os
import wave

import numpy as np

RATE = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio", "sfx")
rng = np.random.default_rng(77)


def save(name, x, peak=0.7):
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


def looped(x, fade):
    """Its tail laid over its head, so it runs round without a seam."""
    n = int(fade * RATE)
    k = np.sin(np.linspace(0, np.pi / 2, n))
    y = x[:-n].copy()
    y[:n] = y[:n] * k + x[-n:] * k[::-1]
    return y


def swish(name, secs, lo, hi, shape):
    n = int(secs * RATE)
    u = np.linspace(0, 1, n)
    save(name, band(rng.standard_normal(n), lo, hi) * shape(u), 0.5)


def pluck(freq, secs, bright=0.5):
    """One string, plucked and left to ring (Karplus and Strong's)."""
    size = int(RATE / freq)
    line = band(np.tile(rng.uniform(-1, 1, size), 8), 60, 1200 + 4200 * bright)[:size]
    line -= line.mean()
    # The loop only fits whole samples (but half of one): it is made a
    # little sharp or flat, then stretched into tune.
    step = freq * (size - 0.5) / RATE
    n = int(secs * RATE * step) + 2
    out = np.empty(n)
    for i in range(n):
        j = i % size
        out[i] = line[j]
        line[j] = 0.498 * (line[j] + line[(j + 1) % size])
    x = np.interp(np.arange(int(secs * RATE)) * step, np.arange(n), out)
    return x * np.minimum(1.0, np.linspace(12.0, 0.0, len(x)))


def tune():
    """Four bars that go round, picked slowly: Am, F, C, G, then Am, F, G, Am."""
    names = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}

    def hz(note):
        return 440.0 * 2 ** ((names[note[0]] + 12 * (int(note[1]) + 1) - 69) / 12.0)

    chords = [("A2", "E3", "A3", "C4", "E4"), ("F2", "C3", "A3", "C4", "F4"), ("C3", "G3", "C4", "E4", "G4"), ("G2", "D3", "B3", "D4", "G4"),
              ("A2", "E3", "A3", "C4", "E4"), ("F2", "C3", "A3", "C4", "A4"), ("G2", "D3", "G3", "B3", "D4"), ("A2", "E3", "A3", "C4", "E4")]
    order = [0, 2, 3, 4, 3, 2, 3, 1]
    beat = 0.36
    n = int(len(chords) * 8 * beat * RATE)
    x = np.zeros(n + 4 * RATE)
    for c, chord in enumerate(chords):
        for k, string in enumerate(order):
            if c == len(chords) - 1 and k > 4:
                break          # (he lets the last one ring)
            at = int((c * 8 + k) * beat * RATE + rng.normal(0, 0.009) * RATE) if c + k else 0
            note = pluck(hz(chord[string]), 2.6, 0.35 + 0.25 * rng.random())
            x[at:at + len(note)] += note * (0.9 if string == 0 else 0.6) * rng.uniform(0.8, 1.05)
    x[:4 * RATE] += x[n:]      # (what still rings, over the first bar again)
    x = x[:n]
    body = band(x, 90, 260) * 0.6      # (the box it's strung on)
    save("job_strings", band(x, 70, 5000) + body, 0.6)


if __name__ == "__main__":
    swish("job_cloth", 0.5, 700, 4200, lambda u: np.sin(np.pi * u) ** 1.3)
    tune()
