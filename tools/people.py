"""What the heroes wear over (and under) the clothes of the CC0 pack. Used by models.py.
Units are the pack's: a man is 4.2 high, looks along -Y, left is +X."""

import math

import bmesh
import bpy
from mathutils import Matrix, Vector
from nilbog_body import Tailor, blotches


def mannequin(prefix, arm):
    """Body, head, hands and feet as one thing, to cut clothes from."""
    copies = []
    for part in ("body_default", "head_default", "hands_default", "feet_default"):
        o = bpy.data.objects[prefix + part].copy()
        o.data = o.data.copy()
        bpy.context.scene.collection.objects.link(o)
        o.data.transform(o.matrix_world)
        o.parent = None
        o.matrix_world = Matrix()
        o.modifiers.clear()
        copies.append(o)
    for o in bpy.context.view_layer.objects:
        o.select_set(o in copies)
    bpy.context.view_layer.objects.active = copies[0]
    bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active
    o.name = "mannequin"
    for name in [u.name for u in o.data.uv_layers][1:]:
        o.data.uv_layers.remove(o.data.uv_layers[name])
    o.modifiers.new("rig", "ARMATURE").object = arm
    return o


def dress(prefix, arm, surface, hearts):
    t = Tailor(mannequin(prefix, arm), arm, surface)
    man = prefix.startswith("human_male")
    done = []
    up = Vector((0, 0, 1))
    steel = surface("steel_bits", blotches("steel_bits", (0.34, 0.35, 0.37), (0.2, 0.11, 0.06), 30, seed=3), metal=0.4, rough=0.45)
    gold = surface("gold_bits", color=(0.85, 0.52, 0.1, 1), metal=0.35, rough=0.32)
    leather = surface("leather_bits", color=(0.15, 0.08, 0.04, 1))
    velvet = surface("velvet_bits", blotches("velvet_bits", (0.3, 0.015, 0.05), (0.2, 0.01, 0.03), 20, seed=9), rough=0.95)
    fur = surface("fur_bits", color=(0.82, 0.78, 0.7, 1), rough=1.0)
    surface("dark_bits", color=(0.03, 0.025, 0.03, 1))
    white = surface("white_bits", blotches("white_bits", (0.8, 0.76, 0.66), (0.55, 0.5, 0.4), 14, seed=10), rough=0.95)
    straw = surface("straw_bits", blotches("straw_bits", (0.62, 0.44, 0.15), (0.4, 0.26, 0.08), 60, seed=11), rough=0.95)
    hair = surface("beard_bits", color=(0.78, 0.76, 0.72, 1), rough=1.0)
    brown = surface("king_beard", color=(0.3, 0.13, 0.04, 1), rough=1.0)

    def trunks(name, material, low, high):
        t.shell(name, material, lambda c: low < c.z < high and abs(c.x) < (0.8 if c.z < 2.5 else 0.42), [((0, 0, low), up), ((0, 0, high), up)],
                lambda c: 0.045 + 0.07 * max(0.0, min(1.0, (2.1 - c.z) / 0.6)))
        o = t.join(name)
        for loop in o.data.uv_layers.active.data:
            loop.uv *= 2.6
        done.append(o)

    def hat(z, more=0.03):
        r, le, f, b = t.width(0, 0.0, z)
        return Vector((0, (b - f) / 2, z)), max(r, le) + more, (f + b) / 2 + more

    def skirt(material, top, low, r0, r1, n=20, rows=6, hem=None):
        bm = bmesh.new()
        grid = [[bm.verts.new(((r0 + (r1 - r0) * k / rows) * math.sin(a * math.tau / n) * (1 + 0.05 * (a % 2) * k / rows),
                               (r0 + (r1 - r0) * k / rows) * 0.85 * math.cos(a * math.tau / n) * (1 + 0.05 * (a % 2) * k / rows),
                               top + (low - top) * k / rows)) for a in range(n)] for k in range(rows + 1)]
        for k in range(rows):
            for a in range(n):
                bm.faces.new((grid[k][a], grid[k + 1][a], grid[k + 1][(a + 1) % n], grid[k][(a + 1) % n]))
        o = t.piece("skirt", bm, material, "pelvis")
        legs = {1: o.vertex_groups.new(name="leg_upper_L"), -1: o.vertex_groups.new(name="leg_upper_R")}
        for v in o.data.vertices:  # the cloth goes along with the knees
            k = (top - v.co.z) / (top - low) * 0.8
            for s, g in legs.items():
                g.add([v.index], k * max(0.0, min(1.0, 0.5 + s * v.co.x * 1.6)), "REPLACE")
            o.vertex_groups["pelvis"].add([v.index], 1 - k, "REPLACE")
        if hem:
            t.solid("hem", "pelvis", hem, "ring", (0, 0, low), (r1, r1 * 0.85, 0.9), r=0.09, rough=0.03)

    def cape(material, low=0.75, wide=0.62):
        bm = bmesh.new()
        n, m = 13, 8
        grid = []
        for j in range(m):
            k = j / (m - 1)
            grid.append([bm.verts.new(((i / (n - 1) - 0.5) * 2 * (wide * (0.75 + 0.5 * k)),
                                       0.4 + 0.45 * k + 0.05 * k * math.sin(i * 1.9) - 0.25 * abs(i / (n - 1) - 0.5) * (1 - 0.5 * k),
                                       3.42 + (low - 3.42) * k)) for i in range(n)])
        for j in range(m - 1):
            for i in range(n - 1):
                bm.faces.new((grid[j][i], grid[j + 1][i], grid[j + 1][i + 1], grid[j][i + 1]))
        t.piece("cape", bm, material, "torso")

    def collar(material, r=0.3, size=0.09, n=16):
        for k in range(n):
            a = k * math.tau / n
            t.solid("tuft", "torso", material, "ball", (r * 1.25 * math.cos(a), 0.06 + r * math.sin(a), 3.5 - 0.08 * math.sin(a) * -1), (size, size, size * 0.9), rough=0.12)

    def beard(name, material, long):
        for row in range(3):
            for k in range(7):
                a = (k - 3) / 3
                z = 3.68 - row * 0.06
                y = (t.front(a * 0.13, z) or -0.25) - 0.02
                n = long * (1 - 0.35 * abs(a)) * (1 - 0.2 * row)
                t.solid("lock", "head", material, "cone", (a * 0.14, y - 0.01 * row, z - n / 2), (0.05, 0.045, n / 2), (math.pi + 0.12, a * 0.12, 0), n=6)
        for s in (-1, 1):  # moustache
            y = (t.front(s * 0.06, 3.76) or -0.28) - 0.02
            t.solid("lip", "head", material, "ball", (s * 0.07, y, 3.755), (0.09, 0.035, 0.035), (0, s * 0.35, 0))
        done.append(t.join(name))

    if man:
        trunks("undies", white, 1.6, 2.42)
    else:
        trunks("undies", white, 1.5, 3.3)  # with a vest
    wool = surface("cape_bits", blotches("cape_bits", (0.55, 0.55, 0.55), (0.38, 0.36, 0.34), 26, seed=12), rough=0.95)
    cape(wool, 1.0)
    done.append(t.join("cape"))
    if man:
        trunks("boxers", surface("boxers", hearts, rough=0.9), 1.5, 2.42)
        # Fighter: a round shield with a boss, much beaten on
        b = arm.data.bones["arm_lower_L"]
        mid = arm.matrix_world @ ((b.head_local + b.tail_local) / 2)
        face = Vector((0.55, 0.15, 0.82)).normalized()
        turn = tuple(face.to_track_quat("Z", "Y").to_euler())
        at = mid + face * 0.2
        wood = surface("wood_bits", blotches("wood_bits", (0.3, 0.05, 0.035), (0.2, 0.13, 0.08), 34, seed=13))
        t.solid("board", "arm_lower_L", wood, "ball", at, (0.58, 0.58, 0.09), turn)
        t.solid("rim", "arm_lower_L", steel, "ring", at, (0.56, 0.56, 0.8), turn, r=0.07)
        t.solid("boss", "arm_lower_L", steel, "ball", at + face * 0.07, (0.16, 0.16, 0.1), turn)
        side = face.orthogonal().normalized()
        for k in range(8):
            d = Matrix.Rotation(k * math.tau / 8, 3, face) @ side
            t.solid("nail", "arm_lower_L", steel, "ball", at + face * 0.05 + d * 0.46, (0.035, 0.035, 0.03))
        done.append(t.join("shield"))
        beard("beard", hair, 0.75)
        # Volunteer: a straw hat and a neckerchief
        at, rx, ry = hat(4.02)
        t.solid("brim", "head", straw, "ball", at, (rx * 2.1, ry * 2.0, 0.035), (0.06, 0.05, 0), rough=0.02)
        t.solid("top", "head", straw, "half", at, (rx * 1.05, ry * 1.05, 0.27), (0.06, 0.05, 0), rough=0.015)
        t.solid("band", "head", leather, "ring", at + Vector((0, 0, 0.05)), (rx * 1.03, ry * 1.03, 0.8), (0.06, 0.05, 0), r=0.08)
        done.append(t.join("straw"))
        t.solid("scarf", "torso", velvet, "ring", (0, 0.05, 3.5), (0.25, 0.24, 0.3), (0.3, 0, 0), r=0.28, rough=0.04)
        t.solid("knot", "torso", velvet, "cone", (0, -0.27, 3.28), (0.1, 0.05, 0.14), (math.pi, 0, 0), n=6)
        done.append(t.join("scarf"))
        # Knight: a plume, a surcoat and shoulders that need the whole hall
        for k in range(9):
            a = -0.9 + k * 0.28
            t.solid("plume", "head", velvet, "ball", (0, 0.03 + 0.36 * math.sin(a), 3.98 + 0.42 * math.cos(a)), (0.05, 0.13, 0.12), (a, 0, 0), rough=0.1)
        done.append(t.join("plume"))
        for s, side_ in ((1, "L"), (-1, "R")):
            for k in range(3):
                t.solid("lame", "arm_upper_" + side_, gold, "half", (s * (0.5 + 0.07 * k), 0.1, 3.38 - 0.1 * k), (0.3 - 0.02 * k, 0.3 - 0.02 * k, 0.22), (0, s * 0.5, 0))
            t.solid("edge", "arm_upper_" + side_, gold, "ring", (s * 0.64, 0.1, 3.18), (0.26, 0.26, 0.5), (0, s * 0.5, 0), r=0.07)
        t.shell("coat", velvet, lambda c: 2.35 < c.z < 3.3 and abs(c.x) < 0.3, [((0, 0, 2.35), up), ((0, 0, 3.3), up), ((0.3, 0, 0), (1, 0, 0)), ((-0.3, 0, 0), (1, 0, 0))], lambda c: 0.16)
        for back in (-1, 1):
            t.solid("flap", "pelvis", velvet, "cube", (0, back * 0.42, 1.95), (0.3, 0.02, 0.5), (back * -0.08, 0, 0))
        y = (t.front(0, 2.95) or -0.3) - 0.17
        t.solid("crown", "torso", gold, "cube", (0, y, 2.88), (0.13, 0.02, 0.035))
        for k in (-1, 0, 1):
            t.solid("point", "torso", gold, "cone", (k * 0.095, y, 2.97), (0.04, 0.02, 0.07), n=4)
        t.solid("belt", "pelvis", leather, "ring", (0, 0, 2.38), (0.47, 0.42, 0.9), r=0.09)
        done.append(t.join("knight"))
        # The king, from the outside in
        at, rx, ry = hat(4.0, 0.02)
        t.solid("band", "head", gold, "cone", at + Vector((0, 0, 0.06)), (rx, ry, 0.09), r2=1.08, n=20, caps=False, smooth=False)
        for k in range(8):
            a = k * math.tau / 8 - math.pi / 2
            p = at + Vector((math.cos(a) * rx * 1.07, math.sin(a) * ry * 1.07, 0.23))
            t.solid("point", "head", gold, "cone", p, (0.075, 0.035, 0.12), (0, 0, a + math.pi / 2), n=4, smooth=False)
            t.solid("gem", "head", velvet, "ball", p - Vector((0, 0, 0.16)), (0.035, 0.035, 0.035))
        done.append(t.join("kingcrown"))
        t.shell("coat", velvet, lambda c: 2.3 < c.z < 3.5 and abs(c.x) < 0.52, [((0, 0, 2.3), up), ((0.52, 0, 0), (1, 0, 0)), ((-0.52, 0, 0), (1, 0, 0))], lambda c: 0.09)
        for _s, side_ in ((1, "L"), (-1, "R")):
            t.limb("sleeve", "arm_upper_" + side_, 0.0, 1.0, velvet, 0.08, wide=0.35)
            t.limb("sleeve", "arm_lower_" + side_, 0.0, 0.85, velvet, 0.09, wide=0.35)
            t.limb("cuff", "arm_lower_" + side_, 0.7, 0.9, fur, 0.14, wide=0.35)
        skirt(velvet, 2.45, 0.35, 0.56, 1.0)
        t.solid("belt", "pelvis", gold, "ring", (0, 0, 2.42), (0.5, 0.44, 0.9), r=0.09)
        for z in (2.65, 2.9, 3.15):
            t.solid("button", "torso", gold, "ball", (0, (t.front(0, z) or -0.3) - 0.1, z), (0.04, 0.03, 0.04))
        cape(velvet, 0.3, 0.75)
        collar(fur, 0.34, 0.12)
        done.append(t.join("kingrobe"))
        t.shell("legs", gold, lambda c: 0.75 < c.z < 2.4 and abs(c.x) < 0.8, [((0, 0, 0.75), up), ((0, 0, 2.4), up)], lambda c: 0.13)
        done.append(t.join("kingpants"))
        beard("kingbeard", brown, 0.3)
    else:
        # Cleric: a mitre, a stole with gold crosses
        at, rx, ry = hat(3.72 if t.width(0, 0, 3.72)[0] < 0.6 else 3.6)
        t.solid("band", "head", gold, "ring", at, (rx, ry, 0.9), r=0.1)
        t.solid("low", "head", white, "cone", at + Vector((0, 0, 0.14)), (rx, ry, 0.15), r2=1.12, n=16)
        t.solid("high", "head", white, "cone", at + Vector((0, 0, 0.46)), (rx * 1.12, ry * 0.85, 0.2), r2=0.1, n=16)
        t.solid("bar", "head", gold, "cube", at + Vector((0, -ry * 1.05, 0.25)), (0.028, 0.025, 0.2), (-0.15, 0, 0))
        t.solid("bar", "head", gold, "cube", at + Vector((0, -ry * 1.08, 0.3)), (0.1, 0.025, 0.028), (-0.15, 0, 0))
        done.append(t.join("mitre"))
        for s in (-1, 1):
            last = -0.35
            for k in range(9):
                z = 3.25 - k * 0.2
                y = t.front(s * 0.16, max(z, 2.1))
                last = y if y and y > -0.7 else last
                t.solid("stole", "torso" if z > 2.4 else "pelvis", gold if k == 7 else white, "cube", (s * 0.16, last - 0.1, z), (0.09, 0.02, 0.105))
        t.solid("neck", "torso", white, "ring", (0, 0.03, t.width and 3.25), (0.24, 0.22, 0.3), (0.3, 0, 0), r=0.2)
        done.append(t.join("stole"))
    return done
