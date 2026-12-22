"""A small singing head: air through a throat, a mouth and a nose.

Used by tools/voices.py to make the clones' hums and grunts from nothing (no
recordings, no AI voice). It is a Python port of the voice model in Neil
Thapen's Pink Trombone (2017, https://dood.al/pinktrombone, MIT licence below),
with our own additions: gravel, a throat that can tighten, a lossy nose, the
chest under a hum, and a score of controls to sing from. The vocal folds make a
buzz, and the buzz bounces about in a tube of 44 rings whose widths are the
tongue, the lips and the soft palate. Lips shut and palate open is a hum; lips
open and a hard push is a grunt.

    sing(tracks, rate, seed) -> samples

tracks: one array per control below, all the same length, CTRL samples apart.

Pink Trombone's licence:
  Copyright 2017 Neil Thapen

  Permission is hereby granted, free of charge, to any person obtaining a copy
  of this software and associated documentation files (the "Software"), to deal
  in the Software without restriction, including without limitation the rights
  to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
  copies of the Software, and to permit persons to whom the Software is
  furnished to do so, subject to the following conditions:

  The above copyright notice and this permission notice shall be included in
  all copies or substantial portions of the Software.

  THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
  IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
  FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
  AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
  LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
  OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
  SOFTWARE.
"""
import numpy as np
from numba import njit

RATE = 44100
CTRL = 64            # samples between two control points

N = 44               # rings from the vocal folds to the lips
BLADE, TIP, LIP = 10, 32, 39
NOSE_N = 28
NOSE_AT = N - NOSE_N + 1

# The controls, in the order of the rows sing() takes.
NAMES = ["hz", "amp", "tense", "breath", "rough", "tongue", "height", "tip", "lips", "velum", "throat"]


def widths(tongue, height, tip, lips, throat):
    """The mouth's 44 ring widths (cm) for one set of controls."""
    d = np.empty(N)
    for i in range(N):
        d[i] = 0.6 if i < 6.5 else (1.1 if i < 12 else 1.5)
    for i in range(BLADE, LIP):
        t = 1.1 * np.pi * (tongue - i) / (TIP - BLADE)
        fixed = 2 + (height - 2) / 1.5
        curve = (1.5 - fixed + 1.7) * np.cos(t)
        if i == BLADE - 2 or i == LIP - 1:
            curve *= 0.8
        if i == BLADE or i == LIP - 2:
            curve *= 0.94
        d[i] = 1.5 - curve
    for i in range(7, 13):                # a tight or a loose throat
        d[i] *= throat
    # the tongue's tip up behind the teeth ("n"): a dip in the tube round ring 35
    for i in range(TIP, LIP):
        k = 0.5 + 0.5 * np.cos(np.pi * min(abs(i - 35.5) / 3.5, 1.0))
        d[i] = d[i] * (1 - k) + min(d[i], tip) * k
    for i in range(LIP, N):
        d[i] = min(d[i], lips) if lips < 1.5 else d[i]
    return np.maximum(d, 0.0)


@njit(cache=True)
def _nose():
    a = np.zeros(NOSE_N)
    for i in range(NOSE_N):
        d = 2.0 * i / NOSE_N
        w = 0.4 + 1.6 * d if d < 1 else 0.5 + 1.5 * (2 - d)
        a[i] = min(w, 1.9) ** 2
    return a


