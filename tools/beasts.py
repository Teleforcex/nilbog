"""Makes the creatures in models/props: wolf, bear, ghost, spider. All made here, by code.

blender -b --factory-startup --python tools/beasts.py -- <out folder> [name ...]

Shapes, paint and checks come from props.py. Each has the nodes "moves" (the body), "left" and "right"
(the legs or arms that go together) and "head". -Y is the front. scripts/beast.gd moves them.
"""

import math
import random
import sys
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).parent))

import props as p  # noqa: E402
from props import Node, blob, lathe, mix, place, tube  # noqa: E402

p.MATERIALS.update(
    {
        "ember": ("pits", 0.0, 0.9, 1.0, (0.9, 0.5, 0.05)),
        "flame": ("pits", 0.0, 0.9, 0.5, (0.32, 0.05, 0.003)),
        "frost": ("pits", 0.0, 0.15, 0.6, (0.02, 0.1, 0.22)),
    }
)
p.MAX_TRIS = 14000
p.MAX_BYTES = 900_000


def quad(k):
    """Four legs, a neck and a bad temper. k: b = how bulky, dark/light = fur, and what sets a bear apart from a wolf."""
    body, left, right, head = Node("moves"), Node("left"), Node("right"), Node("head")
    b, bear = k["b"], k["bear"]
    fur = lambda q: mix(k["dark"], k["light"], 0.95 - q.z * 0.85 + 0.25 * math.sin(q.y * 23 + q.x * 31))  # noqa: E731
    spine = [(0, 0.52, 0.6), (0, 0.42, 0.63), (0, 0.2, 0.64), (0, -0.05, 0.63), (0, -0.25, 0.68 + 0.05 * bear), (0, -0.4, 0.72)]
    body.add(tube(spine, [(0.05 * b, 0.05 * b), (0.13 * b, 0.14 * b), (0.13 * b, 0.15 * b), (0.155 * b, 0.19 * b), (0.16 * b, 0.21 * b), (0.1 * b, 0.13 * b)], 14), "hide", fur, uv=3)
    if not bear:
        body.add(tube([(0, 0.48, 0.63), (0, 0.66, 0.56), (0, 0.82, 0.42), (0.03, 0.92, 0.33)], [0.035, 0.065, 0.055, 0.004], 8), "hide", fur)
    for _ in range(150):  # the coat stands up, most of all on the back of the neck
        y = random.uniform(-0.42, 0.46)
        a = random.gauss(0, 0.75)
        r = (0.15 if y < 0.25 else 0.12) * b
        at = (math.sin(a) * r, y, 0.65 + math.cos(a) * r * 1.15)
        long = random.uniform(0.07, 0.14) * (1.35 if y < -0.15 else 1.0)
        tip = (at[0] * 1.25, y + long, at[2] + long * 0.45)
        body.add(tube([at, tip], [0.022 * b, 0.001], 4), "hide", random.choice([k["dark"], k["light"], k["dark"]]))
    for s, front, nd in ((-1, 1, left), (1, 0, left), (1, 1, right), (-1, 0, right)):
        x, w = s * 0.11 * b, (0.055 if front else 0.07) * b
        if front:
            leg = [(x, -0.28, 0.62), (x * 1.1, -0.29, 0.38), (x * 1.1, -0.27, 0.2), (x * 1.1, -0.3, 0.05)]
        else:
            leg = [(x, 0.36, 0.62), (x * 1.15, 0.31, 0.42), (x * 1.15, 0.45, 0.24), (x * 1.15, 0.38, 0.05)]
        nd.add(tube(leg, [w * 1.5, w * 1.05, w * 0.62, w * 0.62], 8), "hide", fur)
        y = leg[-1][1]
        nd.add(blob(w * 1.9, w * 2.6, 0.075, 2), "hide", k["dark"], place((x * 1.1, y - 0.03, 0.04)))
        for c in (-1, 0, 1):
            nd.add(tube([(x * 1.1 + c * w * 0.55, y - 0.03 - w, 0.05), (x * 1.1 + c * w * 0.6, y - 0.08 - w * 1.2, 0.008)], [0.012 * b, 0.001], 4), "hide", "e0d4b0")
    z = 0.9 - 0.06 * bear
    head.add(tube([(0, -0.3, 0.72), (0, -0.45, 0.83 - 0.04 * bear), (0, -0.57, z)], [(0.12 * b, 0.15 * b), (0.1 * b, 0.12 * b), (0.08 * b, 0.08 * b)], 10), "hide", fur)
    head.add(blob(0.21 * b, 0.25 * b, 0.19 * b, 3, 0.06), "hide", fur, place((0, -0.62, z)))
    n = 0.75 if bear else 1.0
    wide = 1.35 if bear else 1.0
    head.add(tube([(0, -0.66, z), (0, -0.78 * 1, z - 0.02), (0, -0.66 - 0.25 * n, z - 0.035)], [(0.07 * b, 0.06 * b), (0.046 * b * wide, 0.042 * b), (0.03 * b * wide, 0.028 * b)], 9), "hide", fur)
    head.add(blob(0.05 * wide, 0.035, 0.035, 2), "wet", "0a0606", place((0, -0.67 - 0.25 * n, z - 0.022)))
    # Mouth open: dark throat, tongue, teeth
    head.add(tube([(0, -0.62, z - 0.07), (0, -0.74, z - 0.12), (0, -0.62 - 0.22 * n, z - 0.14)], [(0.05 * b, 0.022), (0.038 * b * wide, 0.018), (0.02 * b * wide, 0.01)], 8), "hide", k["dark"])
    head.add(blob(0.06 * b, 0.16 * n, 0.05, 2), "wet", "4a0a0a", place((0, -0.72, z - 0.085)))
    for s in (-1, 1):
        for i in range(4):
            y, big = -0.72 - 0.05 * i * n, 0.055 if i == 3 else 0.03
            x = s * (0.042 - 0.006 * i) * b
            head.add(tube([(x, y, z - 0.05), (x, y - 0.005, z - 0.05 - big)], [0.009, 0.001], 4), "wet", "f0e6c8")
            head.add(tube([(x * 0.85, y + 0.01, z - 0.125), (x * 0.85, y, z - 0.09)], [0.008, 0.001], 4), "wet", "f0e6c8")
        head.add(blob(0.04, 0.025, 0.032, 2), "ember", "ffb020", place((s * (0.062 + 0.018 * bear), -0.705 - 0.105 * bear, z + 0.035 + 0.045 * bear), (0, s * 25, 0), 1 + 0.5 * bear))
        if bear:
            head.add(blob(0.1, 0.045, 0.1, 2), "hide", k["dark"], place((s * 0.13, -0.55, z + 0.15)))
        else:
            head.add(tube([(s * 0.065, -0.56, z + 0.05), (s * 0.085, -0.535, z + 0.14), (s * 0.1, -0.5, z + 0.23)], [(0.045, 0.02), (0.032, 0.014), 0.001], 6), "hide", k["dark"])
        for _ in range(9):  # cheeks
            y = random.uniform(-0.6, -0.48)
            head.add(tube([(s * 0.09 * b, y, z - 0.03), (s * 0.15 * b, y + 0.12, z - random.uniform(0.04, 0.16))], [0.02, 0.001], 4), "hide", random.choice([k["dark"], k["light"]]))
    return [body, left, right, head]


