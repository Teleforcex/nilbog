"""Makes what gives the cave its character: old bones in the walls, glowing gems, a rat. All made here, by code.

blender -b --factory-startup --python tools/den.py -- <out folder> [name ...]

Shapes, paint and checks come from props.py. What sticks out of a wall has the wall at +Y and looks along -Y.
"""

import math
import random
import sys
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).parent))

import props as p  # noqa: E402
from props import Node, aim, blob, box, mix, place, tube  # noqa: E402

p.MATERIALS.update({"gem": ("wet", 0.0, 0.12, 0.2, (0.5, 0.5, 0.5))})
p.MAX_TRIS = 9000
p.MAX_BYTES = 700_000


def old(q):
    return mix("6a5636", "dccda4", 0.45 + 0.9 * (0.25 - q.y))  # dirtier the deeper it lies


def skull(nd, at, turn=(0, 0, 0), big=1.0):
    m = place(at, turn, big)
    nd.add(blob(0.26, 0.28, 0.25, 3, 0.05), "hide", old, m)
    nd.add(box(0.15, 0.13, 0.09, 0.02, 2, 0.01), "hide", old, m @ place((0, -0.07, -0.12)))
    nd.add(blob(0.032, 0.03, 0.05, 1), "wet", "100804", m @ place((0, -0.135, -0.045)))
    for s in (-1, 1):
        nd.add(blob(0.078, 0.05, 0.085, 2), "wet", "100804", m @ place((s * 0.06, -0.118, 0.012)))
        for k in range(2):
            nd.add(box(0.02, 0.013, 0.045, 0.003), "hide", "e0d4ae", m @ place((s * (0.018 + k * 0.032), -0.137, -0.11)))


def bone(nd, a, b, r=0.022):
    nd.add(tube([a, tuple((x + y) / 2 for x, y in zip(a, b, strict=True)), b], [r, r * 0.8, r], 7), "hide", old)
    for end in (a, b):
        nd.add(blob(r * 3.0, r * 3.0, r * 2.6, 1), "hide", old, place(end))


def relic0():
    """Somebody who nearly got out: skull, ribs and one arm."""
    nd = Node("relic0")
    skull(nd, (0.02, -0.08, 0.86), (14, -16, 10))
    nd.add(tube([(0, 0.06, 0.74), (0.01, 0.07, 0.55), (0, 0.09, 0.32), (-0.02, 0.1, 0.1)], [0.026, 0.03, 0.028, 0.024], 7), "hide", old)
    for k in range(4):
        w, z = 0.21 - abs(k - 1.3) * 0.022, 0.64 - k * 0.095
        for s in (-1, 1):
            nd.add(tube([(0, 0.08, z), (s * w * 0.8, 0.02, z + 0.02), (s * w, -0.08, z - 0.02), (s * w * 0.55, -0.15, z - 0.06)], [0.017, 0.016, 0.014, 0.008], 6), "hide", old)
    bone(nd, (0.2, 0.0, 0.72), (0.37, -0.12, 0.52))
    bone(nd, (0.37, -0.12, 0.52), (0.33, -0.33, 0.66), 0.018)
    for k in range(4):  # a hand that asks for help
        a = -0.5 + k * 0.34
        nd.add(tube([(0.33, -0.34, 0.67), (0.33 + math.sin(a) * 0.07, -0.4, 0.73), (0.33 + math.sin(a) * 0.1, -0.44, 0.7)], [0.012, 0.009, 0.004], 5), "hide", old)
    bone(nd, (-0.22, 0.02, 0.7), (-0.3, 0.02, 0.44))
    return [nd]


def relic1():
    """The head of something that was here long before goblins."""
    nd = Node("relic1")
    nd.add(blob(0.6, 0.56, 0.48, 4, 0.06, 2), "hide", old, place((0, 0.02, 0.56)))
    nd.add(blob(0.36, 0.56, 0.24, 3, 0.05, 3), "hide", old, place((0, -0.28, 0.42), (-12, 0, 0)))
    nd.add(blob(0.3, 0.42, 0.11, 3, 0.05), "hide", old, place((0, -0.2, 0.19), (-16, 0, 0)))
    for s in (-1, 1):
        nd.add(blob(0.17, 0.12, 0.15, 2), "wet", "100804", place((s * 0.17, -0.2, 0.6), (0, s * 20, 0)))
        nd.add(blob(0.05, 0.06, 0.05, 1), "wet", "100804", place((s * 0.055, -0.54, 0.44)))
        nd.add(tube([(s * 0.24, 0.02, 0.7), (s * 0.44, -0.06, 0.82), (s * 0.52, -0.26, 0.8), (s * 0.46, -0.42, 0.7)], [0.065, 0.055, 0.036, 0.004], 9), "hide", lambda q: mix("4a3a28", "a89468", 0.5 + 0.5 * math.sin(q.y * 60)))
        for k in range(5):
            y, big = -0.48 + k * 0.075, 1.5 if k == 0 else 0.8
            x = s * (0.06 + k * 0.026)
            nd.add(tube([(x, y, 0.34), (x * 1.04, y - 0.01, 0.34 - 0.1 * big)], [0.022, 0.002], 5), "hide", "e8dcb4")
            nd.add(tube([(x * 0.85, y + 0.06, 0.22), (x * 0.9, y + 0.06, 0.3)], [0.018, 0.002], 5), "hide", "e8dcb4")
    return [nd]


