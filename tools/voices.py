#!/usr/bin/env python3
"""The clones' voices: hums for talking and grunts for fighting (v0.56).

    pip install numpy scipy numba
    python3 tools/voices.py              all of them into assets/audio/voice/
    python3 tools/voices.py rook uro     only these voices

Everything is sung by tools/tract.py, a model of a throat, mouth and nose: no
recordings and no AI voice. All clones share one voice, so every voice here is
the same man with small changes (data/voices.json, "who"):

    hz      how deep he speaks (a low man is 90, a light one 140)
    size    how big his throat is: 1.05 is a barrel chest, 0.95 a slight lad
    tense   0.5 soft and round, 0.75 pressed and hard
    breath  how much air gets through
    gravel  0 clean, 0.5 a voice that has shouted for years
    robot   0 to 1: a machine's voice, for the droids and the ship's computer
    open    how far he opens his mouth: 0 hums it all, 1 mumbles with it open

pace, swing, soft and db in the same table are read by the game, not here
(scripts/voice.gd). Two kinds of file come out:

    hum_<who>.wav     his syllables, one after the other (HUMS below)
    grunt_<set>.wav   battle grunts, laughs and sighs (GRUNTS below), sung by
                      each man of "grunts" in the table; the game shifts them
                      to the pitch of whoever grunts

and assets/audio/voice/cuts.json says where each sound starts and ends.
"""
import json
import os
import sys
import wave

import numpy as np
from scipy import signal

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tract  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "assets", "audio", "voice")
TABLE = os.path.join(HERE, "..", "data", "voices.json")
RATE = 24000
GAP = 0.02           # silence between two sounds in a file

# Mouth shapes: (tongue, height), the numbers tract.widths() takes.
UH = (20.5, 2.65)    # the lazy middle vowel, "uh"
AH = (15.5, 2.55)    # "ah"
OH = (17.0, 2.25)    # "oh"
OO = (22.5, 2.15)    # "oo", for w
EH = (25.0, 2.55)    # "eh"

SHUT, HALF, WIDE = 0.0, 0.45, 1.5
NOSE, NO_NOSE = 0.4, 0.01


def curve(keys, t):
    """Smooth line through [(seconds, value), ...] at the times t."""
    keys = [(0.0, keys)] if np.isscalar(keys) else keys
    x = np.array([k[0] for k in keys], dtype=float)
    y = np.array([k[1] for k in keys], dtype=float)
    if len(x) == 1:
        return np.full_like(t, y[0])
    i = np.clip(np.searchsorted(x, t, side="right") - 1, 0, len(x) - 2)
    f = np.clip((t - x[i]) / np.maximum(x[i + 1] - x[i], 1e-6), 0, 1)
    f = f * f * (3 - 2 * f)
    return y[i] * (1 - f) + y[i + 1] * f


def sing(man, secs, seed, semis=0.0, amp=1.0, tense=0.0, breath=0.0, rough=0.0,
         mouth=UH, tip=WIDE, lips=WIDE, nose=NO_NOSE, throat=1.0, puff=0.3):
    """One sound by one man. Each control is a number or a list of
    (seconds, value); semis, tense, breath and rough are on top of his own.
    mouth is a shape or a list of (seconds, shape). puff scales the breath:
    in speech an h is a tenth as loud as the vowel after it."""
    size = man["size"]
    if "robot" in man:                  # a machine: one flat note, no breath, never hoarse
        semis, breath, rough = np.round(np.mean([k[1] for k in semis])) if isinstance(semis, list) else semis, 0.0, 0.0
    n = int(secs / size * tract.RATE / tract.CTRL) + 2
    t = np.arange(n) * tract.CTRL / tract.RATE * size
    shapes = mouth if isinstance(mouth, list) else [(0.0, mouth)]
    lip = curve(lips, t)
    # a man who mumbles with his mouth nearly shut never opens it all the way
    lip = np.where(lip > 0.05, lip * (0.35 + 0.65 * man.get("mouth", 1.0)), lip)
    x = tract.sing({
        "hz": man["hz"] * size * 2 ** (curve(semis, t) / 12.0),
        "amp": curve(amp, t),
        "tense": np.clip(man["tense"] + curve(tense, t), 0.15, 0.95),
        "breath": np.maximum(curve(breath, t) * puff + 0.03 * man["breath"] * curve(amp, t), 0.0),
        "rough": np.clip(man["gravel"] + curve(rough, t), 0.0, 1.0),
        "tongue": curve([(a, s[0]) for a, s in shapes], t),
        "height": curve([(a, s[1]) for a, s in shapes], t),
        "tip": curve(tip, t), "lips": lip, "velum": curve(nose, t), "throat": curve(throat, t),
    }, seed)
    # A bigger man is the same man slowed down (his pitch was raised to match).
    x = signal.resample(x, int(len(x) * size * RATE / tract.RATE))
    return x[:int(secs * RATE)]