def wolf():
    return quad({"b": 1.0, "bear": 0, "dark": "2a2624", "light": "8a8278"})


def bear():
    return quad({"b": 1.75, "bear": 1, "dark": "24160e", "light": "5c4430"})


def ghost():
    """Somebody who died in this hall before, and is still cross about it."""
    body, left, right, head = Node("moves"), Node("left"), Node("right"), Node("head")
    cloth = lambda q: mix("5a7a88", "d8ecec", q.z * 0.8)  # noqa: E731
    rag = []
    for i in range(14):
        a = math.tau * i / 14
        r = 0.26 + 0.05 * math.sin(i * 2.3)
        low = 0.12 + 0.13 * (i % 2) + random.uniform(0, 0.08)
        rag.append([(0.11 * math.cos(a), 0.09 * math.sin(a), 1.13), (0.21 * math.cos(a), 0.15 * math.sin(a), 0.92), (0.2 * math.cos(a), 0.16 * math.sin(a), 0.6), (r * math.cos(a), 0.07 + r * math.sin(a), low)])
    for strip in rag:
        body.add(tube(strip, [(0.05, 0.02), (0.065, 0.024), (0.06, 0.02), 0.003], 6), "hide", cloth)
    body.add(lathe([(0, 1.14), (0.1, 1.12), (0.19, 0.95), (0.17, 0.62), (0, 0.55)], 14, 0.15), "hide", cloth)
    for k in range(4):  # ribs through the holes
        body.add(tube([(0.12 * math.cos(a), -0.06 + 0.11 * math.sin(a), 0.78 + k * 0.07) for a in [math.pi + math.pi * i / 8 for i in range(9)]], 0.012, 5), "hide", "e8f4ea")
    for s, nd in ((-1, left), (1, right)):
        nd.add(tube([(s * 0.17, 0, 1.02), (s * 0.28, -0.14, 0.94), (s * 0.24, -0.36, 1.0)], [(0.06, 0.05), (0.05, 0.05), (0.075, 0.03)], 8), "hide", cloth)
        for i in range(5):
            x = s * 0.24 + (i - 2) * 0.026
            nd.add(tube([(x, -0.36, 1.0), (x * 1.02, -0.45, 1.04), (x, -0.53, 0.98)], [0.013, 0.011, 0.002], 5), "hide", "e8f4ea")
        for i in range(3):
            nd.add(tube([(s * 0.25, -0.2 - i * 0.06, 0.95), (s * 0.27, -0.16 - i * 0.05, 0.7 - 0.06 * (i % 2))], [(0.04, 0.012), 0.002], 5), "hide", cloth)
    head.add(blob(0.27, 0.28, 0.3, 3, 0.04), "hide", "dcecdc", place((0, -0.05, 1.27)))
    head.add(tube([(0, -0.1, 1.17), (0, -0.13, 1.07)], [(0.085, 0.06), (0.06, 0.045)], 9), "hide", "c8dccc")
    head.add(blob(0.1, 0.05, 0.12, 2), "wet", "04100e", place((0, -0.17, 1.13)))  # a long howl
    for s in (-1, 1):
        head.add(blob(0.085, 0.05, 0.1, 2), "wet", "04100e", place((s * 0.062, -0.165, 1.29), (0, s * 12, 0)))
        head.add(blob(0.028, 0.02, 0.028, 1), "ember", "b0fff0", place((s * 0.06, -0.19, 1.285)))
    for _ in range(16):  # what is left of the hair
        a = random.uniform(-0.3, math.pi + 0.3)
        x, y = 0.12 * math.cos(a), 0.02 + 0.12 * abs(math.sin(a))
        head.add(tube([(x, y, 1.36), (x * 1.5, y + 0.05, 1.2), (x * 1.7, y + 0.1, 1.0)], [0.014, 0.012, 0.001], 4), "hide", "a8c4c4")
    return [body, left, right, head]


