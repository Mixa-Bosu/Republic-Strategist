"""The cleaning droid's wheels on the deck (CleanDroid): rubber humming on steel
plates, and a little play in the axles. Goes round without a seam.

    python3 tools/droid_roll_sfx.py        writes assets/audio/sfx/droid_roll.wav
"""
import numpy as np

from job_sfx import RATE, band, looped, save

rng = np.random.default_rng(6)
SECS = 7.0
TURN = 0.42          # seconds a wheel takes to go round
LOUD = 0.0125        # of full scale, on the whole: under the corridor's own hum


def rattle(n):
    """Loose bearings: dull little knocks, none like the one before."""
    x = np.zeros(n)
    at = 0.0
    while True:
        at += rng.gamma(3.0, 0.024)
        i = int(at * RATE)
        if i + 900 > n:
            return x
        t = np.arange(900) / RATE
        knock = band(rng.standard_normal(900), 420, 1500) * np.exp(-t * rng.uniform(140, 320))
        x[i:i + 900] += knock * rng.uniform(0.15, 1.0) ** 2


def roll():
    fade = 1.0
    n = int((SECS + fade) * RATE)
    t = np.arange(n) / RATE
    noise = rng.standard_normal(n)
    hum = band(noise, 95, 230)
    floor = band(rng.standard_normal(n), 200, 620)
    # (four wheels, none of them quite round)
    lope = sum(np.sin(2 * np.pi * t / (TURN * k) + p) for k, p in [(1.0, 0.0), (1.013, 1.9), (0.985, 4.1), (1.02, 2.6)]) / 4
    slow = band(rng.standard_normal(n), 0.4, 2.2)
    slow /= np.abs(slow).max()
    x = hum / hum.std() * (1.0 + 0.22 * lope + 0.15 * slow)
    x += 0.36 * floor / floor.std() * (1.0 + 0.3 * lope)
    r = rattle(n)
    x += 0.9 * np.tanh(r / np.abs(r).max() * 4.0) * (1.0 + 0.35 * lope)
    x = looped(x, fade)
    save("droid_roll", x, LOUD * np.abs(x).max() / x.std())


if __name__ == "__main__":
    roll()