# ------------------------------------------------------------------ the hums

def bump(secs, up=0.018, down=0.06, mid=0.85):
    """Loudness of one syllable: on quickly, a little sag, off softly."""
    return [(0, 0), (up, 1), (secs - down, mid), (secs - 0.004, 0)]


def hums(m):
    """name -> samples. The first eight are what a line is made of; "low" and
    "ask" end a sentence, "hey" and "huh" carry an exclamation mark."""
    w = 0.25 + 1.0 * m["open"]          # how far his lips part in a mumble
    s = m["seed"]
    d = {}
    # mostly nose
    d["mm"] = sing(m, .17, s + 1, [(0, -.6), (.05, .4), (.17, -.9)], bump(.17), lips=SHUT, nose=NOSE, mouth=OH)
    d["nn"] = sing(m, .15, s + 2, [(0, .3), (.15, -.5)], bump(.15), lips=.9, tip=SHUT, nose=NOSE, mouth=UH)
    d["hm"] = sing(m, .18, s + 3, [(0, .8), (.18, -.8)], [(0, 0), (.035, 0), (.06, 1), (.12, .85), (.176, 0)],
                   breath=[(0, 0), (.012, .5), (.04, .35), (.07, 0)], lips=SHUT, nose=NOSE, mouth=UH)
    # nose to mouth and back
    d["muh"] = sing(m, .18, s + 4, [(0, -.4), (.08, .5), (.18, -.5)], bump(.18), lips=[(0, 0), (.055, 0), (.085, w), (.13, w), (.18, .2 * w)],
                    nose=[(0, NOSE), (.06, NOSE), (.1, .12)], mouth=UH)
    d["nuh"] = sing(m, .17, s + 5, [(0, .2), (.08, .6), (.17, -.6)], bump(.17), lips=[(0, w * .8), (.17, w * .7)], tip=[(0, 0), (.05, 0), (.08, WIDE)],
                    nose=[(0, NOSE), (.05, NOSE), (.09, .1)], mouth=[(0, UH), (.1, AH)])
    d["mo"] = sing(m, .19, s + 6, [(0, 0), (.09, .4), (.19, -1.0)], bump(.19), lips=[(0, 0), (.05, 0), (.08, HALF * (.6 + .6 * m["open"])), (.15, .3), (.19, .12)],
                   nose=[(0, NOSE), (.05, NOSE), (.09, .08)], mouth=OH)
    # mouth
    d["buh"] = sing(m, .16, s + 7, [(0, -.6), (.06, .5), (.16, -.6)], [(0, 0), (.02, .5), (.04, .6), (.055, 1), (.11, .85), (.156, 0)],
                    lips=[(0, 0), (.036, 0), (.05, w), (.16, w * .6)], nose=[(0, NO_NOSE), (.1, .05), (.16, .2)], mouth=[(0, UH), (.1, AH)])
    d["wuh"] = sing(m, .18, s + 8, [(0, -.5), (.09, .5), (.18, -.4)], bump(.18, .025), lips=[(0, .16), (.04, .18), (.1, w), (.18, w * .5)],
                    nose=.06, mouth=[(0, OO), (.04, OO), (.11, UH), (.18, UH)])
    # how a sentence ends
    d["low"] = sing(m, .32, s + 9, [(0, .4), (.08, 0), (.32, -3.2)], [(0, 0), (.025, 1), (.14, .8), (.31, 0)], tense=[(0, 0), (.3, -.15)],
                    breath=[(0, 0), (.18, 0), (.28, .05), (.32, 0)], lips=[(0, w), (.07, w * .8), (.12, 0)], nose=[(0, .08), (.08, .2), (.12, NOSE)], mouth=UH)
    d["ask"] = sing(m, .30, s + 10, [(0, -.8), (.1, -.4), (.27, 4.2), (.3, 4.4)], [(0, 0), (.025, .9), (.2, 1), (.296, 0)],
                    lips=[(0, 0), (.05, 0), (.09, w * .8), (.16, w * .5), (.2, 0)], nose=[(0, NOSE), (.06, NOSE), (.1, .15), (.19, NOSE)], mouth=UH)
    d["hey"] = sing(m, .21, s + 11, [(0, 0), (.06, 2.2), (.21, -.8)], bump(.21, .014, .08, .9), tense=.1, rough=.05,
                    lips=[(0, 0), (.03, 0), (.055, .5 + w), (.15, .4 + w), (.21, .3 * w)], nose=[(0, NOSE), (.03, NOSE), (.07, .02)], mouth=AH)
    d["huh"] = sing(m, .20, s + 12, [(0, 2.4), (.2, -1.0)], [(0, 0), (.03, 0), (.045, 1), (.11, .8), (.19, 0)], tense=.12, rough=.08,
                    breath=[(0, 0), (.01, .8), (.03, .5), (.06, .03), (.2, 0)], lips=.45 + w, nose=.03, mouth=AH)
    return d