def spider():
    """One of Nilbog's: as big as a dog, in a bobble hat, because cellars are cold."""
    body, left, right, head = Node("moves"), Node("left"), Node("right"), Node("head")
    hairy = lambda q: mix("1c1210", "5a3a2a", q.z * 2.6)  # noqa: E731
    body.add(blob(0.4, 0.46, 0.34, 3, 0.04), "hide", hairy, place((0, 0.26, 0.32)))
    for i, (x, y) in enumerate(((0, 0.12), (0, 0.27), (0, 0.4), (-0.09, 0.24), (0.09, 0.24))):  # a red heart on its back, nearly
        body.add(blob(0.1 - 0.012 * i, 0.1, 0.03, 2), "wet", "c02020", place((x, y, 0.485 - abs(y - 0.24) * 0.22 - abs(x) * 0.2)))
    body.add(blob(0.25, 0.26, 0.18, 2, 0.04), "hide", hairy, place((0, -0.05, 0.28)))
    for _ in range(90):
        a, e = random.uniform(0, math.tau), random.uniform(0.1, 1.4)
        v = (math.cos(a) * math.cos(e) * 0.2, math.sin(a) * math.cos(e) * 0.23, math.sin(e) * 0.17)
        body.add(tube([(v[0], 0.26 + v[1], 0.32 + v[2]), (v[0] * 1.3, 0.3 + v[1] * 1.3, 0.34 + v[2] * 1.3)], [0.006, 0.001], 3), "hide", "6a4a38")
    for s in (-1, 1):
        for i in range(4):
            nd = left if (i + (s > 0)) % 2 else right
            a = math.radians(-52 + i * 36)
            c, d = math.cos(a) * s, math.sin(a)
            nd.add(tube([(c * 0.1, -0.05 + d * 0.1, 0.28), (c * 0.3, -0.03 + d * 0.3, 0.5), (c * 0.46, -0.02 + d * 0.46, 0.27), (c * 0.56, d * 0.58, 0.0)], [0.03, 0.026, 0.019, 0.006], 6), "hide", lambda q: mix("1c1210", "6a4430", 0.5 + 0.5 * math.sin(q.z * 40)))
    head.add(blob(0.2, 0.17, 0.17, 2), "hide", hairy, place((0, -0.21, 0.29)))
    for x, z, r in ((0.045, 0.31, 0.06), (0.1, 0.33, 0.04), (0.03, 0.365, 0.03), (0.075, 0.38, 0.025)):
        for s in (-1, 1):
            head.add(blob(r, r * 0.8, r, 2), "ember" if r > 0.05 else "wet", "ffc030" if r > 0.05 else "100808", place((s * x, -0.285, z)))
    for s in (-1, 1):
        head.add(tube([(s * 0.05, -0.27, 0.24), (s * 0.06, -0.33, 0.19), (s * 0.02, -0.34, 0.13)], [0.026, 0.02, 0.002], 6), "wet", "3a1810")
    head.add(lathe([(0.1, 0), (0.108, 0.02), (0.1, 0.045), (0.07, 0.11), (0, 0.14)], 14, 0.04), "hide", lambda q: "b02424" if int(q.z * 40) % 2 else "e8e0cc", place((0, -0.19, 0.38), (-12, 0, 0)))
    head.add(blob(0.06, 0.06, 0.06, 2, 0.15), "hide", "f0e8d8", place((0, -0.16, 0.53)))
    return [body, left, right, head]


