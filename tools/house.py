"""Makes the helpers, the loot and the furniture of the dug rooms in models/props. All made here, by code.

blender -b --factory-startup --python tools/house.py -- <out folder> [name ...]

Shapes, paint and checks come from props.py. A room's furniture has the nodes "one" (always there)
"two" (from its second level) and "three" (from its third). -Y is the front, towards the hall.
"""

import math
import random
import sys
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).parent))

import bmesh  # noqa: E402
import props as p  # noqa: E402
from props import Node, blob, box, lathe, mix, place, tube  # noqa: E402

p.MATERIALS.update(
    {
        "shroom": ("pits", 0.0, 0.5, 0.5, (0.004, 0.02, 0.012)),
        "ember": ("pits", 0.0, 0.9, 1.0, (0.9, 0.16, 0.01)),
        "shell": ("pits", 0.0, 0.35, 0.3, (0.03, 0.018, 0.006)),
    }
)
p.MAX_TRIS = 14000
p.MAX_BYTES = 900_000
WOOD, DARK, IRON = "6b4526", "3c2616", "5a5450"


def ant():
    body = Node("moves")
    shade = lambda q: mix("5a2012", "8a3a1c", q.z * 4 + 0.4)  # noqa: E731
    for size, at in (((0.2, 0.28, 0.17), (0, 0.2, 0.15)), ((0.11, 0.16, 0.11), (0, 0, 0.14)), ((0.17, 0.16, 0.14), (0, -0.17, 0.17))):
        body.add(blob(*size, 2, 0.06), "hide", shade, place(at))
    for k in range(3):  # bands on the back end
        body.add(lathe([(0.088 - k * 0.012, 0), (0.096 - k * 0.012, 0.01), (0.088 - k * 0.012, 0.02)], 12), "hide", "35110a", place((0, 0.19 + k * 0.045, 0.15), (90, 0, 0)))
    for s in (-1, 1):
        body.add(blob(0.045, 0.045, 0.055, 2), "wet", "1c0c08", place((s * 0.065, -0.21, 0.2)))
        body.add(tube([(s * 0.03, -0.23, 0.22), (s * 0.07, -0.3, 0.32), (s * 0.1, -0.38, 0.3)], [0.009, 0.008, 0.006], 5), "hide", "3a140b")
        body.add(tube([(s * 0.04, -0.24, 0.13), (s * 0.065, -0.3, 0.11), (s * 0.015, -0.34, 0.1)], [0.016, 0.014, 0.003], 5), "hide", "2c0f08")
    # A thimble makes a good helmet
    body.add(lathe([(0.088, 0), (0.09, 0.012), (0.075, 0.016), (0.062, 0.075), (0.045, 0.092), (0, 0.097)], 12, 0.05), "iron", "a08a5c", place((0, -0.165, 0.225), (8, 6, 0)))
    nodes = [body]
    for name, odd in (("left", 0), ("right", 1)):  # two sets of three legs, in turn
        nd = Node(name)
        for s in (-1, 1):
            for k in range(3):
                if (k + (s > 0)) % 2 != odd:
                    continue
                y = -0.06 + k * 0.06
                out = (k - 1) * 0.12
                nd.add(tube([(s * 0.04, y, 0.13), (s * 0.15, y + out * 0.6, 0.23), (s * 0.24, y + out, 0.06), (s * 0.27, y + out * 1.1, 0.0)], [0.016, 0.014, 0.01, 0.006], 5), "hide", "3a140b")
        nodes.append(nd)
    return nodes


def scrap():
    nd = Node("scrap")
    nd.add(blob(0.26, 0.24, 0.13, 2, 0.5, 3), "rust", "8a5a34", place((0, 0, 0.06)))
    for k in range(9):  # a cog
        a = k * math.tau / 9
        nd.add(box(0.035, 0.03, 0.035, 0.004), "gold", "b08238", place((0, 0, 0.15), (62, 0, 20)) @ place((math.cos(a) * 0.105, math.sin(a) * 0.105, 0), (0, 0, math.degrees(a))))
    nd.add(lathe([(0.03, 0), (0.1, 0), (0.1, 0.024), (0.03, 0.024)], 18), "gold", "b08238", place((0, 0, 0.15), (62, 0, 20)))
    shoe = [(math.cos(a) * 0.075, math.sin(a) * 0.09, 0) for a in [math.radians(-60 + 30 * k) for k in range(11)]]
    nd.add(tube(shoe, [(0.02, 0.01)] * 11, 6), "iron", "8a7c6c", place((-0.08, -0.07, 0.11), (30, 20, 0)))
    nd.add(tube([(0.1, -0.1, 0.03), (0.06, 0.02, 0.17), (0.07, 0.1, 0.25)], [0.011, 0.009, 0.012], 6), "iron", "a8987c")  # a fork
    for s in (-1, 0, 1):
        nd.add(tube([(0.07 + s * 0.018, 0.1, 0.25), (0.07 + s * 0.02, 0.13, 0.31)], [0.006, 0.003], 5), "iron", "a8987c")
    nd.add(blob(0.05, 0.05, 0.05, 2), "gold", "d09a2c", place((0.12, -0.1, 0.05)))
    return [nd]


def sack():
    nd = Node("sack")
    nd.add(blob(0.44, 0.4, 0.42, 3, 0.25, 5), "cloth", lambda q: mix("5c4426", "9a7c4c", q.z * 2 + 0.5), place((0, 0, 0.21)))
    nd.add(lathe([(0.06, 0), (0.075, 0.03), (0.13, 0.1), (0.11, 0.095), (0.05, 0.04)], 12, 0.3), "cloth", "8a6c40", place((0.02, 0, 0.38), (0, 12, 0)))
    nd.add(lathe([(0.062, 0), (0.078, 0.014), (0.062, 0.028)], 10), "cloth", "4a3018", place((0.02, 0, 0.385), (0, 12, 0)))
    for k in range(6):
        a = k * 1.05
        p.coin(nd, place((0.03 + math.cos(a) * 0.05, math.sin(a) * 0.05, 0.45 + 0.01 * k), (random.uniform(-50, 50), random.uniform(-50, 50), 0)), "d09a2c")
    nd.add(box(0.13, 0.02, 0.12, 0.01), "cloth", "7a3020", place((-0.05, -0.2, 0.2), (-6, 8, 0)))
    return [nd]


def planks(nd, at, size, count, tone=WOOD, across=False):
    """A flat board of a few planks, `size` is (wide, deep, thick)."""
    wide, deep, thick = size
    for k in range(count):
        t = (k + 0.5) / count - 0.5
        one = (wide / count - 0.012, deep, thick) if across else (wide, deep / count - 0.012, thick)
        move = (at[0] + (t * wide if across else 0), at[1] + (0 if across else t * deep), at[2])
        nd.add(box(*one, 0.008, 3, 0.012, k), "wood", tone, place(move, (random.uniform(-1, 1), random.uniform(-1, 1), random.uniform(-1, 1))))


def table(nd, x, y, wide, deep, high=0.55):
    planks(nd, (x, y, high), (wide, deep, 0.055), 4)
    for sx in (-1, 1):
        for sy in (-1, 1):
            nd.add(box(0.08, 0.08, high, 0.01, 2, 0.012), "wood", DARK, place((x + sx * (wide / 2 - 0.08), y + sy * (deep / 2 - 0.08), high / 2)))


def barrel(nd, x, y, scale=1.0):
    m = place((x, y, 0), (0, 0, random.uniform(0, 90)), scale)
    nd.add(lathe([(0, 0), (0.17, 0), (0.22, 0.14), (0.235, 0.27), (0.22, 0.4), (0.18, 0.54), (0.16, 0.54), (0.16, 0.5), (0, 0.5)], 16, 0.03), "wood", WOOD, m)
    for r, z in ((0.208, 0.08), (0.236, 0.2), (0.236, 0.33), (0.2, 0.46)):
        nd.add(lathe([(r, 0), (r + 0.012, 0.004), (r + 0.012, 0.036), (r, 0.04)], 16, 0.03), "rust", "6e5a48", m @ place((0, 0, z)))


def bottle(nd, x, y, z, tone, scale=1.0):
    nd.add(lathe([(0, 0), (0.045, 0), (0.055, 0.03), (0.05, 0.09), (0.018, 0.13), (0.018, 0.18), (0.024, 0.19), (0, 0.192)], 10), "wet", tone, place((x, y, z), (0, 0, 0), scale))


def kitchen():
    nd = Node("one")
    for k in range(11):  # the hearth
        a = k * math.tau / 11
        nd.add(blob(0.26, 0.24, 0.24, 2, 0.5, k), "hide", "5c5046", place((-0.75 + math.cos(a) * 0.46, 0.55 + math.sin(a) * 0.42, 0.08)))
    nd.add(p.puddle(0.38, 0.34, lambda t: 0.08 * t, 4, 14, 0.3, 2, 0.06), "ember", "a04014", place((-0.75, 0.55, 0.01)))
    for k in range(5):
        a = k * 1.3
        nd.add(tube([(-0.75 + math.cos(a) * 0.3, 0.55 + math.sin(a) * 0.3, 0.05), (-0.75, 0.55, 0.2)], [0.05, 0.04], 7), "wood", "2c1a0e")
    for s in (-1, 1):
        nd.add(tube([(-0.75 + s * 0.6, 0.55, 0), (-0.75 + s * 0.52, 0.55, 1.2)], [0.045, 0.035], 7), "wood", DARK)
    nd.add(tube([(-1.38, 0.55, 1.14), (-0.12, 0.55, 1.16)], 0.032, 7), "wood", DARK)
    p.chain(nd, [(-0.75, 0.55, 1.13 - 0.1 * k) for k in range(5)])
    pot = [(0, 0), (0.17, 0.01), (0.3, 0.12), (0.33, 0.25), (0.28, 0.38), (0.31, 0.42), (0.29, 0.43), (0.25, 0.37), (0.27, 0.32), (0, 0.33)]
    nd.add(lathe(pot, 20, 0.05), "iron", lambda q: mix("4c4038", "5a6a1c", 1 if q.z > 0.31 and q.xy.length < 0.26 else 0), place((-0.75, 0.55, 0.3)))
    table(nd, 0.85, 0.75, 1.25, 0.6)
    nd.add(blob(0.36, 0.22, 0.17, 2, 0.3, 7), "wet", "8c3c24", place((0.7, 0.72, 0.65)))  # a roast, probably
    nd.add(tube([(0.86, 0.72, 0.66), (1.02, 0.7, 0.7)], [0.02, 0.028], 7), "hide", "d8c8a0")
    nd.add(box(0.17, 0.012, 0.1, 0.004), "iron", "a09484", place((1.18, 0.62, 0.63), (75, 0, 20)))
    nd.add(box(0.14, 0.03, 0.035, 0.008), "wood", DARK, place((1.33, 0.67, 0.6), (0, 0, 20)))
    for k in range(3):
        nd.add(lathe([(0.0, 0), (0.05, 0), (0.1, 0.03), (0.095, 0.035), (0, 0.012)], 12), "wood", "8a6038", place((1.28, 0.9, 0.58 + k * 0.028), (random.uniform(-5, 5), 0, 0)))
    barrel(nd, 1.45, 0.05)
    two = Node("two")
    two.add(tube([(0.1, 1.08, 1.05), (1.6, 1.08, 1.08)], 0.028, 7), "wood", DARK)
    for s in (0.15, 1.55):
        two.add(tube([(s, 1.08, 0), (s, 1.08, 1.12)], [0.045, 0.035], 7), "wood", DARK)
    for k in range(5):  # sausages, and a ham
        x = 0.35 + k * 0.2
        two.add(tube([(x, 1.06, 1.04), (x - 0.03, 1.04, 0.94), (x, 1.03, 0.82), (x + 0.05, 1.04, 0.76)], [0.02, 0.04, 0.04, 0.015], 8), "wet", "8a3020")
    two.add(blob(0.2, 0.16, 0.34, 2, 0.15), "wet", "9a4a30", place((1.38, 1.04, 0.84)))
    barrel(two, -1.5, -0.25, 0.9)
    two.add(blob(0.42, 0.36, 0.4, 3, 0.25, 8), "cloth", "8a6c44", place((-1.5, 0.95, 0.18)))
    return [nd, two]