# ---------------------------------------------------------------- the grunts

def grunts(m):
    """name -> samples. The number on the end tells two of a kind apart."""
    s = m["seed"] + 100
    d = {}
    # "Yes, sir" without the words: he's picked, he's sent somewhere
    d["ready1"] = sing(m, .20, s + 1, [(0, -1), (.07, .8), (.2, -.6)], bump(.2, .02, .08), lips=SHUT, nose=NOSE, mouth=OH)
    d["ready2"] = np.concatenate([
        sing(m, .15, s + 2, [(0, -1.5), (.15, -1)], bump(.15), lips=SHUT, nose=NOSE, mouth=OH),
        sing(m, .20, s + 3, [(0, 2.4), (.07, 3), (.2, 1.2)], [(0, 0), (.025, 0), (.05, 1), (.12, .8), (.196, 0)],
             breath=[(0, 0), (.01, .4), (.04, .2), (.06, 0)], lips=SHUT, nose=NOSE, mouth=UH)])
    d["ready3"] = sing(m, .24, s + 4, [(0, -.5), (.08, 1.4), (.24, 2.6)], bump(.24, .02, .08), lips=[(0, 0), (.05, 0), (.09, .7), (.24, .4)],
                       nose=[(0, NOSE), (.06, NOSE), (.1, .1)], mouth=UH)
    d["go1"] = sing(m, .17, s + 5, [(0, 1.5), (.06, 3), (.17, 1)], [(0, 0), (.02, 0), (.03, 1), (.11, .9), (.135, 0)], tense=.12, rough=.1,
                    breath=[(0, 0), (.008, .9), (.022, .6), (.04, .04), (.13, 0)], lips=[(0, 1.0), (.1, .9), (.13, 0)], mouth=UH)
    d["go2"] = sing(m, .24, s + 6, [(0, 0), (.05, 1.5), (.24, -1.5)], [(0, 0), (.01, 1), (.1, .8), (.235, 0)], tense=.15, rough=.25,
                    lips=[(0, .8), (.1, .5), (.24, .3)], nose=.12, throat=.8, mouth=UH)
    # Effort: a throw, a vault, a shove, a swing
    d["heave1"] = sing(m, .46, s + 7, [(0, 0), (.16, 1.2), (.22, 5), (.46, 0)], [(0, 0), (.03, .6), (.17, .7), (.21, 1), (.32, .8), (.455, 0)],
                       tense=[(0, .22), (.17, .24), (.25, .15), (.46, 0)], rough=[(0, .45), (.17, .5), (.22, .2), (.46, .3)], breath=[(0, .02), (.18, .02), (.21, .25), (.3, .1), (.46, .1)],
                       tip=[(0, 0), (.16, 0), (.2, WIDE)], lips=[(0, .6), (.17, .6), (.22, 1.4), (.46, .8)], nose=[(0, .3), (.16, .3), (.2, NO_NOSE)], throat=.8, mouth=[(0, UH), (.17, UH), (.24, AH)])
    d["heave2"] = sing(m, .32, s + 8, [(0, 3), (.07, 6), (.32, .5)], [(0, 0), (.035, 0), (.05, 1), (.16, .85), (.315, 0)], tense=.18, rough=[(0, .2), (.32, .35)],
                       breath=[(0, 0), (.015, 1.4), (.04, .9), (.07, .1), (.2, .1), (.32, 0)], lips=1.4, throat=.85, mouth=AH)
    # Hit, and still standing
    d["hurt1"] = sing(m, .30, s + 9, [(0, 7), (.04, 9), (.3, 0)], [(0, 0), (.008, 1), (.12, .85), (.295, 0)], tense=[(0, .25), (.3, .02)], rough=[(0, .2), (.3, .5)],
                      breath=[(0, .05), (.15, .08), (.3, .05)], lips=[(0, 1.2), (.15, .9), (.3, .5)], nose=.05, throat=.85, mouth=[(0, AH), (.3, UH)])
    d["hurt2"] = sing(m, .24, s + 10, [(0, 2), (.05, 3.5), (.24, -2)], [(0, 0), (.006, 1), (.1, .8), (.235, 0)], tense=.2, rough=.35,
                      breath=[(0, .1), (.24, .1)], lips=[(0, .9), (.1, .6), (.2, 0)], nose=[(0, .02), (.12, .2), (.2, NOSE)], throat=.75, mouth=UH)
    d["hurt3"] = sing(m, .36, s + 11, [(0, 2), (.08, 4), (.36, 1)], [(0, 0), (.015, 1), (.25, .75), (.35, 0)], tense=.25, rough=.45,
                      tip=SHUT, lips=.7, nose=NOSE, throat=.7, mouth=UH)
    d["hurt4"] = sing(m, .26, s + 12, [(0, 1), (.05, 2), (.26, -3)], [(0, 0), (.01, 1), (.09, .7), (.2, .15), (.255, 0)], tense=[(0, .1), (.26, -.2)], rough=.15,
                      breath=[(0, .3), (.08, .7), (.2, .5), (.26, 0)], lips=[(0, .9), (.08, .5), (.26, .35)], nose=NO_NOSE, mouth=[(0, OH), (.26, OO)])
    # Down: he's bleeding, get to him
    d["down1"] = sing(m, .85, s + 13, [(0, 6), (.1, 12.5), (.35, 11), (.85, -1)], [(0, 0), (.02, 1), (.4, .95), (.7, .5), (.84, 0)], tense=[(0, .3), (.4, .25), (.85, -.1)],
                      rough=[(0, .25), (.3, .45), (.85, .6)], breath=[(0, .08), (.5, .12), (.85, .25)], lips=[(0, 1.3), (.5, 1.2), (.85, .5)], throat=.8, mouth=[(0, AH), (.5, AH), (.85, UH)])
    d["down2"] = sing(m, .70, s + 14, [(0, 8), (.08, 10), (.7, -2)], [(0, 0), (.01, 1), (.25, .8), (.5, .4), (.69, 0)], tense=[(0, .25), (.7, -.15)],
                      rough=[(0, .3), (.7, .7)], breath=[(0, .1), (.3, .15), (.7, .3)], lips=[(0, 1.2), (.35, .8), (.7, .4)], throat=.8, mouth=[(0, AH), (.7, UH)])
    # Lying there, weaker
    d["groan1"] = sing(m, .95, s + 15, [(0, -1), (.3, 1.4), (.95, -3.5)], [(0, 0), (.12, .7), (.5, .6), (.93, 0)], tense=[(0, .05), (.95, -.2)], rough=[(0, .3), (.95, .65)],
                       breath=[(0, .06), (.5, .1), (.85, .2), (.95, 0)], tip=[(0, 0), (.35, 0), (.45, 1.2)], lips=[(0, .5), (.4, .5), (.6, .7), (.95, .2)], nose=[(0, NOSE), (.4, .3), (.55, .1)], mouth=UH)
    d["groan2"] = sing(m, .75, s + 16, [(0, 0), (.2, 1.8), (.75, -2.5)], [(0, 0), (.08, .7), (.4, .5), (.74, 0)], tense=[(0, 0), (.75, -.2)], rough=[(0, .4), (.75, .6)],
                       breath=[(0, .05), (.75, .1)], lips=SHUT, nose=NOSE, mouth=OH)
    # Patched up: the air goes out of him
    d["relief1"] = sing(m, .62, s + 17, [(0, 1), (.62, -4)], [(0, 0), (.05, .9), (.2, .6), (.4, .15), (.6, 0)], tense=-.2,
                        breath=[(0, .2), (.12, .55), (.4, .4), (.62, 0)], lips=[(0, 1.2), (.3, .8), (.62, .5)], mouth=[(0, AH), (.62, UH)])
    # Won it: "hoo-AH", "hah!", "raah"
    d["cheer1"] = np.concatenate([
        sing(m, .20, s + 18, [(0, 2), (.2, 4)], [(0, 0), (.03, 0), (.05, .9), (.17, .8), (.2, .5)], tense=.12, rough=.15,
             breath=[(0, 0), (.012, .9), (.035, .6), (.06, .04), (.2, .02)], lips=[(0, .3), (.2, .35)], mouth=OO),
        sing(m, .42, s + 19, [(0, 6), (.06, 9), (.42, 4)], [(0, .5), (.03, 1), (.25, .9), (.415, 0)], tense=.25, rough=[(0, .2), (.42, .4)],
             breath=.08, lips=[(0, .4), (.05, 1.5), (.42, 1.2)], throat=.85, mouth=[(0, OO), (.05, AH)])])
    d["cheer2"] = sing(m, .26, s + 20, [(0, 6), (.05, 8), (.26, 3)], [(0, 0), (.03, 0), (.045, 1), (.16, .9), (.255, 0)], tense=.22, rough=.2,
                       breath=[(0, 0), (.012, 1.5), (.035, 1), (.06, .08), (.26, .05)], lips=1.45, throat=.85, mouth=AH)
    d["cheer3"] = sing(m, .60, s + 21, [(0, 6), (.15, 10), (.6, 7)], [(0, 0), (.02, .9), (.4, 1), (.59, 0)], tense=.3, rough=[(0, .5), (.6, .55)],
                       breath=.1, lips=[(0, .7), (.12, 1.4), (.6, 1.2)], throat=.7, mouth=[(0, UH), (.12, AH)])
    # Between lines of talk
    d["laugh1"] = _laugh(m, s + 22, [(4, 1.0), (3, .9), (1.4, .65), (0, .4)], 1.1, AH)
    d["laugh2"] = _laugh(m, s + 30, [(2, .9), (1, .8), (-.5, .55)], 0.0, OH)
    d["sigh1"] = sing(m, .75, s + 38, [(0, .5), (.75, -5)], [(0, 0), (.08, .75), (.3, .45), (.5, .08), (.74, 0)], tense=-.2,
                      breath=[(0, 0), (.1, .4), (.3, .5), (.6, .2), (.75, 0)], lips=[(0, .9), (.75, .4)], nose=.1, mouth=UH)
    d["hmph1"] = sing(m, .26, s + 39, [(0, .5), (.06, 1.5), (.26, -3)], [(0, 0), (.03, 0), (.05, 1), (.13, .7), (.24, 0)], tense=.1, rough=.25,
                      breath=[(0, 0), (.012, .7), (.04, .4), (.07, 0), (.14, .1), (.2, .4), (.26, 0)], lips=SHUT, nose=NOSE, mouth=UH)
    d["think1"] = sing(m, .55, s + 40, [(0, .4), (.2, -.6), (.42, -.2), (.55, -2)], [(0, 0), (.04, .8), (.35, .8), (.54, 0)], lips=SHUT, nose=NOSE, mouth=OH, rough=.05)
    return d


