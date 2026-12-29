"""The sounds of the card game in the mess (PlayerCards): cards, washers and a
knuckle on the table. All but the knock are cut from Kenney's Casino Audio
(CC0, https://opengameart.org/content/54-casino-sound-effects-cards-dice-chips).

    python3 tools/card_sfx.py FOLDER      FOLDER holds its .ogg files
"""
import os
import subprocess
import sys
import wave

import numpy as np

RATE = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio", "sfx")
FROM = sys.argv[1]
# name -> (the takes, the loudest sample): a spoon in a bowl is 0.076
CUTS = {
    "card_slide": (["card-slide-1", "card-slide-3", "card-slide-6", "card-slide-7"], 0.10),
    "card_place": (["card-place-1", "card-place-2", "card-place-4"], 0.12),
    "card_shuffle": (["card-shuffle"], 0.10),
    "card_fan": (["card-fan-1"], 0.085),
    "washer": (["chips-collide-1", "chips-collide-2", "chips-collide-3", "chips-collide-4"], 0.075),
}


def read(name):
    p = os.path.join(FROM, name + ".ogg")
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", p, "-ac", "1", "-ar", str(RATE), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32).copy()


def save(name, x, peak):
    loud = np.abs(x) > np.abs(x).max() * 0.004
    x = x[np.argmax(loud):len(x) - np.argmax(loud[::-1])]
    x = x / np.abs(x).max() * peak
    n = min(len(x) // 4, int(0.012 * RATE))
    x[-n:] *= np.linspace(1, 0, n)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes((x * 32767).astype("<i2").tobytes())


for name, (takes, peak) in CUTS.items():
    for i, take in enumerate(takes):
        save(name if len(takes) == 1 else "%s_%d" % (name, i + 1), read(take), peak)

# Knuckles on a steel table top with a man's weight on it: a thud, a little of the plate.
for i, pitch in enumerate((150, 138)):
    rng = np.random.default_rng(3 + i)
    t = np.arange(int(0.22 * RATE)) / RATE
    x = np.sin(2 * np.pi * (pitch - 300 * t) * t) * np.exp(-26 * t) + 0.35 * np.sin(2 * np.pi * 410 * t) * np.exp(-45 * t)
    x += 0.5 * np.convolve(rng.normal(size=len(t)), np.ones(12) / 12, "same") * np.exp(-160 * t)
    save("knuckles_%d" % (i + 1), x, 0.17)