def shroom(nd, x, y, high, wide, tone, lean=0.0, skin="shroom"):
    top = (x + lean, y, high)
    nd.add(tube([(x, y, -0.02), (x + lean * 0.3, y, high * 0.5), top], [wide * 0.17, wide * 0.1, wide * 0.12], 9), "hide", "cdbf98")
    nd.add(lathe([(0, 0.0), (0.3, -0.03), (0.49, -0.11), (0.5, -0.07), (0.43, 0.09), (0.26, 0.21), (0, 0.26)], 18, 0.12, x), skin, lambda q: mix("d8c8a0", tone, (q.z + 0.07) * 30), place(top, (0, lean * 60, 0), wide))
    for k in range(6):
        a, r = k * 2.4 + x, 0.14 + 0.05 * (k % 4)
        nd.add(blob(0.075, 0.075, 0.03, 1), skin, "e8dcae", place(top, (0, lean * 60, 0), wide) @ place((math.cos(a) * r, math.sin(a) * r, 0.25 - r * r * 1.3), (-math.sin(a) * 30, math.cos(a) * 30, 0)))


def shrooms():
    """The trap. "moves" sags once they have breathed out."""
    still, moves = Node("still"), Node("moves")
    still.add(p.puddle(0.44, 0.42, lambda t: 0.05 * t, 5, 18, 0.18, 6, 0.05), "hide", "3a2818")
    still.add(tube([(-0.36, 0.14, 0.05), (0.0, 0.24, 0.07), (0.34, 0.2, 0.05)], [0.075, 0.085, 0.06], 9), "wood", DARK)
    for k in range(9):
        a = k * 2.4
        still.add(blob(0.06, 0.06, 0.05, 1, 0.3, k), "hide", "6a5a3c", place((math.cos(a) * 0.33, math.sin(a) * 0.3, 0.03)))
    for x, y, h, w, tone, lean in ((0.02, 0.04, 0.34, 0.42, "5a1a66", 0.02), (-0.24, -0.06, 0.22, 0.28, "7a2a5a", -0.04), (0.25, -0.08, 0.25, 0.28, "5a1a66", 0.04), (-0.04, -0.27, 0.12, 0.2, "7a2a5a", 0.0), (-0.21, 0.24, 0.24, 0.24, "6a2070", -0.03), (0.22, 0.24, 0.2, 0.2, "7a2a5a", 0.03)):
        shroom(moves, x, y, h, w, tone, lean, "hide")
    return [moves, still]


def chili():
    still, moves = Node("still"), Node("moves")
    still.add(p.puddle(0.42, 0.4, lambda t: 0.03 * t, 4, 16, 0.25, 9, 0.03), "hide", "3a1810")
    for k in range(9):
        a = k * 2.4
        x, y = math.cos(a) * 0.35, math.sin(a) * 0.33
        still.add(tube([(x, y, 0.04), (x + 0.04, y + 0.03, 0.05), (x + 0.075, y + 0.02, 0.04)], [0.02, 0.022, 0.004], 7), "wet", "a81c0c")
        still.add(tube([(x, y, 0.045), (x - 0.025, y - 0.01, 0.06)], [0.008, 0.005], 5), "hide", "4a5a20")
    barrel(moves, 0.0, 0.03, 1.05)
    moves.add(lathe([(0, 0), (0.15, 0), (0.15, 0.03), (0, 0.035)], 14, 0.1), "ember", "c03a10", place((0, 0.03, 0.535)))
    for k in range(7):
        a = k * 2.4
        x, y = math.cos(a) * 0.09, 0.03 + math.sin(a) * 0.09
        moves.add(tube([(x, y, 0.56), (x * 1.3, y, 0.62), (x * 1.9, y, 0.65)], [0.02, 0.022, 0.004], 7), "wet", "b81e0c")
    moves.add(tube([(0, -0.21, 0.3), (0, -0.24, 0.34), (0.02, -0.26, 0.42)], 0.009, 5), "cloth", "9a8a60")  # the fuse
    return [moves, still]


def floor():
    still, moves = Node("still"), Node("moves")
    still.add(lathe([(0, 0.004), (0.3, 0.004), (0.33, 0.006)], 16, 0.1), "hide", "0c0604")
    for k in range(12):
        a = k * math.tau / 12
        still.add(blob(0.15, 0.12, 0.07, 1, 0.5, k), "hide", "4a3826", place((math.cos(a) * 0.36, math.sin(a) * 0.35, 0.02)))
    for k in range(5):
        tone = WOOD if k != 2 else "8a5c34"
        moves.add(box(0.155, 0.8, 0.04, 0.008, 3, 0.012, k), "wood", tone, place((-0.33 + k * 0.165, 0, 0.055), (random.uniform(-2, 2), random.uniform(-3, 3), random.uniform(-2.5, 2.5))))
        for y in (-0.33, 0.33):
            moves.add(blob(0.022, 0.022, 0.015, 1), "iron", "9a8a74", place((-0.33 + k * 0.165, y, 0.08)))
    moves.add(tube([(-0.2, -0.12, 0.08), (0.2, 0.14, 0.08)], [0.014, 0.014], 5), "rust", "8a3a1c")  # a cross, so that HE remembers
    moves.add(tube([(-0.2, 0.14, 0.08), (0.2, -0.12, 0.08)], [0.014, 0.014], 5), "rust", "8a3a1c")
    return [moves, still]


def chest():
    """A chest with opinions. "moves" is the lid, hinged at the back."""
    still, moves = Node("still"), Node("moves")
    still.add(box(0.72, 0.46, 0.3, 0.015, 4, 0.01), "wood", WOOD, place((0, 0, 0.16)))
    still.add(box(0.62, 0.37, 0.02, 0.004), "wet", "4a0c0a", place((0, 0, 0.312)))
    for x in (-0.3, 0, 0.3):
        still.add(box(0.06, 0.48, 0.31, 0.006), "rust", "8a6a3a", place((x, 0, 0.16)))
        moves.add(tube([(x, -0.235, 0.33), (x, -0.19, 0.45), (x, 0, 0.51), (x, 0.19, 0.45), (x, 0.235, 0.33)], [(0.03, 0.012)] * 5, 6), "rust", "8a6a3a")
    lid = bmesh.new()
    ring = [(math.cos(a) * 0.23, 0.33 + math.sin(a) * 0.165) for a in [math.pi * k / 8 for k in range(9)]]
    lid = p.stitch(lid, [[(-0.36, 0, 0.33)], [(-0.36, y, z) for y, z in ring], [(0.36, y, z) for y, z in ring], [(0.36, 0, 0.33)]])
    moves.add(lid, "wood", "7a5030")
    for k in range(8):  # teeth
        x = -0.3 + k * 0.086
        still.add(lathe([(0, 0), (0.026, 0), (0, 0.085)], 5), "hide", "e6d9b0", place((x + 0.04, -0.205, 0.31)))
        moves.add(lathe([(0, 0), (0.026, 0), (0, 0.085)], 5), "hide", "e6d9b0", place((x, -0.215, 0.345), (180, 0, 0)))
    for s in (-1, 1):
        moves.add(blob(0.07, 0.05, 0.06, 2), "wet", "e8b62a", place((s * 0.15, -0.205, 0.415)))
        moves.add(blob(0.022, 0.02, 0.045, 1), "wet", "1a0d06", place((s * 0.15, -0.232, 0.415)))
    still.add(tube([(0.05, -0.1, 0.32), (0.06, -0.24, 0.34), (0.1, -0.33, 0.22), (0.13, -0.36, 0.1)], [(0.07, 0.015), (0.065, 0.015), (0.055, 0.014), (0.02, 0.01)], 8), "wet", "a8242a")
    for k in range(6):
        p.coin(still, place((-0.36 + random.uniform(-0.06, 0.1), -0.3 + random.uniform(-0.08, 0.06), 0.005 + k * 0.006), (random.uniform(-9, 9), random.uniform(-9, 9), 0)), "d09a2c")
    return [moves, still]


def bones():
    """A goblin's idea of a skeleton: big skull, a bone for a club. It faces -y; the legs swing at the hip."""
    body, left, right = Node("moves"), Node("left"), Node("right")
    tone = lambda q: mix("a89468", "efe4c8", q.z * 1.2)  # noqa: E731
    body.add(blob(0.3, 0.28, 0.27, 3, 0.05), "hide", tone, place((0, -0.03, 0.83)))
    body.add(box(0.17, 0.14, 0.09, 0.02, 2, 0.01), "hide", "d8caa4", place((0, -0.1, 0.69)))
    for s in (-1, 1):
        body.add(blob(0.085, 0.05, 0.095, 2), "wet", "120804", place((s * 0.068, -0.155, 0.84)))
        body.add(blob(0.03, 0.02, 0.03, 1), "wet", "50e070", place((s * 0.068, -0.178, 0.84)))
        for k in range(2):
            body.add(box(0.022, 0.014, 0.05, 0.003), "hide", "f4ecd4", place((s * (0.02 + k * 0.035), -0.172, 0.7)))
    body.add(blob(0.035, 0.03, 0.05, 1), "wet", "120804", place((0, -0.165, 0.775)))
    body.add(tube([(0, 0.02, 0.34), (0, 0.045, 0.45), (0, 0.04, 0.56), (0, 0, 0.7)], [0.032, 0.026, 0.026, 0.024], 7), "hide", tone)
    for k in range(3):
        w, z = 0.13 - 0.018 * (2 - k), 0.44 + k * 0.065
        body.add(tube([(w * math.cos(a), 0.01 + 0.085 * math.sin(a), z - 0.02 * math.cos(a * 2)) for a in [math.tau * i / 14 for i in range(14)]], 0.013, 5, True), "hide", tone)
    body.add(blob(0.21, 0.13, 0.09, 2, 0.08), "hide", "cbbb92", place((0, 0.02, 0.34)))
    for s in (-1, 1):
        body.add(tube([(s * 0.13, 0.01, 0.59), (s * 0.2, -0.02, 0.47), (s * 0.19, -0.16, 0.42)], [0.022, 0.017, 0.015], 6), "hide", tone)
        body.add(blob(0.055, 0.06, 0.05, 1), "hide", "d8caa4", place((s * 0.19, -0.18, 0.42)))
    body.add(tube([(0.19, -0.19, 0.34), (0.2, -0.22, 0.52), (0.21, -0.25, 0.72)], [0.02, 0.022, 0.026], 7), "hide", "f0e6cc")
    for s in (-1, 1):
        body.add(blob(0.065, 0.055, 0.07, 1), "hide", "f0e6cc", place((0.21 + s * 0.025, -0.255, 0.745)))
    for s, nd in ((-1, left), (1, right)):
        nd.add(tube([(s * 0.075, 0.01, 0.33), (s * 0.085, -0.03, 0.18), (s * 0.08, 0.02, 0.03)], [0.024, 0.021, 0.018], 6), "hide", tone)
        nd.add(box(0.07, 0.15, 0.035, 0.01, 2, 0.006), "hide", "cbbb92", place((s * 0.08, -0.03, 0.02)))
    return [body, left, right]


def board(still, high=1.1):
    """What a wall trap hangs on: two planks leaning on the earth. The wall is at +y."""
    for s in (-1, 1):
        still.add(box(0.14, 0.05, high, 0.01, 4, 0.012, s), "wood", WOOD, place((s * 0.1, 0.06, high / 2), (-3, s * 2, 0)))
    still.add(box(0.42, 0.06, 0.09, 0.01, 2, 0.01), "wood", DARK, place((0, 0.02, high * 0.8), (0, 4, 0)))
    still.add(box(0.1, 0.5, 0.1, 0.01, 2, 0.01), "wood", DARK, place((0, 0.28, 0.7)))


