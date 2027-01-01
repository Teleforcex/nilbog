"""Makes the parchment, panel and button pictures in textures/. python3 tools/paper.py"""

from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

OUT = Path(__file__).parent.parent / "textures"


def cloud(w, h, seed, power=1.6):
    white = np.random.default_rng(seed).normal(size=(h, w))
    fy, fx = np.fft.fftfreq(h)[:, None] * h, np.fft.fftfreq(w)[None, :] * w
    f = np.maximum(np.hypot(fx, fy), 1.0)
    out = np.fft.ifft2(np.fft.fft2(white) / f**power).real
    return (out - out.mean()) / out.std()


def edge(w, h):
    """Distance to the nearest edge, in pixels."""
    y, x = np.mgrid[0:h, 0:w]
    return np.minimum(np.minimum(x, w - 1 - x), np.minimum(y, h - 1 - y)).astype(float)


def save(name, colour, alpha):
    a = np.dstack([np.clip(colour, 0, 255), np.clip(alpha, 0, 1) * 255]).astype(np.uint8)
    Image.fromarray(a, "RGBA").save(OUT / name, optimize=True)


def parchment(w=900, h=500):
    torn = edge(w, h) - 9 - 4.0 * cloud(w, h, 1, 1.25)
    shade = 1 + 0.07 * cloud(w, h, 2) + 0.035 * cloud(w, h, 3, 0.7)
    burnt = np.clip(1 - torn / 62, 0, 1) ** 2.2
    base = np.array([206, 180, 132.0]) * shade[..., None]
    base = base * (1 - burnt[..., None]) + np.array([46, 24, 10.0]) * burnt[..., None]
    stain = np.clip(cloud(w, h, 4, 2.2) - 0.9, 0, 1)[..., None] * 0.35
    save("parchment.png", base * (1 - stain) + np.array([110, 74, 38.0]) * stain, torn / 1.5)


def frame(name, w, h, band, inside, metal, rivets):
    d = edge(w, h)
    grain = 1 + 0.16 * cloud(w, h, 5, 1.1) + 0.06 * cloud(w, h, 6, 0.3)
    c = np.array(inside, float) * grain[..., None]
    bevel = np.clip(1.5 - np.abs(d - band * 0.35) / (band * 0.3), 0.35, 1.5)
    y, x = np.mgrid[0:h, 0:w]
    light = np.where((x + y) < (w + h) / 2, 1.12, 0.8)
    m = np.array(metal, float) * (grain * bevel * light)[..., None]
    c = np.where((d < band)[..., None], m, c)
    c *= np.where((d >= band) & (d < band + 9), 0.35 + 0.65 * (d - band) / 9, 1.0)[..., None]
    if rivets:
        q = band * 1.15
        for px, py in ((q, q), (w - 1 - q, q), (q, h - 1 - q), (w - 1 - q, h - 1 - q)):
            r = np.hypot(x - px, y - py)
            lit = 1.5 - 0.7 * np.hypot(x - px + 3, y - py + 3) / 9
            c = np.where((r < 9)[..., None], np.array(metal, float) * 1.5 * lit[..., None], c)
            c = np.where(((r >= 9) & (r < 11))[..., None], c * 0.3, c)
    im = np.ones((h, w))
    save(name, c, im)
    if rivets:
        Image.open(OUT / name).filter(ImageFilter.SMOOTH).save(OUT / name, optimize=True)


if __name__ == "__main__":
    parchment()
    frame("panel.png", 480, 320, 13, (26, 19, 16), (104, 74, 42), True)
    frame("button.png", 160, 56, 4, (74, 42, 26), (120, 84, 46), False)
    print("made 3 pictures")