def golem():
    """A heap of this very hall that has been told to stand up."""
    body, left, right, head = Node("moves"), Node("left"), Node("right"), Node("head")
    rock = lambda q: mix("4a3626", "a08a6c", q.z * 2.2 + 0.5)  # noqa: E731
    body.add(blob(0.74, 0.5, 0.56, 3, 0.2, 1), "hide", rock, place((0, 0, 1.18)))
    body.add(blob(0.5, 0.4, 0.4, 2, 0.2, 2), "hide", rock, place((0.02, 0, 0.84)))
    for x, y, z, r in ((-0.3, 0.12, 1.42, 0.28), (0.32, 0.1, 1.4, 0.3), (0, 0.22, 1.25, 0.34)):
        body.add(blob(r, r, r * 0.85, 2, 0.25, x), "hide", rock, place((x, y, z)))
    for pts in ([(-0.2, -0.2, 1.34), (-0.07, -0.265, 1.22), (-0.12, -0.25, 1.1), (0, -0.23, 0.98)], [(0.22, -0.21, 1.28), (0.1, -0.26, 1.18), (0.14, -0.25, 1.06)]):
        body.add(tube(pts, [0.006, 0.02, 0.016, 0.005], 5), "ember", "ff9030")  # what holds it together
    for _ in range(14):
        a = random.uniform(0, math.tau)
        body.add(tube([(0.3 * math.cos(a), 0.12 + 0.12 * math.sin(a), 1.5), (0.36 * math.cos(a), 0.13 + 0.16 * math.sin(a), 1.6)], [0.03, 0.001], 4), "hide", "5a7a2c")  # moss
    for s, nd in ((-1, left), (1, right)):
        nd.add(blob(0.27, 0.27, 0.36, 2, 0.2, s), "hide", rock, place((s * 0.5, -0.02, 1.12)))
        nd.add(blob(0.25, 0.26, 0.4, 2, 0.2, s + 3), "hide", rock, place((s * 0.56, -0.1, 0.8)))
        nd.add(blob(0.36, 0.36, 0.34, 2, 0.25, s + 5), "hide", rock, place((s * 0.57, -0.16, 0.5)))
        body.add(blob(0.26, 0.28, 0.4, 2, 0.15, s + 7), "hide", rock, place((s * 0.2, 0, 0.5)))
        body.add(blob(0.3, 0.38, 0.32, 2, 0.15, s + 9), "hide", rock, place((s * 0.22, -0.04, 0.17)))
    head.add(blob(0.3, 0.28, 0.25, 2, 0.2, 4), "hide", rock, place((0, -0.16, 1.52)))
    head.add(p.box(0.28, 0.12, 0.07, 0.02, 2, 0.02), "hide", "6a5238", place((0, -0.27, 1.58), (0, 4, 0)))
    for s in (-1, 1):
        head.add(blob(0.06, 0.04, 0.045, 1), "ember", "ffa030", place((s * 0.07, -0.29, 1.52)))
    return [body, left, right, head]