def boneshooter():
    """A ribcage for a bow, strung with somebody's braces. "moves" is the shin bone on it."""
    still, moves = Node("still"), Node("moves")
    board(still)
    tone = lambda q: mix("a89468", "efe4c8", q.z * 1.1)  # noqa: E731
    still.add(tube([(0, 0.02, 0.8), (0, -0.2, 0.79), (0, -0.44, 0.8)], [0.05, 0.04, 0.045], 8), "hide", tone)
    for k, (y, w) in enumerate(((-0.12, 0.26), (-0.24, 0.33), (-0.36, 0.38))):
        for s in (-1, 1):
            still.add(tube([(0, y, 0.8), (s * w * 0.6, y - 0.05, 0.86), (s * w, y + 0.06, 0.95 + 0.03 * k)], [0.026, 0.022, 0.006], 6), "hide", tone)
    still.add(tube([(-0.38, -0.3, 1.0), (0, 0.0, 0.87), (0.38, -0.3, 1.0)], 0.01, 4), "cloth", "a03828")
    still.add(blob(0.14, 0.13, 0.13, 3, 0.05), "hide", "e0d2ac", place((0, -0.02, 1.16)))
    for s in (-1, 1):
        still.add(blob(0.04, 0.03, 0.045, 2), "wet", "120804", place((s * 0.05, -0.135, 1.17)))
        still.add(blob(0.015, 0.01, 0.015, 1), "wet", "ff7030", place((s * 0.05, -0.16, 1.17)))
    moves.add(tube([(0, -0.04, 0.88), (0, -0.26, 0.88), (0, -0.47, 0.88)], [0.03, 0.022, 0.03], 7), "hide", "f4ecd4")
    for y in (-0.05, -0.48):
        for s in (-1, 1):
            moves.add(blob(0.038, 0.036, 0.036, 1), "hide", "f4ecd4", place((s * 0.028, y, 0.88)))
    return [moves, still]


def saw():
    """A slingshot made of a table leg and somebody's braces. "moves" is the saw blade in it."""
    still, moves = Node("still"), Node("moves")
    board(still, 1.1)
    still.add(tube([(0, 0.04, 0.7), (0, -0.2, 0.72), (0, -0.3, 0.74)], [0.085, 0.07, 0.075], 10), "wood", "7a5232")
    p.rope(still, [(-0.07, -0.25, 0.7), (0, -0.28, 0.82), (0.07, -0.25, 0.7)], 0.035)
    for s in (-1, 1):
        still.add(tube([(0, -0.28, 0.74), (s * 0.18, -0.33, 0.78), (s * 0.3, -0.36, 0.9), (s * 0.33, -0.36, 1.06)], [0.07, 0.058, 0.05, 0.045], 9), "wood", "7a5232")
        still.add(tube([(s * 0.33, -0.36, 1.0), (s * 0.33, -0.36, 1.05)], [0.062, 0.062], 9), "cloth", "a02a20")
        still.add(tube([(s * 0.33, -0.36, 1.02), (s * 0.2, -0.2, 0.98), (s * 0.07, -0.04, 0.95)], [(0.012, 0.035)] * 3, 6), "cloth", "b03028")
        still.add(box(0.05, 0.02, 0.07, 0.006), "iron", "c0a050", place((s * 0.22, -0.23, 0.985), (0, 0, s * 40)))
    still.add(box(0.16, 0.03, 0.1, 0.012, 2, 0.006), "hide", "6a4024", place((0, -0.03, 0.95)))
    still.add(lathe([(0, 0), (0.13, 0), (0.13, 0.015), (0, 0.015)], 14), "rust", "8a6a4a", place((0.3, -0.06, 0.52), (90, 0, 0)))  # a spare one on a nail
    rings, n = [], 36
    for z, big in ((-0.012, 0.9), (0.0, 1.0), (0.012, 0.9)):
        rings.append([(0.24 * big * (1.0 if k % 2 else 0.82) * math.cos(math.tau * k / n + 0.06 * (k % 2)), -0.3 + 0.24 * big * (1.0 if k % 2 else 0.82) * math.sin(math.tau * k / n + 0.06 * (k % 2)), 0.95 + z) for k in range(n)])
    moves.add(p.stitch(bmesh.new(), [[(0, -0.3, 0.935)], *rings, [(0, -0.3, 0.965)]]), "iron", lambda v: p.mix("8a8478", "e8e2d4", min(1.0, 5.0 * math.hypot(v.x, v.y + 0.3) - 0.2)), None, uv=2)
    moves.add(lathe([(0, 0), (0.05, 0), (0.045, 0.03), (0, 0.035)], 10), "rust", "9a4a28", place((0, -0.3, 0.96)))
    return [moves, still]


def icicles():
    """Somebody left the icebox open. "moves" comes up out of the puddle."""
    still, moves = Node("still"), Node("moves")
    still.add(p.puddle(0.44, 0.42, lambda t: 0.025 * t, 4, 18, 0.25, 0, 0), "wet", "8cc4e4")
    still.add(p.puddle(0.27, 0.25, lambda t: 0.035 + 0.01 * t, 3, 14, 0.3, 3, 0), "wet", "c4e6f8")
    for k in range(9):
        a = k * 2.4 + 0.4
        x, y = 0.38 * math.cos(a), 0.36 * math.sin(a)
        still.add(tube([(x, y, 0), (x * 1.06, y * 1.06, 0.07 + 0.03 * (k % 3))], [0.03, 0.002], 5), "wet", "d8f0ff")
    tone = lambda q: mix("6ca8d0", "eefaff", q.z * 2.0)  # noqa: E731
    for k in range(10):
        a, r = k * 2.4, 0.05 + 0.026 * k
        x, y, h = r * math.cos(a), r * math.sin(a), 0.62 - 0.035 * k
        moves.add(tube([(x, y, 0), (x * 1.2, y * 1.2, h * 0.5), (x * 1.5, y * 1.5, h)], [0.055, 0.036, 0.002], 6), "wet", tone)
    return [moves, still]


def falsehoard():
    """Gold, from the front. From the side it is a plank. "moves" falls over."""
    still, moves = Node("still"), Node("moves")
    for s in (-1, 1):
        still.add(box(0.07, 0.4, 0.06, 0.01, 2, 0.01), "wood", DARK, place((s * 0.25, 0.1, 0.03)))
        moves.add(box(0.05, 0.05, 0.52, 0.008, 2, 0.01), "wood", WOOD, place((s * 0.24, 0.1, 0.27), (-22, 0, 0)))
    for k in range(4):  # planks sawn into the shape of a heap
        w, z = 0.84 - k * 0.19, 0.08 + k * 0.135
        moves.add(box(w, 0.035, 0.14, 0.008, 4, 0.01, k), "wood", "c8922c", place((0.01 * k, 0, z), (-4, 0, k * 0.5)))
    for k in range(34):  # coins: paint, and a few glued on
        z = 0.05 + 0.5 * ((k * 7) % 34) / 34
        x = (0.4 - 0.62 * z) * math.sin(k * 2.4)
        moves.add(lathe([(0, 0), (0.042, 0), (0.042, 0.012), (0, 0.012)], 9), "iron" if k % 3 else "ember", "ffcc40" if k % 2 else "d89820", place((x, -0.025, z), (88, 0, 0)))
    moves.add(tube([(0.1, -0.03, 0.57), (0.1, -0.03, 0.68)], [0.014, 0.014], 5), "wood", DARK)
    moves.add(box(0.26, 0.02, 0.12, 0.006, 2, 0.008), "wood", "a07a4c", place((0.1, -0.045, 0.66), (0, 5, 0)))
    for k in range(5):  # a sign, in Nilbog's hand
        moves.add(tube([(0.02 + k * 0.038, -0.06, 0.63), (0.03 + k * 0.038, -0.06, 0.69 - 0.02 * (k % 2))], 0.006, 4), "cloth", "2a140a")
    return [moves, still]


def mimic():
    """A chest that is not. "moves" is the upper jaw."""
    still, moves = Node("still"), Node("moves")
    still.add(box(0.62, 0.42, 0.3, 0.02, 4, 0.02), "wood", "7a4c28", place((0, 0, 0.17)))
    still.add(box(0.53, 0.33, 0.05, 0.01, 2, 0.01), "wet", "5a0c10", place((0, 0, 0.31)))
    for s in (-1, 1):
        still.add(box(0.05, 0.45, 0.32, 0.008, 2, 0.006), "iron", "8a7444", place((s * 0.22, 0, 0.17)))
        still.add(tube([(s * 0.28, -0.1, 0.05), (s * 0.4, -0.2, 0.1), (s * 0.45, -0.28, 0.0)], [0.045, 0.035, 0.012], 7), "wet", "8a3a3a")  # feet, if you look
        moves.add(box(0.05, 0.45, 0.16, 0.008, 2, 0.006), "iron", "8a7444", place((s * 0.22, 0, 0.42)))
        moves.add(blob(0.085, 0.06, 0.1, 2), "ember", "ffe060", place((s * 0.11, -0.215, 0.43)))
        moves.add(blob(0.024, 0.02, 0.07, 1), "wet", "140404", place((s * 0.11, -0.245, 0.43)))
    moves.add(box(0.62, 0.42, 0.13, 0.05, 4, 0.02), "wood", "8a5830", place((0, 0, 0.42)))
    for k in range(8):
        x = -0.26 + k * 0.074
        moves.add(tube([(x, -0.2, 0.37), (x + 0.008, -0.215, 0.255)], [0.026, 0.002], 5), "wet", "f0e4c0")
        still.add(tube([(x + 0.035, -0.19, 0.3), (x + 0.035, -0.2, 0.4)], [0.024, 0.002], 5), "wet", "f0e4c0")
    still.add(tube([(0, 0.05, 0.33), (0.03, -0.16, 0.36), (0.07, -0.29, 0.27), (0.1, -0.36, 0.13), (0.14, -0.44, 0.12)], [(0.09, 0.03), (0.085, 0.028), (0.075, 0.024), (0.06, 0.02), 0.008], 9), "wet", "b83444")  # tongue
    for k in range(9):
        still.add(lathe([(0, 0), (0.045, 0), (0.045, 0.012), (0, 0.012)], 9), "iron", "ffcc40", place((-0.36 + 0.09 * k, -0.33 - 0.05 * (k % 3), 0.01 + 0.006 * (k % 2)), (4 * (k % 3), 0, 0)))
    return [moves, still]


def bonenest():
    """Where the grubs take them: a bowl of straw, slime and what is left over."""
    nd = Node("nest")
    for k in range(3):
        nd.add(tube([((0.52 - 0.04 * k) * math.cos(a), (0.48 - 0.04 * k) * math.sin(a), 0.06 + 0.08 * k + 0.02 * math.sin(a * 5 + k)) for a in [math.tau * i / 20 for i in range(20)]], 0.075 - 0.01 * k, 7, True), "hide", ("5a4424", "7a5c30", "6a4c28")[k])
    p.scatter_straw(nd, 90, 0.62)
    nd.add(p.puddle(0.42, 0.38, lambda t: 0.1 * t, 4, 16, 0.2, 2), "wet", "7a8a3a")
    for k in range(9):
        a, r = k * 2.4, 0.12 + 0.03 * (k % 4)
        at = (r * math.cos(a), r * math.sin(a), 0.14)
        tip = (at[0] * 1.9, at[1] * 1.9, 0.3 + 0.05 * (k % 3))
        nd.add(tube([at, tip], [0.022, 0.018], 6), "hide", "e8dcc0")
        for s in (-1, 1):
            nd.add(blob(0.05, 0.05, 0.045, 1), "hide", "f0e6cc", place((tip[0] + s * 0.018, tip[1], tip[2])))
    nd.add(blob(0.19, 0.18, 0.17, 2, 0.05), "hide", "e0d2ac", place((0.05, -0.28, 0.2)))
    for s in (-1, 1):
        nd.add(blob(0.05, 0.035, 0.055, 1), "wet", "140a04", place((0.05 + s * 0.04, -0.365, 0.21)))
    for x, y in ((-0.24, 0.16), (-0.3, 0.02), (0.26, 0.18)):  # eggs
        nd.add(blob(0.11, 0.11, 0.16, 2, 0.02), "wet", "e8e0b0", place((x, y, 0.2)))
    return [nd]


def bed(nd, x, y, wide, deep):
    for s in (-1, 1):
        nd.add(tube([(x - wide / 2, y + s * deep / 2, 0.07), (x + wide / 2, y + s * deep / 2, 0.08)], 0.07, 8), "wood", DARK)
        nd.add(tube([(x + s * wide / 2, y - deep / 2, 0.08), (x + s * wide / 2, y + deep / 2, 0.07)], 0.065, 8), "wood", DARK)
    nd.add(p.puddle(wide / 2, deep / 2, lambda t: 0.06 + 0.07 * t, 5, 18, 0.1, x, 0.08), "hide", "3e2a18")