def relic2():
    """Odds and ends: two skulls, and thigh bones with nobody to go with."""
    nd = Node("relic2")
    skull(nd, (-0.2, -0.02, 0.5), (0, 24, -12), 0.95)
    skull(nd, (0.24, 0.0, 0.84), (20, -30, 14), 0.8)
    bone(nd, (0.05, 0.12, 0.3), (0.26, -0.2, 0.42), 0.028)
    bone(nd, (-0.34, 0.1, 0.86), (-0.1, -0.16, 0.8), 0.026)
    bone(nd, (0.3, 0.12, 0.52), (0.46, -0.16, 0.6), 0.024)
    return [nd]


def gems():
    """A cluster that gives light. Its colour comes from the game."""
    nd = Node("gems")
    random.seed(4)
    for k in range(11):
        a = -math.pi / 2 + (k - 5) * 0.27 + random.uniform(-0.1, 0.1)
        long = (0.62 if k in (4, 6) else 0.44 if k % 2 else 0.28) * random.uniform(0.85, 1.15)
        r = 0.028 + long * 0.075
        way = (math.cos(a) * 0.75, math.sin(a) * 0.55, 0.9 - abs(k - 5) * 0.08)
        foot = (math.cos(a) * 0.12, 0.05, 0.08 + (k % 3) * 0.1)
        rings = [(r * 0.7, 0), (r, long * 0.25), (r * 0.9, long * 0.72), (0, long)]
        nd.add(p.lathe(rings, 6), "gem", lambda q: mix("8a8a8a", "ffffff", q.z * 1.6), aim(foot, way) @ place((0, 0, 0), (-90, 0, 0)))
    for k in range(5):
        nd.add(blob(0.24, 0.24, 0.18, 2, 0.3, k), "hide", "4a3c2e", place((-0.24 + k * 0.12, 0.08, 0.06)))
    return [nd]


def rat():
    """It lives here too. The tail is on "head", so that both ends wag."""
    body, left, right, head = Node("moves"), Node("left"), Node("right"), Node("head")
    fur = lambda q: mix("1e1814", "6a5a4a", q.z * 5.5)  # noqa: E731
    body.add(blob(0.13, 0.25, 0.12, 3, 0.05), "hide", fur, place((0, 0.03, 0.085)))
    body.add(blob(0.1, 0.15, 0.1, 2, 0.05), "hide", fur, place((0, -0.07, 0.085)))
    body.add(tube([(0, 0.14, 0.07), (0.02, 0.23, 0.035), (-0.02, 0.33, 0.02), (0.02, 0.42, 0.016)], [0.016, 0.011, 0.008, 0.002], 6), "hide", "b07a70")
    head.add(tube([(0, -0.12, 0.1), (0, -0.18, 0.098), (0, -0.235, 0.085)], [(0.042, 0.042), (0.03, 0.03), (0.008, 0.008)], 9), "hide", fur)
    head.add(blob(0.018, 0.018, 0.018, 1), "wet", "d07a74", place((0, -0.238, 0.086)))
    for s in (-1, 1):
        head.add(blob(0.055, 0.02, 0.055, 2), "hide", "a8766a", place((s * 0.042, -0.125, 0.145), (0, 0, s * 20)))
        head.add(blob(0.016, 0.016, 0.016, 1), "wet", "080404", place((s * 0.028, -0.18, 0.118)))
        for k in range(2):
            head.add(tube([(s * 0.012, -0.22, 0.086), (s * 0.06, -0.225, 0.082 + k * 0.022)], [0.0018, 0.0006], 3), "hide", "a89c90")
    for nd, legs in ((left, ((-1, -0.09), (1, 0.08))), (right, ((1, -0.09), (-1, 0.08)))):
        for s, y in legs:
            nd.add(tube([(s * 0.04, y, 0.06), (s * 0.058, y - 0.01, 0.025), (s * 0.056, y - 0.035, 0.006)], [0.016, 0.01, 0.007], 5), "hide", "a07a6c")
    return [body, left, right, head]


p.PROPS = {
    "relic0": (relic0, (0.95, 0.7, 1.1)),
    "relic1": (relic1, (1.15, 0.8, 1.0)),
    "relic2": (relic2, (1.0, 0.6, 1.1)),
    "gems": (gems, (1.2, 0.6, 0.85)),
    "rat": (rat, (0.95, 0.1, 0.2)),
}
p.names_of = lambda prop: ["moves", "left", "right", "head"] if prop == "rat" else [prop]
_check = p.check
p.check = lambda prop, folder: [w for w in _check(prop, folder) if "floats" not in w and "grey" not in w]  # they hang in walls, and gems get their colour later

if __name__ == "__main__":
    try:
        p.main(sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else [])
    except SystemExit:
        raise
    except BaseException:  # Blender would print this and still end with 0
        import traceback

        traceback.print_exc()
        sys.exit(1)
