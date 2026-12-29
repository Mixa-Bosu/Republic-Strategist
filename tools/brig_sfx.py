#!/usr/bin/env python3
"""The brig's sounds, synthesised with numpy.

    python3 tools/brig_sfx.py            writes into assets/audio/sfx/

cell_open    a ray shield goes down: the contactor lets go, the field runs out
cell_shut    it comes up: the field climbs to its note and settles
cell_touch   somebody walks into it
cell_key     a key on a cell's console
cell_hum     a loop: the field in a cell's door
brig_scan    the scanner in the passage goes over you
"""
import numpy as np

from cine_sfx import RATE, band, save, shaped_noise

TAU = 2.0 * np.pi
NOTE = 98.0          # what the field hums at


def clock(secs):
    return np.arange(int(RATE * secs)) / RATE


def swell(t, up, down, secs):
    """In over `up` seconds, out over the last `down`."""
    return np.clip(t / up, 0, 1) ** 1.5 * np.clip((secs - t) / down, 0, 1) ** 1.8


def field(freq, t, tilt=1.25, parts=14, seed=5):
    """The field's own sound: a stack of overtones, each a little unsteady."""
    rng = np.random.default_rng(seed)
    phase = TAU * np.cumsum(np.broadcast_to(freq, t.shape)) / RATE
    out = np.zeros(len(t))
    for k in range(1, parts + 1):
        shake = 1.0 + 0.25 * np.sin(TAU * rng.uniform(2.0, 7.0) * t + rng.uniform(0, TAU))
        out += np.sin(phase * k + rng.uniform(0, TAU)) * shake / k ** tilt
    return out


def crackle(t, rate, seed, lo=1500, hi=7000):
    """Small sparks, `rate` of them a second (a number or one for each sample)."""
    rng = np.random.default_rng(seed)
    hits = (rng.random(len(t)) < np.broadcast_to(rate, t.shape) / RATE) * rng.uniform(0.3, 1.0, len(t))
    tail = np.exp(-clock(0.012) / 0.0022)
    return np.convolve(hits, tail)[:len(t)] * shaped_noise(len(t), lambda f: band(f, lo, hi), seed + 1) * 3.0


def clunk(t, at, seed, low=88.0):
    """A contactor: a dull knock with a click on top."""
    s = np.maximum(t - at, 0.0)
    on = t >= at
    body = np.sin(TAU * (low * s + 26.0 * (1.0 - np.exp(-s * 40.0)) / 40.0)) * np.exp(-s * 26.0)
    click = shaped_noise(len(t), lambda f: band(f, 900, 4200), seed) * np.exp(-s * 130.0)
    return on * (body * 0.9 + click * 0.8)


def cell_open():
    secs = 0.95
    t = clock(secs)
    fall = np.exp(-np.maximum(t - 0.05, 0.0) * 3.4)
    tone = field(NOTE * (0.42 + 0.58 * fall), t) * fall * np.clip(t / 0.02, 0, 1)
    rush = shaped_noise(len(t), lambda f: band(f, 500, 5200), 11) * np.exp(-t * 7.5) * 0.9
    out = tone * 0.42 + rush * 0.55 + crackle(t, 260 * fall ** 2, 12) * 0.5 + clunk(t, 0.0, 13) * 0.8 + clunk(t, 0.58, 14, 66.0) * 0.35
    save("cell_open", out * swell(t, 0.002, 0.22, secs), 0.5)


def cell_shut():
    secs = 1.15
    t = clock(secs)
    rise = 1.0 - np.exp(-t * 4.6)
    over = 1.0 + 0.16 * np.exp(-((t - 0.52) / 0.11) ** 2)
    tone = field(NOTE * (0.35 + 0.65 * rise) * over, t) * np.clip(t / 0.42, 0, 1) ** 1.3 * np.exp(-np.maximum(t - 0.6, 0.0) * 3.0)
    rush = shaped_noise(len(t), lambda f: band(f, 700, 6500), 21) * np.exp(-((t - 0.5) / 0.17) ** 2) * 0.7
    out = tone * 0.42 + rush * 0.45 + crackle(t, 200 * np.exp(-((t - 0.5) / 0.2) ** 2), 22) * 0.45 + clunk(t, 0.0, 23) * 0.65 + clunk(t, 0.62, 24, 74.0) * 0.5
    save("cell_shut", out * swell(t, 0.002, 0.3, secs), 0.42)


def cell_touch():
    secs = 0.55
    t = clock(secs)
    die = np.exp(-t * 9.0)
    buzz = np.sign(np.sin(TAU * NOTE * t)) * 0.35 + field(NOTE * (1.0 + 0.05 * np.sin(TAU * 31 * t)), t, 0.9) * 0.3
    zap = shaped_noise(len(t), lambda f: band(f, 1200, 8000), 31) * np.exp(-t * 28.0)
    save("cell_touch", (buzz * die * 0.6 + zap * 0.7 + crackle(t, 420 * die, 32) * 0.7) * swell(t, 0.002, 0.12, secs), 0.34)


def cell_key():
    secs = 0.24
    t = clock(secs)
    s = np.maximum(t - 0.035, 0.0)
    blip = (np.sin(TAU * 1180 * s) + 0.35 * np.sin(TAU * 1770 * s)) * np.exp(-s * 26.0) * (t > 0.035)
    press = clunk(t, 0.0, 41, 150.0)
    save("cell_key", (press * 0.8 + blip * 0.45) * swell(t, 0.001, 0.05, secs), 0.30)


def cell_hum():
    secs = 5.0
    t = clock(secs)
    # (everything in it goes round a whole number of times, or it would click)
    out = np.zeros(len(t))
    rng = np.random.default_rng(51)
    base = round(NOTE * secs) / secs
    for k in range(1, 12):
        turns = rng.integers(2, 9)
        out += np.sin(TAU * base * k * t + rng.uniform(0, TAU)) / k ** 1.45 * (1.0 + 0.3 * np.sin(TAU * turns * t / secs + rng.uniform(0, TAU)))
        out += 0.35 * np.sin(TAU * (base * k + 1.0 / secs * rng.integers(1, 4)) * t + rng.uniform(0, TAU)) / k ** 1.45
    air = shaped_noise(len(t), lambda f: band(f, 1800, 5200), 52) * (0.6 + 0.4 * np.sin(TAU * 3 * t / secs))
    save("cell_hum", out * 0.5 + air * 0.16, 0.30)


def brig_scan():
    secs = 0.9
    t = clock(secs)
    up = 520.0 + 640.0 * (0.5 - 0.5 * np.cos(np.pi * np.clip(t / 0.62, 0, 1)))
    sweep = np.sin(TAU * np.cumsum(up) / RATE) * np.sin(np.pi * np.clip(t / 0.66, 0, 1)) ** 1.4 * (0.7 + 0.3 * np.sin(TAU * 24 * t))
    s = np.maximum(t - 0.66, 0.0)
    done = np.sin(TAU * 1240 * s) * np.exp(-s * 20.0) * (t > 0.66)
    air = shaped_noise(len(t), lambda f: band(f, 2500, 8000), 61) * np.sin(np.pi * np.clip(t / 0.66, 0, 1)) ** 2
    save("brig_scan", (sweep * 0.35 + done * 0.4 + air * 0.12) * swell(t, 0.01, 0.1, secs), 0.22)


if __name__ == "__main__":
    for make in [cell_open, cell_shut, cell_touch, cell_key, cell_hum, brig_scan]:
        make()