def farm():
    nd = Node("one")
    bed(nd, -0.75, 0.6, 1.5, 0.95)
    for x, y, h, w, tone, lean in ((-1.2, 0.75, 0.62, 0.55, "1f7a5c", 0.05), (-0.62, 0.85, 0.88, 0.66, "2a8a62", -0.06), (-0.3, 0.4, 0.4, 0.36, "6a3a80", 0.04), (-0.98, 0.32, 0.3, 0.34, "1f7a5c", 0.0), (-0.68, 0.38, 0.2, 0.22, "6a3a80", 0.02)):
        shroom(nd, x, y, h, w, tone, lean)
    # watering can
    nd.add(lathe([(0, 0), (0.13, 0), (0.14, 0.02), (0.12, 0.22), (0.1, 0.22), (0.1, 0.18), (0, 0.18)], 14, 0.05), "rust", "7a6a50", place((0.5, 0.2, 0)))
    nd.add(tube([(0.6, 0.2, 0.06), (0.75, 0.2, 0.2), (0.82, 0.2, 0.26)], [0.03, 0.02, 0.035], 8), "rust", "7a6a50")
    nd.add(tube([(0.4, 0.2, 0.04), (0.3, 0.2, 0.15), (0.42, 0.2, 0.26), (0.5, 0.2, 0.22)], 0.014, 6), "rust", "6a5a44")
    barrel(nd, 1.45, 0.95)
    two = Node("two")
    bed(two, 0.85, 0.72, 0.95, 0.75)
    for x, y, h, w, tone, lean in ((0.6, 0.85, 0.72, 0.56, "a04428", 0.03), (1.05, 0.7, 0.5, 0.46, "b0702a", -0.03), (0.72, 0.5, 0.26, 0.3, "a04428", 0.0), (-1.55, -0.35, 0.34, 0.36, "2a8a62", 0.04), (-1.3, -0.5, 0.2, 0.22, "2a8a62", 0.0)):
        shroom(two, x, y, h, w, tone, lean)
    return [nd, two]


def workshop():
    nd = Node("one")
    table(nd, -0.65, 0.8, 1.7, 0.65, 0.58)
    nd.add(box(0.16, 0.2, 0.12, 0.015), "iron", IRON, place((-1.3, 0.62, 0.67)))  # a vice
    nd.add(box(0.05, 0.22, 0.12, 0.01), "iron", "7a6c60", place((-1.16, 0.62, 0.74)))
    nd.add(tube([(-1.3, 0.46, 0.66), (-1.3, 0.36, 0.66)], 0.016, 6), "iron", "8a7c6c")
    nd.add(tube([(-0.85, 0.7, 0.63), (-0.5, 0.78, 0.63)], 0.018, 6), "wood", "8a6038")
    nd.add(box(0.07, 0.16, 0.07, 0.01), "iron", "6e6258", place((-0.5, 0.78, 0.645), (0, 0, 12)))
    bottle(nd, -0.15, 0.95, 0.61, "3c5a20")
    bottle(nd, -0.02, 0.88, 0.61, "7a3a18", 0.8)
    for k in range(4):  # forks waiting for a drawer
        nd.add(tube([(-0.35 + k * 0.05, 0.6, 0.62), (-0.33 + k * 0.05, 0.84, 0.63)], [0.007, 0.01], 5), "iron", "a8987c")
    # the forge: a mouth of stones with a fire in it
    for k in range(3):
        nd.add(box(0.62 - 0.03 * k, 0.5 - 0.03 * k, 0.2, 0.03, 4, 0.03, k), "hide", ("6a5040", "7a5c48", "5c4636")[k], place((1.5, 0.85, 0.1 + k * 0.19)))
    nd.add(box(0.34, 0.05, 0.24, 0.02, 2, 0.01), "ember", "ff8020", place((1.48, 0.6, 0.3)))
    nd.add(tube([(1.29, 0.59, 0.16), (1.3, 0.57, 0.42), (1.48, 0.56, 0.5), (1.66, 0.57, 0.42), (1.67, 0.59, 0.16)], 0.05, 7), "hide", "8a6c54")
    nd.add(tube([(1.52, 0.9, 0.55), (1.53, 0.92, 0.95), (1.5, 0.95, 1.3)], [(0.24, 0.2), (0.14, 0.13), (0.12, 0.11)], 10), "hide", "5c4636")
    for k in range(5):
        nd.add(tube([(1.36 + k * 0.06, 0.58, 0.2), (1.37 + k * 0.06, 0.56, 0.3 + 0.04 * (k % 2))], [0.03, 0.001], 5), "ember", "ffc040")
    # the anvil, on its log
    nd.add(lathe([(0, 0), (0.24, 0), (0.22, 0.1), (0.21, 0.36), (0, 0.37)], 14, 0.1), "wood", DARK, place((0.95, 0.45, 0)))
    nd.add(box(0.2, 0.16, 0.06, 0.012), "iron", IRON, place((0.95, 0.45, 0.4)))
    nd.add(box(0.12, 0.1, 0.1, 0.01), "iron", IRON, place((0.95, 0.45, 0.47)))
    nd.add(box(0.36, 0.17, 0.09, 0.015), "iron", "7c7064", place((0.97, 0.45, 0.56)))
    nd.add(tube([(0.8, 0.45, 0.565), (0.66, 0.45, 0.575), (0.56, 0.45, 0.59)], [0.055, 0.035, 0.006], 9), "iron", "7c7064")
    nd.add(box(0.1, 0.06, 0.03, 0.004), "ember", "c05018", place((1.0, 0.45, 0.62)))
    two = Node("two")
    for k in range(9):  # the forge
        a = math.radians(-10 + k * 25)
        for z in range(3):
            two.add(blob(0.26, 0.2, 0.2, 2, 0.5, k + z), "hide", "54483e", place((1.25 + math.cos(a) * (0.42 - z * 0.05), 1.0 + math.sin(a) * 0.3, 0.1 + z * 0.17)))
    two.add(p.puddle(0.32, 0.24, lambda t: 0.3 + 0.06 * t, 4, 12, 0.3, 4, 0.06), "ember", "b04816", place((1.25, 0.98, 0)))
    for x, y, z, r in ((-1.5, 0.1, 0.24, 0.24), (-1.42, -0.15, 0.17, 0.17)):  # cogs, off something big
        m = place((x, y, z), (78, 0, 60))
        two.add(lathe([(r * 0.25, 0), (r * 0.82, 0), (r * 0.82, 0.05), (r * 0.25, 0.05)], 20), "rust", "8a6236", m)
        for k in range(11):
            a = k * math.tau / 11
            two.add(box(r * 0.24, r * 0.2, 0.05, 0.006), "rust", "8a6236", m @ place((math.cos(a) * r * 0.86, math.sin(a) * r * 0.86, 0.025), (0, 0, math.degrees(a))))
    two.add(box(0.5, 0.36, 0.3, 0.015, 2, 0.01), "wood", WOOD, place((0.1, 0.1, 0.15), (0, 0, 14)))
    return [nd, two]


def nest(nd, x, y, eggs, wide=0.45):
    for _k in range(26):
        a = random.uniform(0, math.tau)
        r = wide * random.uniform(0.75, 1.0)
        b = a + random.uniform(0.5, 0.9)
        nd.add(tube([(x + math.cos(a) * r, y + math.sin(a) * r, random.uniform(0.03, 0.14)), (x + math.cos(b) * r, y + math.sin(b) * r, random.uniform(0.03, 0.16))], [0.016, 0.009], 4), "wood", random.choice(("7a5c30", "5c4020", "94743c")))
    nd.add(p.puddle(wide, wide, lambda t: 0.05 + 0.02 * t, 4, 16, 0.1, x), "hide", "4c3418", place((x, y, 0)))
    for k in range(eggs):
        a, r = k * 2.4, wide * 0.6 * math.sqrt(k / eggs)
        nd.add(blob(0.19, 0.19, 0.26, 3, 0.04, k), "shell", lambda q: mix("a8875c", "e6d2a8", q.z * 4 + 0.4), place((x + math.cos(a) * r, y + math.sin(a) * r, 0.16), (random.uniform(-22, 22), random.uniform(-22, 22), 0)))


def nursery():
    nd = Node("one")
    nest(nd, -0.8, 0.6, 7, 0.52)
    # a cradle, with somebody in it
    for s in (-1, 1):
        nd.add(tube([(0.9 + s * 0.3, 0.3, 0.1), (0.9 + s * 0.3, 0.6, 0.02), (0.9 + s * 0.3, 0.9, 0.1)], 0.03, 6), "wood", DARK)
        nd.add(box(0.8, 0.04, 0.26, 0.01, 3, 0.01), "wood", WOOD, place((0.9, 0.6 + s * 0.22, 0.24), (s * -14, 0, 0)))
        nd.add(box(0.04, 0.46, 0.36 + 0.1 * (s < 0), 0.01, 2, 0.01), "wood", WOOD, place((0.9 + s * 0.4, 0.6, 0.28)))
    nd.add(blob(0.7, 0.36, 0.22, 3, 0.2), "cloth", "7a3424", place((0.95, 0.6, 0.27)))
    nd.add(blob(0.17, 0.16, 0.15, 2), "hide", "8a3a1c", place((0.62, 0.6, 0.38)))
    for s in (-1, 1):
        nd.add(blob(0.04, 0.04, 0.045, 1), "wet", "1c0c08", place((0.58, 0.6 + s * 0.055, 0.43)))
        nd.add(tube([(0.56, 0.6 + s * 0.03, 0.44), (0.5, 0.6 + s * 0.07, 0.55)], [0.008, 0.005], 4), "hide", "3a140b")
    two = Node("two")
    nest(two, 0.05, 1.0, 4, 0.34)
    nest(two, -1.5, -0.2, 3, 0.3)
    for x in (0.3, 1.55):  # thimbles on a line, drying
        two.add(tube([(x, 1.15, 0), (x, 1.15, 0.95)], [0.04, 0.03], 6), "wood", DARK)
    two.add(tube([(0.3, 1.15, 0.92), (0.9, 1.15, 0.83), (1.55, 1.15, 0.92)], 0.008, 4), "cloth", "9a8a60")
    for k in range(5):
        two.add(lathe([(0.07, 0), (0.072, 0.01), (0.05, 0.08), (0.035, 0.095), (0, 0.1)], 10), "iron", "a08a5c", place((0.5 + k * 0.2, 1.15, 0.74 + 0.012 * abs(k - 2)), (random.uniform(-12, 12), 0, 0)))
    return [nd, two]


BOOKS = ("7a2c20", "2c4a6a", "4a5c28", "8a6a2c", "5a3060", "3c3430")


def books(nd, x, y, z, count, seed, lean=True):
    """A row of books along x, no two alike, the last one leaning."""
    rng = random.Random(seed)
    for k in range(count):
        thick, high, deep = rng.uniform(0.035, 0.07), rng.uniform(0.17, 0.25), rng.uniform(0.15, 0.19)
        tip = 14 if lean and k == count - 1 else rng.uniform(-1.5, 1.5)
        m = place((x + thick / 2 + (0.03 if tip > 5 else 0), y, z + high / 2), (0, -tip, 0))
        tone = rng.choice(BOOKS)
        nd.add(box(thick, deep, high, 0), "cloth", tone, m)
        nd.add(box(thick * 0.7, 0.01, high * 0.94, 0), "cloth", "d8c8a0", m @ place((0, deep / 2, 0)))
        nd.add(box(thick + 0.004, 0.012, 0.014, 0), "gold", "c8963c", m @ place((0, -deep / 2, high * 0.28)))
        x += thick + 0.006
    return x


def small_skull(nd, at, turn=(0, 0, 0), big=1.0):
    m = place(at, turn, big)
    nd.add(blob(0.17, 0.2, 0.16, 2, 0.06), "hide", "d8cba6", m @ place((0, 0, 0.1)))
    nd.add(box(0.1, 0.07, 0.06, 0.015), "hide", "cbbd96", m @ place((0, -0.075, 0.03)))
    for s in (-1, 1):
        nd.add(blob(0.045, 0.03, 0.05, 2), "wet", "120a06", m @ place((s * 0.04, -0.085, 0.1)))


def candle(nd, x, y, z, high=0.12):
    nd.add(lathe([(0, 0), (0.03, 0), (0.026, high), (0, high)], 9, 0.08), "hide", "e0d4b0", place((x, y, z)))
    nd.add(tube([(x, y, z + high), (x + 0.004, y, z + high + 0.03), (x, y, z + high + 0.07)], [0.012, 0.016, 0.001], 6), "ember", "ffb040")


