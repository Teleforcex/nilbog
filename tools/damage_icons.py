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


def hammer(d, k):
    w = 62 * k
    d.polygon([(256 - w * 0.5, 200), (256 + w * 0.5, 200), (256 + w * 0.5, 470 - 60 * (1 - k)), (256 - w * 0.5, 470 - 60 * (1 - k))], fill=255)
    d.rounded_rectangle([256 - 180 * k, 150 - 90 * k, 256 + 180 * k, 150 + 90 * k], int(30 * k), fill=255)


def point(d, k):
    w = 80 * k
    d.polygon([(256, 256 - 220 * k), (256 + w, 190), (256 + w * 0.35, 200), (256 + w * 0.35, 256 + 210 * k), (256 - w * 0.35, 256 + 210 * k), (256 - w * 0.35, 200), (256 - w, 190)], fill=255)


def blade(d, k):
    c, r = (256, 256), 215 * k
    pts = [(c[0] + math.cos(a) * r, c[1] + math.sin(a) * r) for a in (math.radians(x) for x in range(-150, 31, 6))]
    pts += [(c[0] + math.cos(a) * r * 1.02 - 62 * k, c[1] + math.sin(a) * r * 0.9 + 84 * k) for a in (math.radians(x) for x in range(30, -151, -6))]
    d.polygon(pts, fill=255)


def bolt(d, k):
    pts = [(40, -220), (-110, 40), (-15, 40), (-60, 220), (115, -50), (15, -50), (90, -220)]
    d.polygon([(256 + x * k, 256 + y * k) for x, y in pts], fill=255)


def bubbles(d, k):
    for x, y, r in ((200, 300, 130), (350, 210, 85), (250, 110, 52), (380, 370, 48)):
        d.ellipse([x - r * k, y - r * k, x + r * k, y + r * k], fill=255)


def sun(d, k):
    for i in range(8):
        a, b = math.tau * i / 8, math.tau / 30
        d.polygon([(256 + math.cos(a) * 225 * k, 256 + math.sin(a) * 225 * k)] + [(256 + math.cos(a + s * b * 2) * 115 * k, 256 + math.sin(a + s * b * 2) * 115 * k) for s in (-1, 1)], fill=255)
    d.ellipse([256 - 105 * k, 256 - 105 * k, 256 + 105 * k, 256 + 105 * k], fill=255)


def shield(d, k):
    w, h = 190 * k, 215 * k
    d.polygon([(256 - w, 256 - h * 0.85), (256, 256 - h), (256 + w, 256 - h * 0.85), (256 + w * 0.92, 256 + h * 0.2), (256, 256 + h), (256 - w * 0.92, 256 + h * 0.2)], fill=255)


OUT.mkdir(parents=True, exist_ok=True)
for name, shape, fill, light in (
    ("fire", flame, (255, 90, 48, 255), (255, 210, 90, 255)),
    ("poison", drop, (104, 200, 60, 255), (200, 255, 130, 255)),
    ("ice", flake, (108, 200, 255, 255), (235, 250, 255, 255)),
    ("blunt", hammer, (176, 128, 80, 255), (236, 200, 150, 255)),
    ("pierce", point, (196, 196, 204, 255), (255, 255, 255, 255)),
    ("slash", blade, (214, 80, 74, 255), (255, 190, 180, 255)),
    ("lightning", bolt, (255, 200, 30, 255), (255, 250, 190, 255)),
    ("acid", bubbles, (150, 200, 20, 255), (235, 255, 130, 255)),
    ("good", sun, (250, 205, 90, 255), (255, 252, 225, 255)),
    ("shield", shield, (92, 88, 96, 255), (128, 122, 132, 255)),
    ("evil", wisp, (176, 120, 255, 255), (230, 210, 255, 255)),
):
    im = outlined(shape, fill, light)
    if name == "evil":  # two eyes
        d = ImageDraw.Draw(im)
        for x in (205, 307):
            d.ellipse([x - 30, 185, x + 30, 265], fill=(30, 12, 50, 255))
    im.resize((64, 64), Image.LANCZOS).save(OUT / f"{name}.png")
