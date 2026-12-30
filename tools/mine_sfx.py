#!/usr/bin/env python3
"""Sounds for the old mine, synthesised from scratch with numpy.

    python3 tools/mine_sfx.py            writes into assets/audio/sfx/
    python3 tools/mine_sfx.py drip       writes that one only

drip          water off the roof into a puddle, with the tunnel round it
timber_creak  a pit prop that takes more weight than it likes
chimes        lengths of pipe that hang in a frame, pushed aside
wood_creak    a gate or a ladder that is moved, out in the open
wade          a leg through knee-deep water
wire_cut      pliers through a trip wire, and the wire going slack
ears_ring     what is left to hear after the roof came down
roof_falls    the roof coming down
stones_fall   some of it, small
spade_hit     a spade's flat on a droid
claw          a steel foot drawn over rock
visor_on      the sight in his helmet: a relay, and a small coil that runs up
visor_off     ... and off
"""
import os
import subprocess
import sys

import numpy as np

from cine_sfx import OUT, RATE, band, save, shaped_noise


def secs(s):
    return np.arange(int(RATE * s)) / RATE


def tunnel(x, tail=0.7, wet=0.35, dull=2600.0, seed=5):
    """The sound with a rock tunnel round it: a few hard echoes and a dull tail."""
    n = int(RATE * tail)
    t = np.arange(n) / RATE
    room = shaped_noise(n, lambda f: band(f, 120, dull), seed) * np.exp(-t / (tail * 0.22))
    rng = np.random.default_rng(seed)
    for at in (0.011, 0.019, 0.031, 0.047):
        room[int(at * RATE)] += rng.uniform(0.8, 1.6) * np.exp(-at / 0.03) * 3.0
    size = len(x) + n
    out = np.fft.irfft(np.fft.rfft(x, size) * np.fft.rfft(room, size), size)
    dry = np.concatenate([x, np.zeros(n)])
    return dry + out / (np.abs(out).max() + 1e-9) * np.abs(x).max() * wet


def ring(t, partials, seed):
    """Something struck: [[Hz, how loud, seconds it rings], ...]"""
    rng = np.random.default_rng(seed)
    out = np.zeros(len(t))
    for f, a, d in partials:
        out += a * np.sin(2 * np.pi * f * t + rng.uniform(0, 6.28)) * np.exp(-t / d)
    return out


def add(x, y, at, k=1.0):
    i = int(at * RATE)
    n = min(len(y), len(x) - i)
    if n > 0:
        x[i:i + n] += y[:n] * k


def packed(name):
    """The long ones are kept as .ogg."""
    path = os.path.join(OUT, name)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", path + ".wav", "-map_metadata", "-1", "-fflags", "+bitexact", "-c:a", "libvorbis", "-q:a", "4", path + ".ogg"], check=True)
    os.remove(path + ".wav")


def drip():
    for i in range(4):
        rng = np.random.default_rng(60 + i)
        t = secs(0.32)
        lo, hi = rng.uniform(620, 980), rng.uniform(1500, 2300)
        f = lo + (hi - lo) * np.clip(t / 0.075, 0, 1) ** 1.4
        drop = np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.exp(-t / 0.030) * np.minimum(1, t / 0.003)
        x = np.zeros(len(t))
        add(x, shaped_noise(int(0.012 * RATE), lambda f: band(f, 1200, 6000), i) * np.hanning(int(0.012 * RATE)), 0.0, 0.30)
        add(x, drop, rng.uniform(0.012, 0.030))
        add(x, drop[: int(0.2 * RATE)], rng.uniform(0.075, 0.11), 0.22)
        save("drip_%d" % (i + 1), tunnel(x, 0.9, 0.55, 3400, 70 + i), 0.5)


