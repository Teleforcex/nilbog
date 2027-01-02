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


def crown(p):
    """A round top: the plain goblin's is cut off flat. Before the hats are made, so they fit."""
    if p.z > 12.2:
        near = math.exp(-((p.x / 1.25) ** 2) - (((p.y + 1.3) / 1.5) ** 2))
        p.z += 0.26 * near * min(1.0, (p.z - 12.2) / 0.5)
    return p


def _apply(o, kind, **how):
    """A modifier, before the skeleton gets hold of him."""
    m = o.modifiers.new("once", kind)
    for k, v in how.items():
        setattr(m, k, v)
    bpy.context.view_layer.objects.active = o
    while o.modifiers[0] != m:
        bpy.ops.object.modifier_move_up(modifier=m.name)
    bpy.ops.object.modifier_apply(modifier=m.name)


def smooth(body, done):
    """Last of all, so that clothes are still cut from the simple body: round him off, and sew the boxers properly."""
    _apply(body, "SUBSURF", levels=1, subdivision_type="CATMULL_CLARK")
    for o in done:
        if o.name == "gear_redbeard":
            _apply(o, "DECIMATE", ratio=0.32)
        if o.name in ("gear_boneribs", "rock5_jerkin", "hex5_ribs"):   # the file may not be larger than 5 MB
            _apply(o, "DECIMATE", ratio=0.75)
        if o.name == "boxers":
            _apply(o, "SUBSURF", levels=1, subdivision_type="CATMULL_CLARK")
            uv = o.data.uv_layers.active.data
            for p in o.data.polygons:   # cut flat in front and behind, and a strip down each side
                if "boxers" not in o.data.materials[p.material_index].name:
                    continue
                side = abs(p.normal.x) > 0.88
                for k in p.loop_indices:
                    c = o.data.vertices[o.data.loops[k].vertex_index].co
                    uv[k].uv = ((c.y if side else c.x) * 0.215 + 0.125, c.z * 0.215 + 0.02)
            for v in o.data.vertices:
                c = v.co
                low = max(0.0, min(1.0, (5.3 - c.z) / 1.8))
                round_ = math.atan2(c.y + 0.6, c.x)
                out = Vector((c.x, c.y + 0.6, 0)).normalized()
                fold = 0.075 * low * math.sin(round_ * 15) + 0.045 * (1 - low) * math.sin(round_ * 26)   # wide below, gathered above
                c += out * (0.1 * low + fold)
    for o in [body, *done]:
        if o.name in ("Body", "boxers"):
            for p in o.data.polygons:
                p.use_smooth = True


def reshape(body, others):
    """others: everything that sits on him."""
    for o in [body, *others]:
        move(o, HEAD if o.vertex_groups else None, face)
    eyes = bpy.data.objects["Eyes"]
    for side, big in ((-1, 1.2), (1, 1.2)):
        pts = [v.co for v in eyes.data.vertices if v.co.x * side > 0]
        mid = sum(pts, Vector()) / len(pts)
        for c in pts:
            c[:] = mid + (c - mid) * big
    for o in [body, *others]:
        move(o, HEAD, grow(NECK, BIG, BIG, BIG))
        move(o, TORSO, belly)
        move(o, HEAD, crown)
    for side, s in (("L", 1), ("R", -1)):
        move(body, [f"foot_{side}", f"toe_{side}"], grow(Vector((s * 1.36, 0.3, -0.14)), 1.4, 1.28, 1.45))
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
        if not me.uv_layers:
            uv = me.uv_layers.new(name="UV").data
            for p in me.polygons:
                a, b = ((1, 2), (0, 2), (0, 1))[max(range(3), key=lambda i: abs(p.normal[i]))]
                for n in p.loop_indices:
                    c = me.vertices[me.loops[n].vertex_index].co
                    uv[n].uv = (c[a] * 0.3, c[b] * 0.3)
        o = bpy.data.objects.new(name, me)
        bpy.context.scene.collection.objects.link(o)
        me.materials.append(material)
        if bone == "skin":
            self.follow(o)
        elif bone:
            o.vertex_groups.new(name=bone).add(range(len(me.vertices)), 1.0, "REPLACE")
        o.modifiers.new("rig", "ARMATURE").object = self.arm
        self.made.append(o)
        return o

    def follow(self, o):
        """It moves like the skin that is nearest to it."""
        body = self.body
        for v in o.data.vertices:
            face = self.tree.find_nearest(v.co)[2]
            near = min(body.data.polygons[face].vertices, key=lambda k: (body.matrix_world @ body.data.vertices[k].co - v.co).length)
            for g in body.data.vertices[near].groups:
                name = body.vertex_groups[g.group].name
                (o.vertex_groups.get(name) or o.vertex_groups.new(name=name)).add([v.index], g.weight, "REPLACE")

    def width(self, x, y, z):
        """How far the skin is from here to the sides, the front and the back."""
        out = []
        for way in ((1, 0, 0), (-1, 0, 0), (0, -1, 0), (0, 1, 0)):
            hit = self.tree.ray_cast(Vector((x, y, z)), Vector(way))
            out.append(hit[3] if hit[0] else 1.0)
        return out

    def limb(self, name, bone, t0, t1, material, thick, trim=None, rivets=None, wide=1.5, n=8):
        """A plate round a limb, from t0 to t1 along the bone, with edges and rivets."""
        b = self.arm.data.bones[bone]
        a, z = self.arm.matrix_world @ b.head_local, self.arm.matrix_world @ b.tail_local
        way = z - a
        unit = way.normalized()

        def near(lo, hi):
            def ok(c):
                t = (c - a).dot(way) / way.length_squared
                return lo - 0.001 < t < hi + 0.001 and (c - a - way * t).length < wide

            return ok

        def band(lo, hi, m, off):
            self.shell(name, m, near(lo, hi), [(a + way * lo, unit), (a + way * hi, unit)], lambda c: off)

        band(t0, t1, material, thick)
        if trim:
            edge = 0.16 / way.length
            band(t0, t0 + edge, trim, thick + 0.06)
            band(t1 - edge, t1, trim, thick + 0.06)
        if rivets:
            side = unit.orthogonal()
            for t in (t0 + 0.32 / way.length, t1 - 0.32 / way.length):
                for k in range(n):
                    d = Matrix.Rotation(k * math.tau / n, 3, unit) @ side
                    hit = self.tree.ray_cast(a + way * t, d)
                    if hit[0] and hit[3] < wide:
                        self.solid("rivet", bone, rivets, "ball", hit[0] + d * (thick + 0.02), (0.065, 0.065, 0.065))

    def torso(self, material, trim, thick, lo=5.75, hi=8.75, wide=1.7, seams=()):
        """A breastplate cut out of his own chest, with a hem, a collar edge and seams."""
        up, x1 = Vector((0, 0, 1)), Vector((1, 0, 0))

        def band(a, b, m, off):
            cuts = [((0, 0, a), up), ((0, 0, b), up), ((wide, 0, 0), x1), ((-wide, 0, 0), x1)]
            self.shell("torso", m, lambda c: a < c.z < b and abs(c.x) < wide and c.y > -2.9, cuts, lambda c: off)

        band(lo, hi, material, thick)
        for z in (lo, hi - 0.17, *seams):
            band(z, z + 0.17, trim, thick + 0.06)

    def pin(self, x, z, material, size, thick, kind="ball", turn=(0, 0, 0), back=False, **how):
        """Something small fixed on the front (or the back) of the torso."""
        hit = self.tree.ray_cast(Vector((x, 12 if back else -12, z)), Vector((0, -1 if back else 1, 0)))[0]
        if hit:
            self.solid("pin", "skin", material, kind, hit + Vector((0, thick if back else -thick, 0)), size, turn, **how)

    def solid(self, name, bone, material, kind, at, size, turn=(0, 0, 0), rough=0.0, smooth=True, **how):
        bm = bmesh.new()
        if kind == "ball":
            u, v = (4, 3) if max(size) < 0.1 else (6, 4) if max(size) < 0.26 else (8, 5) if max(size) < 0.35 else (12, 8)
            bmesh.ops.create_uvsphere(bm, u_segments=u, v_segments=v, radius=1)
        elif kind == "half":
            bmesh.ops.create_uvsphere(bm, u_segments=8 if max(size) < 0.3 else 14, v_segments=6 if max(size) < 0.3 else 8, radius=1)
            bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.z < -0.01], context="VERTS")
        elif kind == "cube":
            bmesh.ops.create_cube(bm, size=2)
            if max(size) > 0.2:
                bmesh.ops.bevel(bm, geom=bm.edges[:], offset=0.25, segments=1 if max(size) < 0.6 else 2, affect="EDGES")
        elif kind == "cone":
            bmesh.ops.create_cone(bm, segments=how.get("n", 12 if max(size) > 0.5 else 7), radius1=1, radius2=how.get("r2", 0.0), depth=2, cap_ends=how.get("caps", True))
        elif kind == "ring":
            n, m, r = (20, 6, how["r"]) if max(size) > 0.5 else (12, 5, how["r"])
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


