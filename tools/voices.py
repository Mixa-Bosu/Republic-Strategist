#!/usr/bin/env python3
"""The clones' voices: hums for talking and grunts for fighting (v0.56), and
the droids' (v0.58).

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
    buzz    how fast a droid's voice chops, in Hz (47 a B1's rattle, 31 a B2's growl)
    box     the metal box it rings in, in thousandths of a second (more is bigger)
    logic   1: a tactical droid. He doesn't hum, he says the syllables that are
            written there, each as long and as flat as the last (reckoner() below)
    under   for him: how much of a second voice there is, an octave below
    mask    1: he talks from behind a mask (you): every syllable comes on softly
            and runs into the next. The game muffles it (Voice.MASK)
    drawl   how long his syllables are, 1 for everybody else
    open    how far he opens his mouth: 0 hums it all, 1 mumbles with it open

pace, swing, soft and db in the same table are read by the game, not here
(scripts/voice.gd). Two kinds of file come out:

    hum_<who>.wav     his syllables, one after the other (HUMS below)
    grunt_<set>.wav   battle grunts, laughs and sighs (GRUNTS below), sung by
                      each man of "grunts" in the table; the game shifts them
                      to the pitch of whoever grunts. A set with "robot" is a
                      kind of droid and hums the phrases of DROIDS instead; the
                      gun turret has no voice and only chirps (turret() below)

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
    slow = man.get("drawl", 1.0)
    n = int(secs * slow / size * tract.RATE / tract.CTRL) + 2
    t = np.arange(n) * tract.CTRL / tract.RATE * size / slow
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
    return x[:int(secs * slow * RATE)]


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


# A tactical droid's syllables (v0.135; Casper, Dec 23: "make the tactical droids
# mumble sound a lot more logical and deeper"): what his tongue and lips do to
# start one, and which vowel is open after it. The game picks them by the
# letters of the word, so the same word always sounds the same.
ONSETS = "bdrg"          # lips shut (b p m f v), tongue up (d t n s l), lips round (r w), throat (g k h, or a vowel)
VOWELS = {"a": (AH, 1.3), "e": (EH, 1.0), "o": (OH, .55), "u": (UH, .9)}
BEAT, LAST = .165, .34   # seconds: one syllable, and the one that ends a sentence


def reckoner(m):
    """name -> samples: "ba" to "gu", and "a_" to "u_", the long last ones."""
    d = {}
    for i, v in enumerate(VOWELS):
        shape, open_ = VOWELS[v]
        for j, on in enumerate(ONSETS):
            keys = dict(lips=open_, nose=.04, mouth=shape)
            amp = [(0, 0), (.010, 1), (BEAT - .026, .94), (BEAT - .004, 0)]
            if on == "b":
                keys["lips"] = [(0, 0), (.030, 0), (.052, open_), (BEAT, open_ * .85)]
            elif on == "d":
                keys["tip"] = [(0, 0), (.030, 0), (.054, WIDE)]
            elif on == "r":
                keys["lips"] = [(0, .2), (.035, .22), (.080, open_), (BEAT, open_ * .85)]
                keys["mouth"] = [(0, OO), (.030, OO), (.085, shape)]
            else:
                amp = [(0, 0), (.018, 0), (.026, 1), (BEAT - .026, .94), (BEAT - .004, 0)]
            d[on + v] = sing(m, BEAT, m["seed"] + 10 * i + j, 0, amp, **keys)
        d[v + "_"] = sing(m, LAST, m["seed"] + 60 + i, 0, [(0, 0), (.010, 1), (LAST - .10, .9), (LAST - .004, 0)],
                          tip=[(0, 0), (.030, 0), (.054, WIDE)], lips=open_, nose=.04, mouth=shape)
    return {k: resonate(x, m) for k, x in d.items()}


def resonate(x, m):
    """His vocoder: a second voice an octave below, and a metal chest that
    rings on his own note, so he sounds big and clean where a B1 rattles."""
    how, under = m["robot"], m.get("under", .5)
    x = np.concatenate([x / (np.abs(x).max() + 1e-9), np.zeros(int(.045 * RATE))])
    t = np.arange(len(x)) / RATE
    f = m["hz"]
    # every other pulse of his voice weaker: that is what an octave below is
    y = x * (1 - under * (.5 - .5 * np.tanh(3 * np.sin(np.pi * f * t))))
    buzz = m.get("buzz", 0)
    if buzz:
        y = y * (1 - .28 * how * (.5 - .5 * np.tanh(4 * np.sin(2 * np.pi * buzz * t))))
    held = np.repeat(y[::3], 3)[:len(y)]
    y = y * (1 - .35 * how) + held * .35 * how
    for part, back in [(3.0, .42), (5.0, .34)]:                 # three and five times his note: what a small speaker can play
        n = int(round(RATE / (f * part)))
        a = np.zeros(n + 1)
        a[0], a[n] = 1, -back * how
        y = signal.lfilter([1], a, y)
    n = int(m.get("box", 7) / 1000 * RATE)                      # the chest itself
    y[n:] += .35 * how * y[:-n].copy()
    y = y / (np.abs(y).max() + 1e-9)
    end = int(.02 * RATE)
    y[-end:] *= np.linspace(1, 0, end)
    return np.tanh(y * 1.5)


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
    # Not much of a joke: to himself, his mouth shut, and slower than a laugh
    d["chuckle1"] = _laugh(m, s + 44, [(.5, .8), (0, 1.0), (-1.2, .7), (-2.4, .4)], 0.0, UH, .2)
    d["chuckle2"] = _laugh(m, s + 50, [(-.5, 1.0), (-1.5, .75), (-3, .45)], 0.0, OH, .215)
    return d


def _laugh(m, seed, beats, lips, mouth, each=.145):
    out = []
    k = each / .145
    for i, (semi, amp) in enumerate(beats):
        out.append(sing(m, each, seed + i, [(0, semi + 1), (each, semi - 1)], [(0, 0), (.045 * k, 0), (.06 * k, amp), (.1 * k, amp * .8), (.14 * k, 0)],
                        breath=[(0, 0), (.02 * k, .55 * amp), (.05 * k, .3 * amp), (.08 * k, .04), (.13 * k, .1 * amp), (each, 0)],
                        lips=lips, nose=NOSE if lips == 0 else .08, mouth=mouth))
    return np.concatenate(out)


# ---------------------------------------------------------------- the droids

# The droids' syllables. A droid doesn't glide from note to note as a man does:
# each syllable is one flat note, and the next one is another. Times are parts
# of the syllable (0 to 1).
DROID_SYLS = {
    "mm": dict(lips=SHUT, nose=NOSE, mouth=OH),
    "ro": dict(lips=[(0, .22), (.35, .4), (.7, .9), (1, .7)], nose=.05, mouth=[(0, OO), (.3, OO), (.75, OH)]),     # "ro-jer" is "roger"
    "jer": dict(tip=[(0, 0), (.2, 0), (.42, .7), (1, .55)], lips=.6, nose=.06, mouth=[(0, EH), (.4, EH), (1, UH)]),
    "ah": dict(lips=1.3, nose=.03, mouth=AH),
    "oh": dict(lips=[(0, .8), (1, .35)], nose=.05, mouth=[(0, UH), (1, OH)]),
    "uh": dict(lips=.9, nose=.08, mouth=UH),
    "eh": dict(lips=1.0, nose=.06, mouth=EH),
    "wah": dict(lips=[(0, .15), (.2, .2), (.5, 1.3), (1, 1.1)], nose=.03, mouth=[(0, OO), (.2, OO), (.55, AH)]),
    "buh": dict(lips=[(0, 0), (.22, 0), (.35, .9), (1, .7)], nose=.06, mouth=UH),
    "duh": dict(tip=[(0, 0), (.22, 0), (.38, WIDE)], lips=.8, nose=.06, mouth=UH),
    "nah": dict(tip=[(0, 0), (.3, 0), (.45, WIDE)], lips=1.0, nose=[(0, NOSE), (.3, NOSE), (.5, .06)], mouth=AH),
}

# What they hum: name -> [(syllable, note in semitones, seconds), ...]. A
# number on its own is a silence. After the list, "stop": the voice runs down
# like a tape being held (he's scrap); "skip": it sticks on its first beat.
# go: off he walks. order: an officer's bark. spot: he's seen you. ready: on
# watch. hurt, zap (a stun round), down. panic: the one beside him just fell
# over. cheer: he got one. chat: to nobody in particular.
DROIDS = {
    "b1": {
        "go1": [("ro", 3, .13), ("jer", 0, .12), .035, ("ro", 3, .13), ("jer", -1, .15)],                 # "roger, roger"
        "go2": [("ro", 2, .14), ("jer", -2, .17)],                                                       # "roger"
        "go3": [("mm", 0, .11), .02, ("mm", 4, .15)],                                                    # "mm-hm"
        "order1": [("ah", 2, .12), ("duh", 0, .10), ("ah", 5, .20)],                                     # "at-tack them!"
        "order2": [("buh", 3, .13), ("uh", 0, .10), ("duh", 0, .10), ("ah", 3, .18)],                    # "blast those clones"
        "order3": [("eh", 0, .10), .03, ("wah", 4, .14), ("nah", 0, .17)],                               # "you, forward"
        "spot1": [("duh", 0, .10), ("eh", 2, .10), ("ah", 7, .22)],                                      # "there they are!"
        "spot2": [("eh", 6, .16)],                                                                       # "hey!"
        "spot3": [("buh", 5, .15), ("uh", 1, .12)],                                                      # "blast 'em"
        "ready1": [("mm", -2, .13), .05, ("mm", -2, .15)],
        "ready2": [("oh", -3, .12), ("jer", 0, .10), ("nah", -3, .16)],                                  # "holding position"
        "hurt1": [("ah", 9, .19), "skip"],
        "hurt2": [("ah", 7, .10), ("oh", 2, .14)],                                                       # "ow-oh"
        "hurt3": [("eh", 4, .17), "skip"],
        "zap1": [("ah", 0, .15), ("eh", 8, .13), ("uh", -4, .22), "skip", "stop"],
        "down1": [("wah", 9, .20), ("ah", 7, .30), ("oh", 4, .28), "stop"],
        "down2": [("ro", 4, .15), ("jer", 1, .15), .02, ("ro", 3, .20), ("oh", 0, .26), "stop"],         # "roger, ro..."
        "down3": [("uh", 5, .12), ("oh", 1, .45), "stop"],
        "panic1": [("uh", 4, .13), .06, ("oh", 0, .24)],                                                 # "uh-oh"
        "panic2": [("wah", 7, .11), ("ah", 9, .10), ("ah", 7, .10), ("ah", 10, .16)],
        "panic3": [("nah", 5, .11), ("nah", 5, .11), ("nah", 3, .15)],                                   # "not me, not me"
        "cheer1": [("uh", 2, .09), .03, ("uh", 2, .09), .03, ("uh", 0, .12)],                            # "heh heh heh"
        "cheer2": [("eh", 0, .10), ("ah", 4, .11), ("ah", 7, .20)],                                      # "got him!"
        "chat1": [("duh", 0, .10), ("uh", 0, .09), ("nah", 3, .12), ("buh", 0, .10), ("oh", -2, .16)],
        "chat2": [("wah", 2, .12), ("duh", 0, .09), ("eh", 0, .09), ("jer", 5, .18)],
        "chat3": [("oh", 0, .13), .04, ("nah", -1, .11), ("jer", -1, .10), ("ro", 2, .11), ("uh", -3, .15)],
        "chat4": [("mm", 0, .12), ("eh", 3, .10), ("mm", 0, .16)],
    },
    # Super battle droids don't chat.
    "b2": {
        "go1": [("oh", 0, .26)],
        "go2": [("uh", 1, .15), .02, ("oh", -2, .24)],
        "order1": [("wah", 0, .20), ("ah", 3, .26)],
        "spot1": [("ah", 4, .30)],
        "spot2": [("uh", 0, .13), ("ah", 3, .25)],
        "ready1": [("mm", -2, .34)],
        "ready2": [("mm", 0, .16), .04, ("mm", -3, .22)],
        "hurt1": [("uh", 3, .20), "skip"],
        "hurt2": [("oh", 1, .26)],
        "zap1": [("uh", 0, .18), ("ah", 5, .18), ("oh", -4, .26), "skip", "stop"],
        "down1": [("ah", 4, .40), ("oh", 1, .60), "stop"],
        "down2": [("uh", 2, .25), ("oh", 0, .65), "stop"],
        "panic1": [("mm", -3, .30)],
        "cheer1": [("oh", 1, .14), .04, ("oh", 1, .14), .04, ("oh", -2, .20)],
    },
    # Tactical droids and generals of metal: every step as long as the last, and
    # an order ends lower than it began: this, therefore that.
    "tac": {
        "go1": [("nah", 0, .16), ("eh", 0, .16), ("oh", -5, .28)],
        "go2": [("duh", 0, .16), ("oh", -5, .28)],
        "order1": [("ah", 2, .16), ("duh", 0, .16), ("nah", 0, .16), ("oh", -5, .30)],
        "order2": [("eh", 2, .16), ("duh", 0, .16), .06, ("buh", 0, .16), ("nah", -5, .30)],
        "spot1": [("duh", 2, .16), ("ah", 2, .16), ("eh", 0, .24)],
        "spot2": [("duh", 0, .16), ("ah", 3, .26)],
        "ready1": [("duh", -2, .16), ("oh", -5, .26)],
        "hurt1": [("eh", 3, .20), "skip"],
        "hurt2": [("uh", 2, .16), ("oh", -2, .20)],
        "zap1": [("ah", 0, .16), ("eh", 5, .16), ("oh", -5, .24), "skip", "stop"],
        "down1": [("nah", 2, .20), ("eh", 0, .20), ("oh", -2, .60), "stop"],
        "panic1": [("nah", 0, .16), .06, ("nah", -2, .22)],                                              # "error. error."
        "cheer1": [("ah", 0, .16), ("duh", 0, .16), ("uh", -5, .26)],                                    # "as calculated"
        "chat1": [("eh", 0, .16), ("nah", 0, .16), ("duh", 2, .16), ("oh", -5, .26)],
    },
}
DROIDS["oom"] = DROIDS["b1"]        # the yellow officer: a B1 who has been promoted


def droid(kind, m):
    """name -> samples: every phrase of one kind of droid."""
    d = {}
    for i, (name, line) in enumerate(DROIDS[kind].items()):
        parts = []
        for j, beat in enumerate(line):
            if isinstance(beat, str):
                continue
            if not isinstance(beat, tuple):
                parts.append(np.zeros(int(beat * RATE)))
                continue
            syl, note, secs = beat
            keys = {k: [(a * secs, b) for a, b in v] if isinstance(v, list) else v for k, v in DROID_SYLS[syl].items()}
            parts.append(sing(m, secs, m["seed"] + 20 * i + j, note, [(0, 0), (.010, 1), (secs - .022, .9), (secs - .004, 0)], **keys))
        x = np.concatenate(parts)
        if "skip" in line:
            n = int(.045 * RATE)
            bit = x[int(.02 * RATE):int(.02 * RATE) + n] * np.minimum(1, np.minimum(np.arange(n), n - np.arange(n)) / 60)
            x = np.concatenate([bit, bit, bit, x])
        x = resonate(x, m) if m.get("logic") else machine(x, m)
        d[name] = run_down(x, m["seed"] + i) if "stop" in line else x
    return d


def machine(x, m):
    """A droid's vocoder: the voice chopped by a buzz, crushed to a few
    thousand samples a second and ringing in a metal box."""
    how, buzz, box = m["robot"], m.get("buzz", 47), m.get("box", 2.4)
    x = x / (np.abs(x).max() + 1e-9)
    t = np.arange(len(x)) / RATE
    chop = .5 + .5 * np.tanh(4 * np.sin(2 * np.pi * buzz * t))
    y = x * (1 - .5 * how * (1 - chop))                         # (deeper than this and the buzz is louder than his notes)
    held = np.repeat(y[::3], 3)[:len(y)]                       # 8000 samples a second, unsmoothed
    y = y * (1 - .5 * how) + held * .5 * how
    y = np.concatenate([y, np.zeros(int(.03 * RATE))])         # room for the ringing
    for ms, back in [(box, .42), (box * 1.71, .28)]:
        n = int(ms / 1000 * RATE)
        a = np.zeros(n + 1)
        a[0], a[n] = 1, -back * how
        y = signal.lfilter([1], a, y)
    y = y / (np.abs(y).max() + 1e-9)
    return np.tanh(y * 1.6)


def run_down(x, seed):
    """The power goes: slower and lower to a stop, with a few bad contacts."""
    n = int(len(x) * 1.35)
    pace = np.linspace(1, 0, n) ** .8 * .9 + .1
    at = np.cumsum(pace)
    at = at / at[-1] * (len(x) - 1)
    # the first third keeps its own speed: you hear who it is before he goes
    y = np.interp(at, np.arange(len(x)), x)
    rng = np.random.default_rng(seed)
    for _ in range(5):
        a = int(rng.uniform(.35, .95) * n)
        y[a:a + int(rng.uniform(.006, .02) * RATE)] *= .08
    return y * np.linspace(1, .35, n)


def turret():
    """The gun turret's chirps: tones and nothing else."""
    def tone(keys, secs, amp=1.0, wob=0.0):
        t = np.arange(int(secs * RATE)) / RATE
        f = 2 ** curve([(a * secs, np.log2(b)) for a, b in keys], t)
        ph = 2 * np.pi * np.cumsum(f * (1 + wob * np.sin(2 * np.pi * 23 * t))) / RATE
        x = np.tanh(2.2 * np.sin(ph) + .6 * np.sin(2.01 * ph))
        edge = np.minimum(1, np.minimum(t, secs - t) / .006)
        return x * edge * amp

    def gap(secs):
        return np.zeros(int(secs * RATE))
    d = {
        "go1": [tone([(0, 520), (1, 780)], .09), gap(.03), tone([(0, 780), (1, 780)], .08)],
        "ready1": [tone([(0, 640), (1, 640)], .06), gap(.05), tone([(0, 640), (1, 640)], .06)],
        "ready2": [tone([(0, 480), (1, 720)], .16)],
        "spot1": [tone([(0, 940), (1, 940)], .05), gap(.03), tone([(0, 940), (1, 940)], .05), gap(.03), tone([(0, 1250), (1, 1250)], .11)],
        "spot2": [tone([(0, 700), (1, 1300)], .14), gap(.02), tone([(0, 1300), (1, 1300)], .06)],
        "hurt1": [tone([(0, 1400), (.4, 500), (1, 900)], .16, wob=.12)],
        "hurt2": [tone([(0, 900), (1, 420)], .12, wob=.2), gap(.02), tone([(0, 900), (1, 600)], .07, wob=.2)],
        "zap1": [tone([(0, 1500), (.5, 300), (1, 200)], .4, wob=.35)],
        "down1": [tone([(0, 820), (.3, 600), (1, 70)], .95, wob=.05)],
        "cheer1": [tone([(0, 600), (1, 600)], .05), gap(.03), tone([(0, 900), (1, 900)], .08)],
    }
    return {k: np.concatenate(v) * .6 for k, v in d.items()}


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
_HP_DEEP = signal.butter(2, 185, "highpass", fs=RATE, output="sos")     # (his own note is 72 Hz: nobody's laptop plays that, the ear puts it back)
_TILT = {"hum": _shelf(480, 13), "grunt": _shelf(600, 7), "droid": _shelf(800, 9), "deep": _shelf(850, 13)}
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
    x = signal.sosfilt(_TILT[tilt], signal.sosfilt(_HP_DEEP if tilt == "deep" else _HP, x))
    x = x * (level / heard(x))
    x = np.tanh(x * 1.15) / 1.15
    n = int(.004 * RATE)
    x[:n] *= np.linspace(0, 1, n)
    x[-n:] *= np.linspace(1, 0, n)
    return np.clip(x, -.97, .97)