def timber_creak():
    for i in range(4):
        rng = np.random.default_rng(80 + i)
        long = rng.uniform(0.9, 1.5)
        t = secs(long)
        # it sticks and slips: small jolts, closer together as the load comes on
        jolts = np.zeros(len(t))
        at = 0.02
        while at < long - 0.1:
            k = at / long
            jolts[int(at * RATE)] = rng.uniform(0.3, 1.0) * np.sin(np.pi * min(1.0, k * 1.15 + 0.05)) ** 0.7
            at += rng.uniform(0.007, 0.016) * (1.0 + 2.2 * abs(k - rng.uniform(0.45, 0.6)))
        base = rng.uniform(150, 230)
        body = ring(secs(0.09), [[base, 1.0, 0.018], [base * 2.3, 0.8, 0.012], [base * 3.9, 0.55, 0.008], [base * 6.1, 0.35, 0.005], [base * 9.4, 0.2, 0.003]], i)
        size = len(t) + len(body)
        x = np.fft.irfft(np.fft.rfft(jolts, size) * np.fft.rfft(body, size), size)[: len(t)]
        x = x / np.abs(x).max()
        crack = shaped_noise(int(0.05 * RATE), lambda f: band(f, 500, 5200), 90 + i) * np.exp(-secs(0.05) / 0.007)
        add(x, crack, long * rng.uniform(0.5, 0.8), 0.7 if i % 2 else 0.25)
        save("timber_creak_%d" % (i + 1), tunnel(x, 0.8, 0.45, 2200, 95 + i), 0.75)


def chimes():
    # a pipe hung up free rings in the modes of a bar, the high ones only for a moment
    for i in range(3):
        rng = np.random.default_rng(110 + i)
        x = np.zeros(int(RATE * 0.95))
        at = 0.0
        for k in range(6):
            f = [1175, 1397, 1568, 1865, 2093, 2349][(k * 5 + i * 2) % 6] * rng.uniform(0.99, 1.01)
            hit = ring(secs(0.6), [[f, 1.0, 0.16], [f * 1.004, 0.5, 0.13], [f * 2.756, 0.55, 0.060], [f * 5.404, 0.28, 0.022]], 120 + k + i * 20)
            add(hit, shaped_noise(int(0.004 * RATE), lambda q: band(q, 2500, 9000), k) * 0.35, 0.0)
            add(x, hit, at, rng.uniform(0.6, 1.0) * np.exp(-at / 0.30))
            at += rng.uniform(0.045, 0.085) * (1.0 + at)
        x = tunnel(x, 0.25, 0.16, 4200, 130 + i)
        x *= np.clip((len(x) / RATE - secs(len(x) / RATE)[: len(x)]) / 0.35, 0, 1)
        save("chimes_%d" % (i + 1), x, 0.55)


def wood_creak():
    for i in range(3):
        rng = np.random.default_rng(170 + i)
        long = rng.uniform(0.38, 0.55)
        t = secs(long)
        jolts = np.zeros(len(t))
        at = 0.01
        while at < long - 0.06:
            k = at / long
            jolts[int(at * RATE)] = rng.uniform(0.4, 1.0) * np.sin(np.pi * min(1.0, k * 1.1 + 0.06)) ** 0.7
            at += rng.uniform(0.006, 0.013) * (1.0 + 1.8 * abs(k - 0.5))
        base = rng.uniform(230, 330)
        body = ring(secs(0.08), [[base, 1.0, 0.014], [base * 2.3, 0.8, 0.010], [base * 3.9, 0.55, 0.007], [base * 6.1, 0.3, 0.004]], 180 + i)
        size = len(t) + len(body)
        x = np.fft.irfft(np.fft.rfft(jolts, size) * np.fft.rfft(body, size), size)
        save("wood_creak_%d" % (i + 1), x, 0.6)


def wade():
    for i in range(4):
        rng = np.random.default_rng(140 + i)
        long = rng.uniform(0.55, 0.75)
        t = secs(long)
        push = np.sin(np.pi * np.clip(t / long, 0, 1)) ** 1.6
        x = shaped_noise(len(t), lambda f: band(f, 160, 900, 0.8), 150 + i) * push
        x += shaped_noise(len(t), lambda f: band(f, 900, 5200, 0.9), 160 + i) * push ** 3 * 0.55
        for k in range(rng.integers(6, 11)):
            u = secs(0.05)
            f = rng.uniform(380, 1300)
            blob = np.sin(2 * np.pi * (f * u + f * 5.0 * u ** 2)) * np.exp(-u / 0.012) * np.minimum(1, u / 0.002)
            add(x, blob, rng.uniform(0.25, 0.9) * long, rng.uniform(0.15, 0.5))
        save("wade_%d" % (i + 1), tunnel(x, 0.5, 0.25, 3000, 170 + i), 0.7)


