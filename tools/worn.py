"""Paint that has been on metal for years: what tools/fuel_cart.py and
tools/hangar_mark.py share. Everything is a numpy array from 0 to 1."""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter


def noise(rng, h: int, w: int, coarse: float, slope: float = 2.0, stretch: float = 1.0) -> np.ndarray:
    """Cloudy noise with no grid in it, evenly spread from 0 to 1. `coarse`: pixels
    across its largest shapes, `stretch`: how much longer they are up and down."""
    fy, fx = np.fft.fftfreq(h)[:, None] * stretch, np.fft.rfftfreq(w)[None, :]
    f = np.hypot(fy, fx)
    amp = 1.0 / np.maximum(f, 1.0 / coarse) ** (slope / 2.0 + 0.5)
    amp[0, 0] = 0
    a = np.fft.irfft2(np.fft.rfft2(rng.standard_normal((h, w))) * amp, (h, w))
    order = np.argsort(a, axis=None)
    out = np.empty(h * w)
    out[order] = np.linspace(0, 1, h * w)
    return out.reshape(h, w)


def blur(a: np.ndarray, r: float) -> np.ndarray:
    return np.asarray(Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r)), float) / 255


def scratches(rng, h: int, w: int, n: int, long: float, lean: float = 0.25, spread: float = 0.5) -> np.ndarray:
    im = Image.new("L", (w * 2, h * 2))
    d = ImageDraw.Draw(im)
    for _ in range(n):
        x, y = rng.random() * w * 2, rng.random() * h * 2
        a, l = rng.normal(lean, spread), (rng.random() ** 2 * long + long * 0.08) * 2
        d.line([x, y, x + np.cos(a) * l, y + np.sin(a) * l], fill=int(rng.integers(70, 255)), width=int(rng.integers(1, 3)))
    return np.asarray(im.resize((w, h), Image.LANCZOS), float) / 255


def runs(rng, src: np.ndarray, n: int, long: float, wide: float = 1.6) -> np.ndarray:
    """Dirt washed down out of where `src` is (its lower edges most of all): thin
    lines that start there, wander a little and fade as they go."""
    h, w = src.shape
    low = np.clip(src - np.roll(src, -3, axis=0), 0, 1)      # (it hangs on the lower edge of a thing)
    low[-4:] = 0
    ys, xs = np.nonzero(low > 0.25)
    out = np.zeros((h, w))
    if len(ys) == 0:
        return out
    grid = np.arange(w)
    for k in rng.integers(0, len(ys), n):
        x, l = float(xs[k]), (0.25 + rng.random() ** 2) * long
        dark, r = rng.uniform(0.25, 1.0), wide * rng.uniform(0.6, 1.8)
        for i in range(int(l)):
            y = ys[k] + i
            if y >= h:
                break
            x += rng.normal(0, 0.12)
            a, b = max(0, int(x - r * 3)), min(w, int(x + r * 3) + 1)
            if b <= a:
                break
            out[y, a:b] = np.maximum(out[y, a:b], dark * (1 - i / l) ** 1.2 * min(1.0, i / 6 + 0.3) * np.exp(-((grid[a:b] - x) / r) ** 2))
    return out


def chipped(rng, edge: np.ndarray, amount: float, coarse: float = 60.0) -> np.ndarray:
    """Where paint has come off: small flakes, crowded where it was knocked and
    along its edges (`edge`: how near one is), hardly any in between."""
    h, w = edge.shape
    knocks = noise(rng, h, w, coarse * 3, 2.4)
    flakes = noise(rng, h, w, 14, 1.2)
    k = flakes + 0.42 * (knocks - 0.5) + 0.34 * edge
    return np.clip((k - (1.22 - amount)) / 0.035, 0, 1)
