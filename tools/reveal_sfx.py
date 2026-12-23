#!/usr/bin/env python3
"""The two sounds of something you've found (scripts/unlock_reveal.gd),
synthesised from scratch with numpy.

    python3 tools/reveal_sfx.py            writes into assets/audio/sfx/

reveal_rise    the projector winding up: a rush and a chord climbing for 1.65 s
reveal_hit     the flash: a warm major chord, bells running up, dust settling
"""
import numpy as np

from cine_sfx import RATE, band, save, shaped_noise

RISE = 1.65        # UnlockReveal.RISE


def note(semis, base=220.0):
    return base * 2.0 ** (semis / 12.0)


def ease(t, a, b):
    return np.clip((t - a) / (b - a), 0.0, 1.0)


def reveal_rise():
    secs = RISE + 0.12
    n = int(RATE * secs)
    t = np.arange(n) / RATE
    k = np.clip(t / RISE, 0, 1)
    out = np.zeros(n)
    # Three voices of an open chord sliding up a fifth, each with a slow beat.
    for semis, amp in ((-12, 1.0), (-5, 0.7), (0, 0.55), (7, 0.35)):
        f = note(semis) * 2.0 ** (7.0 * k ** 2.2 / 12.0)
        ph = 2 * np.pi * np.cumsum(f) / RATE
        for h, a in ((1, 1.0), (2, 0.42), (3, 0.2), (4, 0.09)):
            out += amp * a * np.sin(h * ph + 0.35 * np.sin(2 * np.pi * (3.0 + 5.0 * k) * t + semis))
    out *= 0.16 * k ** 1.7
    # The projector: ticks that come faster and faster, each a little higher.
    tick, at = np.zeros(n), 0.12
    while at < RISE - 0.02:
        i = int(at * RATE)
        m = min(n - i, int(0.09 * RATE))
        tt = np.arange(m) / RATE
        p = at / RISE
        tick[i:i + m] += np.sin(2 * np.pi * note(24 + 12 * p) * tt) * np.exp(-tt * 70.0) * (0.25 + 0.75 * p)
        at += 0.17 - 0.125 * p
    # Air rushing in, brighter as it goes.
    rush = shaped_noise(n, lambda f: band(f, 500, 2400), 21) * (1 - k) + shaped_noise(n, lambda f: band(f, 1800, 9000), 22) * k
    out += tick * 0.22 + rush * 0.3 * k ** 2.6
    out *= 1.0 - ease(t, RISE, secs)                      # cut off by the flash
    save("reveal_rise", out * ease(t, 0, 0.03), 0.75)


def reveal_hit():
    secs = 3.6
    n = int(RATE * secs)
    t = np.arange(n) / RATE
    out = np.zeros(n)
    # The hit itself: a soft low drum and a burst of air.
    out += np.sin(2 * np.pi * (52 * t + 34 * (1 - np.exp(-t * 16.0)) / 16.0)) * np.exp(-t * 5.0) * 0.95
    out += shaped_noise(n, lambda f: band(f, 1200, 9000), 31) * np.exp(-t * 9.0) * 0.34
    # A warm chord (D, A, D, F sharp, A, E), a hair out of tune with itself.
    for semis, amp in ((-19, 0.9), (-7, 0.8), (-12, 0.7), (-3, 0.6), (0, 0.5), (7, 0.32)):
        for off in (-0.045, 0.05):
            f = note(semis + off)
            for h, a in ((1, 1.0), (2, 0.5), (3, 0.26), (4, 0.13), (5, 0.07)):
                out += 0.085 * amp * a * np.sin(2 * np.pi * f * h * t + h * semis) * np.exp(-t * (1.0 + 0.42 * h))
    out *= ease(t, 0, 0.006)
    # Bells running up the same chord, then a last one left ringing.
    for i, semis in enumerate((5, 9, 12, 17, 21, 24, 29)):
        at = 0.06 + i * 0.075
        j = int(at * RATE)
        tt = t[: n - j]
        f = note(semis)
        ring = 2.6 if i < 6 else 1.5
        bell = sum(a * np.sin(2 * np.pi * f * r * tt) * np.exp(-tt * ring * d)
                   for r, a, d in ((1.0, 1.0, 1.0), (2.0, 0.4, 1.6), (2.76, 0.3, 2.6), (5.4, 0.12, 5.0)))
        out[j:] += bell * (0.1 + 0.014 * i) * np.clip(tt / 0.002, 0, 1)
    # Dust: small high grains, thinning out.
    rng = np.random.default_rng(33)
    for _ in range(46):
        at = 0.1 + rng.exponential(0.65)
        if at > secs - 0.3:
            continue
        j = int(at * RATE)
        m = min(n - j, int(0.16 * RATE))
        tt = np.arange(m) / RATE
        f = note(rng.choice([36, 41, 43, 48, 53]))
        out[j:j + m] += np.sin(2 * np.pi * f * tt) * np.exp(-tt * 34.0) * 0.035 * np.exp(-at * 0.7)
    # A small room round it: a few soft echoes.
    wet = out.copy()
    for d, g in ((0.031, 0.32), (0.047, 0.26), (0.073, 0.2), (0.109, 0.15), (0.163, 0.1)):
        j = int(d * RATE)
        wet[j:] += out[:-j] * g
    save("reveal_hit", wet * (1.0 - ease(t, secs - 0.7, secs)) ** 1.5, 0.8)


if __name__ == "__main__":
    reveal_rise()
    reveal_hit()
