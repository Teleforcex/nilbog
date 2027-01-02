#!/usr/bin/env python3
"""Draws the small pictures of the hotkey list: python3 tools/action_icons.py  (needs Pillow)"""

import math

from PIL import Image, ImageDraw, ImageFilter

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


def skull():
    """A face in black smoke, with eyes that glow a little."""
    n = 192
    im = Image.new("L", (n, n), 0)
    d = ImageDraw.Draw(im)
    d.ellipse([42, 18, 150, 122], fill=235)
    d.rounded_rectangle([66, 96, 126, 146], 12, fill=225)
    for k in range(5):   # the smoke it trails
        d.ellipse([58 + k * 13, 132 + (k % 2) * 14, 82 + k * 13, 176 + (k % 2) * 10], fill=110)
    im = im.filter(ImageFilter.GaussianBlur(5))
    holes = Image.new("L", (n, n), 0)
    d = ImageDraw.Draw(holes)
    d.ellipse([58, 62, 90, 96], fill=255)
    d.ellipse([102, 62, 134, 96], fill=255)
    d.polygon([(96, 92), (87, 112), (105, 112)], fill=255)
    for x in (78, 90, 102, 114):
        d.line([(x, 122), (x, 146)], fill=200, width=4)
    holes = holes.filter(ImageFilter.GaussianBlur(2))
    dark = Image.new("RGB", (n, n), (7, 9, 6))
    glow = Image.composite(Image.new("RGB", (n, n), (120, 190, 40)), dark, holes)
    glow.putalpha(im)
    glow.save(OUT.parent / "skull.png")


def book():
    im, d = blank()
    d.polygon([(110, 120), (360, 90), (410, 130), (410, 400), (160, 430), (110, 390)], fill=(96, 34, 120))
    d.polygon([(130, 392), (392, 362), (404, 392), (164, 420)], fill=(236, 222, 180))
    d.polygon([(110, 120), (150, 116), (164, 430), (110, 390)], fill=(66, 20, 90))
    d.ellipse([220, 170, 340, 290], outline=(240, 200, 90), width=18)
    d.ellipse([240, 210, 288, 258], outline=(240, 200, 90), width=10)  # the sign of the pan
    d.line([(286, 228), (328, 216)], fill=(240, 200, 90), width=14)
    finish(im, "book")


def bed():
    im, d = blank()
    d.rectangle([80, 150, 112, 410], fill=(120, 78, 44))
    d.rectangle([400, 250, 432, 410], fill=(120, 78, 44))
    d.rectangle([96, 320, 416, 362], fill=(150, 100, 58))
    d.rounded_rectangle([112, 262, 404, 330], 24, fill=(228, 222, 206))
    d.rounded_rectangle([120, 222, 212, 290], 24, fill=(250, 246, 234))
    d.rounded_rectangle([226, 254, 406, 336], 20, fill=(176, 50, 44))
    d.ellipse([250, 106, 314, 170], fill=(210, 50, 44))  # a heart, as on his boxers
    d.ellipse([302, 106, 366, 170], fill=(210, 50, 44))
    d.polygon([(255, 152), (361, 152), (308, 224)], fill=(210, 50, 44))
    finish(im, "bed")


def sword():
    im, d = blank()
    for s in (1, -1):
        x = lambda v, s=s: 256 + s * (v - 256)  # noqa: E731
        d.polygon([(x(120), 90), (x(160), 96), (x(350), 330), (x(322), 356), (x(112), 138)], fill=(196, 204, 214) if s > 0 else (160, 168, 180))
        d.line([(x(290), 390), (x(390), 300)], fill=(210, 160, 60), width=30)
        d.line([(x(346), 352), (x(404), 420)], fill=(110, 64, 36), width=34)
        d.ellipse([x(414) - 24, 408, x(414) + 24, 456], fill=(210, 160, 60))
    finish(im, "sword")


def bomb():
    im, d = blank()
    d.ellipse([110, 170, 370, 430], fill=(44, 44, 56))
    d.ellipse([150, 205, 230, 275], fill=(112, 112, 134))
    d.polygon([(280, 170), (330, 130), (376, 176), (332, 222)], fill=(84, 84, 100))
    d.arc([330, 70, 430, 200], 180, 300, fill=(214, 196, 140), width=18)
    for k in range(8):
        a = k * math.tau / 8
        d.line([(408, 96), (408 + math.cos(a) * 52, 96 + math.sin(a) * 52)], fill=(255, 190, 60), width=14)
    d.ellipse([386, 74, 430, 118], fill=(255, 244, 190))
    finish(im, "bomb")


def mine():
    im, d = blank()
    d.polygon([(40, 440), (130, 130), (256, 60), (390, 130), (476, 440)], fill=(104, 88, 76))
    d.polygon([(130, 130), (256, 60), (256, 200), (160, 440), (40, 440)], fill=(128, 110, 94))
    d.polygon([(170, 440), (180, 220), (336, 220), (350, 440)], fill=(18, 12, 10))
    d.line([(172, 440), (184, 216)], fill=(150, 96, 52), width=30)
    d.line([(346, 440), (334, 216)], fill=(150, 96, 52), width=30)
    d.line([(156, 214), (362, 214)], fill=(176, 116, 64), width=34)
    d.ellipse([222, 330, 296, 404], fill=(255, 200, 80))
    finish(im, "mine")


def graveyard():
    im, d = blank()
    d.ellipse([30, 370, 480, 480], fill=(70, 96, 50))
    d.rounded_rectangle([130, 90, 350, 440], 100, fill=(138, 142, 150))
    d.rounded_rectangle([160, 120, 350, 440], 84, fill=(168, 172, 180))
    d.line([(246, 180), (246, 330)], fill=(90, 92, 100), width=26)
    d.line([(196, 226), (296, 226)], fill=(90, 92, 100), width=26)
    d.line([(370, 430), (440, 330)], fill=(232, 224, 200), width=26)
    for x, y in ((424, 320), (454, 336), (360, 444), (384, 452)):
        d.ellipse([x - 20, y - 20, x + 20, y + 20], fill=(232, 224, 200))
    finish(im, "graveyard")


def camp():
    im, d = blank()
    d.polygon([(256, 80), (470, 420), (42, 420)], fill=(176, 60, 48))
    d.polygon([(256, 80), (350, 420), (42, 420)], fill=(206, 84, 62))
    d.polygon([(256, 170), (320, 420), (190, 420)], fill=(30, 14, 12))
    d.line([(256, 30), (256, 100)], fill=(150, 96, 52), width=16)
    d.polygon([(262, 30), (360, 56), (262, 84)], fill=(240, 200, 90))
    finish(im, "camp")


def palace():
    im, d = blank()
    d.polygon([(70, 400), (60, 150), (160, 260), (256, 90), (352, 260), (452, 150), (442, 400)], fill=(240, 190, 60))
    d.rectangle([70, 380, 442, 440], fill=(206, 150, 40))
    for x, y, c in ((60, 140, (220, 50, 60)), (256, 82, (70, 130, 240)), (452, 140, (220, 50, 60))):
        d.ellipse([x - 30, y - 30, x + 30, y + 30], fill=c)
    for x in (150, 256, 362):
        d.ellipse([x - 20, 390, x + 20, 430], fill=(90, 210, 120))
    finish(im, "palace")


if __name__ == "__main__":
    for f in (roll, cloud, henrietta, goblin, pan, shovel, map_, skull, book, bed, sword, bomb, mine, graveyard, camp, palace):
        f()
    print("sixteen pictures in", OUT)