def elemental(hot):
    """Fire, or ice, that has got up. Flames curl, ice stands in splinters."""
    body, left, right, head = Node("moves"), Node("left"), Node("right"), Node("head")
    skin = "flame" if hot else "frost"
    tone = (lambda q: mix("ffb030", "e02004", q.z * 0.9 + 0.1)) if hot else (lambda q: mix("2c70b0", "e8faff", q.z * 1.2 + 0.2))

    def tongue(nd, at, long, r, out):
        """One flame, or one splinter."""
        x, y, z = at
        if hot:
            nd.add(tube([at, (x + out[0] * 0.5, y + out[1] * 0.5, z + long * 0.4), (x + out[0] * 0.3, y + out[1] * 0.3, z + long * 0.75), (x + out[0], y + out[1], z + long)], [r, r * 0.85, r * 0.45, 0.001], 7), skin, tone)
        else:
            nd.add(tube([at, (x + out[0] * 0.6, y + out[1] * 0.6, z + long * 0.6), (x + out[0], y + out[1], z + long)], [r, r * 0.8, 0.001], 4), skin, tone)

    for i in range(22):
        a, ring = i * 2.4, 0.05 + 0.17 * ((i * 5) % 7) / 7
        x, y = ring * math.cos(a), ring * math.sin(a)
        tongue(body, (x, y, 0.0), random.uniform(0.6, 1.1) * (1.1 - ring), random.uniform(0.07, 0.11), (x * 0.9, y * 0.9))
    body.add(blob(0.44, 0.36, 0.42, 2, 0.25), skin, tone, place((0, 0, 0.82)))
    for s, nd in ((-1, left), (1, right)):
        nd.add(tube([(s * 0.18, 0, 0.92), (s * 0.36, -0.08, 0.86), (s * 0.36, -0.3, 0.84)], [0.08, 0.06, 0.08], 7 if hot else 4), skin, tone)
        for k in range(5):
            tongue(nd, (s * 0.36 + (k - 2) * 0.035, -0.3, 0.82), 0.2, 0.035, ((k - 2) * 0.03, -0.14))
    head.add(blob(0.25, 0.25, 0.28, 2, 0.15), skin, tone, place((0, -0.04, 1.16)))
    for k in range(9):
        a = k * 2.4
        tongue(head, (0.07 * math.cos(a), -0.03 + 0.07 * math.sin(a), 1.2), random.uniform(0.18, 0.36), 0.05, (0.08 * math.cos(a), 0.06 + 0.06 * math.sin(a)))
    for s in (-1, 1):
        head.add(blob(0.07, 0.04, 0.055, 1), "wet", "180404" if hot else "04101c", place((s * 0.06, -0.16, 1.18), (0, s * 25, 0)))
    head.add(blob(0.11, 0.04, 0.045, 1), "wet", "180404" if hot else "04101c", place((0, -0.15, 1.08)))
    return [body, left, right, head]


