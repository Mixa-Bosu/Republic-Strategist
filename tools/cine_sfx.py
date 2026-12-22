#!/usr/bin/env python3
"""Sounds for the cutscenes (v0.46), synthesised from scratch with numpy.

    python3 tools/cine_sfx.py            writes into assets/audio/sfx/

gunship_ride   a loop: wind past an open troop bay over a gunship's engines
hyper_exit     a ship dropping out of hyperspace: the crack, then the boom
gear_click     kit snapping home: a rifle turned over in the hands, a hand on a strap (v0.47)
comlink_off    a wrist comlink's button, and the set shutting off (v0.47.1)
boots_land     a clone in armour landing off a jump (v0.47.1)
thunder        a crack close by and the roll of it going away over the cloud (v0.55)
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


def comlink_off():
    secs = 0.3
    n = int(RATE * secs)
    out = np.zeros(n)
    # The button: a soft tick. Then the set shutting off: two short tones, the second lower.
    out += _burst(n, 1800, 5200, 0.006, 6) * 0.5
    for at, hz, gain in [(0.03, 1568, 1.0), (0.115, 1047, 0.85)]:
        k = int(at * RATE)
        m = int(0.08 * RATE)
        tt = np.arange(m) / RATE
        env = np.clip(tt / 0.004, 0, 1) * np.exp(-tt / 0.028)
        out[k:k + m] += (np.sin(2 * np.pi * hz * tt) + 0.25 * np.sin(2 * np.pi * hz * 2 * tt)) * env * gain
    save("comlink_off", out, 0.45)


def boots_land():
    secs = 0.42
    n = int(RATE * secs)
    t = np.arange(n) / RATE
    # A man in armour landing off a jump: a low thud, grit, and his kit rattling after it.
    out = np.sin(2 * np.pi * (95 * t - 90 * t ** 2)) * np.exp(-t / 0.07) * 1.0
    out += _burst(n, 300, 1800, 0.03, 11) * 0.7
    k = int(0.035 * RATE)
    out[k:] += _burst(n - k, 1500, 5000, 0.02, 12) * 0.28
    k = int(0.09 * RATE)
    out[k:] += _burst(n - k, 2200, 6000, 0.012, 13) * 0.16
    save("boots_land", out, 0.8)


def thunder():
    secs = 3.6
    n = int(RATE * secs)
    t = np.arange(n) / RATE
    # The crack, a second tear just behind it, then the roll going away.
    out = _burst(n, 400, 6000, 0.05, 21) * 0.9
    k = int(0.07 * RATE)
    out[k:] += _burst(n - k, 200, 3000, 0.09, 22) * 0.6
    roll = shaped_noise(n, lambda f: band(f, 24, 160), 23)
    swell = (1 - np.exp(-t / 0.05)) * np.exp(-t / 1.1) * (0.75 + 0.25 * np.sin(2 * np.pi * 2.3 * t + 0.5) * np.exp(-t / 1.5))
    body = shaped_noise(n, lambda f: band(f, 120, 600), 24) * np.exp(-t / 0.5) * (1 - np.exp(-t / 0.03)) * 0.4
    out = out + roll * swell * 1.1 + body
    save("thunder", out * np.minimum(1.0, (secs - t) / 0.5), 0.85)


if __name__ == "__main__":
    thunder()
    gunship_ride()
    hyper_exit()
    gear_click()
    comlink_off()
    boots_land()