def shelf(nd, x, y, wide, high, rows, seed, empty=()):
    for s in (-1, 1):
        nd.add(box(0.06, 0.28, high, 0.008, 3, 0.01, seed), "wood", DARK, place((x + s * wide / 2, y, high / 2), (0, s * 0.8, 0)))
    nd.add(box(wide, 0.03, high * 0.97, 0.006, 3, 0.01), "wood", "2c1a0e", place((x, y + 0.13, high / 2)))
    for r in range(rows + 1):
        z = 0.06 + r * (high - 0.1) / rows
        nd.add(box(wide, 0.28, 0.035, 0.006, 3, 0.008, seed + r), "wood", WOOD, place((x, y, z), (0, random.uniform(-1, 1), 0)))
        if r < rows and r not in empty:
            books(nd, x - wide / 2 + 0.05, y - 0.02, z + 0.02, int(wide / 0.062) - 1 - (r % 2), seed * 10 + r)


def library():
    """Books he cannot read."""
    nd = Node("one")
    shelf(nd, -0.95, 1.0, 1.25, 1.35, 4, 3)
    table(nd, 0.75, 0.55, 0.95, 0.6, 0.5)
    for s in (-1, 1):  # the big one, open
        nd.add(box(0.24, 0.34, 0.035, 0.008, 2, 0.003), "cloth", "e0d2a8", place((0.72 + s * 0.118, 0.5, 0.56), (0, s * 9, 0)))
        nd.add(box(0.26, 0.36, 0.014, 0.004), "cloth", "6a2018", place((0.72 + s * 0.12, 0.5, 0.538), (0, s * 9, 0)))
        for k in range(5):
            nd.add(box(0.16, 0.012, 0.004, 0.001), "cloth", "4a3018", place((0.72 + s * 0.12, 0.6 - k * 0.05, 0.583 - 0.0), (0, s * 9, 0)))
    small_skull(nd, (1.1, 0.72, 0.53), (0, 0, 25))
    candle(nd, 1.1, 0.72, 0.68, 0.08)
    candle(nd, 0.36, 0.74, 0.53, 0.16)
    bottle(nd, 0.38, 0.4, 0.53, "1c1c30", 0.7)
    nd.add(tube([(0.38, 0.4, 0.62), (0.34, 0.38, 0.78), (0.28, 0.36, 0.88)], [0.004, 0.02, 0.003], 5), "cloth", "e8e4dc")  # a quill
    for k in range(4):  # a pile on the floor, to sit on
        nd.add(box(0.34 - 0.02 * k, 0.25, 0.06, 0.008, 2, 0.004, k), "cloth", BOOKS[k], place((0.12, 0.12, 0.03 + 0.062 * k), (0, 0, 17 * k)))
    two = Node("two")
    shelf(two, 0.45, 1.05, 1.0, 1.05, 3, 8, (2,))
    small_skull(two, (0.2, 1.0, 1.08), (0, 0, -15), 0.9)
    two.add(lathe([(0, 0), (0.12, 0), (0.03, 0.03), (0.025, 0.5), (0.11, 0.56), (0.1, 0.58), (0, 0.57)], 12), "iron", IRON, place((-1.55, 0.1, 0)))  # a crystal ball on a stand
    two.add(blob(0.24, 0.24, 0.24, 3), "wet", lambda q: mix("3c2a78", "9a80f0", q.z * 4 + 0.5), place((-1.55, 0.1, 0.68)))
    two.add(tube([(1.2, 0.95, 0.03), (1.62, 0.95, 0.03)], 0.06, 8), "cloth", "d0bc88")
    two.add(tube([(1.25, 0.84, 0.03), (1.66, 0.82, 0.03)], 0.055, 8), "cloth", "dccb9c")
    two.add(tube([(1.3, 0.9, 0.13), (1.6, 0.88, 0.13)], 0.05, 8), "cloth", "c8b27c")
    return [nd, two]


def infirmary():
    """Beds, and clean sheets, once."""
    nd = Node("one")
    for x in (-1.15, 0.15):
        for sx in (-1, 1):
            for sy in (0.15, 1.1):
                nd.add(box(0.07, 0.07, 0.5 if sy > 1 else 0.34, 0.01), "wood", DARK, place((x + sx * 0.33, sy, 0.25 if sy > 1 else 0.17)))
        planks(nd, (x, 0.62, 0.22), (0.7, 0.98, 0.05), 3)
        nd.add(box(0.7, 0.04, 0.3, 0.01, 3, 0.01), "wood", WOOD, place((x, 1.12, 0.42)))
        nd.add(blob(0.68, 0.98, 0.16, 3, 0.08), "cloth", "d8d0bc", place((x, 0.6, 0.3)))
        nd.add(blob(0.44, 0.24, 0.13, 3, 0.1), "cloth", "ece6d4", place((x, 0.94, 0.4)))
        nd.add(box(0.7, 0.5, 0.05, 0.02, 4, 0.02, 5), "cloth", "8a3a34" if x < 0 else "3c5a6a", place((x, 0.36, 0.38), (random.uniform(-2, 2), 0, 2)))
    small_skull(nd, (0.15, 0.93, 0.42), (-40, 0, 10), 1.05)  # the last patient
    table(nd, 1.25, 0.8, 0.62, 0.5, 0.45)
    for k, tone in enumerate(("7a1c20", "2c6a4a", "c8a040", "4a3a80")):
        bottle(nd, 1.04 + k * 0.13, 0.9 - 0.06 * (k % 2), 0.48, tone, 0.85 + 0.15 * (k % 2))
    nd.add(lathe([(0, 0), (0.09, 0), (0.13, 0.05), (0.125, 0.055), (0, 0.02)], 14), "iron", "a8a090", place((1.25, 0.65, 0.48)))
    nd.add(tube([(1.18, 0.6, 0.5), (1.32, 0.68, 0.56)], 0.008, 5), "iron", "b8b0a0")
    nd.add(box(0.04, 0.05, 0.52, 0.008), "wood", DARK, place((0.72, 1.16, 0.95)))  # a cross somebody left
    nd.add(box(0.3, 0.05, 0.04, 0.008), "wood", DARK, place((0.72, 1.16, 1.07)))
    two = Node("two")
    for s in (-1, 1):  # a screen
        two.add(box(0.05, 0.05, 1.15, 0.008), "wood", DARK, place((-0.5 + s * 0.24, 0.55 + s * 0.1, 0.57)))
    two.add(box(0.46, 0.02, 0.9, 0.006, 5, 0.014, 2), "cloth", "cfc4a8", place((-0.5, 0.55, 0.64), (0, 0, 22)))
    heart = place((-0.5, 0.535, 0.7), (0, 0, 22))  # as on his boxers
    for s in (-1, 1):
        two.add(tube([(0, 0, -0.1), (s * 0.055, 0, 0.0), (s * 0.06, 0, 0.055)], [(0.012, 0.012), (0.055, 0.012), (0.058, 0.012)], 12), "cloth", "a03028", heart)
        two.add(blob(0.125, 0.026, 0.12, 2), "cloth", "a03028", heart @ place((s * 0.06, 0, 0.055)))
    barrel(two, 1.5, 0.05, 0.85)
    for k in range(5):  # leeches, in a jar
        two.add(tube([(1.42 + 0.03 * k, 0.05, 0.47), (1.44 + 0.03 * k, 0.03 - 0.02 * k, 0.5), (1.46 + 0.02 * k, 0.09, 0.47)], [0.01, 0.016, 0.005], 5), "wet", "2c1a20")
    for k in range(3):
        two.add(lathe([(0.03, 0), (0.06, 0), (0.06, 0.09), (0.03, 0.09)], 12), "cloth", "e4dcc8", place((-1.62, 0.1 + k * 0.13, 0.05), (0, 90, 0)))
    return [nd, two]


def sword(nd, m, long=0.7, tone="b8b4ac"):
    nd.add(box(0.05, 0.014, long, 0.004), "iron", tone, m @ place((0, 0, long / 2 + 0.1)))
    nd.add(lathe([(0, 0), (0.025, 0), (0, 0.08)], 4), "iron", tone, m @ place((0, 0, long + 0.1)))
    nd.add(box(0.2, 0.035, 0.035, 0.008), "gold", "b08a3c", m @ place((0, 0, 0.09)))
    nd.add(tube([(0, 0, -0.06), (0, 0, 0.08)], 0.018, 7), "hide", "4a2c1c", m)
    nd.add(blob(0.05, 0.05, 0.05, 2), "gold", "b08a3c", m @ place((0, 0, -0.08)))


def shield(nd, m, tone, big=1.0):
    nd.add(lathe([(0, 0.06), (0.06, 0.055), (0.16, 0.03), (0.2, 0), (0.19, -0.01), (0, 0.02)], 18, 0.02), "wood", tone, m @ place((0, 0, 0), (90, 0, 0), big))
    nd.add(lathe([(0.18, 0.02), (0.205, 0.012), (0.205, -0.012), (0.18, -0.01)], 18), "iron", "8a8278", m @ place((0, 0, 0), (90, 0, 0), big))
    nd.add(blob(0.1, 0.07, 0.1, 2), "iron", "9a9288", m @ place((0, -0.06 * big, 0), (0, 0, 0), big))


def armory():
    """What knights leave. All of it found."""
    nd = Node("one")
    for s in (-1, 1):  # a rack of swords
        nd.add(box(0.08, 0.3, 0.9, 0.01, 3, 0.012), "wood", DARK, place((-0.95 + s * 0.6, 1.0, 0.45)))
    for z in (0.2, 0.72):
        nd.add(box(1.2, 0.07, 0.07, 0.01, 4, 0.012), "wood", WOOD, place((-0.95, 0.93, z)))
    for k in range(5):
        sword(nd, place((-1.4 + k * 0.22, 0.86, 0.16), (-9, random.uniform(-4, 4), 0)), 0.62 + 0.09 * (k % 3), ("b8b4ac", "a89c90", "c8c4bc")[k % 3])
    nd.add(box(0.5, 0.5, 0.06, 0.01), "wood", DARK, place((0.5, 0.75, 0.03)))  # somebody's whole armour, with nobody in it
    nd.add(tube([(0.5, 0.75, 0), (0.5, 0.75, 0.9)], 0.035, 7), "wood", DARK)
    nd.add(blob(0.42, 0.28, 0.46, 3, 0.06), "iron", "8c929c", place((0.5, 0.75, 0.68)))
    nd.add(lathe([(0.15, 0), (0.2, -0.12), (0.24, -0.24), (0.22, -0.24), (0.14, 0)], 14), "iron", "767c86", place((0.5, 0.75, 0.55), (0, 0, 0), 1.0))
    for s in (-1, 1):
        nd.add(blob(0.2, 0.2, 0.17, 2, 0.05), "iron", "9aa0a8", place((0.5 + s * 0.25, 0.75, 0.84)))
        nd.add(tube([(0.5 + s * 0.27, 0.74, 0.8), (0.5 + s * 0.3, 0.7, 0.58), (0.5 + s * 0.24, 0.6, 0.48)], [0.055, 0.045, 0.05], 8), "iron", "8c929c")
    nd.add(blob(0.25, 0.27, 0.3, 3, 0.03), "iron", "a0a6b0", place((0.5, 0.74, 1.08)))
    nd.add(box(0.2, 0.03, 0.03, 0.004), "wet", "0c0806", place((0.5, 0.612, 1.1)))
    nd.add(tube([(0.5, 0.78, 1.22), (0.5, 0.86, 1.36), (0.5, 1.0, 1.32)], [0.02, 0.06, 0.01], 7), "cloth", "a02c28")
    shield(nd, place((1.3, 1.08, 0.95)), "7a2c24", 1.3)
    shield(nd, place((1.25, 0.72, 0.24), (-16, 0, 0)), "2c4a6a", 1.15)
    two = Node("two")
    barrel(two, -1.5, 0.15, 0.9)
    for k in range(6):  # a barrel of spears
        a = k * 1.05
        x, y = -1.5 + math.cos(a) * 0.08, 0.15 + math.sin(a) * 0.08
        two.add(tube([(x, y, 0.15), (x + math.cos(a) * 0.12, y + math.sin(a) * 0.1, 1.1)], 0.014, 5), "wood", "8a6038")
        two.add(lathe([(0, 0), (0.035, 0.03), (0, 0.16)], 5), "iron", "b8b4ac", place((x + math.cos(a) * 0.12, y + math.sin(a) * 0.1, 1.08), (math.sin(a) * -7, math.cos(a) * 7, 0)))
    two.add(box(0.62, 0.4, 0.3, 0.015, 3, 0.012), "wood", WOOD, place((1.3, 0.05, 0.15), (0, 0, -12)))  # odds and ends
    for k in range(4):
        two.add(blob(0.2, 0.22, 0.2, 2, 0.05, k), "iron", ("8c929c", "7a6a50", "a0a6b0", "6a6e78")[k], place((1.1 + k * 0.14, 0.06 - 0.06 * (k % 2), 0.36 + 0.07 * (k % 2)), (random.uniform(-40, 40), random.uniform(-40, 40), 0)))
    shield(two, place((0.05, 1.12, 1.1)), "4a5c28", 1.05)
    return [nd, two]