def gently(x, on=.05, off=.08):
    """Cloth before his mouth: nothing starts or stops with an edge."""
    a, b = int(on * RATE), int(off * RATE)
    x = np.array(x)
    x[:a] *= np.sin(np.linspace(0, np.pi / 2, a)) ** 2
    x[-b:] *= np.cos(np.linspace(0, np.pi / 2, b)) ** 2
    return x


def robot(x, how):
    """The ship's computer: a voice through a small speaker, only a little chopped."""
    t = np.arange(len(x)) / RATE
    y = x * (1 - how + how * np.sign(np.sin(2 * np.pi * 62 * t)))
    d = int(.0031 * RATE)
    y[d:] += .55 * how * y[:-d]
    return y


def write(name, sounds, level, soft, tilt=""):
    """All of one man's sounds in one file. Returns {sound: [start, samples]}."""
    cuts, parts, at = {}, [], 0
    gap = np.zeros(int(GAP * RATE))
    for k, x in sounds.items():
        x = finish(np.asarray(x), level * soft.get(k, 1.0), tilt or name.split("_")[0])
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
              "laugh1": .6, "laugh2": .5, "chuckle1": .45, "chuckle2": .42, "sigh1": .4, "hmph1": .55, "think1": .45, "down1": 1.1, "cheer1": 1.05, "cheer3": 1.05}

