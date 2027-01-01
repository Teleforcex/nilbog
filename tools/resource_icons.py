#!/usr/bin/env python3
"""Draws the small pictures of what he owns: python3 tools/resource_icons.py  (needs Pillow)"""

import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

OUT = Path(__file__).parent.parent / "textures" / "things"
N = 512


def finish(im, name):
    """A dark edge, so that it reads on any ground."""
    edge = im.getchannel("A").filter(ImageFilter.MaxFilter(35))
    out = Image.new("RGBA", (N, N))
    out.paste((20, 12, 8, 255), mask=edge)
    out.alpha_composite(im)
    out.resize((64, 64), Image.LANCZOS).save(OUT / f"{name}.png")


def blank():
    im = Image.new("RGBA", (N, N))
    return im, ImageDraw.Draw(im)


def scrap():
    im, d = blank()
    d.regular_polygon((256, 256, 130), 24, fill=(168, 112, 70))
    for i in range(8):
        a = math.tau * i / 8
        c = (256 + math.cos(a) * 165, 256 + math.sin(a) * 165)
        d.regular_polygon((*c, 62), 4, rotation=-math.degrees(a), fill=(168, 112, 70))
    d.ellipse([136, 136, 376, 376], fill=(200, 142, 92))
    d.ellipse([196, 196, 316, 316], fill=(40, 24, 16))
    finish(im, "scrap")


def bar(name, top, front, side):
    im, d = blank()
    d.polygon([(120, 210), (350, 210), (460, 150), (230, 150)], fill=top)
    d.polygon([(120, 210), (350, 210), (390, 370), (60, 370)], fill=front)
    d.polygon([(350, 210), (460, 150), (480, 290), (390, 370)], fill=side)
    finish(im, name)


def bones():
    im, d = blank()
    ivory = (240, 230, 205)
    d.line([(150, 362), (362, 150)], fill=ivory, width=78)
    for x, y in ((110, 340), (172, 402), (340, 110), (402, 172)):
        d.ellipse([x - 62, y - 62, x + 62, y + 62], fill=ivory)
    finish(im, "bones")


def mushrooms():
    im, d = blank()
    d.rounded_rectangle([196, 250, 316, 450], 50, fill=(236, 222, 190))
    d.pieslice([60, 60, 452, 470], 180, 360, fill=(206, 60, 44))
    for x, y, r in ((170, 190, 34), (270, 130, 40), (350, 215, 28)):
        d.ellipse([x - r, y - r, x + r, y + r], fill=(250, 240, 220))
    finish(im, "mushrooms")


def eggs():
    im, d = blank()
    d.ellipse([116, 130, 396, 460], fill=(240, 180, 40))
    d.pieslice([116, 50, 396, 540], 180, 360, fill=(240, 180, 40))
    d.ellipse([180, 130, 260, 250], fill=(255, 236, 150))
    finish(im, "eggs")


def hoard():
    im, d = blank()
    for x, y in ((170, 340), (342, 340), (256, 200)):
        d.ellipse([x - 120, y - 120, x + 120, y + 120], fill=(150, 90, 16))
        d.ellipse([x - 102, y - 102, x + 102, y + 102], fill=(250, 200, 70))
        d.ellipse([x - 62, y - 62, x + 62, y + 62], fill=(222, 160, 40))
    finish(im, "hoard")


OUT.mkdir(parents=True, exist_ok=True)
scrap()
bar("iron", (150, 150, 156), (104, 104, 112), (72, 72, 80))
bar("steel", (226, 236, 246), (156, 178, 204), (110, 132, 160))
bar("moonsilver", (236, 222, 255), (170, 130, 246), (118, 82, 200))
bones()
mushrooms()
eggs()
hoard()
