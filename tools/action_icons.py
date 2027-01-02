#!/usr/bin/env python3
"""Draws the small pictures of the hotkey list: python3 tools/action_icons.py  (needs Pillow)"""

import math

from resource_icons import OUT, blank, finish


def roll():
    im, d = blank()
    d.arc([96, 96, 416, 416], 150, 430, fill=(240, 214, 150), width=52)
    a = math.radians(70)
    c = (256 + math.cos(a) * 134, 256 + math.sin(a) * 134)
    d.polygon([(c[0] - 110, c[1] + 6), (c[0] + 30, c[1] - 92), (c[0] + 22, c[1] + 88)], fill=(240, 214, 150))
    d.ellipse([206, 206, 306, 306], fill=(110, 200, 70))
    finish(im, "roll")


def cloud():
    im, d = blank()
    for x, y, r, c in ((180, 300, 96, (70, 130, 40)), (330, 300, 104, (70, 130, 40)), (256, 220, 116, (104, 176, 56)), (200, 250, 70, (140, 210, 80)), (320, 260, 56, (140, 210, 80))):
        d.ellipse([x - r, y - r, x + r, y + r], fill=c)
    for x, y in ((170, 420), (260, 440), (350, 420)):
        d.ellipse([x - 18, y - 18, x + 18, y + 18], fill=(140, 210, 80))
    finish(im, "cloud")


def henrietta():
    im, d = blank()
    for i in range(7):
        a = math.radians(200 + i * 23)
        d.line([(236, 190), (236 + math.cos(a) * 140, 190 + math.sin(a) * 140)], fill=(60, 110, 240), width=40)
    d.ellipse([126, 130, 366, 380], fill=(36, 76, 200))
    d.polygon([(340, 220), (450, 270), (340, 310)], fill=(240, 160, 50))
    d.ellipse([256, 200, 316, 260], fill=(255, 220, 90))
    d.ellipse([276, 214, 306, 244], fill=(16, 10, 10))
    d.ellipse([300, 310, 350, 400], fill=(210, 40, 40))
    finish(im, "henrietta")


def goblin():
    im, d = blank()
    for s in (-1, 1):
        d.polygon([(256 + s * 90, 200), (256 + s * 236, 150), (256 + s * 90, 300)], fill=(84, 160, 44))
    d.ellipse([146, 110, 366, 400], fill=(110, 200, 60))
    for s in (-1, 1):
        d.ellipse([256 + s * 54 - 34, 200, 256 + s * 54 + 34, 260], fill=(255, 200, 60))
        d.ellipse([256 + s * 50 - 12, 216, 256 + s * 50 + 12, 244], fill=(16, 10, 10))
    d.polygon([(226, 240), (286, 240), (268, 350)], fill=(70, 140, 36))
    finish(im, "goblin")


def pan():
    im, d = blank()
    d.line([(90, 430), (270, 250)], fill=(120, 74, 40), width=50)
    d.ellipse([190, 70, 440, 320], fill=(150, 156, 168))
    d.ellipse([222, 102, 408, 288], fill=(70, 72, 82))
    d.polygon([(400, 380), (440, 440), (500, 450), (452, 486), (460, 510), (400, 490), (344, 510), (356, 470), (310, 440), (370, 436)], fill=(255, 200, 70))
    finish(im, "pan")


def shovel():
    im, d = blank()
    d.line([(400, 90), (230, 290)], fill=(150, 96, 52), width=40)
    d.line([(350, 50), (446, 130)], fill=(150, 96, 52), width=36)
    d.polygon([(170, 230), (290, 330), (230, 430), (90, 460), (100, 330)], fill=(160, 168, 180))
    d.polygon([(190, 280), (246, 326), (200, 400), (130, 420), (136, 344)], fill=(206, 212, 222))
    finish(im, "shovel")


def map_():
    im, d = blank()
    d.polygon([(70, 120), (200, 80), (320, 120), (446, 80), (446, 400), (320, 440), (200, 400), (70, 440)], fill=(222, 196, 140))
    d.polygon([(200, 80), (320, 120), (320, 440), (200, 400)], fill=(196, 168, 112))
    d.line([(120, 360), (180, 250), (270, 300), (350, 200)], fill=(120, 60, 30), width=20)
    d.line([(350, 150), (410, 220)], fill=(190, 40, 30), width=26)
    d.line([(410, 150), (350, 220)], fill=(190, 40, 30), width=26)
    finish(im, "map")


if __name__ == "__main__":
    for f in (roll, cloud, henrietta, goblin, pan, shovel, map_):
        f()
    print("seven pictures in", OUT)