def _laugh(m, seed, beats, lips, mouth):
    out = []
    for i, (semi, amp) in enumerate(beats):
        out.append(sing(m, .145, seed + i, [(0, semi + 1), (.145, semi - 1)], [(0, 0), (.045, 0), (.06, amp), (.1, amp * .8), (.14, 0)],
                        breath=[(0, 0), (.02, .55 * amp), (.05, .3 * amp), (.08, .04), (.13, .1 * amp), (.145, 0)],
                        lips=lips, nose=NOSE if lips == 0 else .08, mouth=mouth))
    return np.concatenate(out)


# ------------------------------------------------------------- out to a file

def _shelf(hz, db):
    """A high shelf: everything well above hz comes up by db."""
    a = 10 ** (db / 40)
    w = 2 * np.pi * hz / RATE
    c, al = np.cos(w), np.sin(w) / 2 * np.sqrt(2)
    r = 2 * np.sqrt(a) * al
    b = [a * ((a + 1) + (a - 1) * c + r), -2 * a * ((a - 1) + (a + 1) * c), a * ((a + 1) + (a - 1) * c - r)]
    d = [(a + 1) - (a - 1) * c + r, 2 * ((a - 1) - (a + 1) * c), (a + 1) - (a - 1) * c - r]
    return np.array([[*(np.array(b) / d[0]), *(np.array(d) / d[0])]])


