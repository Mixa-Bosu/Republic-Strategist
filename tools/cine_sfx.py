#!/usr/bin/env python3
"""Sounds for the cutscenes (v0.46), synthesised from scratch with numpy.

    python3 tools/cine_sfx.py            writes into assets/audio/sfx/

gunship_ride   a loop: wind past an open troop bay over a gunship's engines
radio_open     a comm channel opening: a short rush of static that dies away to a hiss (v0.79.4)

    python3 tools/cine_sfx.py radio_open     writes that one only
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


def _burst(n, lo, hi, decay, seed):
    """A short knock of band-limited noise, dying away over `decay` seconds."""
    t = np.arange(n) / RATE
    return shaped_noise(n, lambda f: band(f, lo, hi), seed) * np.exp(-t / decay)


def radio_open():
    """What a story's [sfx radio_static] plays (Sfx.ONCE). The looping
    radio_static.wav is 3.6 s of flat, full-band hiss: fine as a faint bed
    under a transmission, but played once in a scene it stood well over the
    voices for all of that time (Casper: "The static when Hunker contacts
    bastion is too loud"). This is the same kind of hiss with the top taken
    off, as a comm channel has it: a quarter second of it, then down to a
    third and away inside two seconds, with the flutter and ticks of a set."""
    secs = 1.9
    n = int(RATE * secs)
    t = np.arange(n) / RATE
    hiss = shaped_noise(n, lambda f: band(f, 320, 6000, 0.8), 31)
    floor = 0.26
    env = np.where(t < 0.2, 1.0, floor + (1.0 - floor) * np.exp(-(t - 0.2) / 0.16))
    env = env * np.minimum(1.0, t / 0.012)
    env = env * np.where(t < 1.0, 1.0, 0.5 + 0.5 * np.cos(np.pi * np.clip((t - 1.0) / (secs - 1.0), 0.0, 1.0)))
    # The set's flutter: the level wanders a little, a dozen times a second.
    flutter = shaped_noise(n, lambda f: band(f, 3, 14, 0.5), 32)
    env = env * (1.0 + 0.22 * flutter)
    rng = np.random.default_rng(33)
    # A few drop-outs and ticks, as a weak signal has.
    for at in rng.uniform(0.25, 1.3, 4):
        k, w = int(at * RATE), int(rng.uniform(0.012, 0.035) * RATE)
        env[k:k + w] *= 0.3 + 0.7 * np.abs(np.linspace(-1.0, 1.0, len(env[k:k + w])))
    out = hiss * env
    for at in rng.uniform(0.05, 1.2, 7):
        k, w = int(at * RATE), int(rng.uniform(0.002, 0.005) * RATE)
        out[k:k + w] += shaped_noise(w, lambda f: band(f, 900, 4200), int(at * 1000)) * np.hanning(w) * 0.55 * (floor + (1.0 - floor) * np.exp(-at / 0.5))
    save("radio_open", out, 0.8)


ALL = [gunship_ride, radio_open]

if __name__ == "__main__":
    import sys
    for make in ALL:
        if len(sys.argv) < 2 or make.__name__ in sys.argv[1:]:
            make()
