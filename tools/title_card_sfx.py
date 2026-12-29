"""The sounds of the title cards (ChapterCard): an old holotable switched on in
a dark room. The holotable's own sounds in the game, holo_on.wav and
holo_off.wav, at half their speed or less, with a relay, a low hum and an echo
that are made here.

    python3 tools/title_card_sfx.py [FOLDER]      (needs numpy and ffmpeg)

chapter_card: a try that fails, then it catches; the hum stands for as long as
the card can. quote_card: the same, softer, and the name coming on under the
line. chapter_off: the light goes. ON and NAME are the gaps between the TRY, ON
and NAME of ChapterCard.
"""
import os
import subprocess
import sys
import wave

import numpy as np

RATE = 44100
SFX = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio", "sfx")
OUT = sys.argv[1] if len(sys.argv) > 1 else SFX
ON = 0.60            # seconds from the failed try to the light that stays
NAME = 1.30          # ... and from there to the name under a line
FLICKER = (0.6, 0.12, 0.8, 0.35, 1.0)     # TitleHolo.flicker, a tenth of a second each
HUM = 100.0          # Hz, a transformer's
LONG = 6.2


def read(name, speed=1.0):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", os.path.join(SFX, name), "-ac", "1", "-ar", str(RATE), "-f", "f32le", "-"],
                         capture_output=True, check=True).stdout
    x = np.frombuffer(raw, np.float32).astype(float)
    return np.interp(np.arange(0, len(x) - 1, speed), np.arange(len(x)), x)


def band(x, low, high):
    """Only what lies between two frequencies, with soft shoulders."""
    f = np.fft.rfftfreq(len(x), 1 / RATE)
    g = 1 / (1 + (f / high) ** 4)
    if low > 0:
        g = g * (1 - 1 / (1 + (f / low) ** 4))
    return np.fft.irfft(np.fft.rfft(x) * g, len(x))


def put(on, x, at, gain=1.0):
    i = int(at * RATE)
    n = min(len(x), len(on) - i)
    on[i:i + n] += x[:n] * gain


def curve(points, n):
    """A level over time: [(second, level), ...]"""
    t = np.arange(n) / RATE
    return np.interp(t, [p[0] for p in points], [p[1] for p in points])


def flicker(n, at):
    """What the light does as it catches, a little rounded."""
    t = np.arange(n) / RATE - at
    x = np.where(t < 0, 0.0, 1.0)
    for i, v in enumerate(FLICKER):
        x[(t >= i * 0.1) & (t < (i + 1) * 0.1)] = v
    w = int(0.018 * RATE)
    return np.convolve(x, np.ones(w) / w, "same")


def hum(n, rng, glide=None):
    """An old transformer: the mains and what rides on it, never quite steady."""
    t = np.arange(n) / RATE
    wow = 1 + 0.004 * np.sin(2 * np.pi * 0.7 * t) + 0.002 * np.sin(2 * np.pi * 3.1 * t)
    ph = 2 * np.pi * np.cumsum(HUM * wow * (glide if glide is not None else 1.0)) / RATE
    x = np.zeros(n)
    for k, a in ((1, 0.55), (2, 1.0), (3, 0.62), (4, 0.30), (5, 0.22), (7, 0.08)):
        x += a * np.sin(k * ph + rng.uniform(0, 6.28)) * (1 + 0.12 * np.sin(2 * np.pi * rng.uniform(0.3, 1.4) * t + k))
    # A second winding, a hair under a semitone away: that is what makes it uneasy.
    x += 0.34 * np.sin(2 * 1.057 * ph) + 0.18 * np.sin(3 * 1.057 * ph)
    return x / 2.2


def relay(rng):
    """A heavy switch: a thud in a steel case."""
    t = np.arange(int(0.3 * RATE)) / RATE
    x = np.sin(2 * np.pi * (190 - 160 * t) * t) * np.exp(-24 * t)
    for f, a, d in ((410, 0.30, 38), (655, 0.20, 50), (1130, 0.10, 70)):
        x += a * np.sin(2 * np.pi * f * t) * np.exp(-d * t)
    return x + 0.5 * band(rng.normal(size=len(t)), 200, 1800) * np.exp(-120 * t)