# A shut mouth keeps nearly all of its sound under 300 Hz, which a laptop's
# speakers can't play. So the hums are tilted up: less boom, more nose.
_HP = signal.butter(2, 130, "highpass", fs=RATE, output="sos")
_TILT = {"hum": _shelf(480, 13), "grunt": _shelf(600, 7)}
_EAR = signal.butter(2, [260, 4200], "bandpass", fs=RATE, output="sos")


def heard(x):
    """How loud it is to a laptop's little speakers (nothing under 260 Hz):
    the loudest 60 ms, so a short grunt and a long groan compare."""
    y = signal.sosfilt(_EAR, x)
    n = int(.06 * RATE)
    e = np.convolve(y * y, np.ones(n) / n, "same")
    return np.sqrt(e.max() + 1e-12)


def finish(x, level, tilt):
    """Rumble off, a touch of warmth, one loudness, no clicks at the ends."""
    x = signal.sosfilt(tilt, signal.sosfilt(_HP, x))
    x = x * (level / heard(x))
    x = np.tanh(x * 1.15) / 1.15
    n = int(.004 * RATE)
    x[:n] *= np.linspace(0, 1, n)
    x[-n:] *= np.linspace(1, 0, n)
    return np.clip(x, -.97, .97)


def robot(x, how):
    """Through a droid's speaker: chopped by a buzz, ringing in a metal box."""
    t = np.arange(len(x)) / RATE
    y = x * (1 - how + how * np.sign(np.sin(2 * np.pi * 62 * t)))
    d = int(.0031 * RATE)
    y[d:] += .55 * how * y[:-d]
    return y