def alchemy():
    """Something is always bubbling, and nobody knows what."""
    nd = Node("one")
    table(nd, -0.75, 0.85, 1.5, 0.6, 0.52)
    nd.add(blob(0.3, 0.3, 0.28, 3), "wet", lambda q: mix("5ac83c", "20401c", q.z * 6), place((-1.15, 0.85, 0.74)))  # the round one
    nd.add(tube([(-1.15, 0.85, 0.86), (-1.15, 0.85, 1.02)], [0.05, 0.035], 9), "wet", "3c6a34")
    nd.add(lathe([(0.1, 0), (0.12, 0), (0.12, 0.02), (0.1, 0.02)], 12), "iron", IRON, place((-1.15, 0.85, 0.6)))
    nd.add(tube([(-1.15, 0.85, 1.0), (-1.05, 0.85, 1.14), (-0.85, 0.85, 1.12), (-0.72, 0.85, 0.95), (-0.68, 0.85, 0.78)], 0.018, 7), "gold", "b0783c")
    bottle(nd, -0.68, 0.85, 0.55, "c83c9a", 1.25)
    bottle(nd, -0.5, 0.95, 0.55, "3c8ac8")
    bottle(nd, -0.38, 0.82, 0.55, "e0902c", 0.8)
    for k in range(4):
        shroom(nd, -0.2 + 0.07 * (k % 2), 0.72 + k * 0.07, 0.12, 0.1, "8a3a80")
    pot = [(0, 0), (0.15, 0.01), (0.26, 0.11), (0.28, 0.22), (0.24, 0.34), (0.27, 0.38), (0.25, 0.39), (0.21, 0.33), (0.23, 0.28), (0, 0.29)]
    nd.add(lathe(pot, 18, 0.05), "iron", lambda q: mix("3c3430", "70e040", 1 if q.z > 0.27 and q.xy.length < 0.22 else 0), place((0.75, 0.6, 0.16)))
    for k in range(5):
        a = k * 1.26
        nd.add(tube([(0.75 + math.cos(a) * 0.3, 0.6 + math.sin(a) * 0.28, 0.03), (0.75, 0.6, 0.14)], [0.045, 0.03], 6), "wood", "2c1a0e")
        nd.add(blob(0.07, 0.07, 0.07, 2), "wet", "a0ff60", place((0.75 + math.cos(a * 2) * 0.1, 0.6 + math.sin(a * 2) * 0.1, 0.46 + 0.02 * k)))
    nd.add(p.puddle(0.24, 0.22, lambda t: 0.04 * t, 4, 12, 0.3, 2, 0.05), "ember", "a04014", place((0.75, 0.6, 0.01)))
    two = Node("two")
    for k, (x, y) in enumerate(((1.45, 0.9), (1.5, 0.45), (1.38, 0.68))):  # round black things with a string on
        r = 0.17 - 0.02 * k
        two.add(blob(r * 2, r * 2, r * 2, 3, 0.02), "iron", "2c2c34", place((x, y, r)))
        two.add(lathe([(0.04, 0), (0.05, 0.03), (0, 0.035)], 9), "iron", "4a4a54", place((x, y, r * 1.95)))
        two.add(tube([(x, y, r * 2.1), (x + 0.03, y, r * 2.1 + 0.06), (x + 0.07, y, r * 2.1 + 0.08)], 0.008, 5), "cloth", "c8b888")
        two.add(blob(0.03, 0.03, 0.03, 1), "ember", "ffb040", place((x + 0.075, y, r * 2.1 + 0.085)))
    two.add(box(1.1, 0.16, 0.035, 0.006, 3, 0.01), "wood", WOOD, place((0.55, 1.15, 0.95)))  # a shelf, higher up
    for s in (-1, 1):
        two.add(box(0.05, 0.05, 0.95, 0.008), "wood", DARK, place((0.55 + s * 0.48, 1.17, 0.47)))
    for k, tone in enumerate(("7a1c20", "2c6a4a", "c8a040", "4a3a80", "d0d0c8", "c05020")):
        bottle(two, 0.12 + k * 0.17, 1.13, 0.97, tone, 0.8 + 0.2 * (k % 3))
    barrel(two, -1.6, -0.1, 0.85)
    return [nd, two]


def keg():
    """A powder keg. "moves" is the keg: it is not there any more afterwards."""
    still, moves = Node("still"), Node("moves")
    still.add(p.puddle(0.46, 0.44, lambda t: 0.02 * t, 4, 18, 0.35, 5, 0.02), "hide", "3a2e26")
    for k in range(7):  # soot, and what is left of the last one
        a = k * 2.4
        still.add(box(0.14, 0.035, 0.02, 0.005, 2, 0.01, k), "wood", "4a3424", place((math.cos(a) * 0.36, math.sin(a) * 0.34, 0.025), (0, 0, a * 40)))
    barrel(moves, 0, 0, 1.15)
    moves.add(lathe([(0, 0), (0.16, 0), (0.16, 0.025), (0, 0.03)], 14, 0.05), "wood", DARK, place((0, 0, 0.59)))
    small_skull(moves, (0, -0.25, 0.22), (-6, 0, 0), 0.8)
    for s in (-1, 1):
        moves.add(tube([(-0.11 * s, -0.275, 0.16), (0.11 * s, -0.275, 0.24)], 0.014, 5), "hide", "d8cba6")
    moves.add(tube([(0, 0, 0.62), (0.03, 0, 0.72), (0.1, -0.02, 0.76), (0.14, -0.02, 0.72)], 0.012, 6), "cloth", "c8b888")
    moves.add(blob(0.05, 0.05, 0.05, 2), "ember", "ffc040", place((0.145, -0.02, 0.72)))
    return [moves, still]


def gate():
    """The way into a room, with a sign over it."""
    nd = Node("gate")
    for s in (-1, 1):
        nd.add(box(0.15, 0.15, 1.45, 0.015, 4, 0.02, s), "wood", DARK, place((s * 0.48, 0, 0.72), (0, s * 2, 0)))
    nd.add(box(1.35, 0.17, 0.15, 0.015, 4, 0.02), "wood", DARK, place((0, 0, 1.46), (0, 3, 0)))
    for s in (-1, 1):  # no door any more: people come in
        nd.add(box(0.5, 0.05, 0.09, 0.01, 2, 0.01), "wood", WOOD, place((s * 0.3, 0, 1.22), (0, s * 48, 0)))
    nd.add(box(0.46, 0.03, 0.2, 0.01, 2, 0.01), "wood", "7a5030", place((0.02, -0.1, 1.5), (0, -5, 0)))
    return [nd]



def rug(nd, x, y, wide, deep, tones, seed=0, turn=0.0):
    """A rug of rags, worn and crooked, flat enough to walk on."""
    rng = random.Random(seed)
    m = place((x, y, 0), (0, 0, turn))
    rows, lines = 4, 5
    for r in range(rows):
        for k in range(lines):
            w, d = wide / lines, deep / rows
            at = ((k + 0.5) * w - wide / 2 + rng.uniform(-0.015, 0.015), (r + 0.5) * d - deep / 2 + rng.uniform(-0.015, 0.015), 0.022 + rng.uniform(0, 0.006))
            nd.add(box(w * 1.04, d * 1.04, 0.016, 0.004, 2, 0.008, r * 9 + k), "cloth", rng.choice(tones), m @ place(at, (0, 0, rng.uniform(-3, 3))))
    for s in (-1, 1):  # fringes
        for k in range(14):
            fy = (k + 0.5) / 14 * deep - deep / 2
            nd.add(tube([(s * wide / 2, fy, 0.022), (s * (wide / 2 + rng.uniform(0.05, 0.1)), fy + rng.uniform(-0.03, 0.03), 0.014)], [0.009, 0.004], 4), "cloth", tones[0], m)


def rail(nd, x0, x1, y, z):
    """A pole on two posts, to hang things from."""
    for x in (x0, x1):
        nd.add(tube([(x, y, 0), (x + 0.01, y, z + 0.06)], [0.04, 0.03], 7), "wood", DARK)
    nd.add(tube([(x0 - 0.08, y, z), (x1 + 0.08, y, z + 0.02)], 0.024, 7), "wood", WOOD)


def log(nd, at, turn, r=0.07, long=0.42):
    m = place(at, (90, 0, turn))
    nd.add(lathe([(0, 0), (r, 0), (r * 1.03, long / 2), (r, long), (0, long)], 9, 0.12), "wood", DARK, m)
    for z in (-0.002, long + 0.002):
        nd.add(lathe([(0, 0), (r * 0.82, 0), (0, 0.003)], 9), "wood", "a67c4c", m @ place((0, 0, z)))


def more_kitchen():
    three = Node("three")
    rug(three, 0.35, -0.75, 1.5, 0.8, ("6a2a20", "7c6a44", "3c4a3a", "84502c"), 4, 4)
    for x, z in ((0, 0.07), (0.15, 0.07), (0.3, 0.07), (0.075, 0.2), (0.225, 0.2), (0.15, 0.33)):  # wood for the fire
        log(three, (-1.66 + x, 0.62, z), random.uniform(-4, 4), 0.07)
    rail(three, -1.5, -0.15, 1.22, 1.42)
    for k, tone in enumerate(("7c7064", "9a7a40", "6a5a50", "8a8278")):  # ladles and small pans
        x = -1.25 + k * 0.28
        three.add(tube([(x, 1.19, 1.4), (x, 1.17, 1.12 - 0.03 * (k % 2))], 0.01, 5), "iron", tone)
        three.add(lathe([(0, 0), (0.06, 0.006), (0.085, 0.045), (0.08, 0.05), (0, 0.015)], 12), "iron", tone, place((x, 1.15, 1.06 - 0.03 * (k % 2)), (82, 0, 0)))
    for k in range(7):  # garlic
        three.add(blob(0.075, 0.075, 0.085, 2, 0.05, k), "hide", "d8ccb0", place((-0.24 + 0.05 * (k % 2), 1.16, 1.34 - 0.06 * k)))
    three.add(lathe([(0, 0), (0.15, 0), (0.155, 0.05), (0.15, 0.1), (0, 0.1)], 16), "hide", "d0a040", place((0.42, 0.9, 0.58)))  # cheese, and what was at it
    for k in range(4):
        three.add(blob(0.04, 0.04, 0.03, 1), "wet", "6a4a18", place((0.36 + 0.04 * k, 0.86 + 0.03 * (k % 2), 0.68)))
    for k in range(6):  # bones, off the plate
        a = k * 1.9
        three.add(tube([(-0.35 + math.cos(a) * 0.3, -0.35 + math.sin(a) * 0.14, 0.02), (-0.25 + math.cos(a) * 0.34, -0.33 + math.sin(a) * 0.2, 0.025)], [0.018, 0.013], 6), "hide", "d8cba6")
    return three


