#!/usr/bin/env python3
"""Draws what heroes are made of (Steel, Cloth, Hide, Dead) for the badge beside their bars: python3 tools/made_icons.py  (needs Pillow)"""

from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

OUT = Path(__file__).parent.parent / "textures" / "made"
N = 512


def save(im, name):
    edge = im.getchannel("A").filter(ImageFilter.MaxFilter(41))
    out = Image.new("RGBA", (N, N))
    out.paste((16, 10, 8, 255), mask=edge)
    out.alpha_composite(im)
    out.resize((64, 64), Image.LANCZOS).save(OUT / f"{name}.png")


def blank():
    im = Image.new("RGBA", (N, N))
    return im, ImageDraw.Draw(im)


def main():
    OUT.mkdir(exist_ok=True)
    im, d = blank()  # a shield
    d.polygon([(90, 90), (256, 50), (422, 90), (410, 290), (256, 462), (102, 290)], fill=(150, 172, 196))
    d.polygon([(256, 50), (422, 90), (410, 290), (256, 462)], fill=(104, 124, 150))
    d.ellipse([206, 196, 306, 296], fill=(226, 234, 244))
    save(im, "steel")
    im, d = blank()  # a wizard's hat
    d.polygon([(300, 40), (400, 370), (112, 370)], fill=(150, 92, 214))
    d.polygon([(300, 40), (400, 370), (290, 370)], fill=(112, 62, 170))
    d.ellipse([46, 330, 466, 440], fill=(128, 74, 190))
    d.rectangle([128, 322, 388, 362], fill=(246, 204, 84))
    save(im, "cloth")
    im, d = blank()  # a paw
    brown = (196, 126, 62)
    d.ellipse([146, 236, 366, 448], fill=brown)
    for x, y in ((92, 176), (186, 84), (326, 84), (420, 176)):
        d.ellipse([x - 52, y - 62, x + 52, y + 62], fill=brown)
    save(im, "hide")
    im, d = blank()  # a skull
    bone = (236, 226, 200)
    d.ellipse([86, 60, 426, 360], fill=bone)
    d.rectangle([166, 300, 346, 440], fill=bone)
    for x in (182, 330):
        d.ellipse([x - 48, 176, x + 48, 276], fill=(20, 12, 10))
    for x in (212, 256, 300):
        d.line([(x, 380), (x, 440)], fill=(20, 12, 10), width=14)
    save(im, "dead")
    print("4 pictures")


if __name__ == "__main__":
    main()