def write(name, sounds, level, soft, how=0.0):
    """All of one man's sounds in one file. Returns {sound: [start, samples]}.
    how: 0 for a man, up to 1 for how much of a machine he is."""
    cuts, parts, at = {}, [], 0
    gap = np.zeros(int(GAP * RATE))
    for k, x in sounds.items():
        x = robot(np.asarray(x), how) if how else np.asarray(x)
        x = finish(x, level * soft.get(k, 1.0), _TILT[name.split("_")[0]])
        cuts[k] = [at, len(x)]
        parts += [x, gap]
        at += len(x) + len(gap)
    pcm = (np.concatenate(parts) * 32767).astype("<i2")
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(pcm.tobytes())
    return cuts


# Quieter by nature than the rest of their file (loudness, 1 = the same).
HUM_SOFT = {"low": .8, "hey": 1.2, "huh": 1.15}
GRUNT_SOFT = {"ready1": .5, "ready2": .5, "ready3": .55, "go1": .7, "go2": .65, "groan1": .55, "groan2": .5, "relief1": .5,
              "laugh1": .6, "laugh2": .5, "sigh1": .4, "hmph1": .55, "think1": .45, "down1": 1.1, "cheer1": 1.05, "cheer3": 1.05}


def main():
    table = json.load(open(TABLE))
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, "cuts.json")
    cuts = json.load(open(path)) if os.path.exists(path) else {}
    want = sys.argv[1:]
    for i, (who, m) in enumerate(table["who"].items()):
        m = {"size": 1.0, "tense": .6, "breath": .3, "gravel": .05, "open": .5, **m}
        m["seed"] = 1000 + 50 * i
        if want and who not in want:
            continue
        cuts["hum_" + who] = write("hum_" + who, hums(m), .20, HUM_SOFT, m.get("robot", 0.0))
    for i, (who, m) in enumerate(table["grunts"].items()):
        m = {"size": 1.0, "tense": .6, "breath": .3, "gravel": .05, "open": .7, **m}
        m["seed"] = 9000 + 200 * i
        if want and who not in want:
            continue
        cuts["grunt_" + who] = write("grunt_" + who, grunts(m), .24, GRUNT_SOFT)
    with open(path, "w") as f:
        f.write(json.dumps(cuts).replace("}, ", "},\n") + "\n")
    print("wrote", len(cuts), "files,", sum(c[1] for v in cuts.values() for c in v.values()) // RATE, "seconds")


if __name__ == "__main__":
    main()