def thump(rng):
    """The air as the light comes up: no hit, more of a breath out."""
    t = np.arange(int(1.4 * RATE)) / RATE
    x = np.sin(2 * np.pi * np.cumsum(70 + 95 * np.exp(-7 * t)) / RATE) * np.exp(-3.4 * t) * np.minimum(1, t / 0.02)
    return x + 0.9 * band(rng.normal(size=len(t)), 60, 420) * np.exp(-5.0 * t) * np.minimum(1, t / 0.03)


def echo(x, rng, secs, high, wet):
    """A big dark room round it, left and right not the same. wet is measured
    where the room answers (90 Hz to high), not over everything one can hear."""
    t = np.arange(int(secs * RATE)) / RATE
    out = []
    for _ in range(2):
        room = band(rng.normal(size=len(t)), 90, high) * np.exp(-6.9 * t / secs) * np.minimum(1, t / 0.012)
        power = np.abs(np.fft.rfft(room)) ** 2
        f = np.fft.rfftfreq(len(room), 1 / RATE)
        room /= np.sqrt(power[(f > 90) & (f < high)].mean())
        n = len(x) + len(room)
        y = np.fft.irfft(np.fft.rfft(x, n) * np.fft.rfft(room, n), n)[:len(x)]
        out.append(x + wet * y)
    return np.stack(out, 1)


def save(name, x, peak):
    x = x / np.abs(x).max() * peak
    n = int(0.02 * RATE)
    x[-n:] *= np.linspace(1, 0, n)[:, None]
    tmp = os.path.join(OUT, name + ".tmp.wav")
    with wave.open(tmp, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes((x * 32767).astype("<i2").tobytes())
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", tmp, "-c:a", "libvorbis", "-q:a", "5", "-map_metadata", "-1", "-fflags", "+bitexact",
                    "-flags:a", "+bitexact", os.path.join(OUT, name + ".ogg")], check=True)
    os.remove(tmp)


def card(soft):
    rng = np.random.default_rng(11 if soft else 7)
    n = int(LONG * RATE)
    x = np.zeros(n)
    table = read("holo_on.wav", 0.44)                    # the holotable coming on, more than an octave down
    crackle = read("holo_on.wav", 0.62)[:int(0.36 * RATE)]
    crackle *= curve([(0, 1), (0.16, 1), (0.34, 0)], len(crackle))
    # The try that fails: the relay, a crackle, a hum that falls over.
    put(x, relay(rng), 0.0, 0.30 if soft else 0.42)
    put(x, band(crackle, 120, 1700), 0.02, 1.3 if soft else 1.7)
    m = int(0.5 * RATE)
    put(x, hum(m, rng, curve([(0, 1), (0.16, 1), (0.45, 0.6)], m)) * curve([(0, 0), (0.03, 1), (0.14, 0.7), (0.40, 0)], m), 0.03, 0.16)
    # It catches.
    put(x, relay(rng), ON - 0.03, 0.34 if soft else 0.50)
    put(x, band(table, 90, 1300) * curve([(0, 1), (1.0, 1.0), (1.5, 0.5)], len(table)), ON, 2.4 if soft else 3.4)
    if not soft:
        put(x, thump(rng), ON, 0.55)
    # The hum stutters with the light, swells, and stays.
    level = curve([(0, 0), (ON, 0), (ON + 0.05, 0.7), (ON + 0.55, 1.0), (ON + 1.8, 0.6), (LONG, 0.5)], n) * flicker(n, ON)
    x += hum(n, rng) * level * (0.17 if soft else 0.20)
    if soft:
        put(x, band(crackle, 150, 2000), ON + NAME, 0.8)
        put(x, relay(rng), ON + NAME, 0.12)
    return echo(x, rng, 2.2, 1300, 0.30 if soft else 0.42)


def off():
    rng = np.random.default_rng(5)
    n = int(1.5 * RATE)
    x = np.zeros(n)
    put(x, band(read("holo_off.wav", 0.5), 90, 1800), 0.0, 1.0)
    m = int(0.8 * RATE)
    put(x, hum(m, rng, curve([(0, 1), (0.7, 0.35)], m)) * curve([(0, 0), (0.008, 0.8), (0.1, 1), (0.6, 0)], m), 0.0, 0.26)
    put(x, relay(rng), 0.05, 0.22)
    return echo(x, rng, 1.6, 1100, 0.40)


save("chapter_card", card(False), 0.50)
save("quote_card", card(True), 0.22)
save("chapter_off", off(), 0.24)
