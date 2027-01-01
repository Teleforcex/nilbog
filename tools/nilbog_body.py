"""Nilbog's own shape and clothes, made out of the plain goblin. Used by models.py.
Units are the goblin file's: he is 12 high, looks along -Y, left is +X."""

import math
import random

import bmesh
import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

HEAD = ("head", "IK-Head")
TORSO = ("spine1", "spine2", "spine3", "hip_L", "hip_R")
NECK = Vector((0, -0.8, 9.6))
BIG = 1.75  # the head


def weights(o, names):
    """How much each point of o belongs to these bones."""
    want = {o.vertex_groups[n].index for n in names if n in o.vertex_groups}
    return [min(1.0, sum(g.weight for g in v.groups if g.group in want)) for v in o.data.vertices]


def move(o, names, how):
    back = o.matrix_world.inverted()
    for v, w in zip(o.data.vertices, weights(o, names) if names else [1.0] * len(o.data.vertices), strict=True):
        if w > 0:
            p = o.matrix_world @ v.co
            v.co = back @ p.lerp(Vector(how(p.copy())), w)


def grow(pivot, x, y, z):
    return lambda p: pivot + Vector(((p.x - pivot.x) * x, (p.y - pivot.y) * y, (p.z - pivot.z) * z))


def face(p):
    if p.y < -2.5 and abs(p.x) < 0.45 and 9.15 < p.z < 10.3:  # the nose: long, hanging, round at the end
        t = min(1.0, (-2.5 - p.y) / 0.6)
        p.y -= 0.75 * t
        p.z -= 0.25 * t
        p.x *= 1 + 1.1 * t
    if abs(p.x) > 0.95:  # the ears: longer, and they hang
        t = abs(p.x) - 0.95
        p.x += math.copysign(t * 0.35, p.x)
        p.z -= t * 0.55
    return p


def belly(p):
    high = math.exp(-(((p.z - 6.35) / 0.95) ** 2))
    front = max(0.0, min(1.0, (1.1 - p.y) / 1.4))
    p.y -= 1.5 * high * front
    p.x *= 1 + 0.3 * high
    return p


def reshape(body, others):
    """others: everything that sits on him."""
    for o in [body, *others]:
        move(o, HEAD if o.vertex_groups else None, face)
    eyes = bpy.data.objects["Eyes"]
    for side, big in ((-1, 1.55), (1, 2.0)):  # one bigger than the other
        pts = [v.co for v in eyes.data.vertices if v.co.x * side > 0]
        mid = sum(pts, Vector()) / len(pts)
        for c in pts:
            c[:] = mid + (c - mid) * big
    for o in [body, *others]:
        move(o, HEAD, grow(NECK, BIG, BIG, BIG))
        move(o, TORSO, belly)
    for side, s in (("L", 1), ("R", -1)):
        move(body, [f"foot_{side}", f"toe_{side}"], grow(Vector((s * 1.36, 0.3, -0.14)), 1.35, 1.5, 1.2))
        hand = [g.name for g in body.vertex_groups if g.name.endswith("_" + side) and g.name.startswith(("hand", "index", "pinky", "thumb"))]
        move(body, hand, grow(Vector((s * 4.15, -0.57, 6.92)), 1.0, 1.0, 1.0))


