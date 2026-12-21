#!/usr/bin/env python3
"""Sounds for the cutscenes (v0.46), synthesised from scratch with numpy.

    python3 tools/cine_sfx.py            writes into assets/audio/sfx/

gunship_ride   a loop: wind past an open troop bay over a gunship's engines
hyper_exit     a ship dropping out of hyperspace: the crack, then the boom
cruiser_pass   a capital ship's engines going by, low and long
gear_click     kit snapping home: a helmet seal, a hand on a strap (v0.47)
wrist_beeps    a wrist comlink's four lights coming on
cell_load      a power cell slapped into a blaster, and its charge waking
"""
import os
import wave

import numpy as np

RATE = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio", "sfx")


def shaped_noise(n, shape, seed):
    """Noise with a chosen spectrum. Made in the frequency domain, so it is
    periodic over its own length: it loops without a click."""
    rng = np.random.default_rng(seed)
    spec = rng.normal(size=n // 2 + 1) + 1j * rng.normal(size=n // 2 + 1)
    f = np.fft.rfftfreq(n, 1.0 / RATE)
    out = np.fft.irfft(spec * shape(f), n)
    return out / (np.abs(out).max() + 1e-9)


def band(f, lo, hi, soft=0.35):
    """A soft band-pass: 1 between lo and hi, rolling off either side."""
    up = 1.0 / (1.0 + (lo / np.maximum(f, 1e-3)) ** (2.0 / soft))
    down = 1.0 / (1.0 + (np.maximum(f, 1e-3) / hi) ** (2.0 / soft))
    return up * down


def save(name, data, peak=0.8):
    data = np.asarray(data, dtype=np.float64)
    data = data / (np.abs(data).max() + 1e-9) * peak
    pcm = (data * 32767.0).astype(np.int16)
    path = os.path.join(OUT, name + ".wav")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(pcm.tobytes())
    print("wrote", os.path.normpath(path), "%.1fs" % (len(pcm) / RATE))


def gunship_ride():
    secs = 6.0
    n = int(RATE * secs)
    t = np.arange(n) / RATE
    # Every slow wobble below runs a whole number of times in the loop.
    w = lambda cycles, phase=0.0: np.sin(2 * np.pi * cycles * t / secs + phase)
    wind = shaped_noise(n, lambda f: band(f, 180, 1400), 1) * (0.62 + 0.2 * w(2, 0.4) + 0.12 * w(5, 1.3))
    gust = shaped_noise(n, lambda f: band(f, 900, 3800), 2) * (0.5 + 0.5 * w(3, 2.0)) ** 2 * 0.3
    rumble = shaped_noise(n, lambda f: band(f, 28, 120), 3) * 0.75
    # The engines: two low notes a touch apart, with their overtones, and a jet hiss.
    drone = np.zeros(n)
    for base, amp in ((61.0, 1.0), (61.0 * 1.503, 0.55)):
        base = round(base * secs) / secs          # whole cycles, so it loops
        for k in range(1, 7):
            drone += amp / k ** 1.3 * np.sin(2 * np.pi * base * k * t + 0.05 * k * w(4, k))
    drone *= 0.16 * (1.0 + 0.08 * w(7, 0.3))
    whine = np.sin(2 * np.pi * (round(1180 * secs) / secs) * t + 3.0 * w(2)) * 0.012
    hiss = shaped_noise(n, lambda f: band(f, 2500, 9000), 4) * 0.05
    save("gunship_ride", wind * 0.5 + gust + rumble * 0.5 + drone + whine + hiss, 0.7)


def hyper_exit():
    secs = 2.6
    n = int(RATE * secs)
    t = np.arange(n) / RATE
    hit = 0.42                                    # the moment she arrives
    # The run-in: a rising rush that is cut off dead.
    rise = shaped_noise(n, lambda f: band(f, 300, 6000), 11)
    sweep = np.sin(2 * np.pi * (90 * t + 900 * t ** 3))
    pre = (rise * 0.5 + sweep * 0.5) * np.clip(t / hit, 0, 1) ** 3 * (t < hit)
    # The arrival: a crack, and a deep boom that rolls away.
    after = np.clip(t - hit, 0, None)
    crack = shaped_noise(n, lambda f: band(f, 1500, 12000), 12) * np.exp(-after * 38.0) * (t >= hit)
    boom = np.sin(2 * np.pi * (46 * after + 26 * np.exp(-after * 7.0) / 7.0 * -1.0)) * np.exp(-after * 2.4) * (t >= hit)
    roll = shaped_noise(n, lambda f: band(f, 30, 220), 13) * np.exp(-after * 1.8) * (t >= hit)
    air = shaped_noise(n, lambda f: band(f, 200, 2400), 14) * np.exp(-after * 3.2) * (t >= hit) * 0.35
    out = pre * 0.45 + crack * 0.8 + boom * 1.0 + roll * 0.8 + air
    out *= np.clip((secs - t) / 0.4, 0, 1)
    save("hyper_exit", out, 0.85)


def cruiser_pass():
    secs = 5.0
    n = int(RATE * secs)
    t = np.arange(n) / RATE
    swell = np.exp(-((t - 2.2) / 1.25) ** 2)       # in, past, away
    low = shaped_noise(n, lambda f: band(f, 24, 150), 21)
    mid = shaped_noise(n, lambda f: band(f, 150, 900), 22) * 0.35
    # Her engines drop in pitch as she goes by.
    pitch = 74.0 - 9.0 * np.tanh((t - 2.2) * 1.2)
    phase = 2 * np.pi * np.cumsum(pitch) / RATE
    hum = sum(np.sin(phase * k) / k ** 1.2 for k in range(1, 6)) * 0.3
    out = (low + mid + hum) * swell
    out *= np.clip(t / 0.3, 0, 1) * np.clip((secs - t) / 0.6, 0, 1)
    save("cruiser_pass", out, 0.8)


def _burst(n, lo, hi, decay, seed):
    """A short knock of band-limited noise, dying away over `decay` seconds."""
    t = np.arange(n) / RATE
    return shaped_noise(n, lambda f: band(f, lo, hi), seed) * np.exp(-t / decay)


def gear_click():
    secs = 0.28
    n = int(RATE * secs)
    t = np.arange(n) / RATE
    out = np.zeros(n)
    # Two hard little knocks close together (catch, then lock) over a soft thump.
    for at, gain, seed in [(0.012, 1.0, 3), (0.062, 0.7, 4)]:
        k = int(at * RATE)
        m = n - k
        out[k:] += _burst(m, 1400, 5200, 0.011, seed) * gain
        tt = np.arange(m) / RATE
        out[k:] += np.sin(2 * np.pi * 2350 * tt) * np.exp(-tt / 0.02) * 0.22 * gain
    out += np.sin(2 * np.pi * (150 * t - 260 * t ** 2)) * np.exp(-t / 0.045) * 0.5
    save("gear_click", out, 0.7)


def wrist_beeps():
    step = 0.126          # the lights come on this far apart (CineLaat's wrist beat)
    secs = step * 3 + 0.2
    n = int(RATE * secs)
    out = np.zeros(n)
    for i, hz in enumerate([1245, 1397, 1568, 1865]):
        k = int(i * step * RATE)
        m = int(0.07 * RATE)
        tt = np.arange(m) / RATE
        env = np.clip(tt / 0.004, 0, 1) * np.exp(-tt / 0.03)
        out[k:k + m] += (np.sin(2 * np.pi * hz * tt) + 0.25 * np.sin(2 * np.pi * hz * 2 * tt)) * env
    save("wrist_beeps", out, 0.45)


def cell_load():
    secs = 0.9
    n = int(RATE * secs)
    t = np.arange(n) / RATE
    # The slap: a dull knock with a metal edge.
    out = np.sin(2 * np.pi * (120 * t - 150 * t ** 2)) * np.exp(-t / 0.06) * 0.9
    out += _burst(n, 900, 3800, 0.014, 8) * 0.8
    k = int(0.05 * RATE)
    out[k:] += _burst(n - k, 2000, 6000, 0.008, 9) * 0.45
    # The charge waking: a whine that climbs and settles.
    a = np.clip((t - 0.07) / 0.5, 0, 1)
    hz = 320 + 1150 * (1 - (1 - a) ** 2.2)
    phase = 2 * np.pi * np.cumsum(hz) / RATE
    whine = (np.sin(phase) + 0.3 * np.sin(2 * phase) + 0.12 * np.sin(3 * phase))
    whine *= np.clip((t - 0.07) / 0.08, 0, 1) * np.clip((secs - t) / 0.3, 0, 1) * 0.2
    out += whine
    save("cell_load", out, 0.75)


if __name__ == "__main__":
    gunship_ride()
    hyper_exit()
    cruiser_pass()
    gear_click()
    wrist_beeps()
    cell_load()
