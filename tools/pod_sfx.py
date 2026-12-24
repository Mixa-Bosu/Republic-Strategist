"""Finch on the old Bastion channel (story/pods/50_tap.txt): a spoon on a pipe,
over a long way of bad radio. "Tap. Tap-tap. Tap." Everything is made here.

    python3 tools/pod_sfx.py      writes assets/audio/sfx/pipe_tap.wav
"""
import numpy as np

from job_sfx import RATE, band, save

rng = np.random.default_rng(77)
# A thin steel pipe held at one end: the notes a free bar rings with, and how
# long each of them lasts.
RING = [(1.0, 1.0, .30), (2.76, .70, .17), (5.40, .42, .09), (8.93, .22, .05)]
TAPS = [(0.05, 1.0), (0.78, .82), (1.00, .95), (1.74, 1.0)]


def tap(hard):
    t = np.arange(int(.9 * RATE)) / RATE
    base = 512 * (1 + rng.normal(0, .004))
    x = np.zeros(len(t))
    for ratio, loud, lasts in RING:
        # (two notes close together: a pipe is never quite round)
        for off in (1.0, 1.006):
            x += loud * np.sin(2 * np.pi * base * ratio * off * t + rng.uniform(0, 6.28)) * np.exp(-t / lasts) * .5
    click = rng.normal(size=len(t)) * np.exp(-t / .0016)
    x = x * np.minimum(1, t / .0008) + click * .9
    return x * hard


def main():
    n = int(2.9 * RATE)
    x = np.zeros(n)
    for at, hard in TAPS:
        y = tap(hard)
        i = int(at * RATE)
        x[i:i + len(y)] += y[:n - i]
    # The rock hole he sits in: a few late, dull copies.
    wet = np.zeros(n)
    for wait, loud in ((.061, .34), (.113, .25), (.187, .17), (.291, .11), (.43, .06)):
        k = int(wait * RATE)
        wet[k:] += x[:-k] * loud
    x = x / np.abs(x).max() + band(wet, 300, 1500)
    # Then the radio: a narrow band, driven a little, that fades in and out.
    t = np.arange(n) / RATE
    y = band(np.tanh(x * 1.5), 380, 3300)
    y /= np.abs(y).max()
    y *= .86 + .14 * np.sin(2 * np.pi * 1.3 * t + 1.0)
    hiss = band(rng.normal(size=n), 600, 3400)
    hiss /= np.abs(hiss).max()
    swell = np.minimum(1, np.minimum(t / .06, (t[-1] - t) / .35))
    save("pipe_tap", (y + hiss * .10 * (.7 + .3 * np.sin(2 * np.pi * .7 * t))) * np.clip(swell, 0, 1) * .8)


if __name__ == "__main__":
    main()