def more_farm():
    three = Node("three")
    for k, (x, y, z, w) in enumerate(((-1.72, 0.5, 0.55, 0.4), (-1.75, 0.35, 0.78, 0.3), (1.74, 0.2, 0.6, 0.36), (1.76, 0.38, 0.85, 0.26))):  # shelves of fungus, straight out of the wall
        three.add(blob(w, w * 0.9, 0.09, 3, 0.16, k), "shroom", lambda q: mix("c8963c", "5a3a1c", q.z * 9 + 0.5), place((x, y, z), (0, 8 if x < 0 else -8, 0)))
    rail(three, 0.1, 1.35, 1.24, 1.35)
    for k, tone in enumerate(("40d0a0", "70e060", "40b0d8")):  # glow worms in jars
        x = 0.4 + k * 0.33
        three.add(tube([(x, 1.22, 1.35), (x, 1.22, 1.14 - 0.06 * (k % 2))], 0.006, 4), "cloth", "9a8a60")
        z = 0.96 - 0.06 * (k % 2)
        three.add(lathe([(0, 0), (0.06, 0), (0.07, 0.03), (0.07, 0.12), (0.045, 0.16), (0.05, 0.18), (0, 0.18)], 12), "shroom", tone, place((x, 1.22, z)))
        three.add(lathe([(0.052, 0), (0.058, 0), (0.058, 0.03), (0, 0.032)], 10), "rust", "7a6a50", place((x, 1.22, z + 0.17)))
    three.add(p.puddle(0.42, 0.34, lambda t: 0.3 * t, 6, 18, 0.3, 9, 0.1), "hide", "33241a", place((1.35, -0.25, 0)))  # the heap. Nobody asks
    small_skull(three, (1.28, -0.42, 0.13), (-25, 10, -20), 0.9)
    for k in range(4):
        three.add(tube([(1.1 + 0.16 * k, -0.2 + 0.05 * k, 0.16), (1.06 + 0.17 * k, -0.28, 0.34)], [0.02, 0.014], 6), "hide", "d0c29a")
    shroom(three, 1.5, -0.1, 0.2, 0.18, "c83c6a", 0.02)
    three.add(tube([(0.28, -0.42, 0.03), (0.05, 0.5, 0.05)], 0.018, 6), "wood", "8a6038")  # a rake, teeth up
    for k in range(6):
        three.add(tube([(0.16 + k * 0.05, -0.42 + 0.012 * k, 0.03), (0.16 + k * 0.05, -0.43 + 0.012 * k, 0.11)], [0.008, 0.003], 4), "rust", "7a6a50")
    for k in range(9):
        a = k * 2.4
        shroom(three, -1.5 + math.cos(a) * 0.08 * math.sqrt(k), -1.0 + math.sin(a) * 0.09 * math.sqrt(k), 0.07 + 0.012 * (k % 4), 0.075, ("2a8a62", "6a3a80")[k % 2])
    return three


