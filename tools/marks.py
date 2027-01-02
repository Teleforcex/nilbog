"""Draws what lies flat on the floor: rings of runes for magic traps, and splashes of blood. All made here, by code.

python3 tools/marks.py        writes textures/floor/*.png
"""

import math
import random
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parent.parent / "textures" / "floor"
BIG, SMALL = 1024, 256

# Signs of his own: strokes in a box from -1 to 1. A pan, an egg, a bone, a tooth, a hook, trousers, an eye, a goose foot.
SIGNS = [
    [[(-0.9, 0), (-0.1, 0)], "o0.4,0,0.5"],
    ["o0,0.1,0.55", [(0, -0.9), (0, -0.45)], [(-0.3, -0.75), (0.3, -0.75)]],
    [[(-0.6, -0.6), (0.6, 0.6)], [(-0.9, -0.4), (-0.4, -0.9)], [(0.9, 0.4), (0.4, 0.9)]],
    [[(-0.7, -0.8), (0.7, -0.8), (0, 0.9), (-0.7, -0.8)], [(-0.3, -0.3), (0.3, -0.3)]],
    [[(0.5, -0.9), (0.5, 0.3), (0.2, 0.8), (-0.4, 0.7), (-0.6, 0.2)], [(0.1, -0.9), (0.9, -0.9)]],
    [[(-0.6, 0.9), (-0.7, -0.8), (0.7, -0.8), (0.6, 0.9)], [(0, -0.2), (0, 0.9)]],
    [[(-0.95, 0), (0, -0.6), (0.95, 0), (0, 0.6), (-0.95, 0)], "o0,0,0.2"],
    [[(0, 0.9), (0, -0.9)], [(0, 0.1), (-0.75, -0.7)], [(0, 0.1), (0.75, -0.7)]],
]


def ring(many):
    """Two circles with signs between them, soft where they glow. White on nothing."""
    im = Image.new("L", (BIG, BIG))
    d = ImageDraw.Draw(im)
    c = BIG / 2
    rng = random.Random(many)
    for r, w in ((0.94, 9), (0.66, 6)):  # drawn by hand, and not in one go
        for k in range(3 * many):
            a = k * 120 / many + rng.uniform(-3, 3)
            d.arc([c - c * r, c - c * r, c + c * r, c + c * r], a, a + 120 / many * rng.uniform(0.62, 0.93), fill=rng.randint(150, 255), width=w)
    for k in range(many):
        a = k * math.tau / many
        size = c * 0.105
        x, y = c + math.cos(a) * c * 0.8, c + math.sin(a) * c * 0.8
        t = a + math.pi / 2

        def at(p, x=x, y=y, t=t, size=size):
            return (x + (p[0] * math.cos(t) - p[1] * math.sin(t)) * size, y + (p[0] * math.sin(t) + p[1] * math.cos(t)) * size)

        for s in SIGNS[k % len(SIGNS)]:
            if isinstance(s, str):
                u, v, r = (float(n) for n in s[1:].split(","))
                mx, my = at((u, v))
                d.ellipse([mx - r * size, my - r * size, mx + r * size, my + r * size], outline=255, width=15)
            else:
                d.line([at(p) for p in s], fill=255, width=16, joint="curve")
                for p in s:
                    px, py = at(p)
                    d.ellipse([px - 7, py - 7, px + 7, py + 7], fill=255)
        b = a + math.pi / many  # a dot between two signs
        bx, by = c + math.cos(b) * c * 0.8, c + math.sin(b) * c * 0.8
        d.ellipse([bx - 12, by - 12, bx + 12, by + 12], fill=210)
    soft = im.filter(ImageFilter.GaussianBlur(26)).point(lambda v: min(255, int(v * 1.5)))
    near = im.filter(ImageFilter.GaussianBlur(7))
    im = ImageChops.lighter(ImageChops.lighter(im.point(lambda v: int(v * 0.95)), near), soft.point(lambda v: int(v * 0.55)))
    return im.resize((SMALL, SMALL), Image.LANCZOS)