def wire_cut():
    x = np.zeros(int(RATE * 0.7))
    snip = ring(secs(0.10), [[2300, 1.0, 0.010], [3900, 0.8, 0.007], [6100, 0.5, 0.004]], 1)
    add(snip, shaped_noise(int(0.010 * RATE), lambda f: band(f, 1500, 9000), 2) * 0.9, 0.0)
    add(x, snip, 0.0, 0.7)
    add(x, snip, 0.055, 1.0)
    t = secs(0.6)
    f = 520 * np.exp(-t / 0.5)
    twang = sum(np.sin(2 * np.pi * np.cumsum(f * k) / RATE + k) / k ** 1.2 for k in range(1, 7)) * np.exp(-t / 0.09)
    add(x, twang, 0.06, 0.22)
    save("wire_cut", tunnel(x, 0.5, 0.25, 4200, 4), 0.7)


def ears_ring():
    long = 8.0
    t = secs(long)
    up = np.minimum(1, t / 0.15)
    x = (np.sin(2 * np.pi * 4180 * t) + 0.7 * np.sin(2 * np.pi * 4197 * t + 1) + 0.35 * np.sin(2 * np.pi * 6320 * t)) * np.exp(-t / 2.4) * 0.5
    x += shaped_noise(len(t), lambda f: band(f, 40, 260), 11) * np.exp(-t / 1.7) * 0.9
    beat = np.maximum(0, np.sin(2 * np.pi * 1.25 * t)) ** 12
    x += np.sin(2 * np.pi * 52 * t) * beat * np.exp(-t / 3.5) * 0.7
    save("ears_ring", x * up * np.minimum(1, (long - t) / 1.5), 0.55)
    packed("ears_ring")


def _rock(rng, big, seed):
    """One stone landing: a dull knock, bigger ones lower."""
    f = 900 * (1.0 - big) + 95
    t = secs(0.10 + 0.25 * big)
    d = 0.010 + 0.05 * big
    x = shaped_noise(len(t), lambda q: band(q, f * 0.5, f * 3.2, 0.7), seed) * np.exp(-t / d)
    return x + 0.6 * np.sin(2 * np.pi * f * t + rng.uniform(0, 6)) * np.exp(-t / (d * 1.3))


def roof_falls():
    rng = np.random.default_rng(200)
    long = 5.2
    t = secs(long)
    env = np.minimum(1, t / 0.25) * np.where(t < 1.9, 1.0, np.exp(-(t - 1.9) / 0.75))
    x = shaped_noise(len(t), lambda f: band(f, 24, 110, 0.6), 201) * env * 1.3
    x += shaped_noise(len(t), lambda f: band(f, 120, 1500, 0.8), 202) * env ** 2 * 0.45
    for k in range(130):
        at = min(long - 0.4, abs(rng.normal(1.1, 0.75)))
        big = rng.uniform(0, 1) ** 1.6
        add(x, _rock(rng, big, 300 + k), at, (0.35 + 0.9 * big) * float(np.interp(at, [0, 0.3, 2.0, 4.0], [0.5, 1, 0.9, 0.25])))
    for k, at in enumerate((0.05, 0.32, 0.66, 1.2)):
        crack = shaped_noise(int(0.16 * RATE), lambda f: band(f, 300, 4200), 450 + k) * np.exp(-secs(0.16) / 0.020)
        add(x, crack, at, 1.5 - 0.2 * k)
    for k in range(70):
        add(x, _rock(rng, rng.uniform(0, 0.12), 600 + k), rng.uniform(1.8, 4.7), rng.uniform(0.05, 0.22))
    save("roof_falls", np.tanh(tunnel(x, 1.2, 0.35, 1600, 8)[: int(RATE * 6.0)] * 0.9), 0.95)
    packed("roof_falls")


