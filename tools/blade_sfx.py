"""The vibrosword (CloseFx): the swing, the edge going into armour, and steel
on steel. All made here from noise and sines.

    python3 tools/blade_sfx.py      writes assets/audio/sfx/blade_*.wav
"""
import numpy as np

from job_sfx import RATE, band, save

rng = np.random.default_rng(98)


def t_of(seconds):
    return np.arange(int(seconds * RATE)) / RATE


def buzz(t, pitch):
    """The hum of the blade: a low note with a tremble too fast to count."""
    out = np.zeros_like(t)
    for k in range(1, 9):
        out += np.sin(2 * np.pi * pitch * k * t + k) / k ** 1.1
    return out * (0.75 + 0.25 * np.sin(2 * np.pi * 47 * t))


def swing():
    t = t_of(0.42)
    # Air: a hiss whose pitch climbs to the middle of the stroke and drops again.
    bell = np.exp(-((t - 0.17) / 0.075) ** 2)
    air = np.zeros_like(t)
    noise = rng.normal(size=len(t))
    for lo, hi, k in [(300, 900, 1 - bell), (900, 2600, bell), (2400, 5200, bell ** 3 * 0.6)]:
        air += band(noise, lo, hi) * k
    pitch = 96 + 46 * bell
    hum = buzz(np.cumsum(pitch) / RATE / 110.0, 110.0)
    save("blade_swing", (air / np.abs(air).max() + 0.32 * hum / np.abs(hum).max()) * bell ** 0.6, 0.55)


def ring(t, pitches, die):
    out = np.zeros_like(t)
    for i, f in enumerate(pitches):
        out += np.sin(2 * np.pi * f * t + i * 1.7) * np.exp(-t * die * (1 + i * 0.35)) / (1 + i * 0.4)
    return out


def hit():
    t = t_of(0.45)
    thud = np.sin(2 * np.pi * (150 - 90 * np.minimum(t * 6, 1)) * t) * np.exp(-t * 26)
    crack = band(rng.normal(size=len(t)), 900, 6000) * np.exp(-t * 55)
    # The edge shakes in what it went into for a moment.
    grind = buzz(t, 132) * np.exp(-((t - 0.07) / 0.07) ** 2)
    grind /= np.abs(grind).max()
    save("blade_hit", thud + 0.8 * crack / np.abs(crack).max() + 0.45 * grind, 0.75)


def clash():
    t = t_of(0.7)
    steel = ring(t, [1240, 1873, 2611, 3390, 4720], 9)
    snap = band(rng.normal(size=len(t)), 2000, 8000) * np.exp(-t * 80)
    chatter = buzz(t, 118) * np.exp(-t * 14) * (np.sin(2 * np.pi * 31 * t) > -0.2)
    save("blade_clash", steel / np.abs(steel).max() + 0.7 * snap / np.abs(snap).max() + 0.3 * chatter / np.abs(chatter).max(), 0.6)


if __name__ == "__main__":
    swing()
    hit()
    clash()