def splash(seed):
    """A pool with arms, and the drops that flew further."""
    rng = random.Random(seed)
    im = Image.new("L", (BIG, BIG))
    d = ImageDraw.Draw(im)
    c = BIG / 2

    def drop(x, y, r):
        d.ellipse([x - r, y - r, x + r, y + r], fill=255)

    for _ in range(16):
        a, r = rng.uniform(0, math.tau), rng.uniform(0, 0.17) * BIG
        drop(c + math.cos(a) * r, c + math.sin(a) * r, rng.uniform(0.05, 0.12) * BIG)
    lean = rng.uniform(0, math.tau)
    for _ in range(15):
        a = rng.gauss(lean, 1.3)
        far = rng.uniform(0.24, 0.45) * BIG
        end = rng.uniform(0.008, 0.026) * BIG
        for k in range(22):  # thin arms, with a drop at the end
            t = k / 21
            drop(c + math.cos(a) * far * t, c + math.sin(a) * far * t, (1 - t) ** 3 * 0.035 * BIG + 3 + end * t**5)
    for _ in range(26):
        a, r = rng.gauss(lean, 1.1), rng.uniform(0.25, 0.47) * BIG
        drop(c + math.cos(a) * r, c + math.sin(a) * r, rng.uniform(0.005, 0.016) * BIG)
    im = im.filter(ImageFilter.GaussianBlur(5)).point(lambda v: max(0, min(255, (v - 70) * 5)))
    thick = im.filter(ImageFilter.GaussianBlur(34))  # thin at the edge, dark in the middle
    alpha = im.resize((SMALL, SMALL), Image.LANCZOS)
    tone = thick.resize((SMALL, SMALL), Image.LANCZOS).point(lambda v: 255 - int(v * 0.5))
    return Image.merge("RGBA", (tone, tone, tone, alpha))


def boot():
    """The print of a right boot, toes down in the picture. Nails in the sole, and a worn heel."""
    im = Image.new("L", (BIG, BIG))
    d = ImageDraw.Draw(im)
    for y in range(90, 935):  # how wide the sole is from heel to toes, and how it bends
        t = (y - 90) / 845
        if 0.27 < t < 0.33:
            continue  # the step before the heel
        half = 118 + 62 * math.sin(max(0.0, t - 0.3) / 0.7 * math.pi * 0.72) - 14 * math.cos(t * 9)
        if t > 0.86:
            half *= math.sqrt(max(0.0, 1 - ((t - 0.86) / 0.14) ** 2))
        if t < 0.07:
            half *= math.sqrt(max(0.0, 1 - ((0.07 - t) / 0.07) ** 2)) * 0.98 + 0.02
        mid = BIG / 2 - 34 * math.sin(t * math.pi * 1.05) + 20
        d.line([(mid - half, y), (mid + half, y)], fill=225)
    for y in range(420, 880, 62):  # bars across the sole
        d.line([(300, y), (BIG / 2, y + 26), (724, y)], fill=60, width=17)
    for x, y in ((440, 150), (560, 150), (420, 230), (500, 265), (580, 230)):
        d.ellipse([x - 17, y - 17, x + 17, y + 17], fill=40)
    rng = random.Random(3)
    dirt = Image.new("L", (32, 32))
    dirt.putdata([rng.randint(95, 255) for _ in range(1024)])
    im = ImageChops.multiply(im, dirt.resize((BIG, BIG), Image.BICUBIC)).filter(ImageFilter.GaussianBlur(7))
    im = im.resize((128, 128), Image.LANCZOS)
    white = Image.new("L", im.size, 255)
    return Image.merge("RGBA", (white, white, white, im))


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for many in (5, 8):
        ring(many).save(OUT / f"runes{many}.png", optimize=True)
    for k in range(4):
        splash(40 + k).save(OUT / f"blood{k}.png", optimize=True)
    boot().save(OUT / "boot.png", optimize=True)
    print("seven pictures in", OUT)


if __name__ == "__main__":
    main()