def stones_fall():
    for i in range(3):
        rng = np.random.default_rng(700 + i)
        x = np.zeros(int(RATE * 1.3))
        for k in range(rng.integers(9, 16)):
            at = abs(rng.normal(0.22, 0.25))
            add(x, _rock(rng, rng.uniform(0, 0.45) ** 1.5, 720 + k + i * 30), min(1.0, at), rng.uniform(0.25, 1.0))
        x += shaped_noise(len(x), lambda f: band(f, 900, 5200), 760 + i) * np.exp(-((np.arange(len(x)) / RATE - 0.25) / 0.3) ** 2) * 0.10
        save("stones_fall_%d" % (i + 1), tunnel(x, 0.8, 0.35, 2600, 770 + i), 0.75)


def spade_hit():
    for i in range(2):
        t = secs(0.75)
        f = 640 + i * 70
        x = ring(t, [[f, 0.55, 0.16], [f * 2.76, 0.6, 0.13], [f * 5.40, 0.42, 0.08], [f * 8.9, 0.25, 0.04], [f * 0.41, 0.8, 0.05]], 800 + i)
        add(x, shaped_noise(int(0.09 * RATE), lambda q: band(q, 90, 1600), 810 + i) * np.exp(-secs(0.09) / 0.02), 0.0, 1.6)
        add(x, shaped_noise(int(0.02 * RATE), lambda q: band(q, 1500, 8000), 815 + i) * np.exp(-secs(0.02) / 0.004), 0.0, 1.1)
        save("spade_hit_%d" % (i + 1), tunnel(x, 0.6, 0.25, 3600, 820 + i), 0.9)


def claw():
    for i in range(3):
        rng = np.random.default_rng(900 + i)
        long = 0.55 + 0.22 * i
        t = secs(long)
        x = np.zeros(len(t))
        # it sticks and slips: a row of small squeals, no two as far apart
        at = 0.02
        while at < long - 0.08:
            f = rng.uniform(1500, 2100) * (1.0 + 0.25 * at / long)
            d = secs(rng.uniform(0.03, 0.08))
            add(x, ring(d, [[f, 0.5, 0.02], [f * 1.51, 0.3, 0.014], [f * 2.37, 0.22, 0.010]], 910 + int(at * 1000)), at, rng.uniform(0.3, 1.0))
            at += rng.uniform(0.012, 0.045)
        grit = shaped_noise(len(t), lambda f: band(f, 700, 6500), 930 + i)
        x = x * 0.5 + grit * (0.35 + 0.3 * np.abs(np.sin(t * 47.0 + i)))
        x *= np.sin(np.pi * np.clip(t / long, 0, 1)) ** 0.6
        save("claw_%d" % (i + 1), tunnel(x, 0.9, 0.55, 3000, 940 + i), 0.6)


def visor_on():
    t = secs(0.62)
    x = np.zeros(len(t))
    add(x, ring(secs(0.05), [[2300, 0.7, 0.006], [4100, 0.4, 0.004], [900, 0.6, 0.008]], 951), 0.0)
    add(x, ring(secs(0.04), [[2900, 0.4, 0.005], [1300, 0.4, 0.006]], 952), 0.055, 0.6)
    f = 420.0 + 2700.0 * (1.0 - np.exp(-t / 0.13))
    turn = 2 * np.pi * np.cumsum(f) / RATE
    coil = (np.sin(turn) + 0.4 * np.sin(2.01 * turn) + 0.2 * np.sin(3.02 * turn)) * (0.75 + 0.25 * np.sin(2 * np.pi * 34 * t))
    x += coil * np.clip((t - 0.05) / 0.06, 0, 1) * np.exp(-np.clip(t - 0.20, 0, None) / 0.11) * 0.17
    save("visor_on", x, 0.5)


def visor_off():
    t = secs(0.30)
    x = np.zeros(len(t))
    add(x, ring(secs(0.05), [[1900, 0.7, 0.007], [3300, 0.35, 0.005], [760, 0.6, 0.010]], 961), 0.0)
    turn = 2 * np.pi * np.cumsum(2400.0 * np.exp(-t / 0.10) + 200) / RATE
    x += np.sin(turn) * np.exp(-t / 0.07) * 0.14
    save("visor_off", x, 0.45)


ALL = [drip, timber_creak, chimes, wood_creak, wade, wire_cut, ears_ring, roof_falls, stones_fall, spade_hit, claw, visor_on, visor_off]

if __name__ == "__main__":
    for one in ALL:
        if len(sys.argv) < 2 or one.__name__ in sys.argv[1:]:
            one()
