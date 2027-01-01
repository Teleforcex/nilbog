#!/usr/bin/env python3
"""Draws the small pictures beside the damage numbers: python3 tools/damage_icons.py  (needs Pillow)"""

import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

OUT = Path(__file__).parent.parent / "textures" / "damage"
N = 512


def outlined(draw_it, fill, light):
    """The shape in its colour, a lighter heart, and a dark edge so that it reads on any ground."""
    mask, core = Image.new("L", (N, N)), Image.new("L", (N, N))
    draw_it(ImageDraw.Draw(mask), 1.0)
    draw_it(ImageDraw.Draw(core), 0.55)
    edge = mask.filter(ImageFilter.MaxFilter(41))
    im = Image.new("RGBA", (N, N))
    im.paste((20, 12, 8, 255), mask=edge)
    im.paste(fill, mask=mask)
    im.paste(light, mask=core)
    return im


def flame(d, k):
    c = 256, 330
    pts = [(0, -250), (60, -150), (120, -90), (150, 10), (120, 110), (0, 150), (-120, 110), (-150, 10), (-110, -70), (-70, -40), (-50, -130)]
    d.polygon([(c[0] + x * k, c[1] + 40 * (1 - k) + y * k) for x, y in pts], fill=255)


def drop(d, k):
    r, c = 140 * k, (256, 320)
    d.ellipse([c[0] - r, c[1] - r, c[0] + r, c[1] + r], fill=255)
    d.polygon([(256, 320 - 270 * k), (256 - r * 0.92, 320 - r * 0.38), (256 + r * 0.92, 320 - r * 0.38)], fill=255)


def flake(d, k):
    w = int(44 * k)
    for i in range(6):
        a = math.tau * i / 6
        x, y = math.sin(a), math.cos(a)
        d.line([(256, 256), (256 + x * 205, 256 + y * 205)], fill=255, width=w)
        for s in (-1, 1):
            b = a + s * 0.85
            d.line([(256 + x * 120, 256 + y * 120), (256 + x * 120 + math.sin(b) * 80, 256 + y * 120 + math.cos(b) * 80)], fill=255, width=w)


def wisp(d, k):
    r = 150 * k
    d.ellipse([256 - r, 220 - r, 256 + r, 220 + r], fill=255)
    if k == 1.0:
        d.polygon([(106, 220), (406, 220), (420, 440), (340, 380), (256, 450), (172, 380), (92, 440)], fill=255)


OUT.mkdir(parents=True, exist_ok=True)
for name, shape, fill, light in (
    ("fire", flame, (255, 90, 48, 255), (255, 210, 90, 255)),
    ("poison", drop, (104, 200, 60, 255), (200, 255, 130, 255)),
    ("ice", flake, (108, 200, 255, 255), (235, 250, 255, 255)),
    ("spirit", wisp, (176, 120, 255, 255), (230, 210, 255, 255)),
):
    im = outlined(shape, fill, light)
    if name == "spirit":  # two eyes
        d = ImageDraw.Draw(im)
        for x in (205, 307):
            d.ellipse([x - 30, 185, x + 30, 265], fill=(30, 12, 50, 255))
    im.resize((64, 64), Image.LANCZOS).save(OUT / f"{name}.png")
