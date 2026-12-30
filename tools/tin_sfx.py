#!/usr/bin/env python3
"""Sounds of the engineers' charges, synthesised from scratch with numpy.

    python3 tools/tin_sfx.py            writes into assets/audio/sfx/
    python3 tools/tin_sfx.py tin_tick   writes that one only

tin_tick   the clock in it, one beat (four of them)
tin_lid    two straps let go and the lid coming off
tin_pin    a pin drops into its notch
tin_miss   a pin comes down on the rim instead, and jumps back
tin_snip   the cutters through a wire
tin_buzz   the wrong wire: the contact chatters until it goes off
tin_stop   the clock runs down and stands still
"""
import sys

import numpy as np

from cine_sfx import RATE, band, save, shaped_noise
from mine_sfx import add, ring, secs, tunnel


def box(x, seed=1, wet=0.5):
    """The sound inside a small tin: its sides hum along."""
    t = secs(0.16)
    hum = ring(t, [[412, 1.0, 0.030], [655, 0.8, 0.024], [1130, 0.7, 0.016], [1740, 0.5, 0.010]], seed)
    size = len(x) + len(t)
    out = np.fft.irfft(np.fft.rfft(x, size) * np.fft.rfft(hum, size), size)
    dry = np.concatenate([x, np.zeros(len(t))])
    return dry + out / (np.abs(out).max() + 1e-9) * np.abs(x).max() * wet


def click(seed, f=2600.0, d=0.0035, noise=0.7):
    """Two small pieces of brass meeting."""
    rng = np.random.default_rng(seed)
    x = ring(secs(0.05), [[f * rng.uniform(0.97, 1.03), 1.0, d], [f * 1.63, 0.7, d * 0.7], [f * 2.71, 0.45, d * 0.5]], seed)
    n = int(0.004 * RATE)
    add(x, shaped_noise(n, lambda q: band(q, 1800, 11000), seed + 1) * np.exp(-np.arange(n) / RATE / 0.0009), 0.0, noise)
    return x


def tin_tick():
    for i in range(4):
        x = np.zeros(int(RATE * 0.09))
        # the pallet lands, and the wheel drops on a hair later
        add(x, click(10 + i, [2350, 2900, 2420, 2820][i]), 0.0)
        add(x, click(20 + i, [3900, 3300, 3750, 3400][i], 0.002, 0.4), 0.0065, 0.45)
        save("tin_tick_%d" % (i + 1), box(x, 3, 0.55), 0.42)


def tin_lid():
    x = np.zeros(int(RATE * 0.75))
    for k, at in enumerate((0.0, 0.10)):
        n = int(0.05 * RATE)
        cloth = shaped_noise(n, lambda q: band(q, 500, 4200), 30 + k) * np.hanning(n)
        add(x, cloth, at, 0.45)
        add(x, click(32 + k, 1900, 0.006), at + 0.03, 0.55)
    n = int(0.17 * RATE)
    t = np.arange(n) / RATE
    rub = shaped_noise(n, lambda q: band(q, 700, 5200), 36) * (0.35 + 0.65 * np.abs(np.sin(2 * np.pi * 31 * t + 4 * t))) * np.sin(np.pi * t / t[-1]) ** 0.7
    add(x, rub, 0.24, 0.5)
    pop = ring(secs(0.30), [[498, 1.0, 0.060], [871, 0.8, 0.048], [1390, 0.7, 0.036], [2210, 0.45, 0.022], [3480, 0.3, 0.012]], 38)
    add(pop, shaped_noise(int(0.012 * RATE), lambda q: band(q, 900, 8000), 39) * np.hanning(int(0.012 * RATE)), 0.0, 0.9)
    add(x, pop, 0.40, 0.9)
    save("tin_lid", tunnel(x, 0.35, 0.15, 3600, 40), 0.6)


def tin_pin():
    x = np.zeros(int(RATE * 0.40))
    n = int(0.030 * RATE)
    slide = shaped_noise(n, lambda q: band(q, 1500, 7000), 50) * np.linspace(0.1, 1.0, n) ** 2
    add(x, slide, 0.0, 0.30)
    thud = ring(secs(0.20), [[340, 1.0, 0.020], [760, 0.9, 0.024], [1510, 0.8, 0.020], [2870, 0.5, 0.012], [4600, 0.3, 0.006]], 51)
    add(thud, shaped_noise(int(0.008 * RATE), lambda q: band(q, 700, 8000), 52) * np.exp(-secs(0.008) / 0.002), 0.0, 1.1)
    add(x, thud, 0.030, 1.0)
    add(x, click(53, 3100, 0.005), 0.075, 0.35)
    save("tin_pin", tunnel(box(x, 4, 0.45), 0.3, 0.12, 3800, 54), 0.8)