class Tailor:
    def __init__(self, body, arm, surface):
        self.body, self.arm, self.surface = body, arm, surface
        self.made = []
        self.dice = random.Random(3)
        self.tree = BVHTree.FromPolygons(
            [body.matrix_world @ v.co for v in body.data.vertices], [p.vertices for p in body.data.polygons]
        )

    def front(self, x, z):
        hit = self.tree.ray_cast(Vector((x, -12, z)), Vector((0, 1, 0)))[0]
        return hit.y if hit else None

    def top(self, x, y):
        hit = self.tree.ray_cast(Vector((x, y, 20)), Vector((0, 0, -1)))[0]
        return hit.z if hit else 12.0

    def piece(self, name, bm, material, bone=None, smooth=True):
        me = bpy.data.meshes.new(name)
        bm.to_mesh(me)
        bm.free()
        for p in me.polygons:
            p.use_smooth = smooth
        o = bpy.data.objects.new(name, me)
        bpy.context.scene.collection.objects.link(o)
        me.materials.append(material)
        if bone:
            o.vertex_groups.new(name=bone).add(range(len(me.vertices)), 1.0, "REPLACE")
        o.modifiers.new("rig", "ARMATURE").object = self.arm
        self.made.append(o)
        return o

    def solid(self, name, bone, material, kind, at, size, turn=(0, 0, 0), rough=0.0, smooth=True, **how):
        bm = bmesh.new()
        if kind == "ball":
            bmesh.ops.create_uvsphere(bm, u_segments=16, v_segments=10, radius=1)
        elif kind == "half":
            bmesh.ops.create_uvsphere(bm, u_segments=20, v_segments=14, radius=1)
            bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.z < -0.01], context="VERTS")
        elif kind == "cube":
            bmesh.ops.create_cube(bm, size=2)
            bmesh.ops.bevel(bm, geom=bm.edges[:], offset=0.25, segments=2, affect="EDGES")
        elif kind == "cone":
            bmesh.ops.create_cone(bm, segments=how.get("n", 12), radius1=1, radius2=how.get("r2", 0.0), depth=2, cap_ends=how.get("caps", True))
        elif kind == "ring":
            n, m, r = 24, 8, how["r"]
            grid = [
                [
                    bm.verts.new(((1 + r * math.cos(b)) * math.cos(a), (1 + r * math.cos(b)) * math.sin(a), r * math.sin(b)))
                    for b in (j * math.tau / m for j in range(m))
                ]
                for a in (i * math.tau / n for i in range(n))
            ]
            for i in range(n):
                for j in range(m):
                    bm.faces.new((grid[i][j], grid[(i + 1) % n][j], grid[(i + 1) % n][(j + 1) % m], grid[i][(j + 1) % m]))
        for v in bm.verts:
            v.co *= 1 + self.dice.uniform(-rough, rough)
        turned = Matrix.Translation(at) @ Matrix.Rotation(turn[2], 4, "Z") @ Matrix.Rotation(turn[1], 4, "Y") @ Matrix.Rotation(turn[0], 4, "X")
        bm.transform(turned @ Matrix.Diagonal((*size, 1)))
        return self.piece(name, bm, material, bone, smooth)

    def shell(self, name, material, keep, cuts, off, groups=True):
        """A garment cut out of his own skin, so that it bends with him."""
        o = self.body.copy()
        o.data = self.body.data.copy()
        o.name = o.data.name = name
        bpy.context.scene.collection.objects.link(o)
        bm = bmesh.new()
        bm.from_mesh(o.data)
        for at, along in cuts:
            bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=at, plane_no=along)
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if not keep(f.calc_center_median())], context="FACES")
        bm.normal_update()
        for v in bm.verts:
            v.co += v.normal * off(v.co)
        uv = bm.loops.layers.uv.active
        for f in bm.faces:
            for loop in f.loops:
                c = loop.vert.co
                side = c.y if abs(f.normal.x) > 0.75 else c.x
                loop[uv].uv = (side * 0.17 + 0.5, c.z * 0.17)
        bm.to_mesh(o.data)
        bm.free()
        o.data.materials.clear()
        o.data.materials.append(material)
        self.made.append(o)
        return o

    def join(self, name):
        """All that was made since the last join becomes one thing."""
        for o in bpy.context.view_layer.objects:
            o.select_set(False)
        for o in self.made:
            o.select_set(True)
        bpy.context.view_layer.objects.active = self.made[0]
        if len(self.made) > 1:
            bpy.ops.object.join()
        o = bpy.context.view_layer.objects.active
        o.name = o.data.name = name
        self.made = []
        return o


def blotches(name, base, spots, n, size=128, seed=1):
    """Cloth with stains."""
    dice = random.Random(seed)
    image = bpy.data.images.new(name, size, size)
    drops = [(dice.random(), dice.random() ** 1.5, dice.uniform(0.02, 0.1)) for _ in range(n)]
    px = []
    for y in range(size):
        for x in range(size):
            k = dice.uniform(0.85, 1.05)
            c = [v * k for v in base]
            for a, b, r in drops:
                if (x / size - a) ** 2 + (y / size - b) ** 2 < (r * dice.uniform(0.8, 1.1)) ** 2:
                    c = [v * k for v in spots]
            px += [*c, 1]
    image.pixels = px
    return image