DROID_SOFT = {"go3": .75, "ready1": .7, "ready2": .75, "chat1": .6, "chat2": .6, "chat3": .6, "chat4": .55, "cheer1": .8,
              "spot1": 1.1, "spot2": 1.1, "down1": 1.1}


def main():
    table = json.load(open(TABLE))
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, "cuts.json")
    cuts = json.load(open(path)) if os.path.exists(path) else {}
    want = sys.argv[1:]
    for i, (who, m) in enumerate(table["who"].items()):
        m = {"size": 1.0, "tense": .6, "breath": .3, "gravel": .05, "open": .5, **m}
        m["seed"] = 1000 + 50 * i
        if (want and who not in want) or who == "turret":        # (it only chirps)
            continue
        said = reckoner(m) if m.get("logic") else hums(m)
        if m.get("mask"):
            said = {k: gently(x) for k, x in said.items()}
        if "robot" in m and not m.get("logic"):
            said = {k: machine(x, m) if "buzz" in m else robot(x, m["robot"]) for k, x in said.items()}
        cuts["hum_" + who] = write("hum_" + who, said, .20, HUM_SOFT, "deep" if m.get("logic") else "")
    for i, (who, m) in enumerate(table["grunts"].items()):
        m = {"size": 1.0, "tense": .6, "breath": .3, "gravel": .05, "open": .7, **m}
        m["seed"] = 9000 + 200 * i
        if want and who not in want:
            continue
        if who == "turret":
            cuts["grunt_turret"] = write("grunt_turret", turret(), .09, {})
        elif "robot" in m:
            cuts["grunt_" + who] = write("grunt_" + who, droid(who, m), .15, DROID_SOFT, "deep" if m.get("logic") else "droid")
        else:
            cuts["grunt_" + who] = write("grunt_" + who, grunts(m), .24, GRUNT_SOFT)
    with open(path, "w") as f:
        f.write(json.dumps(cuts).replace("}, ", "},\n") + "\n")
    print("wrote", len(cuts), "files,", sum(c[1] for v in cuts.values() for c in v.values()) // RATE, "seconds")


if __name__ == "__main__":
    main()