def tin_miss():
    x = np.zeros(int(RATE * 0.55))
    clack = ring(secs(0.30), [[610, 0.7, 0.034], [1475, 1.0, 0.046], [2390, 0.9, 0.034], [3920, 0.7, 0.020], [6150, 0.4, 0.010]], 60)
    add(clack, shaped_noise(int(0.010 * RATE), lambda q: band(q, 900, 11000), 61) * np.exp(-secs(0.010) / 0.0022), 0.0, 1.5)
    add(x, clack, 0.0, 1.0)
    add(x, clack, 0.048, 0.55)
    # its spring throws it back up
    t = secs(0.34)
    f = 262 + 70 * np.exp(-t / 0.05) + 7 * np.sin(2 * np.pi * 23 * t)
    ph = 2 * np.pi * np.cumsum(f) / RATE
    twang = sum(np.sin(ph * k * (1 + 0.004 * k * k)) / k for k in range(1, 9)) * np.exp(-t / 0.075) * np.minimum(1, t / 0.004)
    add(x, twang, 0.055, 0.42)
    save("tin_miss", np.tanh(tunnel(box(x, 5, 0.5), 0.9, 0.50, 3400, 62) * 1.3), 0.95)


def tin_snip():
    x = np.zeros(int(RATE * 0.30))
    n = int(0.035 * RATE)
    bite = shaped_noise(n, lambda q: band(q, 400, 3000), 70) * np.linspace(0.05, 1.0, n) ** 1.5
    add(x, bite, 0.0, 0.35)
    add(x, click(71, 2050, 0.007, 1.0), 0.034, 1.0)
    add(x, click(72, 3600, 0.004, 0.6), 0.041, 0.7)
    add(x, ring(secs(0.12), [[930, 1.0, 0.012], [1720, 0.6, 0.010]], 73), 0.036, 0.6)
    save("tin_snip", tunnel(x, 0.25, 0.12, 4200, 74), 0.7)


def tin_buzz():
    long = 1.45
    t = secs(long)
    rng = np.random.default_rng(80)
    x = np.zeros(len(t))
    at = 0.0
    k = 0
    while at < long - 0.02:
        # the contact makes and breaks, faster as it heats
        add(x, click(90 + k % 7, 1500 + 500 * (k % 3), 0.0028, 0.9), at, rng.uniform(0.6, 1.0))
        at += (0.0125 - 0.0040 * at / long) * rng.uniform(0.93, 1.07)
        k += 1
    coil = np.sign(np.sin(2 * np.pi * np.cumsum(88 + 26 * t / long) / RATE)) * 0.5
    size = 2 * len(t)
    coil = np.fft.irfft(np.fft.rfft(coil, size) * band(np.fft.rfftfreq(size, 1 / RATE), 160, 2600), size)[: len(t)]
    env = np.minimum(1, t / 0.02) * np.minimum(1, (long - t) / 0.03)
    save("tin_buzz", tunnel(box((x * 0.8 + coil * 0.55) * env, 6, 0.6), 0.4, 0.2, 3600, 82), 0.8)


def tin_stop():
    x = np.zeros(int(RATE * 1.25))
    # what is left in the spring runs out over the ratchet
    at, k = 0.0, 0
    while at < 0.62:
        add(x, click(100 + k % 5, 2500 - 900 * at, 0.0040, 0.6), at, 0.75 - 0.6 * at)
        at += 0.012 + 0.085 * (at / 0.62) ** 2.2
        k += 1
    n = int(0.55 * RATE)
    t = np.arange(n) / RATE
    whirr = shaped_noise(n, lambda q: band(q, 500, 3400), 110) * np.exp(-t / 0.16) * (0.6 + 0.4 * np.sin(2 * np.pi * np.cumsum(70 * np.exp(-t / 0.25)) / RATE))
    add(x, whirr, 0.0, 0.30)
    add(x, ring(secs(0.3), [[380, 1.0, 0.030], [905, 0.6, 0.028], [1610, 0.4, 0.016]], 112), 0.80, 0.55)
    save("tin_stop", tunnel(box(x, 7, 0.45), 0.4, 0.15, 3600, 113), 0.7)


ALL = [tin_tick, tin_lid, tin_pin, tin_miss, tin_snip, tin_buzz, tin_stop]

if __name__ == "__main__":
    for one in ALL:
        if len(sys.argv) < 2 or one.__name__ in sys.argv[1:]:
            one()
