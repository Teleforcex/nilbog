"""Makes the helpers, the loot and the furniture of the dug rooms in models/props. All made here, by code.

blender -b --factory-startup --python tools/house.py -- <out folder> [name ...]

Shapes, paint and checks come from props.py. A room's furniture has the nodes "one" (always there)
and "two" (from its second level). -Y is the front, towards the hall.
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


def sprout():
    nd = Node("sprout")
    nd.add(blob(0.3, 0.28, 0.4, 3, 0.1, 2), "hide", lambda q: mix("7a6644", "c9b78c", q.z * 2.4 + 0.5), place((0, 0, 0.23)))
    cap = lathe([(0, 0.0), (0.2, -0.015), (0.3, -0.05), (0.315, -0.02), (0.27, 0.09), (0.16, 0.19), (0.05, 0.235), (0, 0.24)], 20, 0.12, 4)
    nd.add(cap, "hide", lambda q: mix("e0c89a", "8c2a18", (q.z + 0.03) * 25), place((0, 0.01, 0.41), (4, -7, 0)))
    for k in range(11):
        a, r = k * 2.4, 0.09 + 0.045 * (k % 4)
        size = random.uniform(0.035, 0.075)
        nd.add(blob(size, size, 0.025, 1), "hide", "e6d7ae", place((math.cos(a) * r, math.sin(a) * r, 0.645 - r * r * 2.2), (math.sin(a) * -r * 170, math.cos(a) * r * 170, 0)))
    for s in (-1, 1):
        nd.add(blob(0.07, 0.05, 0.075, 2), "wet", "e2b23a", place((s * 0.062, -0.12, 0.29)))
        nd.add(blob(0.026, 0.02, 0.05, 1), "wet", "1a0d06", place((s * 0.058, -0.143, 0.285)))
        nd.add(box(0.085, 0.03, 0.022, 0.004), "hide", "5c4a2c", place((s * 0.062, -0.135, 0.338), (0, s * 20, 0)))  # cross
        nd.add(tube([(s * 0.13, -0.01, 0.24), (s * 0.2, -0.05, 0.2), (s * 0.2, -0.13, 0.22)], [0.028, 0.022, 0.028], 7), "hide", "a8946a")
        nd.add(blob(0.11, 0.15, 0.07, 2, 0.1), "hide", "4a2c18", place((s * 0.08, -0.03, 0.03)))
    nd.add(tube([(-0.05, -0.135, 0.215), (0, -0.142, 0.228), (0.05, -0.135, 0.215)], [0.006, 0.009, 0.006], 5), "hide", "3a2414")
    nd.add(lathe([(0.15, 0), (0.162, 0.008), (0.162, 0.032), (0.15, 0.04)], 16), "hide", "4a2a16", place((0, 0, 0.13)))
    nd.add(box(0.05, 0.02, 0.045, 0.006), "gold", "a87b34", place((0, -0.155, 0.15)))
    # A spanner as long as he is
    nd.add(tube([(0.2, -0.15, 0.02), (0.2, -0.15, 0.42)], [0.017, 0.015], 7), "rust", "8a7360")
    for s in (-1, 1):
        nd.add(box(0.03, 0.03, 0.1, 0.006), "rust", "9c8468", place((0.2 + s * 0.035, -0.15, 0.475), (0, s * 12, 0)))
    nd.add(box(0.1, 0.032, 0.04, 0.006), "rust", "9c8468", place((0.2, -0.15, 0.425)))
    return [nd]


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


def bootjaw():
    """Jaws round an old boot. "moves" is the jaws, lying open."""
    still, moves = Node("still"), Node("moves")
    still.add(box(0.84, 0.1, 0.03, 0.006), "rust", "6e5a48", place((0, 0, 0.02)))
    still.add(box(0.1, 0.5, 0.025, 0.006), "rust", "6e5a48", place((0, 0, 0.02)))
    still.add(tube([(0, 0.02, 0.05), (0, 0.03, 0.2), (0, 0.05, 0.36)], [(0.07, 0.085), (0.065, 0.075), (0.085, 0.095)], 12), "hide", "5a3a22")
    still.add(tube([(0, 0.06, 0.07), (0, -0.08, 0.075), (0, -0.2, 0.06)], [(0.07, 0.065), (0.07, 0.06), (0.05, 0.04)], 12), "hide", "5a3a22")
    still.add(box(0.15, 0.34, 0.03, 0.01), "hide", "2c1a10", place((0, -0.06, 0.03)))
    for k in range(4):
        still.add(tube([(-0.035, -0.06 + k * 0.02, 0.14 + k * 0.05), (0.035, -0.065 + k * 0.02, 0.155 + k * 0.05)], 0.007, 4), "cloth", "b0a070")
    for s in (-1, 1):
        arc = [(math.cos(a) * 0.36, s * (0.07 + math.sin(a) * 0.33), 0.06 + math.sin(a) * 0.05) for a in [math.pi * k / 10 for k in range(11)]]
        moves.add(tube(arc, [(0.022, 0.016)] * 11, 6), "iron", "7c6c5c")
        for x, y, z in arc[1:-1]:
            moves.add(lathe([(0, 0), (0.026, 0), (0, 0.11)], 5), "iron", "a8967c", place((x, y, z)))
        moves.add(blob(0.1, 0.09, 0.07, 2), "rust", "6e5a48", place((s * 0.37, 0, 0.05)))
    p.chain(still, [(0.1 + 0.07 * k, -0.3 - 0.02 * k, 0.03) for k in range(4)], 0.07)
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


def log():
    """Hangs from the roof. The game hauls it up and lets it swing."""
    still, moves = Node("still"), Node("moves")
    moves.add(tube([(-0.44, 0, 0.72), (-0.2, 0.01, 0.73), (0.15, -0.01, 0.72), (0.44, 0, 0.73)], [0.17, 0.18, 0.175, 0.165], 14), "wood", "5a3a22", uv=3)
    for s in (-1, 1):
        moves.add(lathe([(0, 0), (0.15, 0), (0.15, 0.01), (0, 0.012)], 14), "wood", "a88456", place((s * 0.438, 0, 0.725), (0, s * 90, 0)))
        moves.add(tube([(s * 0.3 + 0.03 * math.cos(a), 0.19 * math.cos(a), 0.725 + 0.19 * math.sin(a)) for a in [math.tau * k / 12 for k in range(12)]], 0.022, 6, True), "cloth", "8a7448")
        p.rope(moves, [(s * 0.3, 0, 0.9), (s * 0.28, 0, 1.9), (s * 0.24, 0, 3.1)], 0.02)
    for k in range(9):  # spikes, because why not
        a = k * 2.4
        moves.add(lathe([(0, 0), (0.028, 0), (0, 0.11)], 5), "iron", "8a7c6c", p.aim((-0.22 + 0.055 * k, math.cos(a) * 0.165, 0.725 + math.sin(a) * 0.165), (0, math.cos(a), math.sin(a))) @ place(rot=(-90, 0, 0)))
    still.add(p.puddle(0.38, 0.3, lambda t: 0.012 * t, 3, 14, 0.3, 12), "hide", "2e2014")
    for k in range(8):
        a = k * 2.4
        still.add(box(0.07, 0.03, 0.015, 0.003), "wood", "8a6a44", place((math.cos(a) * 0.25, math.sin(a) * 0.22, 0.015), (0, 0, k * 50)))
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


def thrower():
    """A crossbow for cutlery. "moves" is the fork on it."""
    still, moves = Node("still"), Node("moves")
    board(still)
    still.add(box(0.09, 0.5, 0.08, 0.012, 3, 0.008), "wood", "7a5030", place((0, -0.2, 0.8)))
    still.add(tube([(-0.36, -0.16, 0.84), (-0.2, -0.33, 0.84), (0, -0.38, 0.84), (0.2, -0.33, 0.84), (0.36, -0.16, 0.84)], [0.014, 0.024, 0.03, 0.024, 0.014], 7), "iron", "7c6c5c")
    still.add(tube([(-0.36, -0.16, 0.84), (0, -0.02, 0.86), (0.36, -0.16, 0.84)], 0.007, 4), "cloth", "c0b080")
    still.add(lathe([(0, 0), (0.07, 0), (0.07, 0.05), (0, 0.05)], 10), "rust", "6e5a48", place((0.07, -0.05, 0.78), (0, 90, 0)))
    moves.add(box(0.035, 0.36, 0.02, 0.005), "iron", "b8ac98", place((0, -0.2, 0.86)))
    moves.add(box(0.15, 0.035, 0.02, 0.005), "iron", "b8ac98", place((0, -0.39, 0.86)))
    for x in (-0.06, -0.02, 0.02, 0.06):
        moves.add(tube([(x, -0.39, 0.86), (x, -0.56, 0.87)], [0.01, 0.004], 5), "iron", "d0c6b4")
    return [moves, still]


def bonespikes():
    """Ribs and shins, sharpened, in a ring of skulls. "moves" comes out of the floor."""
    still, moves = Node("still"), Node("moves")
    tone = lambda q: mix("a89468", "f0e6cc", q.z * 2.5)  # noqa: E731
    still.add(p.puddle(0.42, 0.4, lambda t: 0.02 * t, 3, 16, 0.25, 0, 0), "rust", "2e1a10")
    for k in range(3):
        a = k * math.tau / 3 + 0.5
        x, y = 0.36 * math.cos(a), 0.36 * math.sin(a)
        still.add(blob(0.11, 0.1, 0.1, 2, 0.05), "hide", "d8caa4", place((x, y, 0.08)))
        for s in (-1, 1):
            still.add(blob(0.03, 0.03, 0.03, 1), "wet", "120804", place((x * 1.2 - s * 0.035 * math.sin(a), y * 1.2 + s * 0.035 * math.cos(a), 0.1)))
    for k in range(11):
        a, r = k * 2.4, 0.07 + 0.024 * k
        x, y, h = r * math.cos(a), r * math.sin(a), 0.5 - 0.02 * k
        moves.add(tube([(x, y, 0), (x * 1.15, y * 1.15, h * 0.55), (x * 1.5, y * 1.5, h)], [0.034, 0.026, 0.003], 7), "hide", tone)
    return [moves, still]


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


def spear():
    """A big crossbow made of a bed. "moves" is the spear on it."""
    still, moves = Node("still"), Node("moves")
    board(still, 1.2)
    still.add(box(0.13, 0.55, 0.1, 0.014, 4, 0.01), "wood", "6a4630", place((0, -0.18, 0.8)))
    for s in (-1, 1):
        still.add(tube([(0, -0.42, 0.82), (s * 0.22, -0.39, 0.84), (s * 0.4, -0.22, 0.88), (s * 0.46, -0.1, 0.92)], [0.05, 0.042, 0.03, 0.02], 8), "iron", "6c6054")
        still.add(tube([(s * 0.46, -0.1, 0.92), (0, 0.06, 0.9)], 0.01, 4), "cloth", "c0b080")
    still.add(lathe([(0, 0), (0.1, 0), (0.1, 0.05), (0, 0.05)], 12), "rust", "6e5a48", place((0.1, -0.05, 0.78), (0, 90, 0)))
    still.add(tube([(0.17, -0.05, 0.78), (0.24, -0.05, 0.9)], 0.018, 6), "iron", "8a7c6c")
    p.rope(still, [(-0.09, -0.4, 0.8), (0, -0.42, 0.88), (0.09, -0.4, 0.8)], 0.04)
    moves.add(tube([(0, 0.25, 0.9), (0, -0.38, 0.9)], [0.022, 0.022], 7), "wood", "9a7448")
    moves.add(blob(0.09, 0.05, 0.09, 2), "cloth", "a02020", place((0, -0.33, 0.9)))
    moves.add(lathe([(0, 0), (0.055, 0.03), (0.03, 0.14), (0, 0.24)], 6), "iron", "c8d0d8", place((0, -0.37, 0.9), (90, 0, 0)))
    return [moves, still]


def darts():
    """Three reed pipes, a bellows, and something green in a jar. "moves" is the darts."""
    still, moves = Node("still"), Node("moves")
    board(still)
    still.add(blob(0.3, 0.26, 0.26, 3, 0.04), "hide", "7a4a30", place((0, -0.06, 0.82)))
    for z in (0.74, 0.82, 0.9):
        still.add(tube([(0.13 * math.cos(a), -0.06 + 0.12 * math.sin(a), z) for a in [math.tau * i / 12 for i in range(12)]], 0.014, 5, True), "wood", DARK)
    for x, z in ((-0.09, 0.84), (0.09, 0.84), (0, 0.96)):
        still.add(tube([(x * 0.6, -0.1, z), (x, -0.46, z + 0.02)], [0.03, 0.038], 9), "wood", "b09858")
        for y in (-0.22, -0.38):
            still.add(tube([(x * 0.85, y, z + 0.01), (x * 0.87, y - 0.03, z + 0.01)], [0.045, 0.045], 9), "cloth", "8a2a20")
        moves.add(tube([(x, -0.42, z + 0.02), (x, -0.52, z + 0.02)], [0.008, 0.005], 5), "iron", "b8ac98")
        moves.add(blob(0.04, 0.05, 0.04, 2), "wet", "70d838", place((x, -0.51, z + 0.02)))
    still.add(lathe([(0, 0), (0.08, 0.01), (0.09, 0.08), (0.05, 0.13), (0.055, 0.15), (0, 0.15)], 12), "wet", "58b028", place((0.24, -0.14, 0.56)))
    still.add(box(0.2, 0.2, 0.04, 0.01, 2, 0.008), "wood", DARK, place((0.24, -0.08, 0.53)))
    return [moves, still]


def pipe():
    """Plumbing. "moves" is what hangs out of it."""
    still, moves = Node("still"), Node("moves")
    board(still)
    still.add(tube([(0, 0.3, 1.0), (0, 0.02, 1.0), (0, -0.16, 0.98), (0, -0.26, 0.9), (0, -0.33, 0.8)], [0.1, 0.1, 0.1, 0.1, 0.1], 14), "rust", "7a5c44")
    still.add(tube([(0, -0.3, 0.84), (0, -0.345, 0.775)], [0.135, 0.135], 14), "rust", "8a6a4a")
    still.add(tube([(0, -0.02, 1.0), (0, -0.07, 1.0)], [0.135, 0.135], 14), "rust", "8a6a4a")
    still.add(lathe([(0, 0), (0.09, 0.01), (0.1, 0.03), (0.02, 0.04), (0.02, 0.09), (0, 0.09)], 8), "iron", "a03020", place((0, -0.1, 1.09)))
    moves.add(blob(0.2, 0.2, 0.16, 2, 0.1), "wet", "d0c090", place((0, -0.36, 0.74)))
    moves.add(tube([(0.02, -0.37, 0.72), (0.03, -0.38, 0.5), (0.03, -0.38, 0.42)], [0.05, 0.022, 0.03], 7), "wet", "d0c090")
    for x, y, r in ((0.03, -0.4, 0.13), (-0.12, -0.3, 0.07)):
        still.add(p.puddle(r, r * 0.8, lambda t: 0.02 * t, 3, 12, 0.3, x, y), "wet", "c8b888")
    return [moves, still]


def icebox():
    """Where Henrietta keeps the peas. "moves" is the cold that hangs out of it."""
    still, moves = Node("still"), Node("moves")
    board(still)
    still.add(box(0.5, 0.3, 0.42, 0.02, 3, 0.012), "iron", "7a98a8", place((0, -0.1, 0.86)))
    still.add(box(0.4, 0.03, 0.32, 0.01, 2, 0.01), "wet", "0c2030", place((0, -0.25, 0.86)))
    still.add(box(0.46, 0.04, 0.4, 0.015, 2, 0.01), "iron", "88a8b8", place((-0.4, -0.38, 0.86), (0, 0, 62)))  # the door, open
    still.add(tube([(-0.44, -0.52, 0.8), (-0.47, -0.56, 0.86), (-0.44, -0.52, 0.92)], 0.014, 5), "iron", "b0a080")
    for k in range(9):
        x = -0.2 + k * 0.05
        long = 0.08 + 0.07 * ((k * 7) % 4) / 3
        still.add(tube([(x, -0.255, 0.68), (x, -0.265, 0.68 - long)], [0.018, 0.002], 5), "wet", "c8ecff")
    for x, z in ((-0.1, 0.78), (0.03, 0.77), (0.13, 0.79), (-0.02, 0.84), (0.08, 0.86)):
        moves.add(blob(0.1, 0.1, 0.09, 1, 0.2), "wet", "b8e4ff", place((x, -0.27, z)))
    still.add(p.puddle(0.24, 0.17, lambda t: 0.02 * t, 3, 12, 0.3, 0, -0.34), "wet", "a8d8f0")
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


def snowman():
    """Gerald. "moves" is his throwing arm and the snowball in it."""
    still, moves = Node("still"), Node("moves")
    snow = lambda q: mix("a8c4d8", "f4faff", 0.25 + q.z * 0.9)  # noqa: E731
    still.add(blob(0.6, 0.58, 0.5, 3, 0.03), "hide", snow, place((0, 0, 0.21)))
    still.add(blob(0.44, 0.42, 0.38, 3, 0.03, 2), "hide", snow, place((0, 0, 0.54)))
    still.add(blob(0.34, 0.32, 0.32, 3, 0.03, 4), "hide", snow, place((0, -0.01, 0.82)))
    for s in (-1, 1):  # eyes of coal, and brows: he means it
        still.add(blob(0.05, 0.04, 0.05, 1), "wet", "120c08", place((s * 0.06, -0.155, 0.86)))
        still.add(tube([(s * 0.11, -0.15, 0.925), (s * 0.025, -0.172, 0.885)], [0.012, 0.014], 5), "wood", "2a1a10")
    for k in range(5):
        still.add(blob(0.028, 0.024, 0.028, 1), "wet", "120c08", place((-0.07 + 0.035 * k, -0.155, 0.745 + 0.012 * abs(k - 2) * -1 + 0.01)))
    still.add(tube([(0, -0.15, 0.81), (0.02, -0.36, 0.79)], [0.03, 0.004], 7), "cloth", "e07020")
    for z in (0.48, 0.56, 0.64):
        still.add(blob(0.044, 0.036, 0.044, 1), "wet", "1a120c", place((0, -0.215, z)))
    still.add(tube([(0.17 * math.cos(a * 0.7), 0.16 * math.sin(a * 0.7), 0.7 + 0.01 * (a % 2)) for a in range(10)], 0.04, 7), "cloth", "a02820")
    still.add(box(0.07, 0.03, 0.24, 0.01, 2, 0.01), "cloth", "a02820", place((0.1, -0.2, 0.58), (0, 8, 0)))
    still.add(lathe([(0, 0), (0.2, 0), (0.2, 0.025), (0.13, 0.03), (0.11, 0.2), (0, 0.21)], 14), "rust", "5a4a40", place((0.02, 0, 0.94), (-6, 8, 0)))  # somebody's pot
    still.add(tube([(-0.2, 0, 0.58), (-0.34, -0.04, 0.48), (-0.42, -0.1, 0.5)], [0.016, 0.012, 0.006], 5), "wood", "4a3018")
    moves.add(tube([(0.2, 0, 0.6), (0.36, 0.02, 0.72), (0.42, -0.02, 0.88)], [0.018, 0.014, 0.01], 5), "wood", "4a3018")
    moves.add(blob(0.17, 0.17, 0.16, 2, 0.06), "hide", "eef8ff", place((0.42, -0.03, 0.95)))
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


def glove():
    """A boxing glove. "moves" is the glove and its spring, most of it still inside the wall."""
    still, moves = Node("still"), Node("moves")
    board(still)
    still.add(box(0.34, 0.2, 0.34, 0.02, 3, 0.012), "wood", DARK, place((0, 0.02, 0.82)))
    still.add(box(0.38, 0.03, 0.38, 0.01), "rust", "6e5a48", place((0, -0.09, 0.82)))
    coil = [(0.09 * math.cos(k * 0.7), 0.95 - k * 0.0112, 0.82 + 0.09 * math.sin(k * 0.7)) for k in range(96)]
    moves.add(tube(coil, 0.012, 5), "iron", "9a8c78")
    moves.add(tube([(0, -0.1, 0.82), (0, -0.2, 0.82)], [0.1, 0.11], 12), "cloth", "e0d4b8")
    moves.add(blob(0.33, 0.32, 0.31, 3), "hide", "b01c18", place((0, -0.34, 0.83)))
    moves.add(blob(0.13, 0.22, 0.13, 2), "hide", "a01814", place((-0.16, -0.29, 0.87), (0, 0, 20)))
    return [moves, still]


def spoon():
    """A catapult on the floor. "moves" is the spoon, hinged near the ground."""
    still, moves = Node("still"), Node("moves")
    for s in (-1, 1):
        still.add(box(0.08, 0.84, 0.09, 0.012, 4, 0.01, s), "wood", DARK, place((s * 0.22, 0, 0.06)))
        still.add(box(0.07, 0.07, 0.5, 0.01, 3, 0.01), "wood", WOOD, place((s * 0.22, -0.1, 0.32), (0, s * -4, 0)))
    still.add(box(0.54, 0.08, 0.08, 0.01, 2, 0.008), "wood", DARK, place((0, 0.34, 0.07)))
    still.add(box(0.54, 0.07, 0.07, 0.01, 2, 0.008), "wood", "7a5030", place((0, -0.1, 0.56)))
    p.rope(still, [(-0.22, -0.1, 0.3), (0, -0.1, 0.3), (0.22, -0.1, 0.3)], 0.045)
    moves.add(tube([(0, -0.1, 0.3), (0, 0.1, 0.34), (0, 0.3, 0.4)], [0.035, 0.03, 0.028], 7), "wood", "9a7448")
    moves.add(lathe([(0, 0), (0.1, 0.015), (0.15, 0.06), (0.165, 0.12), (0.15, 0.12), (0.13, 0.07), (0, 0.03)], 14), "wood", "9a7448", place((0, 0.4, 0.38)))
    moves.add(blob(0.24, 0.24, 0.1, 2), "wet", "7a9a30", place((0, 0.4, 0.47)))
    return [moves, still]


def wasps():
    """A paper nest on a hook. "moves" is the nest and who lives there."""
    still, moves = Node("still"), Node("moves")
    board(still, 1.3)
    still.add(tube([(0, 0.05, 1.2), (0, -0.2, 1.26), (0, -0.26, 1.2)], [0.02, 0.018, 0.014], 6), "iron", IRON)
    ring = [(0, 0), (0.07, 0.01), (0.13, 0.06), (0.165, 0.14), (0.175, 0.22), (0.155, 0.32), (0.11, 0.4), (0.05, 0.45), (0, 0.46)]
    moves.add(lathe(ring, 16, 0.02), "hide", "b09a70", place((0, -0.26, 0.72)))
    for k, r in enumerate((0.145, 0.18, 0.182, 0.15, 0.1)):
        moves.add(tube([(r * math.cos(a), -0.26 + r * math.sin(a), 0.8 + k * 0.075) for a in [math.tau * i / 14 for i in range(14)]], 0.012, 5, True), "hide", "8a744c")
    moves.add(blob(0.07, 0.03, 0.07, 2), "wet", "140a04", place((0.02, -0.435, 0.86)))
    for k in range(7):
        a = k * 2.3
        at = (0.25 * math.cos(a), -0.3 - 0.12 * abs(math.sin(a)), 0.78 + 0.06 * k)
        moves.add(blob(0.035, 0.065, 0.035, 2), "wet", "e0a818" if k % 2 else "c88c10", place(at, (0, 0, k * 50)))
        moves.add(box(0.1, 0.02, 0.004, 0.001), "cloth", "d8d4c8", place((at[0], at[1], at[2] + 0.025), (0, 0, k * 50)))
    return [moves, still]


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


p.PROPS = {
    "ant": (ant, (0.46, 0.25, 0.4)),
    "sprout": (sprout, (0.46, 0.55, 0.75)),
    "scrap": (scrap, (0.3, 0.2, 0.4)),
    "sack": (sack, (0.35, 0.4, 0.6)),
    "shrooms": (shrooms, (0.48, 0.35, 0.6)),
    "chili": (chili, (0.48, 0.5, 0.75)),
    "floor": (floor, (0.48, 0.06, 0.15)),
    "boot": (bootjaw, (0.48, 0.3, 0.5)),
    "chest": (chest, (0.48, 0.45, 0.6)),
    "log": (log, (0.48, 3.0, 3.3)),
    "bones": (bones, (0.4, 0.85, 1.1)),
    "thrower": (thrower, (0.58, 1.0, 1.2)),
    "bonespikes": (bonespikes, (0.52, 0.3, 0.6)),
    "boneshooter": (boneshooter, (0.56, 1.0, 1.35)),
    "spear": (spear, (0.62, 1.15, 1.35)),
    "darts": (darts, (0.56, 0.95, 1.25)),
    "pipe": (pipe, (0.56, 1.0, 1.3)),
    "icebox": (icebox, (0.8, 1.0, 1.35)),
    "icicles": (icicles, (0.5, 0.35, 0.75)),
    "snowman": (snowman, (0.56, 1.0, 1.3)),
    "falsehoard": (falsehoard, (0.56, 0.6, 0.85)),
    "mimic": (mimic, (0.62, 0.4, 0.6)),
    "nest": (bonenest, (0.85, 0.25, 0.5)),
    "glove": (glove, (1.0, 1.0, 1.2)),
    "spoon": (spoon, (0.57, 0.55, 0.75)),
    "wasps": (wasps, (0.56, 1.2, 1.45)),
    "gate": (gate, (0.8, 1.4, 1.65)),
    "kitchen": (kitchen, (1.85, 1.0, 1.4)),
    "farm": (farm, (1.85, 0.6, 1.4)),
    "workshop": (workshop, (1.95, 0.55, 1.45)),
    "nursery": (nursery, (1.85, 0.5, 1.1)),
}
TRAPS = ("shrooms", "chili", "floor", "boot", "chest", "log", "thrower", "pipe", "icebox", "icicles", "snowman", "falsehoard", "mimic", "glove", "spoon", "wasps", "bonespikes", "boneshooter", "spear", "darts")
ROOMS = ("kitchen", "farm", "workshop", "nursery")
p.names_of = lambda prop: ["one", "two"] if prop in ROOMS else ["moves", "still"] if prop in TRAPS else ["moves", "left", "right"] if prop in ("ant", "bones") else [prop]
_check = p.check
p.check = lambda prop, folder: [w for w in _check(prop, folder) if not (prop in ("icebox", "icicles", "snowman") and "grey" in w or prop in ("falsehoard", "mimic") and "moves floats" in w)]  # the icebox is meant to be blue

if __name__ == "__main__":
    try:
        p.main(sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else [])
    except SystemExit:
        raise
    except BaseException:  # Blender would print this and still end with 0
        import traceback

        traceback.print_exc()
        sys.exit(1)