def kobold():
    """Lower than a goblin, and proud to be. Dog's nose, rat's tail, and a candle on the head."""
    body, left, right, head = Node("moves"), Node("left"), Node("right"), Node("head")
    hide = lambda q: mix("5a2c18", "b06a3a", q.z * 1.5 + 0.2 + 0.15 * math.sin(q.y * 40))  # noqa: E731
    body.add(blob(0.25, 0.22, 0.28, 3, 0.05), "hide", hide, place((0, 0, 0.36)))
    body.add(blob(0.17, 0.08, 0.2, 2, 0.04), "hide", "d09a68", place((0, -0.085, 0.35)))  # a belly
    body.add(lathe([(0.1, 0.0), (0.145, 0.01), (0.14, 0.08), (0.1, 0.085)], 12, 0.1), "cloth", "7a6a48", place((0, 0, 0.23)))
    body.add(tube([(0, 0.1, 0.3), (0.02, 0.24, 0.2), (-0.03, 0.38, 0.17), (0.02, 0.48, 0.24)], [0.045, 0.032, 0.02, 0.003], 7), "hide", hide)
    for s in (-1, 1):
        body.add(tube([(s * 0.11, -0.01, 0.45), (s * 0.19, -0.05, 0.36), (s * 0.15, -0.19, 0.33)], [0.036, 0.028, 0.026], 7), "hide", hide)
        for c in (-1, 0, 1):
            body.add(tube([(s * 0.15 + c * 0.014, -0.2, 0.33), (s * 0.145 + c * 0.02, -0.25, 0.315)], [0.01, 0.001], 4), "hide", "e8dcb8")
        nd = left if s < 0 else right
        nd.add(tube([(s * 0.07, 0, 0.28), (s * 0.095, -0.05, 0.17), (s * 0.09, 0.03, 0.08), (s * 0.09, -0.02, 0.025)], [0.05, 0.038, 0.022, 0.024], 7), "hide", hide)
        nd.add(blob(0.075, 0.13, 0.045, 2), "hide", "5a2c18", place((s * 0.09, -0.05, 0.022)))
    head.add(blob(0.22, 0.22, 0.2, 3, 0.04), "hide", hide, place((0, -0.03, 0.6)))
    head.add(tube([(0, -0.1, 0.59), (0, -0.19, 0.57), (0, -0.26, 0.565)], [(0.065, 0.055), (0.045, 0.036), (0.034, 0.028)], 9), "hide", "b87844")
    head.add(blob(0.05, 0.04, 0.036, 2), "wet", "0c0606", place((0, -0.28, 0.58)))
    head.add(tube([(0, -0.12, 0.535), (0, -0.2, 0.52), (0, -0.23, 0.52)], [(0.045, 0.014), (0.03, 0.01), 0.004], 7), "hide", "6a3018")
    for s in (-1, 1):
        head.add(blob(0.06, 0.035, 0.062, 2), "ember", "ffc838", place((s * 0.058, -0.125, 0.63), (0, s * 20, 0)))
        head.add(blob(0.018, 0.012, 0.044, 1), "wet", "0c0606", place((s * 0.058, -0.145, 0.63)))
        head.add(tube([(s * 0.08, 0.01, 0.65), (s * 0.17, 0.05, 0.7), (s * 0.23, 0.09, 0.67)], [(0.045, 0.018), (0.034, 0.012), 0.002], 6), "hide", "8a4a28")
        head.add(tube([(s * 0.035, -0.22, 0.555), (s * 0.036, -0.225, 0.52)], [0.008, 0.001], 4), "wet", "f4ecd0")
    head.add(lathe([(0, 0), (0.07, 0.004), (0.075, 0.016), (0.03, 0.02), (0.03, 0.025), (0, 0.025)], 12, 0.1), "wet", "d8ceb0", place((0, -0.01, 0.69)))
    head.add(lathe([(0.028, 0), (0.026, 0.1), (0.02, 0.115), (0, 0.11)], 10, 0.08), "wet", "efe6cc", place((0, -0.01, 0.7), (4, 5, 0)))
    head.add(tube([(0.01, -0.015, 0.81), (0.012, -0.015, 0.85), (0.01, -0.01, 0.895)], [0.014, 0.018, 0.001], 7), "ember", "ffd050")
    return [body, left, right, head]


def grub():
    """Fat, pale and helpful. Eats what is on the bones and leaves the bones."""
    body, left, right, head = Node("moves"), Node("left"), Node("right"), Node("head")
    fat = lambda q: mix("a07a50", "f0e0b4", q.z * 3.2)  # noqa: E731
    for k in range(7):
        r = 0.3 - 0.018 * abs(k - 2.2) ** 1.6
        body.add(blob(r, 0.2, r * 0.92, 2, 0.03), "wet", fat, place((0.015 * math.sin(k * 2), -0.2 + k * 0.12, r * 0.46)))
    for k in range(16):
        s = -1 if k % 2 else 1
        y = -0.24 + k * 0.05
        body.add(tube([(s * 0.1, y, 0.22), (s * 0.17, y + 0.03, 0.3)], [0.006, 0.001], 3), "hide", "6a4a2c")
    for k in range(6):
        for s in (-1, 1):
            nd = left if (k + (s > 0)) % 2 else right
            y = -0.25 + k * 0.1
            nd.add(tube([(s * 0.08, y, 0.08), (s * 0.13, y - 0.02, 0.0)], [0.026, 0.01], 5), "hide", "7a4a28")
    head.add(blob(0.22, 0.17, 0.19, 2, 0.04), "hide", "8a4a20", place((0, -0.32, 0.15)))
    for s in (-1, 1):
        head.add(blob(0.06, 0.05, 0.065, 2), "wet", "0a0604", place((s * 0.06, -0.385, 0.19)))
        head.add(blob(0.018, 0.014, 0.018, 1), "ember", "ffffff", place((s * 0.05, -0.408, 0.205)))
        head.add(tube([(s * 0.06, -0.37, 0.1), (s * 0.085, -0.45, 0.08), (s * 0.015, -0.475, 0.07)], [0.022, 0.017, 0.002], 6), "hide", "3a1c0c")
    head.add(lathe([(0.09, 0), (0.094, 0.012), (0.06, 0.05), (0, 0.066)], 12, 0.08), "cloth", "c8b890", place((0, -0.3, 0.235), (8, 0, 0)))  # an undertaker's cap
    return [body, left, right, head]