def dress(body, arm, surface, hearts):
    t = Tailor(body, arm, surface)
    done = []
    cloth = surface("leather", color=(0.16, 0.08, 0.035, 1), rough=0.85)
    dark = surface("rag", color=(0.05, 0.035, 0.06, 1), rough=0.95)
    iron = surface("iron", color=(0.2, 0.21, 0.23, 1), metal=0.3, rough=0.45)
    gold = surface("gold2", color=(0.85, 0.5, 0.08, 1), metal=0.3, rough=0.3)
    ivory = surface("ivory", color=(0.72, 0.64, 0.45, 1), rough=0.5)
    green = surface("potion", color=(0.15, 0.75, 0.1, 1), rough=0.1)
    red = surface("velvet", color=(0.3, 0.015, 0.03, 1), rough=0.9)
    fur = surface("fur", color=(0.75, 0.7, 0.6, 1), rough=1.0)
    stone = surface("stones", color=(0.22, 0.19, 0.16, 1), rough=0.95)
    up, x1 = Vector((0, 0, 1)), Vector((1, 0, 0))

    # Always: boxers with hearts, buck teeth, tusks
    t.shell(
        "boxers",
        surface("boxers", hearts, rough=0.9),
        lambda c: 3.25 < c.z < 5.95 and abs(c.x) < 2.6,
        [((0, 0, 3.25), up), ((0, 0, 5.95), up)],
        lambda c: 0.13 + 0.16 * max(0.0, min(1.0, (5.2 - c.z) / 1.9)),
    )
    done.append(t.join("boxers"))
    for x, z, size, turn in (
        (-0.17, 8.72, (0.16, 0.07, 0.27), (0, 0.06, 0)),
        (0.2, 8.68, (0.17, 0.07, 0.31), (0, -0.05, 0)),
    ):
        t.solid("tooth", "head", ivory, "cube", (x, (t.front(x, z) or -3.2) - 0.06, z), size, turn)
    for s in (-1, 1):
        y = t.front(s * 0.62, 8.95) or -2.9
        t.solid("tusk", "head", ivory, "cone", (s * 0.62, y - 0.1, 9.05), (0.11, 0.11, 0.36), (0.25, s * 0.25, 0))
    done.append(t.join("teeth"))
    # Scars: one on the forehead, one stitched across the belly
    pink = surface("scar", color=(0.42, 0.2, 0.16, 1), rough=0.6)
    for bone, (ax, az), (bx, bz), n in (("head", (-0.75, 12.3), (-0.2, 11.4), 9), ("spine2", (0.2, 7.0), (1.15, 6.3), 10)):
        for k in range(n):
            x, z = ax + (bx - ax) * k / (n - 1), az + (bz - az) * k / (n - 1)
            y = t.front(x, z)
            if y is None:
                continue
            t.solid("scar", bone, pink, "ball", (x, y, z), (0.1, 0.05, 0.1))
            if k % 3 == 1:
                t.solid("stitch", bone, dark, "cube", (x, y - 0.03, z), (0.17, 0.03, 0.03), (0, -0.7, 0))
    done.append(t.join("scars"))

    # Two pupils that do not agree
    eyes = [bpy.data.objects["Eyes"].matrix_world @ v.co for v in bpy.data.objects["Eyes"].data.vertices]
    black = surface("pupil", color=(0.01, 0.01, 0.01, 1), rough=0.1)
    for s, inward, up_ in ((-1, 0.3, -0.12), (1, 0.12, 0.2)):
        pts = [p for p in eyes if p.x * s > 0]
        mid = sum(pts, Vector()) / len(pts)
        r = max((p - mid).length for p in pts)
        way = Vector((-s * inward, -1, up_)).normalized()
        flat = min(pts, key=lambda p: p.y)
        at = Vector((mid.x + way.x * r * 0.7, flat.y + 0.03, mid.z + way.z * r * 0.7))
        t.solid("pupil", "head", black, "ball", at, (r * 0.3, 0.09, r * 0.34))
    done.append(t.join("pupils"))

    crown = t.top(0, -1.6) - 0.35
    wide = 1.5

    # Pan: apron, cooking pot, spiked shoulders
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UV")
    cols, rows, grid, last = 9, 12, [], -1.0
    for j in range(rows):
        z = 8.1 - j * 4.9 / (rows - 1)
        row = []
        for i in range(cols):
            x = (i / (cols - 1) * 2 - 1) * (0.75 if j < 3 else 1.35)
            y = t.front(x, max(z, 5.0))
            last = y if y is not None and y > -3.6 else last
            hem = 0.12 * math.sin(i * 2.4) if j == rows - 1 else 0
            row.append(bm.verts.new((x, last - 0.28, z + hem)))
        grid.append(row)
    for j in range(rows - 1):
        for i in range(cols - 1):
            f = bm.faces.new((grid[j][i], grid[j + 1][i], grid[j + 1][i + 1], grid[j][i + 1]))
            for loop, (a, b) in zip(f.loops, ((i, j), (i, j + 1), (i + 1, j + 1), (i + 1, j)), strict=True):
                loop[uv].uv = (a / (cols - 1), 1 - b / (rows - 1))
    apron = surface("apron", blotches("apron", (0.42, 0.36, 0.26), (0.2, 0.01, 0.01), 16), rough=0.95)
    t.piece("apron", bm, apron, "spine2")
    done.append(t.join("pan1_apron"))
    at = (0, -1.55, crown - 0.55)
    t.solid("pot", "head", iron, "half", at, (wide * 1.08, wide * 1.08, 1.35), (0.12, 0.1, 0), rough=0.012)
    t.solid("rim", "head", iron, "ring", at, (wide * 1.1, wide * 1.1, 1.0), (0.12, 0.1, 0), r=0.08)
    for s in (-1, 1):
        t.solid("ear", "head", iron, "ring", (s * (wide + 0.3), -1.55, crown - 0.55 - s * 0.14), (0.3, 0.22, 0.4), (0.1, 0.1, 0), r=0.2)
    t.solid("knob", "head", iron, "ball", (0.13, -1.7, crown + 0.85), (0.2, 0.2, 0.17))
    done.append(t.join("pan3_pot"))
    for s, side in ((1, "L"), (-1, "R")):
        t.solid("pad", "upperarm_" + side, iron, "half", (s * 1.95, 0.05, 8.55), (1.0, 0.95, 0.75), (0, s * 0.55, 0), rough=0.02)
        t.solid("edge", "upperarm_" + side, cloth, "ring", (s * 1.95, 0.05, 8.55), (1.0, 0.95, 0.8), (0, s * 0.55, 0), r=0.09)
        for k in range(3):
            a = s * (0.05 + k * 0.5)
            out = Vector((math.sin(a), 0, math.cos(a)))
            t.solid("spike", "upperarm_" + side, ivory, "cone", Vector((s * 1.95, 0.05, 8.55)) + out * 1.05, (0.16, 0.16, 0.5), (0, a, 0))
    done.append(t.join("pan5_spikes"))

    # Rock: a bag of stones, the pack, the hood, goggles
    t.solid("strap", "spine3", cloth, "ring", (0, 0.35, 7.3), (1.75, 1.55, 1.3), (0, 0.75, 0), r=0.07)
    t.solid("bag", "spine1", cloth, "ball", (-1.85, 0.0, 5.3), (0.62, 0.6, 0.78), rough=0.04)
    for k in range(5):
        t.solid("stone", "spine1", stone, "ball", (-1.85 + 0.32 * math.cos(k * 1.3), 0.32 * math.sin(k * 1.3), 5.95), (0.26, 0.24, 0.22), rough=0.12)
    done.append(t.join("rock1_bag"))
    t.solid("pack", "spine3", cloth, "cube", (0, 2.75, 7.9), (1.25, 0.85, 1.35), (-0.15, 0, 0), rough=0.04)
    t.solid("roll", "spine3", fur, "cone", (0, 2.6, 9.55), (0.4, 0.4, 1.5), (0, math.pi / 2, 0), r2=1.0)
    t.solid("pocket", "spine3", surface("canvas", color=(0.3, 0.2, 0.09, 1)), "cube", (0.1, 3.6, 7.5), (0.75, 0.3, 0.6), (-0.15, 0, 0))
    for x, m, h in ((-0.9, iron, 1.5), (0.0, gold, 1.1), (0.85, ivory, 1.7)):
        t.solid("junk", "spine3", m, "cone", (x, 2.9, 9.5 + h * 0.4), (0.09, 0.09, h), (0.1, x * 0.3, 0), r2=0.8)
    t.solid("plate", "spine3", gold, "ring", (0.0, 2.95, 10.6), (0.42, 0.42, 0.5), (math.pi / 2, 0, 0), r=0.25)
    done.append(t.join("rock3_pack"))
    t.shell(
        "hood",
        cloth,
        lambda c: c.z > 9.1 and abs(c.x) < 1.6 and c.y > -2.15 - 0.45 * max(0.0, c.z - 12.2),
        [((1.6, 0, 0), x1), ((-1.6, 0, 0), x1), ((0, -2.15, 0), Vector((0, 1, 0)))],
        lambda c: 0.2,
    )
    t.solid("collar", "spine4", cloth, "ring", (0, -0.35, 9.05), (1.35, 1.25, 1.2), (0.45, 0, 0), r=0.3, rough=0.03)
    done.append(t.join("rock5_hood"))
    for s in (-1, 1):
        y, z = -3.15, crown + 0.05
        t.solid("rim", "head", gold, "ring", (s * 0.55, y, z), (0.45, 0.45, 0.6), (1.1, 0, 0), r=0.24)
        t.solid("glass", "head", green, "ball", (s * 0.55, y, z), (0.4, 0.4, 0.14), (1.1, 0, 0))
    t.solid("band", "head", cloth, "ring", (0, -1.55, crown - 0.75), (wide * 1.12, wide * 1.1, 1), (0.15, 0, 0), r=0.07)
    done.append(t.join("rock8_goggles"))

    # Hex: potions, a skull for a hat, a ragged cape, antlers
    for k, x in enumerate((-1.1, -0.35, 0.45, 1.2)):
        y = (t.front(x, 5.9) or -1.0) - 0.3
        t.solid("glass", "spine1", green if k % 2 else red, "ball", (x, y, 5.65), (0.24, 0.24, 0.3))
        t.solid("cork", "spine1", cloth, "cone", (x, y, 6.03), (0.1, 0.1, 0.13), r2=1.0)
    done.append(t.join("hex1_potions"))
    z = crown + 0.02
    t.solid("skull", "head", ivory, "ball", (0, -1.75, z), (wide * 1.02, wide * 1.15, 1.0), (0.15, 0, 0), rough=0.015)
    t.solid("snout", "head", ivory, "cone", (0, -3.25, z - 0.2), (0.55, 0.4, 0.85), (1.75, 0, 0), r2=0.5)
    for s in (-1, 1):
        t.solid("socket", "head", dark, "ball", (s * 0.52, -2.85, z + 0.18), (0.34, 0.22, 0.34))
        for k in range(3):
            t.solid("fang", "head", ivory, "cone", (s * (0.18 + k * 0.17), -3.85 + k * 0.35, z - 0.62), (0.08, 0.08, 0.24), (math.pi, 0, 0))
    done.append(t.join("hex3_skull"))
    for name, material, trim, torn in (("hex5_cape", dark, dark, 0.9), ("king_cape", red, fur, 0.0)):
        bm = bmesh.new()
        n, m, grid = 15, 9, []
        for j in range(m):
            k = j / (m - 1)
            row = []
            for i in range(n):
                a = (i / (n - 1) - 0.5) * (2.5 - 0.5 * k)
                r = 1.45 + 1.5 * k + 0.16 * k * math.sin(i * 1.7)
                hem = torn * t.dice.random() * (j == m - 1) * 1.4
                row.append(bm.verts.new((r * math.sin(a), 0.0 + 1.15 + 1.35 * math.sin(min(1.0, k * 2.2) * math.pi / 2) - 0.25 * k - (1 - math.cos(a)) * 1.9 + 0.12 * math.sin(i * 1.7), 9.3 - 7.4 * k + hem)))
            grid.append(row)
        for j in range(m - 1):
            for i in range(n - 1):
                bm.faces.new((grid[j][i], grid[j + 1][i], grid[j + 1][i + 1], grid[j][i + 1]))
        t.piece(name, bm, material, "spine4")
        t.solid("collar", "spine4", trim, "ring", (0, -0.35, 9.05), (1.4, 1.3, 1.2), (0.45, 0, 0), r=0.32, rough=0.06)
        done.append(t.join(name))
    for s in (-1, 1):
        at = Vector((s * 0.95, -1.4, crown + 0.9))
        for k, (out, high, size) in enumerate(((0.35, 0.7, 0.2), (0.75, 0.75, 0.15), (0.45, 0.8, 0.11))):
            tip = at + Vector((s * out, 0.1, high))
            d = tip - at
            t.solid("horn", "head", ivory, "cone", at + d / 2, (size, size, d.length / 2 + 0.05), (0, math.atan2(d.x, d.z), 0), r2=0.7)
            side = s * (1 if k % 2 else -0.5)
            t.solid("tine", "head", ivory, "cone", tip + Vector((side * 0.3, -0.1, 0.3)), (size * 0.6, size * 0.6, 0.45), (0.2, side * 0.8, 0))
            at = tip
    done.append(t.join("hex8_antlers"))

    # Won from the king
    at = Vector((0.15, -1.6, crown - 0.05))
    t.solid("band", "head", gold, "cone", at, (wide * 0.82, wide * 0.82, 0.32), (0.05, 0.16, 0), r2=1.08, n=20, caps=False, smooth=False)
    for k in range(7):
        a = k * math.tau / 7
        p = at + Vector((math.cos(a) * wide * 0.86, math.sin(a) * wide * 0.86, 0.6 - 0.15 * math.cos(a)))
        t.solid("point", "head", gold, "cone", p, (0.22, 0.14, 0.42), (0, 0.16, a + math.pi / 2), n=4, smooth=False)
        t.solid("gem", "head", red if k % 2 else green, "ball", p + Vector((math.cos(a) * 0.06, math.sin(a) * 0.06, -0.58)), (0.13, 0.13, 0.13))
    done.append(t.join("king_crown"))
    return done