@njit(cache=True)
def _run(ctl, area, n, seed):
    np.random.seed(seed)
    out = np.zeros(n)
    R = np.zeros(N); L = np.zeros(N)
    jR = np.zeros(N + 1); jL = np.zeros(N + 1)
    nR = np.zeros(NOSE_N); nL = np.zeros(NOSE_N)
    njR = np.zeros(NOSE_N + 1); njL = np.zeros(NOSE_N + 1)
    nose = _nose()
    nrefl = np.zeros(NOSE_N)
    A = np.zeros(N)
    refl = np.zeros(N + 1)
    phase = 0.0            # where in one buzz of the folds we are, 0 to 1
    cyc = 0                # which buzz it is
    wob = 1.0              # this buzz's own length (jitter)
    loud = 1.0             # and its own strength (shimmer, gravel)
    Te = 0.6; Tp = 0.4; eps = 1.0; shift = 0.0; delta = 1.0; alpha = 1.0; E0 = 1.0; om = 1.0
    fresh = True
    lp = 0.0; lp2 = 0.0; chest = 0.0
    drift = 0.0
    for s in range(n):
        k = s / CTRL
        i0 = int(k)
        if i0 >= ctl.shape[1] - 1:
            i0 = ctl.shape[1] - 2
        f = k - i0
        hz = ctl[0, i0] * (1 - f) + ctl[0, i0 + 1] * f
        amp = ctl[1, i0] * (1 - f) + ctl[1, i0 + 1] * f
        ten = ctl[2, i0] * (1 - f) + ctl[2, i0 + 1] * f
        br = ctl[3, i0] * (1 - f) + ctl[3, i0 + 1] * f
        rough = ctl[4, i0] * (1 - f) + ctl[4, i0 + 1] * f
        vel = ctl[9, i0] * (1 - f) + ctl[9, i0 + 1] * f
        if s % 16 == 0:
            for i in range(N):
                a = area[i0, i] * (1 - f) + area[i0 + 1, i] * f
                A[i] = a * a
            nose[0] = vel * vel
            for i in range(1, N):
                refl[i] = 0.999 if A[i] < 1e-9 else (A[i - 1] - A[i]) / (A[i - 1] + A[i])
            for i in range(1, NOSE_N):
                nrefl[i] = (nose[i - 1] - nose[i]) / (nose[i - 1] + nose[i])
            tot = A[NOSE_AT] + A[NOSE_AT + 1] + nose[0]
            rl = (2 * A[NOSE_AT] - tot) / tot
            rr = (2 * A[NOSE_AT + 1] - tot) / tot
            rn = (2 * nose[0] - tot) / tot
        # --- the vocal folds
        phase += hz * wob / RATE
        if phase >= 1.0 or fresh:
            phase = phase - 1.0 if not fresh else 0.0
            fresh = False
            cyc += 1
            drift = 0.9 * drift + 0.1 * np.random.normal()
            wob = 1.0 + 0.004 * np.random.normal() + 0.012 * drift + 0.035 * rough * np.random.normal()
            loud = 1.0 + 0.04 * np.random.normal() + 0.22 * rough * np.random.normal()
            if cyc % 2 == 0:                       # gravel: every other buzz is weaker and late
                loud *= 1.0 - 0.55 * rough
                wob *= 1.0 + 0.05 * rough
            if loud < 0.05:
                loud = 0.05
            Rd = min(max(3.0 * (1 - ten), 0.5), 2.7)
            Ra = -0.01 + 0.048 * Rd
            Rk = 0.224 + 0.118 * Rd
            Rg = (Rk / 4) * (0.5 + 1.2 * Rk) / (0.11 * Rd - Ra * (0.5 + 1.2 * Rk))
            Tp = 1 / (2 * Rg)
            Te = Tp + Tp * Rk
            eps = 1 / Ra
            shift = np.exp(-eps * (1 - Te))
            delta = 1 - shift
            rhs = ((1 / eps) * (shift - 1) + (1 - Te) * shift) / delta
            up = (Te - Tp) / 2 - rhs
            om = np.pi / Tp
            sn = np.sin(om * Te)
            y = -np.pi * sn * up / (Tp * 2)
            alpha = np.log(y) / (Tp / 2 - Te)
            E0 = -1 / (sn * np.exp(alpha * Te))
        if phase > Te:
            g = (-np.exp(-eps * (phase - Te)) + shift) / delta
        else:
            g = E0 * np.exp(alpha * phase) * np.sin(om * phase)
        g *= amp * loud * max(ten, 0.02) ** 0.25
        # breath: noise that swells with every opening of the folds
        w = np.random.normal()
        lp += 0.28 * (w - lp)                      # takes the hiss off the top
        lp2 += 0.03 * (lp - lp2)
        nz = lp - lp2
        opening = 0.35 + 0.65 * max(0.0, np.sin(2 * np.pi * phase)) if amp > 0.02 else 1.0
        g += nz * br * opening * 1.7
        # --- two steps of the tube for every sample
        o = 0.0
        for _ in range(2):
            jR[0] = L[0] * 0.75 + g
            jL[N] = R[N - 1] * -0.85
            for i in range(1, N):
                ww = refl[i] * (R[i - 1] + L[i])
                jR[i] = R[i - 1] - ww
                jL[i] = L[i] + ww
            i = NOSE_AT
            jL[i] = rl * R[i - 1] + (1 + rl) * (nL[0] + L[i])
            jR[i] = rr * L[i] + (1 + rr) * (R[i - 1] + nL[0])
            njR[0] = rn * nL[0] + (1 + rn) * (L[i] + R[i - 1])
            for i in range(N):
                R[i] = jR[i] * 0.999
                L[i] = jL[i + 1] * 0.999
            njL[NOSE_N] = nR[NOSE_N - 1] * -0.85
            for i in range(1, NOSE_N):
                ww = nrefl[i] * (nR[i - 1] + nL[i])
                njR[i] = nR[i - 1] - ww
                njL[i] = nL[i] + ww
            for i in range(NOSE_N):
                nR[i] = njR[i] * 0.992             # the nose is soft: it damps more
                nL[i] = njL[i + 1] * 0.992
            o += R[N - 1] + nR[NOSE_N - 1] * 1.0
        # the chest hums along under it all (what you hear of a hum with the mouth shut)
        chest += 0.03 * ((R[8] + L[8]) - chest)
        out[s] = o * 0.5 + chest * 0.10
    return out


def sing(tracks, seed=1):
    """tracks: {name: array}; every control of NAMES, equally long."""
    c = np.array([np.asarray(tracks[k], dtype=np.float64) for k in NAMES])
    m = c.shape[1]
    area = np.array([widths(c[5, i], c[6, i], c[7, i], c[8, i], c[10, i]) for i in range(m)])
    # the lips' and the tip's last hair's breadth shuts at once, as skin does
    area[area < 0.04] = 0.0
    return _run(c, area, (m - 1) * CTRL, seed)