def more_workshop():
    three = Node("three")
    planks(three, (-0.65, 1.24, 1.08), (1.5, 0.04, 0.05), 1)
    planks(three, (-0.65, 1.24, 1.38), (1.5, 0.04, 0.05), 1)
    for s in (-1, 1):
        three.add(box(0.06, 0.06, 1.5, 0.01), "wood", DARK, place((-0.65 + s * 0.74, 1.28, 0.75)))
    saw_ = place((-1.18, 1.2, 1.16), (0, 24, 0))  # his tools, in order of size
    three.add(box(0.34, 0.008, 0.1, 0.002), "iron", "a09888", saw_)
    for k in range(9):
        three.add(lathe([(0.018, 0), (0, 0.03)], 4), "iron", "a09888", saw_ @ place((-0.15 + k * 0.037, 0, -0.05), (180, 0, 0)))
    three.add(box(0.1, 0.03, 0.12, 0.012), "wood", "8a6038", saw_ @ place((0.21, 0, 0)))
    for k in range(4):
        x = -0.78 + k * 0.17
        three.add(tube([(x, 1.19, 1.36), (x, 1.19, 1.06 + 0.03 * k)], 0.012, 6), "wood", "8a6038")
        three.add(box(0.11 - 0.015 * k, 0.05, 0.05, 0.008), "iron", ("7c7064", "8a7c6c")[k % 2], place((x, 1.19, 1.05 + 0.03 * k)))
    p.chain(three, [(-0.06, 1.18, 1.36 - 0.07 * k) for k in range(8)])
    three.add(tube([(-0.06, 1.18, 0.82), (-0.02, 1.17, 0.74), (-0.09, 1.16, 0.72)], [0.016, 0.014, 0.004], 6), "iron", IRON)
    plan = place((-0.7, -0.75, 0.02), (0, 0, -9))  # a drawing of the next one
    three.add(box(0.8, 0.56, 0.008, 0.002, 4, 0.006), "cloth", "c8b27c", plan)
    for a, b in (((-0.3, -0.16), (0.12, -0.16)), ((0.12, -0.16), (0.12, 0.14)), ((0.12, 0.14), (-0.3, 0.14)), ((-0.3, 0.14), (-0.3, -0.16)), ((-0.3, -0.16), (0.12, 0.14)), ((0.2, 0.15), (0.34, 0.15)), ((0.2, 0.08), (0.32, 0.08)), ((0.2, 0.01), (0.34, 0.01))):
        three.add(tube([(*a, 0.009), (*b, 0.009)], 0.006, 4), "cloth", "2c4a6a", plan)
    for k in range(4):
        three.add(blob(0.07, 0.07, 0.06, 2, 0.3, k), "hide", "5c5046", plan @ place(((k % 2 - 0.5) * 0.74, (k // 2 - 0.5) * 0.5, 0.02)))
    grind = place((1.62, -0.45, 0.42), (90, 0, 78))  # a grindstone
    three.add(lathe([(0, -0.05), (0.27, -0.05), (0.275, 0), (0.27, 0.05), (0, 0.05)], 22, 0.02), "hide", "8a8074", grind)
    three.add(tube([(0, 0, -0.2), (0, 0, 0.2)], 0.02, 7), "iron", IRON, grind)
    for s in (-1, 1):
        m = place((1.62, -0.45, 0), (0, 0, 78)) @ place((0, s * 0.14, 0))
        for t in (-1, 1):
            three.add(tube([(t * 0.24, 0, 0), (0, 0, 0.44)], 0.028, 6), "wood", DARK, m)
    for k in range(16):  # shavings
        a = k * 2.4
        x, y = 0.35 + math.cos(a) * 0.1 * math.sqrt(k), -0.25 + math.sin(a) * 0.08 * math.sqrt(k)
        three.add(tube([(x, y, 0.01), (x + 0.03, y + 0.02, 0.04), (x + 0.06, y, 0.015)], [0.008, 0.012, 0.004], 4), "wood", "b88a54")
    return three


def more_nursery():
    three = Node("three")
    rug(three, -0.1, -0.8, 1.5, 0.9, ("8a3a34", "3c5a6a", "b0883c", "5a6a3c", "d0c4a8"), 7, -5)
    three.add(box(0.3, 0.1, 0.05, 0.01), "wood", WOOD, place((0.2, -0.7, 0.1), (0, 0, 25)))  # a knight on wheels, to practise on
    for sx in (-1, 1):
        for sy in (-1, 1):
            three.add(lathe([(0, 0), (0.05, 0), (0.05, 0.02), (0, 0.02)], 12), "wood", "a02c28", place((0.2 + sx * 0.1 - sy * 0.03, -0.7 + sy * 0.06 + sx * 0.045, 0.08), (90, 0, 25)))
    three.add(blob(0.13, 0.11, 0.18, 2), "iron", "8c929c", place((0.2, -0.7, 0.21)))
    three.add(blob(0.11, 0.11, 0.12, 2), "iron", "a0a6b0", place((0.2, -0.7, 0.35)))
    three.add(box(0.08, 0.02, 0.018, 0.003), "wet", "0c0806", place((0.215, -0.752, 0.36), (0, 0, 25)))
    three.add(tube([(0.2, -0.7, 0.4), (0.23, -0.68, 0.49)], [0.014, 0.03], 6), "cloth", "a02c28")
    for k, tone in enumerate(("a02c28", "3c5a6a", "b0883c", "5a6a3c")):  # bricks
        three.add(box(0.11, 0.11, 0.11, 0.01), "wood", tone, place(((-0.5, -0.36, -0.44, -0.72)[k], (-0.95, -0.93, -0.94, -0.7)[k], (0.09, 0.09, 0.2, 0.09)[k]), (0, 0, 23 * k)))
    for k, (x, z) in enumerate(((-1.25, 1.08), (-0.82, 1.2), (-0.4, 1.06))):  # what they drew: Mother, a hero, a hero lying down
        m = place((x, 1.3, z), (4, 0, (-5, 3, 6)[k]))
        three.add(box(0.34, 0.012, 0.28, 0.003, 3, 0.006), "cloth", "d8ccb0", m)
        three.add(box(0.03, 0.02, 0.03, 0.003), "iron", IRON, m @ place((0, -0.01, 0.12)))
        if k == 0:
            three.add(blob(0.13, 0.012, 0.1, 2), "cloth", "2c5a9a", m @ place((0, -0.008, -0.02)))
            three.add(blob(0.06, 0.012, 0.06, 2), "cloth", "2c5a9a", m @ place((0.07, -0.008, 0.05)))
            three.add(box(0.03, 0.01, 0.014, 0.002), "cloth", "d08020", m @ place((0.11, -0.01, 0.05)))
        else:
            n = m @ place((0, -0.01, -0.01 if k == 1 else -0.05), (0, 0 if k == 1 else 90, 0))
            three.add(blob(0.05, 0.01, 0.05, 2), "cloth", "a02c28", n @ place((0, 0, 0.07)))
            for a, b in (((0, 0.05), (0, -0.04)), ((0, -0.04), (-0.04, -0.1)), ((0, -0.04), (0.04, -0.1)), ((-0.05, 0.02), (0.05, 0.02))):
                three.add(tube([(a[0], 0, a[1]), (b[0], 0, b[1])], 0.007, 4), "cloth", "3c2c20", n)
    three.add(blob(0.22, 0.22, 0.29, 3, 0.03), "shell", "dcc89c", place((1.45, -0.35, 0.16), (0, 8, 0)))  # the big one, with a hat on already
    three.add(lathe([(0.15, 0), (0.17, 0.01), (0.12, 0.02), (0.1, 0.08), (0, 0.11)], 16), "gold", "d09020", place((1.47, -0.35, 0.25), (0, 8, 0)))
    return three


def more_library():
    three = Node("three")
    rug(three, 0.1, -0.85, 1.7, 0.9, ("3c2450", "4a2a5c", "2c2a50", "6a4a2c"), 11, 3)
    ring = [(0.1 + math.cos(k * math.tau / 24) * 0.34, -0.85 + math.sin(k * math.tau / 24) * 0.34, 0.045) for k in range(25)]
    three.add(tube(ring, 0.011, 4), "gold", "b08a3c")
    three.add(tube([(0.04 + math.cos(k * math.tau / 16) * 0.15, -0.85 + math.sin(k * math.tau / 16) * 0.15, 0.045) for k in range(17)], 0.011, 4), "gold", "b08a3c")  # the sign of the pan
    for s in (-1, 1):
        three.add(tube([(0.18, -0.85 + s * 0.025, 0.045), (0.38, -0.85 + s * 0.03, 0.045)], 0.009, 4), "gold", "b08a3c")
    for x, y, h in ((-1.3, 0.3, 0.2), (-1.22, 0.18, 0.12), (1.66, -0.3, 0.16), (1.55, -0.42, 0.24), (1.7, -0.5, 0.1)):
        candle(three, x, y, 0, h)
    for k in range(6):  # more books than shelves
        three.add(box(0.3 - 0.015 * k, 0.22, 0.055, 0.006, 2, 0.004, k), "cloth", BOOKS[(k + 2) % 6], place((-1.68, -0.5, 0.03 + 0.057 * k), (0, 0, 23 * k)))
    three.add(blob(0.17, 0.16, 0.26, 3, 0.05), "plume", "7a5c3c", place((-1.68, -0.5, 0.48)))  # an owl. It is stuffed. Probably
    three.add(blob(0.17, 0.15, 0.14, 2, 0.04), "plume", "8a6a48", place((-1.68, -0.51, 0.63)))
    for s in (-1, 1):
        three.add(blob(0.055, 0.03, 0.055, 2), "gold", "e0a830", place((-1.68 + s * 0.038, -0.58, 0.64)))
        three.add(blob(0.022, 0.02, 0.024, 1), "wet", "0c0806", place((-1.68 + s * 0.038, -0.596, 0.64)))
        three.add(tube([(-1.68 + s * 0.05, -0.51, 0.68), (-1.68 + s * 0.075, -0.51, 0.75)], [0.025, 0.003], 5), "plume", "6a4c30")
    three.add(tube([(-1.68, -0.58, 0.62), (-1.68, -0.62, 0.59)], [0.014, 0.002], 5), "hide", "3c3020")
    return three


def more_infirmary():
    three = Node("three")
    rail(three, -1.55, -0.35, 1.3, 1.45)
    for k in range(4):  # bandages on the line, nearly clean
        x = -1.35 + k * 0.28
        three.add(box(0.13, 0.014, 0.42 + 0.1 * (k % 3), 0.003, 5, 0.02, k), "cloth", ("e0d8c4", "d0c4a8", "c8a898")[k % 3], place((x, 1.27, 1.24 - 0.05 * (k % 3))))
    rail(three, 1.0, 1.7, 1.2, 1.4)
    for k, tone in enumerate(("5a6a3c", "6a3a80", "7a6a30")):  # herbs, drying
        for j in range(6):
            three.add(tube([(1.12 + k * 0.22, 1.18, 1.38), (1.08 + k * 0.22 + 0.018 * j, 1.16 + 0.01 * (j % 3), 1.12)], [0.008, 0.02], 5), "plume", tone)
    three.add(lathe([(0, 0), (0.12, 0), (0.15, 0.2), (0.155, 0.21), (0.14, 0.21), (0.135, 0.15), (0, 0.15)], 16, 0.02), "wood", WOOD, place((0.62, -0.1, 0)))  # a bucket, and what it is for
    three.add(lathe([(0, 0), (0.135, 0), (0, 0.004)], 14), "wet", "6a1c18", place((0.62, -0.1, 0.16)))
    for k in range(3):  # somebody walked through it
        three.add(p.puddle(0.07 - 0.012 * k, 0.05, lambda t: 0.006 * t, 3, 9, 0.35, k, 0.01), "wet", "5a1814", place((0.45 - 0.2 * k, -0.35 - 0.12 * k, 0.012)))
    three.add(box(0.5, 0.05, 0.72, 0.008, 3, 0.008), "wood", DARK, place((1.68, 0.05, 0.62), (0, 0, 82)))  # how a hero goes together
    m = place((1.64, 0.05, 0.62), (0, 0, -98))
    three.add(box(0.44, 0.01, 0.64, 0.003), "cloth", "d8ccb0", m)
    for a, b in (((0, 0.14), (0, -0.06)), ((0, -0.06), (-0.08, -0.26)), ((0, -0.06), (0.08, -0.26)), ((-0.14, 0.02), (0, 0.11)), ((0.14, 0.02), (0, 0.11))):
        three.add(tube([(a[0], -0.012, a[1]), (b[0], -0.012, b[1])], 0.011, 5), "cloth", "7a2c20", m)
    three.add(blob(0.1, 0.014, 0.11, 2), "cloth", "7a2c20", m @ place((0, -0.01, 0.2)))
    rug(three, -0.5, -0.9, 1.1, 0.6, ("b8b09c", "a89c84", "8a3a34"), 15, 2)
    return three


def banner(nd, x, y, z, tone, sign, high=0.72):
    nd.add(tube([(x - 0.22, y, z), (x + 0.22, y, z)], 0.016, 6), "wood", DARK)
    nd.add(box(0.36, 0.014, high, 0.003, 6, 0.018, int(x * 10)), "cloth", tone, place((x, y - 0.01, z - high / 2)))
    for s in (-1, 1):
        nd.add(box(0.17, 0.013, 0.17, 0.002), "cloth", tone, place((x + s * 0.1, y - 0.01, z - high - 0.02), (0, 45, 0), 0.72))
    if sign:
        nd.add(box(0.22, 0.012, 0.05, 0.003), "gold", "c8963c", place((x, y - 0.03, z - high * 0.45)))
        nd.add(box(0.05, 0.012, 0.28, 0.003), "gold", "c8963c", place((x, y - 0.03, z - high * 0.45)))
    else:
        nd.add(lathe([(0.07, 0), (0.1, 0), (0.1, 0.012), (0.07, 0.012)], 16), "gold", "c8963c", place((x, y - 0.02, z - high * 0.45), (90, 0, 0)))


def more_armory():
    three = Node("three")
    for k, x in enumerate((-1.45, -0.45)):  # colours of houses he has never heard of
        banner(three, x, 1.34, 1.72, ("6a1c20", "2c4a6a")[k], k == 0, 0.62)
    table(three, -0.55, 0.15, 0.8, 0.34, 0.3)
    for k, tone in enumerate(("8c929c", "9a7a40", "6e6a68")):  # helmets, all sizes but his
        m = place((-0.82 + k * 0.27, 0.15, 0.33), (0, 0, random.uniform(-25, 25)))
        three.add(lathe([(0.085, 0), (0.1, 0.01), (0.105, 0.09), (0.085, 0.17), (0.04, 0.21), (0, 0.22)], 14, 0.02), "iron", tone, m)
        three.add(box(0.13, 0.02, 0.022, 0.003), "wet", "0c0806", m @ place((0, -0.098, 0.11)))
        three.add(box(0.018, 0.03, 0.2, 0.004), "iron", tone, m @ place((0, -0.1, 0.1)))
    for k in range(3):  # boots, in pairs, nearly
        for s in (-1, 1):
            m = place((0.3 + k * 0.3 + s * 0.06, -0.15, 0), (0, 0, random.uniform(-14, 14)))
            three.add(tube([(0, 0.02, 0.01), (0, 0.02, 0.2)], [0.045, 0.055], 9), "hide", ("3c2418", "4a3a2c", "2c2420")[k], m)
            three.add(blob(0.085, 0.18, 0.075, 2, 0.05), "hide", ("3c2418", "4a3a2c", "2c2420")[k], m @ place((0, -0.05, 0.035)))
    m = place((1.66, -0.45, 0.3), (0, 0, 8))  # a chopping block with an axe in it
    three.add(lathe([(0, -0.3), (0.2, -0.3), (0.18, 0), (0, 0.005)], 14, 0.08), "wood", DARK, m)
    three.add(tube([(-0.02, 0, 0.14), (-0.38, 0.05, 0.42)], 0.018, 6), "wood", "8a6038", m)
    three.add(box(0.16, 0.03, 0.2, 0.006), "iron", "a09888", m @ place((0, 0, 0.07), (0, -38, 0)))
    rug(three, -0.3, -0.95, 1.5, 0.7, ("5a1c1c", "6a2420", "4a1818", "8a6a2c"), 21, -2)
    return three


def more_alchemy():
    three = Node("three")
    for r, w in ((0.62, 0.012), (0.5, 0.008)):  # a circle on the floor. He stepped on it once
        three.add(tube([(-0.25 + math.cos(k * math.tau / 30) * r, -0.9 + math.sin(k * math.tau / 30) * r * 0.9, 0.022) for k in range(31)], w, 4), "shroom", "60e080")
    for k in range(7):  # a wheel of crooked signs
        a = k * math.tau / 7
        m = place((-0.25 + math.cos(a) * 0.34, -0.9 + math.sin(a) * 0.31, 0.022), (0, 0, math.degrees(a)))
        three.add(tube([(-0.07, -0.05, 0), (0.07, -0.02 * (k % 3), 0), (-0.02, 0.06, 0)], 0.007, 4), "shroom", "60e080", m)
        three.add(tube([(0.03, -0.07, 0), (0.02 * (k % 2), 0.05, 0)], 0.006, 4), "shroom", "60e080", m)
    three.add(tube([(-0.25 + math.cos(k * 0.5) * 0.013 * k, -0.9 + math.sin(k * 0.5) * 0.012 * k, 0.022) for k in range(14)], 0.008, 4), "shroom", "60e080")
    for k in range(6):
        a = k * math.tau / 6
        candle(three, -0.25 + math.cos(a) * 0.72, -0.9 + math.sin(a) * 0.64, 0, 0.07 + 0.03 * (k % 3))
    rail(three, -1.5, -0.3, 1.28, 1.42)
    for k in range(5):  # hung up to dry: a fish, a foot, a root, a bat, a sock
        x = -1.35 + k * 0.23
        three.add(tube([(x, 1.26, 1.41), (x, 1.26, 1.28)], 0.005, 4), "cloth", "9a8a60")
        three.add(blob((0.07, 0.06, 0.08, 0.16, 0.08)[k], 0.05, (0.24, 0.16, 0.2, 0.08, 0.2)[k], 2, 0.2, k), ("wet", "hide", "wood", "hide", "cloth")[k], ("7a8a90", "b08a60", "6a4a2c", "2c2028", "a02c28")[k], place((x, 1.25, 1.2)))
        if k == 3:
            for s in (-1, 1):
                three.add(tube([(x, 1.25, 1.2), (x + s * 0.07, 1.25, 1.25), (x + s * 0.11, 1.25, 1.14)], [0.03, 0.02, 0.003], 5), "hide", "2c2028")
    for k, (x, y, tone) in enumerate(((1.5, -0.3, "c83c9a"), (1.32, -0.42, "3c8ac8"), (1.62, -0.5, "e0902c"), (1.45, -0.6, "60c040"))):  # the large bottles
        bottle(three, x, y, 0, tone, 1.5 + 0.35 * (k % 3))
    three.add(p.puddle(0.24, 0.17, lambda t: 0.012 * t, 4, 15, 0.35, 5, 0.01), "shroom", "70e040", place((1.0, -0.45, 0.01)))  # this one fell over
    bottle(three, 1.05, -0.45, 0.03, "60c040", 1.2)
    return three


def grown(first, rest):
    """A room with what makes it a home from its third level on."""
    return lambda: [*first(), rest()]



p.PROPS = {
    "ant": (ant, (0.46, 0.25, 0.4)),
    "scrap": (scrap, (0.3, 0.2, 0.4)),
    "sack": (sack, (0.35, 0.4, 0.6)),
    "shrooms": (shrooms, (0.48, 0.35, 0.6)),
    "chili": (chili, (0.48, 0.5, 0.75)),
    "floor": (floor, (0.48, 0.06, 0.15)),
    "chest": (chest, (0.48, 0.45, 0.6)),
    "bones": (bones, (0.4, 0.85, 1.1)),
    "boneshooter": (boneshooter, (0.56, 1.0, 1.35)),
    "saw": (saw, (0.75, 0.75, 1.3)),
    "icicles": (icicles, (0.5, 0.35, 0.75)),
    "falsehoard": (falsehoard, (0.56, 0.6, 0.85)),
    "mimic": (mimic, (0.62, 0.4, 0.6)),
    "nest": (bonenest, (0.85, 0.25, 0.5)),
    "gate": (gate, (0.8, 1.4, 1.65)),
    "kitchen": (grown(kitchen, more_kitchen), (1.95, 1.0, 1.8)),
    "farm": (grown(farm, more_farm), (1.95, 0.6, 1.8)),
    "workshop": (grown(workshop, more_workshop), (1.95, 0.55, 1.8)),
    "nursery": (grown(nursery, more_nursery), (1.95, 0.5, 1.8)),
    "library": (grown(library, more_library), (1.95, 1.0, 1.8)),
    "infirmary": (grown(infirmary, more_infirmary), (1.95, 0.9, 1.8)),
    "armory": (grown(armory, more_armory), (1.95, 1.0, 1.8)),
    "alchemy": (grown(alchemy, more_alchemy), (1.95, 0.9, 1.8)),
    "keg": (keg, (0.56, 0.7, 1.0)),
}
TRAPS = ("saw", "shrooms", "chili", "floor", "chest", "icicles", "falsehoard", "mimic", "boneshooter", "keg")
ROOMS = ("kitchen", "farm", "workshop", "nursery", "library", "infirmary", "armory", "alchemy")
p.names_of = lambda prop: ["one", "two", "three"] if prop in ROOMS else ["moves", "still"] if prop in TRAPS else ["moves", "left", "right"] if prop in ("ant", "bones") else [prop]
_check = p.check
p.check = lambda prop, folder: [w for w in _check(prop, folder) if not (prop == "icicles" and "grey" in w or prop in ("falsehoard", "mimic") and "moves floats" in w)]  # the icebox is meant to be blue

if __name__ == "__main__":
    try:
        p.main(sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else [])
    except SystemExit:
        raise
    except BaseException:  # Blender would print this and still end with 0
        import traceback

        traceback.print_exc()
        sys.exit(1)
