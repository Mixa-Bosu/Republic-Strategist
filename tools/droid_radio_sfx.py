"""A droid's long-range radio (DroidRadio): the call cut off, and the answer
(its call going out is a recording since v0.134). Short bursts of data tones through a small speaker, all
made here. (No wailing, up and down or two-tone: Casper wants no sirens.)

    python3 tools/droid_radio_sfx.py      writes assets/audio/sfx/droid_radio_*.wav
"""
import numpy as np

from job_sfx import RATE, band, save

rng = np.random.default_rng(501)


def t_of(seconds):
    return np.arange(int(seconds * RATE)) / RATE


def bursts(seconds, words, notes, gap=0.013):
    """Words of quick tones, each a few hundredths of a second long."""
    out = np.zeros(int(seconds * RATE))
    for start, length in words:
        at = start
        while at < start + length:
            n = rng.choice([0.026, 0.038, 0.055])
            t = t_of(n)
            f = rng.choice(notes)
            env = np.minimum(1, np.minimum(t / 0.003, (n - t) / 0.004))
            tone = np.sin(2 * np.pi * f * t) + 0.35 * np.sign(np.sin(2 * np.pi * f * 0.5 * t))
            i = int(at * RATE)
            seg = out[i:i + len(t)]
            seg += (tone * env)[:len(seg)]
            at += n + gap
    return out


def speaker(x, hiss, seconds):
    """Through a cheap speaker, with the carrier's hiss under it."""
    noise = band(rng.normal(size=len(x)), 700, 3600)
    noise /= np.abs(noise).max()
    y = band(np.tanh(x * 1.6), 420, 3800)
    y /= max(np.abs(y).max(), 1e-6)
    t = t_of(seconds)[:len(x)]
    env = np.minimum(1, np.minimum(t / 0.02, np.maximum(0, seconds - t) / 0.05))
    return (y + noise * hiss) * env


def click(n, at=0.0):
    out = np.zeros(n)
    t = t_of(0.03)
    c = band(rng.normal(size=len(t)), 1200, 6000) * np.exp(-t * 180)
    i = int(at * RATE)
    out[i:i + len(t)] = c / np.abs(c).max()
    return out


NOTES = [620, 740, 880, 1050, 1245, 1480, 1760]


def call():
    s = 2.0
    x = bursts(s, [(0.12, 0.36), (0.58, 0.24), (0.92, 0.5), (1.55, 0.22)], NOTES)
    y = speaker(x, 0.09, s)
    # (not written any more; worked out so that the other two come out the same)
    return y + 0.5 * click(len(y), 0.02)


def cut():
    s = 0.95
    x = bursts(s, [(0.0, 0.22)], NOTES)
    y = speaker(x, 0.0, s)
    t = t_of(s)[:len(y)]
    # The carrier goes: static, broken up, then nothing.
    noise = band(rng.normal(size=len(y)), 500, 5200)
    noise /= np.abs(noise).max()
    chop = (np.sin(2 * np.pi * 17 * t) + 0.6 * np.sin(2 * np.pi * 41 * t) > -0.15)
    fall = np.where(t > 0.2, np.exp(-(t - 0.2) * 5.5), 0)
    save("droid_radio_cut", y * (t < 0.24) + 0.9 * noise * chop * fall + 0.7 * click(len(y), 0.21), 0.55)


def answer():
    s = 0.9
    x = bursts(s, [(0.08, 0.16), (0.36, 0.3)], [930, 1110, 1390], 0.02)
    y = speaker(x, 0.12, s)
    save("droid_radio_answer", y + 0.6 * click(len(y), 0.02) + 0.6 * click(len(y), 0.8), 0.5)


call()
cut()
answer()
