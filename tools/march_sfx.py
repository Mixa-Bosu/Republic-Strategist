#!/usr/bin/env python3
"""The B1s on the plain, out of the game's own droid steps and servos.

    python3 tools/march_sfx.py           writes assets/audio/sfx/march_*.wav

march_b1: a column going by in the mud. Four strides, so that it loops: forty
droids, all but in step, each foot a metal joint and a bit of wet ground.
march_run: seven of them at a jog, each with a step of its own.
march_wake: a rank that has sat folded on the ground comes up and sets off.
"""
import os

import numpy as np

from cine_sfx import RATE, band, save

HERE = os.path.dirname(os.path.abspath(__file__))
SFX = os.path.join(HERE, "..", "assets", "audio", "sfx")
STEP = 0.49            # half a stride of the march (tools/march_moves.gd)
STEPS = 8


def wav(name):
    import wave
    with wave.open(os.path.join(SFX, name)) as w:
        a = np.frombuffer(w.readframes(w.getnframes()), np.int16).astype(float) / 32768
        if w.getnchannels() == 2:
            a = a.reshape(-1, 2).mean(1)
        n = int(len(a) * RATE / w.getframerate())
        return np.interp(np.arange(n) * w.getframerate() / RATE, np.arange(len(a)), a)


def fit(a, pitch, secs=None):
    """The same at another pitch; secs: stretched to that long instead."""
    n = int(len(a) / pitch) if secs is None else int(RATE * secs)
    return np.interp(np.linspace(0, len(a) - 1, n), np.arange(len(a)), a)


def fog(out, hi=4200):
    n = len(out)
    return np.fft.irfft(np.fft.rfft(out) * band(np.fft.rfftfreq(n, 1.0 / RATE), 45, hi), n)


def going(name, men, step, steps, spread, metal, mud, hard):
    """So many of them, over and over. spread: how far out of step (seconds)."""
    rng = np.random.default_rng(3)
    long = int(RATE * step * steps)
    out = np.zeros(long)
    for _ in range(men):
        late, loud, pitch = rng.normal(0, spread), rng.uniform(0.25, 1.0) ** 1.5, rng.uniform(0.88, 1.12)
        for s in range(steps):
            for bank, k in ((metal, 0.55), (mud, 0.8)):
                a = fit(bank[rng.integers(len(bank))], pitch * hard)
                at = int((s * step + late + rng.normal(0, 0.012)) * RATE) % long
                np.add.at(out, (at + np.arange(len(a))) % long, a * loud * k * rng.uniform(0.7, 1.0))
    # (heard through the fog)
    save(name, fog(out))


def waking(metal):
    """A rank that powers up: tools/march_moves.gd has the same times. Legs, back,
    neck; all heads round and back; the blasters off their backs; and off."""
    rng = np.random.default_rng(7)
    whirr, clunk = wav("servo_turn.wav"), wav("capture_step.wav")
    out = np.zeros(int(RATE * 7.0))

    def put(a, at, k):
        i = int(at * RATE)
        n = min(len(a), len(out) - i)
        out[i:i + n] += a[:n] * k

    def motor(at, secs, pitch, k):
        a = fit(whirr, 1.0, secs)
        hum = np.arange(len(a)) / RATE
        up = np.clip(np.minimum(hum / 0.09, (secs - hum) / 0.12), 0, 1)
        # (it gets up to speed, and is an octave under a servo's whine)
        turn = 2 * np.pi * np.cumsum(pitch * (0.72 + 0.28 * up)) / RATE
        put(a * 0.7 * up + (np.sin(turn) + 0.5 * np.sin(2.01 * turn) + 0.3 * np.sin(3.02 * turn)) * 0.16 * up, at, k)

    for _ in range(22):
        late, loud, pitch = rng.uniform(0, 0.55), rng.uniform(0.2, 1.0) ** 1.6, rng.uniform(0.9, 1.12)
        tick = lambda at, k: put(fit(metal[rng.integers(len(metal))], pitch * rng.uniform(1.0, 1.35)), at, k * loud)
        tick(late + 0.02, 0.5)
        motor(late + 0.12, 1.36, 118 * pitch, 0.55 * loud)
        put(fit(clunk, pitch), late + 1.44, 0.5 * loud)
        motor(late + 1.34, 0.52, 170 * pitch, 0.40 * loud)
        motor(late + 1.74, 0.50, 236 * pitch, 0.45 * loud)
        tick(late + 2.18, 0.7)
        # (from here on all of them at once)
        all_ = 3.60 + rng.normal(0, 0.012)
        motor(all_ + 0.06, 0.30, 262 * pitch, 0.5 * loud)
        tick(all_ + 0.36, 0.6)
        motor(all_ + 0.80, 0.32, 262 * pitch, 0.5 * loud)
        motor(all_ + 1.17, 0.40, 150 * pitch, 0.35 * loud)
        tick(all_ + 1.55, 0.6)
        put(fit(clunk, pitch * 1.3), all_ + 2.12, 0.6 * loud)
        tick(all_ + 2.80, 1.0)
    save("march_wake", fog(out, 5200))


def main():
    metal = [wav("step_b1_%d.wav" % i) for i in range(1, 5)]
    mud = [wav("step_ground_%d.wav" % i) for i in range(1, 7)]
    going("march_b1", 40, STEP, STEPS, 0.022, metal, mud, 1.0)
    going("march_run", 7, 0.34, 12, 0.10, metal, mud, 1.12)
    waking(metal)


if __name__ == "__main__":
    main()
