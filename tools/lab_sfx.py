"""The Separatist laboratory in the opening (scripts/live/places/sep_lab.gd):
the scanner's eye opens, it reads your face, and the droid works at your temple.
Everything is made here.

    python3 tools/lab_sfx.py     writes scanner_open, scan_sweep and hull_whine
"""
import numpy as np

from job_sfx import RATE, band, save

rng = np.random.default_rng(505)


def time(secs):
    return np.arange(int(secs * RATE)) / RATE


def turning(hz):
    """The angle of a note whose pitch moves."""
    return 2 * np.pi * np.cumsum(hz) / RATE


def opens():
    """Eight thin blades slide out of each other, and a small motor stops."""
    t = time(.62)
    x = np.zeros(len(t))
    for i in range(8):
        at = .03 + .042 * i + rng.uniform(-.004, .004)
        u = t - at
        on = u > 0
        tick = np.where(on, np.exp(-np.abs(u) / .006), 0)
        x += band(rng.normal(size=len(t)) * tick, 2600, 7800) * (.7 + .05 * i)
        x += np.where(on, np.sin(2 * np.pi * (3100 + 160 * i) * u) * np.exp(-np.abs(u) / .012), 0) * .22
    hz = 340 + 210 * np.clip(t / .36, 0, 1)
    runs = np.clip(t / .03, 0, 1) * np.clip((.42 - t) / .05, 0, 1)
    p = turning(hz)
    x += (np.sin(p) + .5 * np.sin(2 * p + .4) + .3 * np.sin(5 * p)) * runs * .16
    end = np.where(t > .41, np.exp(-np.abs(t - .41) / .02), 0)
    return x + band(rng.normal(size=len(t)) * end, 500, 2600) * .9


def reads(secs=1.7):
    """A line of light goes down over your face: a hum that climbs, and grains."""
    t = time(secs)
    k = t / secs
    p = turning(190 + 300 * k ** 1.4)
    swell = np.sin(np.pi * np.clip(k, 0, 1)) ** .7
    x = (np.sin(p) + .45 * np.sin(2.01 * p) + .22 * np.sin(4.03 * p)) * (.75 + .25 * np.sin(2 * np.pi * 23 * t))
    q = turning(1500 + 1900 * k)
    x += .12 * np.sin(q) * (.5 + .5 * np.sign(np.sin(2 * np.pi * 31 * t)))
    grain = band(rng.normal(size=len(t)), 2600, 6800)
    grain /= np.abs(grain).max()
    x += grain * .30 * (.4 + .6 * np.abs(np.sin(2 * np.pi * 11 * t)))
    return x * swell


def works(secs=4.4, bites=((1.2, .8), (2.4, 1.0))):
    """A small drill, close to your ear: it runs up, bites twice and is lifted off."""
    t = time(secs)
    load = np.zeros(len(t))
    for at, hard in bites:
        u = t - at
        load += hard * np.where(u > 0, np.exp(-np.abs(u) / .55), np.exp(-np.abs(u) / .07))
    shake = np.convolve(rng.normal(size=len(t)), np.ones(900) / 900, "same") * 26
    hz = 1180 * np.clip(t / .35, 0, 1) ** .6 * (1 - .24 * load) + 34 * shake + 9 * np.sin(2 * np.pi * 6.1 * t)
    p = turning(np.maximum(hz, 60))
    x = np.sin(p) + .55 * np.sin(2 * p + .7) + .28 * np.sin(3 * p + .2) + .16 * np.sin(5 * p) + .35 * np.sin(p * .25)
    x *= .55 + .45 * np.clip(load, 0, 1)
    teeth = band(rng.normal(size=len(t)), 1800, 6400) * (1 + np.sin(p * .5))
    teeth /= np.abs(teeth).max()
    x = np.tanh(x * .8) + teeth * (.10 + .55 * np.clip(load, 0, 1))
    # (through the bone: the low half of it is in your head)
    bone = band(x, 90, 700)
    x = x * .7 + bone / np.abs(bone).max() * .45
    return x * np.clip(t / .08, 0, 1) * np.clip((t[-1] - t) / .45, 0, 1)


if __name__ == "__main__":
    save("scanner_open", opens(), .55)
    save("scan_sweep", reads(), .5)
    save("hull_whine", works(), .5)