def troll():
    """Nobody hired him for his conversation. Belly first, moss on his back, a tree in his hand, somebody's curtain round his waist."""
    body, left, right, head = Node("moves"), Node("left"), Node("right"), Node("head")
    skin = lambda q: mix("3c4a34", "8c9a74", q.z * 0.55 + 0.15 * math.sin(q.x * 17 + q.z * 13) - 0.25 * q.y)  # noqa: E731
    body.add(blob(0.84, 0.7, 0.78, 4, 0.06, 1), "hide", skin, place((0, -0.04, 0.92)))  # belly
    body.add(blob(0.96, 0.56, 0.56, 4, 0.08, 2), "hide", skin, place((0, 0.1, 1.3)))  # shoulders
    body.add(blob(0.36, 0.05, 0.04, 2), "hide", "2c3626", place((0, -0.385, 0.82)))  # navel, and the fold over it
    for _ in range(46):  # moss down his back
        a, z = random.uniform(-1.1, 1.1), random.uniform(0.85, 1.55)
        at = (0.4 * math.sin(a), 0.1 + 0.26 * math.cos(a), z)
        body.add(tube([at, (at[0] * 1.12, at[1] + 0.06, z - random.uniform(0.03, 0.12))], [0.03, 0.001], 4), "hide", random.choice(["4c6a24", "6a8a34", "3a4c1c"]))
    for x, y, z in ((0.2, -0.33, 1.05), (-0.24, -0.3, 0.98), (-0.1, -0.2, 1.42), (0.33, -0.16, 1.38)):
        body.add(blob(0.07, 0.05, 0.07, 2), "hide", "a4a878", place((x, y, z)))
    body.add(lathe([(0.3, 0.42), (0.4, 0.5), (0.41, 0.72), (0.36, 0.78)], 18, 0.06), "cloth", lambda q: "b03830" if int(math.floor(math.atan2(q.y, q.x) * 3.2)) % 2 else "e0d0a8")  # striped curtain
    body.add(tube([(0.41 * math.cos(a), 0.36 * math.sin(a) - 0.02, 0.75) for a in [math.tau * i / 20 for i in range(21)]], 0.022, 6), "cloth", "c89a40")
    for s in (-1, 1):
        body.add(tube([(s * 0.2, 0.02, 0.6), (s * 0.24, -0.06, 0.34), (s * 0.23, 0.0, 0.08)], [(0.17, 0.17), (0.13, 0.14), (0.12, 0.13)], 10), "hide", skin)
        body.add(blob(0.27, 0.42, 0.15, 3, 0.05), "hide", skin, place((s * 0.24, -0.1, 0.075)))
        for t in range(3):
            body.add(blob(0.085, 0.1, 0.08, 2), "hide", "a4a878", place((s * 0.24 + (t - 1) * 0.085, -0.29, 0.045)))
    for s, nd in ((-1, left), (1, right)):
        nd.add(blob(0.36, 0.36, 0.36, 3, 0.06), "hide", skin, place((s * 0.47, 0.06, 1.34)))
        nd.add(tube([(s * 0.48, 0.05, 1.32), (s * 0.63, 0.0, 1.0), (s * 0.6, -0.17, 0.72)], [(0.14, 0.15), (0.115, 0.12), (0.125, 0.13)], 10), "hide", skin)
        nd.add(blob(0.27, 0.27, 0.25, 3, 0.06), "hide", skin, place((s * 0.6, -0.22, 0.62)))
        for t in range(4):
            nd.add(tube([(s * 0.6 + (t - 1.5) * 0.06, -0.33, 0.66), (s * 0.6 + (t - 1.5) * 0.058, -0.37, 0.58), (s * 0.6 + (t - 1.5) * 0.05, -0.29, 0.52)], 0.032, 6), "hide", "a4a878")
    bark = lambda q: mix("3a2414", "7a5634", 0.5 + 0.5 * math.sin(q.x * 40 + q.y * 9))  # noqa: E731
    right.add(tube([(0.62, 0.1, 0.5), (0.6, -0.22, 0.6), (0.57, -0.6, 0.76), (0.55, -0.9, 0.9)], [0.05, 0.07, 0.11, 0.14], 9), "wood", bark)
    right.add(blob(0.3, 0.16, 0.3, 2, 0.05), "wood", "b08a58", place((0.545, -0.93, 0.915)))
    for a, y, z in ((0.4, -0.66, 0.8), (2.4, -0.78, 0.84), (4.2, -0.52, 0.72)):
        right.add(tube([(0.57, y, z), (0.57 + 0.22 * math.cos(a), y - 0.06, z + 0.22 * math.sin(a))], [0.035, 0.012], 5), "wood", bark)
    head.add(blob(0.44, 0.44, 0.4, 4, 0.05, 3), "hide", skin, place((0, -0.24, 1.56)))
    head.add(blob(0.4, 0.2, 0.19, 3, 0.05), "hide", skin, place((0, -0.37, 1.42)))  # jaw
    head.add(tube([(-0.12, -0.462, 1.425), (-0.04, -0.478, 1.405), (0.05, -0.478, 1.405), (0.12, -0.46, 1.43)], 0.012, 5), "hide", "1c2016")
    head.add(tube([(0, -0.42, 1.62), (0, -0.55, 1.55), (0, -0.6, 1.46)], [(0.05, 0.05), (0.075, 0.07), (0.095, 0.08)], 9), "hide", lambda q: mix(skin(q), "a85a48", 0.45))  # the nose
    head.add(blob(0.05, 0.05, 0.05, 2), "hide", "a4a878", place((0.05, -0.66, 1.49)))
    head.add(tube([(-0.17, -0.41, 1.66), (0, -0.445, 1.64), (0.17, -0.41, 1.66)], 0.042, 7), "hide", skin)  # one brow does for both
    for s in (-1, 1):
        head.add(blob(0.06, 0.04, 0.05, 2), "ember", "ffc030", place((s * 0.095, -0.425, 1.595)))
        head.add(tube([(s * 0.19, -0.2, 1.58), (s * 0.32, -0.16, 1.62), (s * 0.42, -0.1, 1.56)], [(0.05, 0.08), (0.03, 0.07), 0.004], 7), "hide", skin)
    for k in range(7):  # three hairs and some friends
        x = (k - 3) * 0.03
        head.add(tube([(x, -0.2, 1.74), (x * 1.8, -0.17, 1.84), (x * 3.0, -0.1, 1.86)], [0.012, 0.008, 0.001], 4), "hide", "241c10")
    return [body, left, right, head]