def beard(t, surface, gold, dark):
    """Red, knotted and braided like a dwarf's, with Henrietta's feathers stuck in it."""
    hair = surface("beard", color=(0.24, 0.018, 0.006, 1), rough=0.9)
    light = surface("beard2", color=(0.36, 0.035, 0.01, 1), rough=0.85)
    blue = surface("feather", color=(0.1, 0.17, 0.36, 1), rough=0.6)
    pale = surface("quill", color=(0.72, 0.74, 0.78, 1), rough=0.6)

    def braid(top, end, knots, size):
        """Two strands over and under each other, and a gold ring at the end."""
        for k in range(knots):
            p = top.lerp(end, k / (knots - 1))
            p.y -= 0.16 * math.sin(math.pi * k / (knots - 1))
            r = size * (1 - 0.4 * k / (knots - 1))
            s = 1 if k % 2 else -1
            t.solid("knot", "head", light if k % 3 == 1 else hair, "ball", p + Vector((s * r * 0.42, 0, 0)), (r * 0.98, r * 0.9, r * 1.4), (0, s * 0.6, 0), rough=0.05)
        down = (end - top).normalized()
        last = size * 0.62
        t.solid("band", "head", gold, "ring", end + down * last * 0.5, (last * 0.95, last * 0.95, last * 1.3), (0.15, 0, 0), r=0.3)
        t.solid("tuft", "head", hair, "cone", end + down * last * 1.7, (last * 0.95, last * 0.85, last * 1.3), (math.pi, 0, 0), n=7, rough=0.06)

    def feather(at, lean, turn, size):
        """Long and flat, pale along the quill, pointing down and out."""
        way = Vector((math.sin(lean), -0.25, -math.cos(lean))).normalized()
        t.solid("vane", "head", blue, "ball", at + way * size * 0.75, (size * 0.24, 0.035, size * 0.72), (-0.25, -lean, turn), rough=0.03)
        t.solid("quill", "head", pale, "ball", at + way * size * 0.62, (0.03, 0.05, size * 0.78), (-0.25, -lean, turn))
        t.solid("tip", "head", pale, "ball", at + way * size * 1.3, (size * 0.13, 0.042, size * 0.17), (-0.25, -lean, turn))

    # Along the jaw, ear to ear, thick at the chin
    for row in range(2):
        for k in range(11):
            a = (k - 5) / 5
            z = 8.95 + 0.75 * abs(a) ** 1.6 - 0.3 * row
            x = a * 1.3
            y = max(t.front(x * 0.85, z) or -2.3, -3.25) - 0.05
            n = (0.95 - 0.35 * abs(a)) * (1 - 0.15 * row)
            t.solid("lock", "head", light if (k + row) % 3 == 0 else hair, "ball", (x, y + 0.45 * abs(a) ** 2, z - n * 0.45), (0.36, 0.3, n * 0.72), (0.12, a * 0.25, 0), rough=0.05)
    # Moustache
    for s in (-1, 1):
        for k in range(4):
            x = s * (0.28 + 0.28 * k)
            z = 9.28 - 0.05 * k * k
            y = (t.front(x, z) or -3.0) - 0.1
            t.solid("tash", "head", hair if k % 2 else light, "ball", (x, y, z), (0.33 - 0.03 * k, 0.2, 0.17 - 0.01 * k), (0, s * (0.25 + 0.2 * k), 0), rough=0.04)
    chin = (t.front(0, 8.5) or -2.9) - 0.25
    chin = min(chin, -2.9)
    braid(Vector((0, chin, 8.2)), Vector((0.05, chin - 0.75, 5.9)), 8, 0.4)
    for s in (-1, 1):
        braid(Vector((s * 0.72, chin + 0.15, 8.4)), Vector((s * 1.05, chin - 0.3, 6.75)), 6, 0.29)
        feather(Vector((s * 0.95, chin - 0.3, 7.75)), s * 0.75, s * 0.2, 0.85)
    feather(Vector((0.2, chin - 0.8, 6.9)), 0.45, 0.1, 0.8)
    feather(Vector((-0.25, chin - 0.75, 7.6)), -0.35, -0.1, 0.9)
    return t.join("gear_redbeard")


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

    # Always: boxers with hearts. No teeth: merlin had them taken out
    t.shell(
        "boxers",
        surface("boxers", hearts, rough=0.9),
        lambda c: 3.25 < c.z < 5.95 and abs(c.x) < 2.6,
        [((0, 0, 3.25), up), ((0, 0, 5.95), up)],
        lambda c: 0.13 + 0.16 * max(0.0, min(1.0, (5.2 - c.z) / 1.9)),
    )
    band = surface("waistband", color=(0.5, 0.012, 0.02, 1), rough=0.8)
    thread = surface("button", color=(0.8, 0.74, 0.6, 1), rough=0.4)
    for lo, hi, off in ((5.62, 5.98, 0.24), (5.76, 5.84, 0.3)):   # elastic, and the seam along it
        t.shell("band", band if off < 0.3 else thread, lambda c, lo=lo, hi=hi: lo < c.z < hi and abs(c.x) < 2.6, [((0, 0, lo), up), ((0, 0, hi), up)], lambda c, off=off: off)
    for z in (5.25, 4.85):   # the fly has two buttons. One is left
        y = t.front(0.0, z)
        if y is not None and z > 5:
            t.solid("button", "skin", thread, "ball", (0.06, y - 0.27, z), (0.11, 0.05, 0.11))
    done.append(t.join("boxers"))
    done.append(beard(t, surface, gold, dark))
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

    # Pupils: he squints a little
    eyes = [bpy.data.objects["Eyes"].matrix_world @ v.co for v in bpy.data.objects["Eyes"].data.vertices]
    black = surface("pupil", color=(0.01, 0.01, 0.01, 1), rough=0.1)
    for s, inward, up_ in ((-1, 0.3, 0.0), (1, 0.3, 0.0)):
        pts = [p for p in eyes if p.x * s > 0]
        mid = sum(pts, Vector()) / len(pts)
        r = max((p - mid).length for p in pts)
        way = Vector((-s * inward, -1, up_)).normalized()
        flat = min(pts, key=lambda p: p.y)
        at = Vector((mid.x + way.x * r * 0.7, flat.y + 0.03, mid.z + way.z * r * 0.7))
        t.solid("pupil", "head", black, "ball", at, (r * 0.3, 0.09, r * 0.34))
    done.append(t.join("pupils"))

    crown = t.top(0, -1.6)
    rust = surface("plate", blotches("plate", (0.3, 0.3, 0.31), (0.2, 0.1, 0.05), 40, seed=4), metal=0.35, rough=0.45)
    hide = surface("hide", blotches("hide", (0.17, 0.09, 0.045), (0.08, 0.045, 0.025), 30, seed=5), rough=0.8)
    bones = surface("bones", blotches("bones", (0.66, 0.58, 0.42), (0.32, 0.24, 0.13), 26, seed=6), rough=0.6)
    linen = surface("linen", blotches("linen", (0.09, 0.07, 0.11), (0.04, 0.03, 0.05), 20, seed=7), rough=0.95)
    gilt = surface("gilt", blotches("gilt", (0.8, 0.5, 0.11), (0.42, 0.22, 0.05), 24, seed=8), metal=0.35, rough=0.32)
    sides = ((1, "L"), (-1, "R"))

    def hat(z, more=0.07):
        """Where the head is at this height, and how wide: so every hat fits."""
        r, le, f, b = t.width(0, -1.5, z)
        return Vector((0, -1.5 + (b - f) / 2, z)), max(r, le) + more, (f + b) / 2 + more

    def shoulders(material, edge, spike, size=0.74, lames=2):
        for s, side in sides:
            bone = "upperarm_" + side
            at = Vector((s * 1.85, 0.05, 8.42))
            turn = (0, s * 0.6, 0)
            for k in range(lames):
                low = Vector((s * 0.2, 0, -0.27)) * k
                t.solid("lame", bone, material, "half", at + low, (size - 0.05 * k, size - 0.05 * k, size * 0.72), turn, rough=0.012)
                t.solid("edge", bone, edge, "ring", at + low, (size - 0.05 * k, size - 0.05 * k, size), turn, r=0.07)
            out = Matrix.Rotation(s * 0.6, 3, "Y")
            for k in range(6):
                a = k * math.tau / 6
                t.solid("rivet", bone, edge, "ball", at + out @ Vector((math.cos(a) * size * 0.93, math.sin(a) * size * 0.93, size * 0.2)), (0.055, 0.055, 0.055))
            if spike:
                for k in range(3):
                    a = s * (0.1 + k * 0.5)
                    d = Vector((math.sin(a), 0, math.cos(a)))
                    t.solid("spike", bone, spike, "cone", at + d * (size * 0.72 + 0.14), (0.1, 0.1, 0.26), (0, a, 0))

    def arms(material, trim, rivets, thick=0.07):
        for _s, side in sides:
            t.limb("bracer", "forearm_" + side, 0.12, 0.86, material, thick, trim, rivets, 0.9)

    def legs(material, trim, rivets, cap, thick=0.08):
        for s, side in sides:
            t.limb("greave", "lowerleg_" + side, 0.2, 0.84, material, thick, trim, rivets, 1.0)
            knee = Vector((s * 1.46, 0, 2.72))
            hit = t.tree.ray_cast(Vector((knee.x, -12, knee.z)), Vector((0, 1, 0)))[0]
            if hit:
                t.solid("knee", "lowerleg_" + side, cap, "half", hit + Vector((0, 0.1, -0.08)), (0.42, 0.42, 0.26), (math.pi / 2, 0, 0), rough=0.03)
                t.solid("knee", "lowerleg_" + side, trim, "ring", hit + Vector((0, 0.08, -0.08)), (0.42, 0.42, 0.5), (math.pi / 2, 0, 0), r=0.09)

    def buckles(material, z):
        """A belt with a buckle, above the boxers."""
        t.torso(cloth, cloth, 0.13, z, z + 0.3)
        t.pin(0, z + 0.15, material, (0.25, 0.2, 0.3), 0.24, "ring", (math.pi / 2, 0, 0), r=0.25)

    # Pan: everything made of kitchen iron
    def hang(material, high=7.0, top=0.85, low=1.1, off=0.24):
        """A cloth down his front."""
        bm = bmesh.new()
        uv = bm.loops.layers.uv.new("UV")
        cols, rows, grid = 9, 12, []
        for j in range(rows):
            z = high - j * (high - 3.1) / (rows - 1)
            row = []
            last = -1.0
            for i in range(cols):
                x = (i / (cols - 1) * 2 - 1) * (top if z > 6.3 else low)
                y = t.front(x, max(z, 5.2))
                last = y if y is not None and y > -3.6 else last
                hem = 0.12 * math.sin(i * 2.4) if j == rows - 1 else 0
                row.append(bm.verts.new((x, last - off, z + hem)))
            grid.append(row)
        for j in range(rows - 1):
            for i in range(cols - 1):
                f = bm.faces.new((grid[j][i], grid[j + 1][i], grid[j + 1][i + 1], grid[j][i + 1]))
                for loop, (a, b) in zip(f.loops, ((i, j), (i, j + 1), (i + 1, j + 1), (i + 1, j)), strict=True):
                    loop[uv].uv = (a / (cols - 1), 1 - b / (rows - 1))
        t.piece("apron", bm, material, "skin")

    hang(surface("apron", blotches("apron", (0.42, 0.36, 0.26), (0.2, 0.01, 0.01), 16), rough=0.95))
    done.append(t.join("pan1_apron"))
    arms(rust, iron, iron)
    done.append(t.join("pan1_arms"))
    at, rx, ry = hat(crown - 0.75)
    t.solid("pot", "head", rust, "half", at, (rx, ry, 1.05), (0.08, 0.06, 0), rough=0.012)
    t.solid("rim", "head", iron, "ring", at, (rx * 1.02, ry * 1.02, 1.0), (0.08, 0.06, 0), r=0.06)
    for k in range(12):
        a = k * math.tau / 12
        t.solid("rivet", "head", iron, "ball", at + Vector((math.cos(a) * rx * 0.99, math.sin(a) * ry * 0.99, 0.2)), (0.06, 0.06, 0.06))
    for s in (-1, 1):
        t.solid("ear", "head", iron, "ring", at + Vector((s * (rx + 0.15), 0, 0.12)), (0.2, 0.17, 0.3), (0.1, 0.1, 0), r=0.2)
    t.solid("knob", "head", iron, "ball", at + Vector((0.06, 0, 1.12)), (0.15, 0.15, 0.13))
    t.solid("nose", "head", iron, "cube", at + Vector((0, -ry - 0.05, -0.15)), (0.09, 0.05, 0.38), (0.12, 0, 0))
    done.append(t.join("pan3_pot"))
    t.torso(rust, iron, 0.1, seams=(7.2,))
    for x in (-1.15, -0.75, 0.75, 1.15):
        for z in (6.25, 7.0, 7.85):
            t.pin(x, z, iron, (0.07, 0.07, 0.07), 0.14)
    for z in (6.5, 7.6):
        t.pin(0, z, iron, (0.05, 0.05, 0.5), 0.15, "cube", (-0.15, 0, 0))
    for x, z, a in ((-0.5, 7.9, 0.6), (0.4, 7.75, 0.5), (0.55, 6.6, -0.5)):  # where swords went along it
        t.pin(x, z, dark, (0.02, 0.02, 0.28), 0.1, "cube", (0, a, 0))
    shoulders(rust, iron, ivory)
    done.append(t.join("pan5_plate"))
    legs(rust, iron, iron, rust)
    buckles(iron, 5.75)
    for s in (-1, 1):  # two small pans on his hips
        t.solid("pan", "hip_L" if s > 0 else "hip_R", iron, "cone", (s * 1.75, 0.3, 5.0), (0.5, 0.5, 0.06), (math.pi / 2, 0, s * 1.35), r2=1.0)
        t.solid("grip", "hip_L" if s > 0 else "hip_R", cloth, "cube", (s * 1.75, 0.3, 5.65), (0.06, 0.07, 0.32))
    done.append(t.join("pan8_legs"))

    # Rock: studded leather, stones, everything he ever stole
    t.solid("bag", "spine1", hide, "ball", (-1.8, 0.0, 5.35), (0.5, 0.48, 0.62), rough=0.04)
    t.solid("tie", "spine1", fur, "ring", (-1.8, 0.0, 5.75), (0.34, 0.34, 0.4), r=0.13)
    for k in range(5):
        t.solid("stone", "spine1", stone, "ball", (-1.8 + 0.25 * math.cos(k * 1.3), 0.25 * math.sin(k * 1.3), 5.88), (0.2, 0.19, 0.17), rough=0.12)
    done.append(t.join("rock1_bag"))
    arms(hide, cloth, gold, 0.08)
    done.append(t.join("rock1_arms"))
    t.solid("pack", "spine3", hide, "cube", (0, 2.35, 7.9), (0.95, 0.6, 1.1), (-0.15, 0, 0), rough=0.03)
    t.solid("flap", "spine3", cloth, "cube", (0, 2.45, 8.75), (1.0, 0.62, 0.28), (-0.15, 0, 0))
    t.solid("roll", "spine3", fur, "cone", (0, 2.3, 9.25), (0.3, 0.3, 1.2), (0, math.pi / 2, 0), r2=1.0)
    for x in (-0.7, 0.7):
        t.solid("tie", "spine3", cloth, "ring", (x, 2.3, 9.25), (0.33, 0.33, 0.4), (0, math.pi / 2, 0), r=0.14)
        t.solid("strap", "spine3", cloth, "cube", (x * 0.75, 3.0, 8.0), (0.08, 0.04, 0.85), (-0.15, 0, 0))
        t.solid("buckle", "spine3", gold, "ring", (x * 0.75, 3.08, 8.1), (0.13, 0.13, 0.2), (math.pi / 2, 0, 0), r=0.25)
    t.solid("pocket", "spine3", surface("canvas", color=(0.3, 0.2, 0.09, 1)), "cube", (0, 3.02, 7.3), (0.55, 0.2, 0.4), (-0.15, 0, 0))
    for x, m, h in ((-0.65, iron, 1.1), (0.0, gold, 0.8), (0.6, ivory, 1.2)):
        t.solid("junk", "spine3", m, "cone", (x, 2.5, 9.2 + h * 0.4), (0.07, 0.07, h), (0.1, x * 0.3, 0), r2=0.8)
    t.solid("plate", "spine3", gold, "ring", (0.0, 2.55, 10.0), (0.3, 0.3, 0.4), (math.pi / 2, 0, 0), r=0.25)
    done.append(t.join("rock3_pack"))
    t.shell(
        "hood",
        hide,
        lambda c: c.z > 9.1 and abs(c.x) < 1.35 and c.y > -2.15 - 0.45 * max(0.0, c.z - 12.2),
        [((1.35, 0, 0), x1), ((-1.35, 0, 0), x1), ((0, -2.15, 0), Vector((0, 1, 0)))],
        lambda c: 0.12,
    )
    t.solid("collar", "spine4", hide, "ring", (0, -0.35, 9.05), (1.15, 1.05, 1.0), (0.45, 0, 0), r=0.2, rough=0.03)
    done.append(t.join("rock5_hood"))
    t.torso(hide, cloth, 0.11)
    for j, z in enumerate((6.2, 6.65, 7.1, 7.55, 8.0)):
        for k in range(6):
            x = -1.25 + k * 0.5 + (j % 2) * 0.12
            t.pin(x, z, gold, (0.06, 0.06, 0.06), 0.13)
            t.pin(x, z, gold, (0.06, 0.06, 0.06), 0.13, back=True)
    for z in (6.4, 6.9, 7.4, 7.9):  # laced down the front
        for a in (0.9, -0.9):
            t.pin(0, z, fur, (0.025, 0.03, 0.2), 0.14, "cube", (0, a, 0))
    shoulders(hide, cloth, None, 0.72, 3)
    for s, side in sides:
        t.solid("rock", "upperarm_" + side, stone, "ball", (s * 2.0, 0.05, 8.95), (0.38, 0.4, 0.26), (0, s * 0.6, 0), rough=0.1)
    done.append(t.join("rock5_jerkin"))
    at, rx, ry = hat(crown - 0.85, 0.15)
    for s in (-1, 1):
        y = (t.front(s * 0.42, at.z) or -3.0) - 0.16
        t.solid("rim", "head", gold, "ring", (s * 0.42, y, at.z), (0.33, 0.33, 0.5), (1.35, 0, 0), r=0.24)
        t.solid("glass", "head", green, "ball", (s * 0.42, y, at.z), (0.3, 0.3, 0.12), (1.35, 0, 0))
    t.solid("band", "head", cloth, "ring", at, (rx, ry, 1), r=0.06)
    done.append(t.join("rock8_goggles"))
    legs(hide, cloth, gold, stone)
    buckles(gold, 5.75)
    done.append(t.join("rock8_legs"))

    # Hex: bones over dark cloth
    for k, x in enumerate((-1.1, -0.4, 0.4, 1.1)):
        y = (t.front(x, 5.9) or -1.0) - 0.24
        t.solid("glass", "spine1", green if k % 2 else red, "ball", (x, y, 5.55), (0.19, 0.19, 0.24))
        t.solid("neck", "spine1", green if k % 2 else red, "cone", (x, y, 5.8), (0.08, 0.08, 0.1), r2=1.0)
        t.solid("cork", "spine1", cloth, "cone", (x, y, 5.92), (0.09, 0.09, 0.06), r2=1.0)
    done.append(t.join("hex1_potions"))
    arms(linen, dark, None, 0.06)
    for _s, side in sides:  # a long bone tied along each arm
        b = arm.data.bones["forearm_" + side]
        a, z = arm.matrix_world @ b.head_local, arm.matrix_world @ b.tail_local
        out = (z - a).cross(Vector((0, 1, 0))).normalized()
        out = out if out.z > 0 else -out
        for f in (0.2, 0.5, 0.8):
            hit = t.tree.ray_cast(a.lerp(z, f), out)
            if hit[0]:
                t.solid("bone", "forearm_" + side, bones, "ball", hit[0] + out * 0.12, (0.28, 0.12, 0.12), (0, math.atan2(-(z - a).z, (z - a).x), 0))
    done.append(t.join("hex1_arms"))
    at, rx, ry = hat(crown - 0.75, 0.05)
    t.solid("skull", "head", bones, "half", at, (rx, ry * 1.05, 1.15), (0.1, 0, 0), rough=0.02)
    f = at.y - ry
    t.solid("snout", "head", bones, "cube", (0, f - 0.25, at.z + 0.2), (0.36, 0.5, 0.2), (0.2, 0, 0))
    for s in (-1, 1):
        t.solid("socket", "head", dark, "ball", (s * 0.42, f + 0.2, at.z + 0.58), (0.24, 0.2, 0.22))
        t.solid("glow", "head", green, "ball", (s * 0.42, f + 0.04, at.z + 0.58), (0.08, 0.08, 0.08))
        t.solid("brow", "head", bones, "ball", (s * 0.42, f + 0.16, at.z + 0.82), (0.32, 0.18, 0.09), (0, s * 0.3, 0))
        t.solid("nostril", "head", dark, "ball", (s * 0.12, f - 0.68, at.z + 0.36), (0.06, 0.1, 0.06))
        for k in range(4):
            t.solid("fang", "head", ivory, "cone", (s * 0.3, f - 0.6 + k * 0.22, at.z - 0.03), (0.06, 0.06, 0.15 - 0.02 * k), (math.pi, 0, 0))
    done.append(t.join("hex3_skull"))
    for name, material, trim, torn in (("hex5_cape", linen, dark, 0.9), ("king_cape", red, fur, 0.0), ("gear_cape", red, gold, 0.25)):
        bm = bmesh.new()
        n, m, grid = 17, 10, []
        for j in range(m):
            k = j / (m - 1)
            row = []
            for i in range(n):
                a = (i / (n - 1) - 0.5) * (2.5 - 0.5 * k)
                r = 1.3 + 1.1 * k + 0.16 * k * math.sin(i * 1.7)
                hem = torn * t.dice.random() * (j == m - 1) * 1.4
                y = 1.2 + 1.45 * math.sin(min(1.0, k * 2.0) * math.pi / 2) - 0.1 * k - (1 - math.cos(a)) * (1.7 - 0.8 * k) + 0.12 * math.sin(i * 1.7)
                row.append(bm.verts.new((r * math.sin(a), y, 9.2 - 6.6 * k + hem)))
            grid.append(row)
        for j in range(m - 1):
            for i in range(n - 1):
                bm.faces.new((grid[j][i], grid[j + 1][i], grid[j + 1][i + 1], grid[j][i + 1]))
        t.piece(name, bm, material, "spine4")
        if torn:
            t.solid("collar", "spine4", trim, "ring", (0, -0.35, 9.05), (1.15, 1.05, 1.0), (0.45, 0, 0), r=0.2, rough=0.05)
        else:
            turn = Matrix.Rotation(0.45, 3, "X")
            for k in range(22):  # a collar of tufts
                a = k * math.tau / 22
                at = Vector((0, -0.35, 9.05)) + turn @ Vector((1.15 * math.cos(a), 1.05 * math.sin(a), 0))
                t.solid("tuft", "spine4", dark if k % 5 == 0 else fur, "ball", at, (0.25, 0.25, 0.23), rough=0.16)
        t.solid("clasp", "spine4", gold, "ball", (0, t.width(0, -0.35, 8.8)[2] * -1 - 0.5, 8.55), (0.2, 0.1, 0.2))
        done.append(t.join(name))
    t.torso(linen, dark, 0.07)
    t.pin(0, 7.9, bones, (0.13, 0.1, 0.55), 0.15, "cube", (-0.1, 0, 0))
    for j, z in enumerate((8.15, 7.75, 7.35, 6.95)):  # ribs, each a row of small bones
        for s in (-1, 1):
            for k in range(5):
                x = s * (0.25 + k * 0.25)
                t.pin(x, z - 0.03 * k * k * 0.6, bones, (0.17, 0.08, 0.08 - 0.008 * j), 0.13, turn=(0, s * (0.1 + k * 0.12), 0))
    shoulders(bones, dark, ivory, 0.68, 2)
    done.append(t.join("hex5_ribs"))
    at, rx, _ry = hat(crown - 0.75, 0.05)
    for s in (-1, 1):
        at = Vector((s * rx * 0.62, -1.45, crown + 0.1))
        for k, (out, high, size) in enumerate(((0.3, 0.55, 0.15), (0.6, 0.6, 0.11), (0.35, 0.65, 0.08))):
            tip = at + Vector((s * out, 0.1, high))
            d = tip - at
            t.solid("horn", "head", bones, "cone", at + d / 2, (size, size, d.length / 2 + 0.05), (0, math.atan2(d.x, d.z), 0), r2=0.7)
            side = s * (1 if k % 2 else -0.5)
            t.solid("tine", "head", bones, "cone", tip + Vector((side * 0.22, -0.1, 0.22)), (size * 0.6, size * 0.6, 0.34), (0.2, side * 0.8, 0))
            at = tip
    done.append(t.join("hex8_antlers"))
    legs(linen, bones, None, bones, 0.07)
    buckles(green, 5.75)
    done.append(t.join("hex8_legs"))

    # Won from the king: gold all over, and the crown
    at, rx, ry = hat(crown - 0.55, 0.04)
    t.solid("band", "head", gilt, "cone", at + Vector((0, 0, 0.12)), (rx, ry, 0.24), (0.05, 0.1, 0), r2=1.06, n=20, caps=False, smooth=False)
    for k in range(7):
        a = k * math.tau / 7 - math.pi / 2
        p = at + Vector((math.cos(a) * rx * 1.05, math.sin(a) * ry * 1.05, 0.6))
        t.solid("point", "head", gilt, "cone", p, (0.2, 0.1, 0.32), (0, 0.1, a + math.pi / 2), n=4, smooth=False)
        t.solid("pearl", "head", ivory, "ball", p + Vector((0, 0, 0.34)), (0.07, 0.07, 0.07))
        t.solid("gem", "head", red if k % 2 else green, "ball", p + Vector((math.cos(a) * 0.06, math.sin(a) * 0.06, -0.46)), (0.1, 0.1, 0.1))
    done.append(t.join("king_crown"))
    t.torso(gilt, gold, 0.1, seams=(7.2,))
    for s in (-1, 1):
        for k in range(4):
            t.pin(s * (0.35 + 0.22 * k), 7.75 + 0.06 * k, gold, (0.06, 0.05, 0.3), 0.15, "cube", (0, s * (0.3 + 0.25 * k), 0))
    t.pin(0, 7.75, red, (0.2, 0.12, 0.26), 0.17)
    shoulders(gilt, gold, None, 0.74, 3)
    done.append(t.join("king_plate"))
    arms(gilt, gold, red)
    legs(gilt, gold, None, gilt)
    buckles(gold, 5.75)
    done.append(t.join("king_legs"))

    # What he takes off the heroes. Made for people: nothing quite fits.
    steel = surface("stolen", blotches("stolen", (0.36, 0.38, 0.41), (0.2, 0.11, 0.06), 24, seed=14), metal=0.4, rough=0.4)
    white = surface("vest", blotches("vest", (0.78, 0.73, 0.62), (0.5, 0.4, 0.28), 14, seed=15), rough=0.95)
    blue = surface("starry", blotches("starry", (0.05, 0.08, 0.3), (0.7, 0.55, 0.15), 9, seed=16), rough=0.95)
    plum = surface("plum", blotches("plum", (0.13, 0.07, 0.2), (0.07, 0.04, 0.11), 24, seed=17), rough=0.95)
    straw = surface("straw", blotches("straw", (0.62, 0.44, 0.15), (0.4, 0.26, 0.08), 70, seed=18), rough=0.95)
    denim = surface("denim", blotches("denim", (0.07, 0.14, 0.33), (0.04, 0.08, 0.2), 30, seed=19), rough=0.95)

    at, rx, ry = hat(crown - 0.85, 0.1)
    t.solid("bowl", "head", steel, "half", at, (rx, ry, 1.2), (0.1, 0.05, 0), rough=0.03)
    t.solid("rim", "head", iron, "ring", at, (rx * 1.02, ry * 1.02, 1.0), (0.1, 0.05, 0), r=0.07)
    t.solid("crest", "head", iron, "cube", at + Vector((0, 0, 1.15)), (0.06, ry * 0.8, 0.14), (0.1, 0.05, 0))
    t.solid("nose", "head", steel, "cube", at + Vector((0, -ry - 0.05, -0.3)), (0.13, 0.06, 0.55), (0.1, 0, 0))
    for s in (-1, 1):
        t.solid("cheek", "head", steel, "cube", at + Vector((s * rx * 0.98, -0.45, -0.45)), (0.06, 0.34, 0.5), (0, s * 0.12, 0))
    done.append(t.join("gear_helmet"))

    t.shell(
        "hood",
        plum,
        lambda c: c.z > 9.1 and abs(c.x) < 1.35 and c.y > -2.3 - 0.45 * max(0.0, c.z - 12.0),
        [((1.35, 0, 0), x1), ((-1.35, 0, 0), x1), ((0, -2.3, 0), Vector((0, 1, 0)))],
        lambda c: 0.17,
    )
    t.solid("tip", "head", plum, "cone", (0, 0.2, crown - 0.5), (0.55, 0.55, 0.9), (-2.0, 0, 0), rough=0.04)
    t.solid("collar", "spine4", plum, "ring", (0, -0.35, 9.0), (1.25, 1.15, 1.0), (0.45, 0, 0), r=0.24, rough=0.04)
    done.append(t.join("gear_hood"))

    at, rx, ry = hat(crown - 0.7, 0.05)
    t.solid("brim", "head", blue, "ball", at, (rx * 1.9, ry * 1.8, 0.1), (0.12, 0.08, 0), rough=0.03)
    p, size, lean = at.copy(), rx * 1.02, 0.1
    for k in range(4):  # it has been sat on
        d = Vector((0.25 * math.sin(lean * 2), math.sin(lean), math.cos(lean)))
        t.solid("cone", "head", blue, "cone", p + d * 0.42, (size, size, 0.46), (-lean, 0.12 * k, 0), r2=0.68)
        p, size, lean = p + d * 0.8, size * 0.7, lean + 0.42
    t.solid("band", "head", gold, "ring", at + Vector((0, 0, 0.14)), (rx * 1.02, ry * 1.02, 0.8), (0.12, 0.08, 0), r=0.07)
    done.append(t.join("gear_pointy"))

    t.solid("low", "head", white, "cone", at + Vector((0, 0, 0.45)), (rx, ry, 0.5), (0.1, -0.1, 0), r2=1.15, n=16)
    t.solid("high", "head", white, "cone", at + Vector((-0.06, 0, 1.45)), (rx * 1.15, ry * 0.85, 0.55), (0.1, -0.1, 0), r2=0.12, n=16)
    t.solid("band", "head", gold, "ring", at, (rx * 1.02, ry * 1.02, 1.0), (0.1, -0.1, 0), r=0.09)
    t.solid("bar", "head", gold, "cube", at + Vector((0, -ry * 1.08, 0.9)), (0.09, 0.07, 0.62), (-0.1, -0.1, 0))
    t.solid("bar", "head", gold, "cube", at + Vector((0, -ry * 1.1, 1.05)), (0.36, 0.07, 0.09), (-0.1, -0.1, 0))
    done.append(t.join("gear_mitre"))

    t.solid("brim", "head", straw, "ball", at, (rx * 2.1, ry * 1.9, 0.1), (0.1, 0.12, 0), rough=0.04)
    t.solid("top", "head", straw, "half", at, (rx * 1.02, ry * 1.02, 0.95), (0.1, 0.12, 0), rough=0.03)
    t.solid("band", "head", red, "ring", at + Vector((0, 0, 0.14)), (rx * 1.02, ry * 1.02, 0.9), (0.1, 0.12, 0), r=0.08)
    done.append(t.join("gear_straw"))

    t.solid("bucket", "head", steel, "cone", at + Vector((0, 0, 0.55)), (rx * 1.15, ry * 1.1, 0.85), (0.08, 0.12, 0), r2=0.78, n=18, rough=0.015)
    for z, w in ((-0.25, 1.17), (0.55, 1.05), (1.38, 0.9)):
        t.solid("hoop", "head", iron, "ring", at + Vector((z * 0.12, -z * 0.08, z)), (rx * w, ry * w * 0.96, 0.9), (0.08, 0.12, 0), r=0.06)
    t.solid("handle", "head", iron, "ring", at + Vector((0, -0.1, -0.2)), (rx * 1.25, 0.9, 1.2), (math.pi / 2 + 0.5, 0, 0), r=0.04)
    done.append(t.join("gear_bucket"))

    def shoes(name, material, high, off):
        t.shell(name, material, lambda c: c.z < high and abs(c.x) < 3.4, [((0, 0, high), up)], lambda c: off)

    shoes("slippers", plum, 0.62, 0.13)
    for s, side in sides:
        t.solid("pom", "foot_" + side, fur, "ball", (s * 1.5, -2.5, 0.75), (0.34, 0.34, 0.3), rough=0.16)
        t.solid("curl", "toe_" + side, plum, "cone", (s * 1.6, -3.75, 0.45), (0.3, 0.3, 0.45), (0.9, 0, 0), rough=0.03)
    done.append(t.join("gear_slippers"))
    shoes("boots", hide, 1.9, 0.14)
    for s, side in sides:
        t.limb("cuff", "lowerleg_" + side, 0.35, 0.55, cloth, 0.24, wide=1.0)
        hit = t.tree.ray_cast(Vector((s * 1.4, -12, 1.1)), Vector((0, 1, 0)))[0]
        if hit:
            t.solid("buckle", "lowerleg_" + side, gold, "ring", hit + Vector((0, -0.18, 0)), (0.2, 0.2, 0.3), (math.pi / 2, 0, 0), r=0.24)
    done.append(t.join("gear_boots"))

    hang(white, 8.0, 0.7, 1.25, 0.22)
    for x in (-0.13, 0.13):  # a heart, as on his boxers
        t.pin(x, 7.38, red, (0.17, 0.05, 0.16), 0.3, "cube")
    for k, wide in enumerate((0.3, 0.2, 0.09)):
        t.pin(0, 7.18 - 0.14 * k, red, (wide, 0.05, 0.08), 0.3, "cube")
    t.torso(white, gold, 0.1, 5.75, 6.15)
    done.append(t.join("gear_apron"))
    shoulders(gilt, red, None, 0.98, 4)
    t.torso(red, gold, 0.1)
    t.pin(0, 7.6, gilt, (0.4, 0.14, 0.4), 0.16)
    done.append(t.join("gear_pauldrons"))

    # Somebody's good trousers: a scarf, obviously
    t.solid("waist", "spine4", denim, "ring", (0, -0.35, 9.0), (1.25, 1.1, 1.0), (0.45, 0, 0), r=0.27, rough=0.05)
    for s, n in ((-1, 2.0), (1, 2.5)):
        t.solid("leg", "spine3", denim, "cone", (s * 0.55, 2.0, 8.6 - n / 2), (0.3, 0.16, n / 2), (-0.12, s * 0.1, 0), r2=1.35, rough=0.03)
        t.solid("patch", "spine3", red, "cube", (s * 0.55, 2.25, 8.5 - n / 2), (0.18, 0.04, 0.18), (-0.12, 0.3, 0))
    done.append(t.join("gear_trousers"))

    turn = (-math.pi / 2 - 0.12, 0, 0)
    at = Vector((0, 2.45, 7.7))
    t.solid("board", "spine3", red, "ball", at, (1.5, 1.5, 0.2), turn)
    t.solid("rim", "spine3", steel, "ring", at, (1.45, 1.45, 1.4), turn, r=0.07)
    t.solid("boss", "spine3", steel, "ball", at + Vector((0, 0.2, 0)), (0.42, 0.42, 0.22), turn)
    for k in range(10):
        a = k * math.tau / 10
        t.solid("nail", "spine3", steel, "ball", at + Vector((1.2 * math.cos(a), 0.14, 1.2 * math.sin(a))), (0.09, 0.09, 0.09))
    done.append(t.join("gear_shield"))

    for row in range(3):  # the beard was a fake
        for k in range(9):
            a = (k - 4) / 4
            z = 9.35 - 0.16 * row
            y = (t.front(a * 0.7, z) or -2.4) - 0.06
            n = 2.3 * (1 - 0.4 * abs(a)) * (1 - 0.2 * row)
            t.solid("lock", "head", fur, "cone", (a * 0.75, max(y, -3.3) - 0.05 * row, z - n / 2), (0.2, 0.17, n / 2), (math.pi + 0.15, a * 0.15, 0), n=7)
    t.solid("string", "head", dark, "ring", (0, -1.5, 9.9), (1.42, 1.5, 0.5), (0.25, 0, 0), r=0.03)
    done.append(t.join("gear_beard"))

    # Hands, a ring, and what the sets still lacked
    leather = surface("leather", blotches("leather", (0.3, 0.16, 0.07), (0.16, 0.08, 0.03), 30, seed=20), rough=0.8)
    moss = surface("moss", blotches("moss", (0.2, 0.3, 0.09), (0.4, 0.26, 0.1), 26, seed=21), rough=0.95)

    def gloves(name, material, off, cuff, wide):
        for s, side in sides:
            t.shell(name, material, lambda c, s=s: c.x * s > 3.25 and c.z < 7.1, [((0, 0, 7.1), up)], lambda c: off)
            t.solid("cuff", "hand_" + side, cuff, "ring", (s * 4.08, -0.5, 7.02), (wide, wide, 1.2), (0.25, s * 0.9, 0), r=0.2, rough=0.03)

    gloves("gauntlets", steel, 0.1, gilt, 0.62)
    for s, side in sides:
        for bone, at in (("hand_", (4.62, -1.22, 6.9)), ("index_1_", (5.0, -1.5, 6.5)), ("pinky_1_", (5.4, -0.9, 6.45))):
            t.solid("knuckle", bone + side, gilt, "half", (s * at[0], at[1], at[2]), (0.24, 0.24, 0.2), (0.5, s * 0.5, 0))
    done.append(t.join("gear_gauntlets"))
    gloves("gloves", plum, 0.06, dark, 0.5)
    done.append(t.join("gear_gloves"))
    gloves("mittens", blue, 0.15, fur, 0.62)
    done.append(t.join("gear_mittens"))
    gloves("garden", moss, 0.1, leather, 0.6)
    done.append(t.join("gear_garden"))

    def ring(name, band, stone, size):
        """On the forefinger of his left hand, and far too big."""
        t.solid("band", "index_1_L", band, "ring", (4.86, -1.29, 6.24), (0.27, 0.27, 1.5), (0.5, 0.55, 0), r=0.24, n=16)
        if stone:
            t.solid("stone", "index_1_L", stone, "ball", (4.98, -1.58, 6.42), (size, size, size * 0.8), (0.5, 0.5, 0))
        done.append(t.join(name))

    ring("gear_signet", gilt, red, 0.22)
    ring("gear_hum", iron, blue, 0.3)
    ring("gear_band", gold, None, 0)

    eyes = bpy.data.objects["Eyes"]
    look = sum((v.co.z for v in eyes.data.vertices), 0.0) / len(eyes.data.vertices)
    for s in (-1, 1):
        mid = [v.co for v in eyes.data.vertices if v.co.x * s > 0]
        mid = sum(mid, Vector()) / len(mid)
        t.solid("hole", "head", dark, "ring", mid + Vector((s * 0.05, -0.16, 0)), (0.42, 0.3, 1.0), (math.pi / 2, 0, s * 0.3), r=0.3)
        t.solid("knot", "head", dark, "cone", (s * 0.25, 1.0, look - 0.5), (0.16, 0.08, 0.55), (-0.4, s * 0.3, 0))
    t.solid("string", "head", dark, "ring", (0, -1.0, look), (1.62, 1.75, 1.4), (0.1, 0, 0), r=0.06)
    done.append(t.join("gear_mask"))

    for k in range(16):
        a = k * math.tau / 16
        t.solid("bead", "spine4", leather if k % 4 else gold, "ball", (1.3 * math.sin(a), -0.5 - 1.35 * math.cos(a), 8.75 - 0.5 * math.cos(a)), (0.2, 0.2, 0.2))
    t.solid("bar", "spine3", gold, "cube", (0, -2.35, 7.6), (0.1, 0.07, 0.5), (0.2, 0, 0))
    t.solid("bar", "spine3", gold, "cube", (0, -2.4, 7.75), (0.32, 0.07, 0.1), (0.2, 0, 0))
    done.append(t.join("gear_beads"))

    for s, side in sides:  # one of each
        cloth_ = red if s > 0 else straw
        t.shell("sock", cloth_, lambda c, s=s: c.z < 2.5 and 0 < c.x * s < 3.4, [((0, 0, 2.5), up)], lambda c: 0.1)
        t.solid("top", "lowerleg_" + side, fur if s > 0 else moss, "ring", (s * 1.42, 0.15, 2.3), (0.72, 0.72, 1.0), r=0.17, rough=0.05)
    done.append(t.join("gear_socks"))

    # Bone armour: what five of every kind of undead owe him
    at, rx, ry = hat(crown - 0.75, 0.08)
    t.solid("skull", "head", bones, "half", at, (rx, ry, 1.25), (0.1, 0, 0), rough=0.03)
    t.solid("rim", "head", bones, "ring", at, (rx * 1.02, ry * 1.02, 1.0), (0.1, 0, 0), r=0.12, rough=0.03)
    for k in range(7):  # a crown of finger bones
        a = (k - 3) * 0.42
        foot = at + Vector((math.sin(a) * rx * 0.95, -math.cos(a) * ry * 0.95, 0.35))
        t.solid("finger", "head", ivory, "cone", foot + Vector((math.sin(a) * 0.15, -0.1, 0.45)), (0.13, 0.13, 0.55 - 0.06 * abs(k - 3)), (0.25, a * 0.35, 0), r2=0.35)
        t.solid("joint", "head", bones, "ball", foot, (0.16, 0.16, 0.14))
    for s in (-1, 1):
        t.solid("socket", "head", green, "ball", at + Vector((s * 0.4, -ry * 0.97, 0.18)), (0.15, 0.1, 0.13))
    done.append(t.join("gear_boneskull"))

    t.torso(dark, bones, 0.1)
    t.pin(0, 7.5, ivory, (0.16, 0.12, 0.85), 0.2, "cube", (-0.1, 0, 0))
    for j, z in enumerate((8.3, 7.85, 7.4, 6.95, 6.5)):
        for s in (-1, 1):
            for k in range(6):
                t.pin(s * (0.25 + k * 0.24), z - 0.02 * k * k, ivory, (0.19, 0.12, 0.12 - 0.01 * j), 0.17, turn=(0, s * (0.1 + k * 0.12), 0))
    shoulders(bones, ivory, ivory, 0.86, 3)
    done.append(t.join("gear_boneribs"))

    for s, side in sides:
        t.limb("greave", "lowerleg_" + side, 0.15, 0.85, bones, 0.14, ivory, None, 1.0)
        t.solid("knee", "lowerleg_" + side, ivory, "ball", (s * 1.46, -0.75, 2.75), (0.42, 0.36, 0.4), rough=0.03)
        t.solid("socket", "lowerleg_" + side, dark, "ball", (s * 1.34, -1.05, 2.78), (0.1, 0.1, 0.11))
        t.solid("socket", "lowerleg_" + side, dark, "ball", (s * 1.58, -1.05, 2.78), (0.1, 0.1, 0.11))
    done.append(t.join("gear_bonelegs"))

    gloves("bonehands", bones, 0.07, ivory, 0.6)
    for s, side in sides:
        for bone, at in (("index_2_", (5.14, -1.62, 6.0)), ("pinky_2_", (5.42, -0.95, 5.85)), ("thumb_2_", (3.9, -1.5, 6.1))):
            t.solid("claw", bone + side, ivory, "cone", (s * at[0], at[1], at[2] - 0.2), (0.13, 0.13, 0.42), (math.pi - 0.3, 0, 0))
    done.append(t.join("gear_bonehands"))

    for k in range(8):  # somebody's spine, down his back
        z = 8.9 - k * 0.42
        y = t.width(0, -0.2, max(z, 5.9))[3] - 0.2 + 0.18
        t.solid("joint", "spine3", bones, "cube", (0, y, z), (0.24, 0.2, 0.15), rough=0.03)
        t.solid("thorn", "spine3", ivory, "cone", (0, y + 0.4, z + 0.05), (0.11, 0.11, 0.4 - 0.025 * k), (-1.9, 0, 0))
        if k < 5:
            for s in (-1, 1):
                t.solid("wing", "spine3", ivory, "cone", (s * 0.62, y + 0.1, z + 0.1), (0.09, 0.09, 0.55 - 0.05 * k), (-0.3, s * 1.25, 0))
    done.append(t.join("gear_bonespine"))

    # What the four legends leave behind
    rune = surface("rune", color=(0.35, 0.06, 1.0, 1), rough=0.3)
    teal = surface("teal", color=(0.05, 0.85, 0.75, 1), rough=0.2)
    turn = (-math.pi / 2 - 0.12, 0, 0)
    at = Vector((0, 2.5, 7.8))
    t.solid("board", "spine3", ivory, "ball", at, (1.6, 1.6, 0.22), turn)
    t.solid("rim", "spine3", gilt, "ring", at, (1.55, 1.55, 1.4), turn, r=0.09)
    t.solid("sun", "spine3", gilt, "ball", at + Vector((0, 0.2, 0)), (0.62, 0.62, 0.26), turn)
    for k in range(12):
        a = k * math.tau / 12
        far = 1.05 if k % 2 else 0.9
        t.solid("ray", "spine3", gilt, "cone", at + Vector((far * math.sin(a), 0.2, far * math.cos(a))), (0.13, 0.08, 0.42 if k % 2 else 0.28), (0, a, 0))
        t.solid("flame", "spine3", gilt, "cone", at + Vector((1.78 * math.sin(a), 0.02, 1.78 * math.cos(a))), (0.14, 0.08, 0.3), (0, a, 0))
    done.append(t.join("gear_sunshield"))

    gloves("runegloves", plum, 0.1, rune, 0.64)
    for s, side in sides:
        for bone, at in (("hand_", (4.62, -1.25, 6.9)), ("index_1_", (5.0, -1.55, 6.5)), ("pinky_1_", (5.4, -0.95, 6.45))):
            t.solid("rune", bone + side, rune, "cube", (s * at[0], at[1], at[2]), (0.17, 0.09, 0.17), (0.5, s * 0.5, 0.78))
    done.append(t.join("gear_runegloves"))

    ring("gear_nobody", plum, teal, 0.36)

    at, rx, ry = hat(crown - 0.75, 0.1)
    t.solid("cap", "head", leather, "half", at, (rx, ry, 1.1), (0.1, 0, 0), rough=0.05)
    t.solid("rim", "head", moss, "ring", at, (rx * 1.02, ry * 1.02, 1.0), (0.1, 0, 0), r=0.16, rough=0.05)
    for s in (-1, 1):
        foot = at + Vector((s * rx * 0.55, 0, 0.75))
        joints = [foot, foot + Vector((s * 0.75, 0.1, 0.8)), foot + Vector((s * 1.15, 0.15, 1.75)), foot + Vector((s * 1.0, 0.1, 2.7))]
        for k in range(3):
            way = joints[k + 1] - joints[k]
            t.solid("beam", "head", ivory, "cone", (joints[k] + joints[k + 1]) / 2, (0.17 - 0.035 * k, 0.17 - 0.035 * k, way.length / 2 * 1.08), way.to_track_quat("Z", "Y").to_euler(), r2=0.75, rough=0.02)
        for root, way in ((joints[1], (1.0, -0.1, 0.25)), (joints[2], (0.95, -0.1, 0.5)), (joints[2], (-0.55, -0.1, 0.75)), (joints[1], (-0.25, -0.5, 0.75))):
            way = Vector((s * way[0], way[1], way[2])).normalized()
            t.solid("tine", "head", ivory, "cone", root + way * 0.42, (0.1, 0.1, 0.5), way.to_track_quat("Z", "Y").to_euler())
        t.solid("leaf", "head", moss, "ball", foot + Vector((s * 0.1, -0.25, 0)), (0.34, 0.26, 0.16), rough=0.05)
    done.append(t.join("gear_antlers"))
    return done