p.PROPS = {
    "troll": (troll, (1.5, 1.45, 1.95)),
    "kobold": (kobold, (0.55, 0.8, 1.0)),
    "grub": (grub, (0.65, 0.25, 0.4)),
    "golem": (golem, (0.95, 1.5, 1.85)),
    "fire": (lambda: elemental(True), (0.7, 1.2, 1.7)),
    "ice": (lambda: elemental(False), (0.7, 1.2, 1.7)),
    "wolf": (wolf, (1.0, 1.0, 1.3)),
    "bear": (bear, (1.1, 0.9, 1.4)),
    "ghost": (ghost, (0.7, 1.3, 1.5)),
    "spider": (spider, (0.75, 0.5, 0.65)),
}
p.names_of = lambda _: ["moves", "left", "right", "head"]
_check = p.check
# A head is meant to be up in the air, a ghost altogether, and it is meant to be pale.
p.check = lambda prop, folder: [w for w in _check(prop, folder) if not (w.startswith("head floats") or (prop in ("ghost", "golem", "fire", "ice", "kobold", "grub", "troll")) and ("floats" in w or "grey" in w))]

if __name__ == "__main__":
    try:
        p.main(sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else [])
    except SystemExit:
        raise
    except BaseException:  # Blender would print this and still end with 0
        import traceback

        traceback.print_exc()
        sys.exit(1)
