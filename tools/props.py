"""Makes the trap and hoard models in models/props. All made here, by code.

blender -b --factory-startup --python tools/props.py -- <out folder> [name ...]
    --check            only load the files in <out folder> again and check them
    --render <folder>  only make a picture of each, from the game's camera

1 unit = 1 metre. -Y is the front here, and becomes +Z in Godot.
"""

import json
import math
import random
import struct
import sys
from pathlib import Path

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector, noise
from mathutils.bvhtree import BVHTree

MAX_TRIS = 6000
MAX_BYTES = 500_000
TEX = 128
FINE = {"coins": 256}  # these show more

# name: (texture, metallic, roughness, bump, glow)
# Metal stays well under 1.0: the game has no reflections, so full metal goes black.
MATERIALS = {
    "wood": ("wood", 0.0, 0.88, 1.0, None),
    "rust": ("rust", 0.45, 0.62, 0.9, None),
    "iron": ("pits", 0.5, 0.48, 0.8, None),
    "gold": ("pits", 0.6, 0.34, 0.5, None),
    "coins": ("coins", 0.55, 0.38, 1.0, None),
    "cloth": ("weave", 0.0, 0.95, 0.8, None),
    "hide": ("hide", 0.0, 0.58, 0.9, None),
    "plume": ("plume", 0.0, 0.85, 0.6, None),
    "wet": ("wet", 0.0, 0.24, 0.7, None),
    "soup": ("wet", 0.0, 0.22, 0.8, (0.018, 0.042, 0.002)),
    "egg": ("pits", 0.55, 0.25, 0.2, (0.07, 0.03, 0.0)),
    "glass": (None, 0.0, 0.07, 0.0, None),
}


# ---- small textures that tile ------------------------------------------------


def field(seed, power=1.5, u=1.0, v=1.0, low=1.0, size=TEX):
    """Cloudy noise that tiles, 0 to 1. Bigger u or v stretches it that way."""
    white = np.random.default_rng(seed).normal(size=(size, size))
    fy = np.fft.fftfreq(size)[:, None] * size * v
    fx = np.fft.fftfreq(size)[None, :] * size * u
    f = np.sqrt(fx * fx + fy * fy)
    amp = np.where(f < low, 0.0, 1.0 / np.maximum(f, 0.5) ** power)
    out = np.fft.ifft2(np.fft.fft2(white) * amp).real
    out = (out - out.mean()) / (out.std() * 5.0) + 0.5
    return np.clip(out, 0, 1)


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def blend(a, b, t):
    return (
        np.array(a)[None, None] * (1 - t[..., None])
        + np.array(b)[None, None] * t[..., None]
    )


def pattern(kind):
    """Colour (to multiply with the vertex colours) and height of one texture."""
    size = FINE.get(kind, TEX)
    fine = field(3, 0.6, low=12, size=size)
    cloud = field(4, 1.6, low=2, size=size)
    if kind == "wood":
        grain = field(1, 1.0, u=0.25, v=5.0, low=1, size=size)
        crack = step(0.30, 0.16, field(2, 1.1, u=0.35, v=7.0, low=1, size=size))
        h = grain * 0.6 + fine * 0.15 - crack * 0.9
        return blend((0.45, 0.42, 0.40), (1, 0.97, 0.92), step(0.2, 0.75, grain)) * (
            1 - 0.75 * crack[..., None]
        ), h
    if kind == "rust":
        mask = step(0.46, 0.68, cloud * 0.7 + fine * 0.3)
        pits = step(0.36, 0.2, field(5, 0.9, low=8))
        rgb = blend((0.88, 0.90, 0.92), (0.66, 0.36, 0.20), mask) * (
            0.7 + 0.5 * fine[..., None]
        )
        return rgb * (1 - 0.5 * pits[..., None]), mask * 0.35 + fine * 0.35 - pits * 0.5
    if kind == "pits":
        pits = step(0.38, 0.2, field(5, 0.9, low=8))
        wear = 0.66 + 0.34 * step(0.3, 0.7, cloud * 0.6 + fine * 0.4)
        return np.repeat(
            (wear * (1 - 0.35 * pits))[..., None], 3, 2
        ), fine * 0.3 - pits * 0.5
    if kind == "weave":
        g = np.arange(size) * 2 * math.pi / size * 20
        w = np.sin(g)[:, None] * np.sin(g)[None, :] * 0.5 + 0.5
        dirt = 0.55 + 0.45 * step(0.3, 0.62, cloud)
        return np.repeat(
            (dirt * (0.8 + 0.2 * w))[..., None], 3, 2
        ), w * 0.35 + fine * 0.2
    if kind == "hide":
        crease = step(0.07, 0.0, np.abs(field(6, 1.3, low=4) - 0.5))
        tone = 0.68 + 0.32 * step(0.3, 0.7, cloud * 0.6 + fine * 0.4)
        return np.repeat(
            (tone * (1 - 0.4 * crease))[..., None], 3, 2
        ), fine * 0.2 - crease * 0.5
    if kind == "plume":
        barb = field(7, 0.9, u=0.3, v=3.0, low=2)
        tone = 0.66 + 0.34 * step(0.25, 0.7, barb * 0.7 + cloud * 0.3)
        return np.repeat(tone[..., None], 3, 2), barb * 0.7
    if kind == "wet":
        lump = field(8, 2.4, low=3)
        return np.repeat(
            (0.7 + 0.3 * step(0.25, 0.7, lump))[..., None], 3, 2
        ), lump * 0.9
    if kind == "coins":
        rng = np.random.default_rng(9)
        y, x = np.mgrid[0:size, 0:size]
        h = np.zeros((size, size))
        tone = np.full((size, size), 0.12)
        for i in range(230):
            cx, cy = rng.uniform(0, size, 2)
            r = rng.uniform(17, 23)
            sx, sy = rng.uniform(-0.25, 0.25, 2)
            dx = (x - cx + size / 2) % size - size / 2
            dy = (y - cy + size / 2) % size - size / 2
            d = np.hypot(dx * (1 + abs(sx)), dy * (1 + abs(sy)))
            on = d < r
            rim = step(r - 5, r - 3, d)
            dot = step(0.45 * r, 0.3 * r, d)
            h[on] = (i * 0.003 + rim * 0.25 + dot * 0.18 + (dx * sx + dy * sy) * 0.05)[
                on
            ]
            shade = rng.uniform(0.62, 1.0)
            tone[on] = (
                shade
                * (0.72 + 0.28 * np.maximum(rim, dot))
                * (1 - 0.7 * step(r - 1.6, r, d))
            )[on]
        return np.repeat((tone * (0.85 + 0.15 * fine))[..., None], 3, 2), h * 1.6
    raise KeyError(kind)


def image(name, rgb, data=False):
    size = len(rgb)
    img = bpy.data.images.new(name, size, size, alpha=False, is_data=data)
    px = np.ones((size, size, 4), np.float32)
    px[..., :3] = np.clip(rgb, 0, 1)
    img.pixels.foreach_set(px.ravel())
    img.pack()
    return img


def texture(kind):
    if kind not in bpy.data.images:
        rgb, h = pattern(kind)
        image(kind, rgb)
        dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 3.0
        dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 3.0
        n = np.dstack([-dx, -dy, np.ones_like(h)])
        n /= np.linalg.norm(n, axis=2, keepdims=True)
        image(kind + "_n", n * 0.5 + 0.5, True)
    return bpy.data.images[kind], bpy.data.images[kind + "_n"]


def material(name):
    if name in bpy.data.materials:
        return bpy.data.materials[name]
    tex, metal, rough, bump, glow = MATERIALS[name]
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nodes, links = mat.node_tree.nodes, mat.node_tree.links
    bsdf = nodes["Principled BSDF"]
    bsdf.inputs["Metallic"].default_value = metal
    bsdf.inputs["Roughness"].default_value = rough
    if glow:
        bsdf.inputs["Emission Color"].default_value = (*glow, 1)
        bsdf.inputs["Emission Strength"].default_value = 1.0
    col = nodes.new("ShaderNodeVertexColor")
    col.layer_name = "Col"
    if not tex:
        links.new(col.outputs["Color"], bsdf.inputs["Base Color"])
        return mat
    color, normal = texture(tex)
    a = nodes.new("ShaderNodeTexImage")
    a.image = color
    mix = nodes.new("ShaderNodeMix")
    mix.data_type, mix.blend_type = "RGBA", "MULTIPLY"
    mix.inputs[0].default_value = 1.0
    links.new(a.outputs["Color"], mix.inputs[6])
    links.new(col.outputs["Color"], mix.inputs[7])
    links.new(mix.outputs[2], bsdf.inputs["Base Color"])
    n = nodes.new("ShaderNodeTexImage")
    n.image = normal
    nm = nodes.new("ShaderNodeNormalMap")
    nm.inputs["Strength"].default_value = bump
    links.new(n.outputs["Color"], nm.inputs["Color"])
    links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    return mat


# ---- shapes ------------------------------------------------------------------


def rgb(c):
    """ "rrggbb" to linear light."""
    if not isinstance(c, str):
        return Vector(c)
    v = [int(c[i : i + 2], 16) / 255 for i in (0, 2, 4)]
    return Vector(
        [x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in v]
    )


def mix(a, b, t):
    return rgb(a).lerp(rgb(b), max(0.0, min(1.0, t)))


def place(at=(0, 0, 0), rot=(0, 0, 0), scale=1.0):
    s = (scale,) * 3 if isinstance(scale, (int, float)) else scale
    turn = Matrix.Identity(4)
    for axis, deg in zip("XYZ", rot, strict=True):
        turn = Matrix.Rotation(math.radians(deg), 4, axis) @ turn
    return Matrix.Translation(at) @ turn @ Matrix.Diagonal((*s, 1))


def aim(at, way, up=(0, 0, 1), scale=1.0):
    """Turns a shape so that its +Y points along `way` and its +Z towards `up`."""
    y = Vector(way).normalized()
    x = y.cross(Vector(up))
    x = x.normalized() if x.length > 1e-4 else Vector((1, 0, 0))
    z = x.cross(y)
    m = Matrix((x, y, z)).transposed().to_4x4()
    return Matrix.Translation(at) @ m @ Matrix.Scale(scale, 4)


def wob(p, size=6.0, seed=0.0):
    return noise.noise(Vector(p) * size + Vector((seed, seed * 1.7, seed * 2.3)))


def stitch(bm, rings, loop=False):
    """Joins rings of points into a skin. A ring of one point closes the end."""
    vs = [[bm.verts.new(p) for p in r] for r in rings]
    pairs = list(zip(vs, vs[1:], strict=False))
    if loop:
        pairs.append((vs[-1], vs[0]))
    for a, b in pairs:
        n = max(len(a), len(b))
        for i in range(n):
            j = (i + 1) % n
            quad = [a[i % len(a)], a[j % len(a)], b[j % len(b)], b[i % len(b)]]
            quad = list(dict.fromkeys(quad))
            if len(quad) > 2:
                bm.faces.new(quad)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def tube(pts, radii, n=6, loop=False, side=(1, 0, 0)):
    """A skin round a line. Each radius is one number, or (sideways, upright)."""
    pts = [Vector(p) for p in pts]
    if isinstance(radii, (int, float)):
        radii = [radii] * len(pts)
    side = Vector(side)
    rings = []
    last = len(pts) - 1
    for i, p in enumerate(pts):
        if loop:
            t = pts[(i + 1) % len(pts)] - pts[i - 1]
        else:
            t = pts[min(i + 1, last)] - pts[max(i - 1, 0)]
        t.normalize()
        s = side - t * side.dot(t)
        if s.length < 1e-3:
            s = t.orthogonal()
        side = s.normalized()
        up = t.cross(side)
        r = radii[i]
        a, b = (r, r) if isinstance(r, (int, float)) else r
        turn = [2 * math.pi * k / n for k in range(n)]
        ring = [p + side * (a * math.cos(w)) + up * (b * math.sin(w)) for w in turn]
        if max(a, b) < 1e-4:
            ring = [p]
        if not loop and i == 0 and len(ring) > 1:
            rings.append([p])
        rings.append(ring)
        if not loop and i == last and len(ring) > 1:
            rings.append([p])
    return stitch(bmesh.new(), rings, loop)


def lathe(profile, n=12, dent=0.0, seed=1.0):
    rings = []
    for r, z in profile:
        ring = []
        for k in range(n):
            a = 2 * math.pi * k / n
            d = 1 + dent * wob((math.cos(a), math.sin(a), z * 3), 1.3, seed)
            ring.append((r * d * math.cos(a), r * d * math.sin(a), z))
        rings.append(ring if r > 1e-4 else [(0, 0, z)])
    return stitch(bmesh.new(), rings)


def box(x, y, z, bevel=0.0, cuts=0, rough=0.0, seed=0.0):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0, matrix=Matrix.Diagonal((x, y, z, 1)))
    if cuts:
        along = max(range(3), key=lambda i: (x, y, z)[i])
        es = [e for e in bm.edges if abs((e.verts[0].co - e.verts[1].co)[along]) > 1e-4]
        bmesh.ops.subdivide_edges(bm, edges=es, cuts=cuts)
    if bevel:
        es = [e for e in bm.edges if e.calc_face_angle(0) > 0.5]
        bmesh.ops.bevel(bm, geom=es, offset=bevel, segments=1, affect="EDGES")
    for v in bm.verts:
        v.co += noise.noise_vector(v.co * 9 + Vector((seed, seed, seed))) * rough
    return bm


def blob(x, y, z, sub=2, rough=0.0, seed=0.0):
    """Sizes are across, like the game's own shapes."""
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=0.5)
    for v in bm.verts:
        v.co *= 1 + rough * wob(v.co, 4, seed)
        v.co = Vector((v.co.x * x, v.co.y * y, v.co.z * z))
    return bm


def puddle(rx, ry, height, rings=5, n=20, ragged=0.25, seed=0.0, lumps=0.0):
    """A heap or spill on the floor: `height` is a function of 0 (edge) to 1 (middle)."""
    out = [[(0, 0, height(1.0))]]
    for i in range(1, rings + 1):
        t = i / rings
        ring = []
        for k in range(n):
            a = 2 * math.pi * k / n
            r = t * (1 + ragged * t * wob((math.cos(a), math.sin(a), 0), 1.8, seed))
            x, y = rx * r * math.cos(a), ry * r * math.sin(a)
            z = height(1 - t)
            if i < rings:
                z += lumps * wob((x, y, 0), 9, seed)
            ring.append((x, y, max(z, 0.001)))
        out.append(ring)
    bm = stitch(bmesh.new(), out)
    if sum(f.normal.z for f in bm.faces) < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    return bm


def blade(length, width, bend=0.0, cuts=3, fold=0.18, tip=0.35):
    """A feather, leaf or straw along +Y, folded down its middle."""
    bm = bmesh.new()
    rows = []
    for i in range(cuts + 1):
        t = i / cuts
        y, z = length * t, bend * t * t
        w = width * 0.5 * (0.45 + 0.55 * min(1, t * 3)) * (1 if t < 1 else tip)
        rows.append(
            [
                bm.verts.new(p)
                for p in (
                    (-w, y, z - w * fold),
                    (0, y + (tip * w if t == 1 else 0), z),
                    (w, y, z - w * fold),
                )
            ]
        )
    for a, b in zip(rows, rows[1:], strict=False):
        bm.faces.new((a[0], a[1], b[1], b[0]))
        bm.faces.new((a[1], a[2], b[2], b[1]))
    return bm


def straw(length, width, bend):
    bm = bmesh.new()
    a, b = bm.verts.new((-width / 2, 0, 0)), bm.verts.new((width / 2, 0, 0))
    c, d = (
        bm.verts.new((width / 2, length / 2, bend)),
        bm.verts.new((-width / 2, length / 2, bend)),
    )
    e = bm.verts.new((0, length, 0))
    bm.faces.new((a, b, c, d))
    bm.faces.new((d, c, e))
    return bm


class Node:
    """One top-level node of a model: shapes are added to it, then painted."""

    def __init__(self, name):
        self.name = name
        self.bm = bmesh.new()
        self.uv = self.bm.loops.layers.uv.new("UVMap")
        self.col = self.bm.verts.layers.float_color.new("Raw")
        self.mats = []

    def add(self, part, mat, color, where=None, uv=2.2, mottle=0.3):
        """`color` is "rrggbb", or a function of the point inside the shape."""
        if mat not in self.mats:
            self.mats.append(mat)
        slot = self.mats.index(mat)
        where = where or Matrix.Identity(4)
        part.normal_update()
        part.verts.index_update()
        pts = [v.co.copy() for v in part.verts]
        span = [max(p[i] for p in pts) - min(p[i] for p in pts) for i in range(3)]
        new = []
        seed = random.uniform(0, 50)
        for p in pts:
            v = self.bm.verts.new(where @ p)
            c = rgb(color(p) if callable(color) else color)
            c = c * (1 + mottle * 1.6 * wob(p, 7, seed) + mottle * wob(p, 22, seed))
            v[self.col] = (*[max(0.0, x) for x in c], 1)
            new.append(v)
        su, sv = random.random(), random.random()
        flat = span.index(min(span))
        for f in part.faces:
            try:
                g = self.bm.faces.new([new[v.index] for v in f.verts])
            except ValueError:
                continue
            g.material_index = slot
            g.smooth = True
            # Small things get one flat projection: no seams, so fewer points to store.
            drop = (
                flat
                if max(span) < 0.1
                else max(range(3), key=lambda i: abs(f.normal[i]))
            )
            a, b = sorted((i for i in range(3) if i != drop), key=lambda i: span[i])
            for lp, old in zip(g.loops, f.verts, strict=True):
                lp[self.uv].uv = (old.co[a] * uv + su, old.co[b] * uv + sv)
        part.free()
        return self


def grime(nodes, floor=True):
    """Dark in the corners, pale on worn edges, dirty near the floor."""
    verts, polys = [], []
    for nd in nodes:
        for v in nd.bm.verts:
            if floor:
                v.co.z = max(v.co.z, 0.0)
        nd.bm.normal_update()
        nd.bm.verts.index_update()
        base = len(verts)
        verts += [v.co.copy() for v in nd.bm.verts]
        polys += [[v.index + base for v in f.verts] for f in nd.bm.faces]
    tree = BVHTree.FromPolygons(verts, polys)
    rng = random.Random(5)
    rays = []
    while len(rays) < 28:
        d = Vector([rng.uniform(-1, 1) for _ in range(3)])
        if 0.1 < d.length < 1:
            rays.append(d.normalized())
    reach = 0.22
    for nd in nodes:
        for v in nd.bm.verts:
            hit = total = 0.0
            start = v.co + v.normal * 0.004
            for d in rays:
                face = d.dot(v.normal)
                if face < 0:
                    d, face = -d, -face
                total += face
                far = tree.ray_cast(start, d, reach)[3]
                if floor and d.z < 0:
                    ground = max(0.0, start.z) / -d.z
                    far = min(far if far is not None else 9, ground)
                if far is not None and far < reach:
                    hit += face * (1 - far / reach) ** 0.5
            light = 1 - 0.85 * hit / max(total, 1e-6)
            near = [e.other_vert(v).co for e in v.link_edges]
            edge = 0.0
            if near:
                mid = sum(near, Vector()) / len(near)
                size = sum((p - v.co).length for p in near) / len(near)
                edge = max(0.0, (v.co - mid).dot(v.normal) / max(size, 1e-6))
            c = Vector(v[nd.col][:3]) * light * (1 + 0.55 * min(edge, 0.7))
            if floor:
                c = c.lerp(rgb("2a1d12"), 0.45 * max(0.0, 1 - v.co.z / 0.07))
            v[nd.col] = (*[max(0.0, min(1.0, x)) for x in c], 1)


def finish(nd):
    mesh = bpy.data.meshes.new(nd.name)
    bmesh.ops.triangulate(nd.bm, faces=[f for f in nd.bm.faces if len(f.verts) > 4])
    nd.bm.to_mesh(mesh)
    nd.bm.free()
    for m in nd.mats:
        mesh.materials.append(material(m))
    mesh.use_auto_smooth = True
    mesh.auto_smooth_angle = math.radians(42)
    # Stored as bytes: as floats the colours take twice the room in the file.
    # Read them out before adding the new layer, which moves the old one.
    paint = np.empty(len(mesh.vertices) * 4, np.float32)
    mesh.color_attributes["Raw"].data.foreach_get("color", paint)
    mesh.color_attributes.new("Col", "BYTE_COLOR", "POINT").data.foreach_set(
        "color", paint
    )
    mesh.color_attributes.remove(mesh.color_attributes["Raw"])
    mesh.color_attributes.active_color_index = 0
    mesh.color_attributes.render_color_index = 0
    ob = bpy.data.objects.new(nd.name, mesh)
    bpy.context.scene.collection.objects.link(ob)
    return ob


# ---- things used more than once ---------------------------------------------


def chain(nd, pts, size=0.085, wire=0.011, mat="rust", color="6b625c", n=4):
    """Links along a line, each turned a quarter from the last."""
    pts = [Vector(p) for p in pts]
    lens = [(b - a).length for a, b in zip(pts, pts[1:], strict=False)]
    pitch = size - wire * 2.6
    count = max(1, round(sum(lens) / pitch))
    for i in range(count):
        d = (i + 0.5) / count * sum(lens)
        k = 0
        while k < len(lens) - 1 and d > lens[k]:
            d -= lens[k]
            k += 1
        at = pts[k].lerp(pts[k + 1], d / lens[k])
        way = pts[k + 1] - pts[k]
        up = (0, 0, 1) if abs(way.normalized().z) < 0.9 else (0, 1, 0)
        ring = []
        for j in range(8):
            a = 2 * math.pi * (j + 0.5) / 8
            ring.append(
                (
                    math.cos(a) * size * 0.3,
                    math.copysign(abs(math.sin(a)) ** 0.8, math.sin(a)) * size * 0.5,
                    0,
                )
            )
        nd.add(
            tube(ring, wire, n, True, (0, 0, 1)),
            mat,
            color,
            aim(at, way, up)
            @ place(rot=(0, 90 * (i % 2) + random.uniform(-14, 14), 0)),
        )


def rope(nd, pts, r=0.018, color="7d6845", n=6):
    """Two strands twisted round each other."""
    pts = [Vector(p) for p in pts]
    fine = []
    for a, b in zip(pts, pts[1:], strict=False):
        steps = max(1, round((b - a).length / 0.05))
        fine += [a.lerp(b, i / steps) for i in range(steps)]
    fine.append(pts[-1])
    for s in (0, math.pi):
        line = []
        for i, p in enumerate(fine):
            t = (fine[min(i + 1, len(fine) - 1)] - fine[max(i - 1, 0)]).normalized()
            x = t.orthogonal().normalized() if abs(t.z) < 0.9 else Vector((1, 0, 0))
            y = t.cross(x)
            line.append(
                p + (x * math.cos(i * 1.1 + s) + y * math.sin(i * 1.1 + s)) * r * 0.6
            )
        nd.add(tube(line, r * 0.72, n - 2), "cloth", color, uv=5)


def scatter_straw(nd, count, r, z=0.006, colors=("8a7038", "6e5628", "a58a4a")):
    for _ in range(count):
        a, d = random.uniform(0, 2 * math.pi), r * math.sqrt(random.random())
        way = (random.uniform(-1, 1), random.uniform(-1, 1), random.uniform(0, 0.1))
        at = (math.cos(a) * d, math.sin(a) * d, z + random.uniform(0, 0.01))
        nd.add(
            straw(random.uniform(0.1, 0.2), 0.012, 0.012),
            "plume",
            random.choice(colors),
            aim(at, way),
        )


# ---- the traps ---------------------------------------------------------------


def spikes():
    still, moves = Node("still"), Node("moves")
    x = -0.42
    for i, w in enumerate((0.19, 0.15, 0.20, 0.13, 0.15)):
        long = (0.84, 0.88, 0.80, 0.86, 0.78)[i]
        tone = ("6b5135", "5a4630", "705a3e", "4e3c29", "64503a")[i]
        m = place(
            (x + w / 2, random.uniform(-0.015, 0.015), 0.062 + 0.004 * (i % 2)),
            (random.uniform(-1, 1), random.uniform(-2, 2), random.uniform(-1.5, 1.5)),
        )
        still.add(
            box(w - 0.012, long, 0.036, 0.006, 5, 0.006, i * 3.0),
            "wood",
            tone,
            m,
            uv=2.6,
        )
        for y in (-0.29, 0.27):
            still.add(
                lathe([(0.016, 0), (0.014, 0.008), (0, 0.011)], 6),
                "rust",
                "5c4a40",
                place((x + w / 2, y, 0.082)),
            )
        x += w + 0.004
    for y in (-0.28, 0.28):
        still.add(
            box(0.84, 0.09, 0.045, 0.006, 3, 0.005, y),
            "wood",
            "45352a",
            place((0, y, 0.022)),
        )
    # Old blood: thin dry spills on top of the boards.
    for at, sx, sy, seed in (
        ((-0.09, -0.12), 0.15, 0.13, 3),
        ((0.2, 0.17), 0.08, 0.13, 8),
        ((-0.27, 0.24), 0.06, 0.05, 5),
        ((0.29, -0.3), 0.04, 0.06, 6),
    ):
        still.add(
            puddle(sx, sy, lambda t: 0.001 + 0.003 * min(1, t * 4), 3, 16, 1.1, seed),
            "wet",
            "1f0503",
            place((*at, 0.0845)),
            mottle=0.5,
        )

    def bloody(base, top, amount):
        def paint(p):
            clean = mix(base, "d8d4cc", (p.z - 0.2) * 3)
            return clean.lerp(
                rgb("3d0705"), amount if p.z > top * 0.84 + 0.05 * wob(p, 20) else 0
            )

        return paint

    def fork(m, paint):
        moves.add(
            tube(
                [(0, 0, -0.03), (0, 0, 0.12), (0, 0.004, 0.2)],
                [(0.019, 0.007), (0.012, 0.007), (0.012, 0.009)],
                6,
            ),
            "rust",
            paint,
            m,
            uv=4,
        )
        moves.add(
            tube(
                [(0, 0.004, 0.19), (0, 0.012, 0.235), (0, 0.01, 0.262)],
                [(0.012, 0.008), (0.046, 0.009), (0.056, 0.008)],
                6,
            ),
            "rust",
            paint,
            m,
            uv=4,
        )
        for k in range(4):
            tx = (k - 1.5) * 0.031
            b = random.uniform(-0.018, 0.018)
            out = random.uniform(-0.03, 0.012)
            moves.add(
                tube(
                    [
                        (tx, 0.01, 0.25),
                        (tx, -0.004, 0.33),
                        (tx + b, out, 0.43 + random.uniform(-0.025, 0.02)),
                    ],
                    [0.0095, 0.008, 0],
                    4,
                ),
                "rust",
                paint,
                m,
                uv=4,
            )

    def knife(m, paint):
        moves.add(
            box(0.04, 0.03, 0.12, 0.006), "wood", "3a281b", m @ place((0, 0, 0.04))
        )
        bm = stitch(
            bmesh.new(),
            [
                [(-0.026, 0, 0.1), (0, 0.007, 0.1), (0.028, 0, 0.1), (0, -0.007, 0.1)],
                [
                    (-0.032, 0, 0.24),
                    (0, 0.008, 0.24),
                    (0.028, 0, 0.24),
                    (0, -0.008, 0.24),
                ],
                [
                    (-0.018, 0.01, 0.38),
                    (0.006, 0.016, 0.38),
                    (0.028, 0.01, 0.38),
                    (0.006, 0.004, 0.38),
                ],
                [(0.026, 0.026, 0.5)],
            ],
        )
        moves.add(bm, "rust", paint, m, uv=4)

    steel = ("aaa49c", "958b82", "b8b2a8")
    spots = [
        (-0.3, -0.31),
        (0.02, -0.34),
        (0.32, -0.28),
        (-0.17, -0.1),
        (0.17, -0.07),
        (-0.34, 0.1),
        (0.03, 0.12),
        (0.34, 0.13),
        (-0.2, 0.33),
        (0.13, 0.33),
    ]
    for i, (px, py) in enumerate(spots):
        m = place(
            (px, py, 0.08),
            (random.uniform(-15, 15), random.uniform(-15, 15), random.uniform(-40, 40)),
            (1.25, 1.25, random.uniform(0.86, 1.02)),
        )
        paint = bloody(steel[i % 3], 0.42, (0.85, 0, 0, 0.9, 0)[i % 5])
        (knife if i % 3 == 1 else fork)(m, paint)
    return [still, moves]


def glue():
    still, moves = Node("still"), Node("moves")

    def gruel(p):
        return mix("8f8875", "d2cab4", 0.45 + 1.0 * wob(p, 6, 2) + 3 * p.z)

    def swell(t):
        return 0.002 + 0.036 * min(1, t * 5) ** 0.6

    still.add(
        puddle(0.42, 0.37, swell, 9, 40, 0.42, 4, 0.012),
        "wet",
        gruel,
        place((-0.01, -0.06, 0)),
        uv=2.5,
        mottle=0.2,
    )
    # The pot lies on its side at the back, still pouring.
    pot = place((0.20, 0.27, 0.15), (0, 0, 28)) @ place(rot=(97, 0, 0))
    wall = [
        (0, -0.14),
        (0.08, -0.135),
        (0.125, -0.09),
        (0.14, -0.01),
        (0.128, 0.07),
        (0.118, 0.1),
        (0.14, 0.115),
        (0.136, 0.128),
        (0.112, 0.12),
        (0.112, 0.07),
        (0.12, 0),
        (0.1, -0.09),
        (0, -0.11),
    ]
    still.add(
        lathe(wall, 18, 0.05),
        "iron",
        lambda p: mix("35322f", "59402c", 2 * wob(p, 12)),
        pot,
        uv=3,
    )
    for s in (-1, 1):
        ear = [
            (s * 0.128, 0, 0.07),
            (s * 0.165, 0, 0.065),
            (s * 0.17, 0, 0.02),
            (s * 0.136, 0, 0.0),
        ]
        still.add(tube(ear, 0.011, 5, side=(0, 1, 0)), "iron", "3b3734", pot)
    flow = [
        (0, 0.05, -0.04),
        (0, 0.055, 0.06),
        (0, 0.075, 0.13),
        (0.01, 0.125, 0.19),
        (0.02, 0.135, 0.25),
    ]
    still.add(
        tube(
            [(x, -y, z) for x, y, z in flow],
            [(0.1, 0.05), (0.1, 0.05), (0.1, 0.035), (0.11, 0.03), (0.1, 0.01)],
            10,
        ),
        "wet",
        gruel,
        pot,
        uv=2.5,
    )
    # Spoon, half sunk.
    sp = aim((-0.40, 0.17, 0.035), (0.86, -0.42, 0.03))
    still.add(
        tube(
            [(0, 0, 0.012), (0, 0.2, 0.014), (0, 0.27, 0.01)], [0.014, 0.011, 0.013], 6
        ),
        "wood",
        "6e5232",
        sp,
        uv=3,
    )
    still.add(
        blob(0.088, 0.13, 0.035, 2),
        "wood",
        "644a2d",
        sp @ place((0, 0.32, 0.012)),
        uv=3,
    )
    still.add(blob(0.07, 0.1, 0.03, 1, 0.3), "wet", gruel, sp @ place((0, 0.32, 0.024)))
    lumps = [
        (0.13, -0.19, 0.17, 0.075),
        (-0.2, -0.16, 0.2, 0.085),
        (-0.05, -0.28, 0.13, 0.06),
        (-0.02, 0.01, 0.18, 0.08),
        (0.27, -0.05, 0.12, 0.06),
        (-0.29, 0.02, 0.11, 0.05),
        (0.05, -0.12, 0.09, 0.05),
        (-0.13, 0.13, 0.1, 0.05),
        (0.23, -0.27, 0.08, 0.04),
    ]
    for i, (x, y, w, h) in enumerate(lumps):
        dome = puddle(
            w * 0.72,
            w * 0.6,
            lambda t, h=h: h * (0.5 - 0.5 * math.cos(min(1, t * 1.25) * math.pi)),
            6,
            14,
            0.35,
            i * 2.0,
            0.006,
        )
        moves.add(dome, "wet", gruel, place((x, y, 0.03)), uv=2.5, mottle=0.15)
    for _ in range(34):  # oats
        a, d = random.uniform(0, 6.28), 0.3 * math.sqrt(random.random())
        moves.add(
            blob(0.03, 0.019, 0.016, 1, 0.3),
            "wet",
            random.choice(("cfc39f", "7b6a4a", "ddd4ba")),
            place(
                (math.cos(a) * d - 0.02, math.sin(a) * d * 0.8 - 0.1, 0.042),
                (0, 0, random.uniform(0, 180)),
            ),
        )
    return [still, moves]


def feathers():
    still, moves = Node("still"), Node("moves")
    # A plank that gives underfoot, on an iron spring plate.
    still.add(
        box(0.68, 0.64, 0.012, 0.004, 2, 0.004), "rust", "5a4a42", place((0, 0, 0.008))
    )
    for i in range(3):
        still.add(
            box(0.19, 0.56, 0.022, 0.005, 3, 0.004, i),
            "wood",
            ("5d4630", "6b5238", "52402d")[i],
            place(
                (-0.2 + i * 0.2, 0, 0.03 + 0.003 * i), (1.5, 0, random.uniform(-2, 2))
            ),
        )
    for y in (-0.19, 0.19):
        still.add(
            box(0.62, 0.035, 0.008, 0.002), "rust", "6e5a50", place((0, y, 0.046))
        )
    still.add(
        tube(
            [
                (0.3, 0.1, 0.03),
                (0.38, 0.17, 0.012),
                (0.39, 0.3, 0.008),
                (0.43, 0.43, 0.008),
            ],
            0.009,
            5,
        ),
        "cloth",
        "6b5838",
    )
    # The rope, with an iron hook that stays when the pillow falls.
    rope(still, [(0, 0, 3.1), (0.006, 0, 2.6), (0, 0, 2.17)], 0.024)
    still.add(
        blob(0.085, 0.085, 0.09, 1, 0.3), "cloth", "6f5a38", place((0, 0, 2.17)), uv=5
    )
    hook = [
        (0, 0, 2.15),
        (0, 0, 2.09),
        (0.035, 0, 2.06),
        (0.035, 0, 2.02),
        (0, 0, 2.0),
        (-0.03, 0, 2.03),
    ]
    still.add(
        tube(hook, [0.011, 0.011, 0.011, 0.011, 0.009, 0.002], 5, side=(0, 1, 0)),
        "rust",
        "6a605a",
    )

    def pillow(x, y):
        """Half thickness of the pillow: fat in the middle, pinched at the seams."""
        ex, ey = 1 - abs(x) ** 3.2, 1 - abs(y) ** 3.2
        return 0.17 * (max(0, ex * ey)) ** 0.42

    nx, ny = 16, 12
    bm = bmesh.new()
    top, low = {}, {}
    for i in range(nx + 1):
        for j in range(ny + 1):
            u, v = i / nx * 2 - 1, j / ny * 2 - 1
            pull = 1 - 0.13 * (1 - u * u) * abs(v) ** 3 - 0.0 * u
            pulx = 1 - 0.11 * (1 - v * v) * abs(u) ** 3
            x, y = u * 0.40 * pulx, v * 0.31 * pull
            h = pillow(u, v)
            crease = 0.022 * wob((u, v, 0), 3.2, 2) * (h / 0.17)
            waist = 0.05 * math.exp(-((u / 0.16) ** 2)) + 0.04 * math.exp(
                -((v / 0.16) ** 2)
            )
            sag = -0.05 * (u * u + v * v)
            top[i, j] = bm.verts.new((x, y, sag + max(h * 0.9 - waist, 0) + crease))
            edge = i in (0, nx) or j in (0, ny)
            low[i, j] = (
                top[i, j]
                if edge
                else bm.verts.new((x, y, sag - max(h - waist, 0) + crease))
            )
    for i in range(nx):
        for j in range(ny):
            bm.faces.new((top[i, j], top[i + 1, j], top[i + 1, j + 1], top[i, j + 1]))
            f = list(
                dict.fromkeys(
                    (low[i, j], low[i, j + 1], low[i + 1, j + 1], low[i + 1, j])
                )
            )
            if len(f) > 2:
                bm.faces.new(f)

    def ticking(p):
        k = round((p.x / 0.79 + 0.5) * nx)
        stripe = mix("cfc4a8", "3c4454", 1 if k % 3 == 1 else 0)
        stain = max(0, wob(p, 5, 7)) * 1.6 + max(0, wob(p, 2.5, 3))
        return stripe.lerp(rgb("57401f"), min(0.6, stain))

    hang = place((0, 0, 1.75), (4, -6, 12))
    moves.add(bm, "cloth", ticking, hang, uv=3, mottle=0.25)
    # Two patches, sewn on badly.
    for at, size, rot, tone in (
        ((0.21, -0.15, 0.118), 0.17, (20, 12, 20), "7a2c20"),
        ((-0.22, 0.13, 0.118), 0.14, (-14, -14, -12), "4c5a3a"),
    ):
        m = hang @ place(at, rot)
        moves.add(box(size, size * 0.9, 0.012, 0.003, 1, 0.006), "cloth", tone, m, uv=4)
        for k in range(8):
            a = k * math.pi / 4 + 0.4
            moves.add(
                box(0.034, 0.007, 0.007),
                "cloth",
                "241a10",
                m
                @ place(
                    (math.cos(a) * size * 0.5, math.sin(a) * size * 0.46, 0.008),
                    (0, 0, math.degrees(a)),
                ),
            )
    # Rope tied both ways round it, up to the hook.
    for across in (False, True):
        ring = []
        for k in range(14):
            a = 2 * math.pi * k / 14
            far = 0.37 if across else 0.28
            h = 0.118 if math.sin(a) > 0 else 0.135
            p = (math.cos(a) * far, math.sin(a) * h - 0.05 * math.cos(a) ** 2)
            ring.append((p[0], 0, p[1]) if across else (0, p[0], p[1]))
        moves.add(tube(ring, 0.014, 5, True), "cloth", "8a744c", hang, uv=5)
    for dx, dy in ((0.14, 0), (-0.14, 0), (0, 0.13), (0, -0.13)):
        foot = hang @ Vector((dx, dy, 0.115))
        moves.add(
            tube(
                [foot, foot.lerp(Vector((0, 0, 2.01)), 0.55), (0, 0, 2.015)], 0.011, 5
            ),
            "cloth",
            "8a744c",
            uv=5,
        )
    # Feathers pushing out of a split corner, and some already on the floor.
    for _ in range(16):
        at = hang @ Vector(
            (
                -0.28 + random.uniform(-0.06, 0.07),
                -0.23 + random.uniform(-0.03, 0.04),
                0.0,
            )
        )
        way = (
            random.uniform(-0.8, 0.2),
            random.uniform(-1, -0.3),
            random.uniform(-0.9, 0.7),
        )
        moves.add(
            blade(random.uniform(0.07, 0.13), 0.036, random.uniform(-0.03, 0.03), 2),
            "plume",
            random.choice(("c9c2b2", "a79f8e", "dcd6c8")),
            aim(at, way),
        )
    for _ in range(9):
        a, d = random.uniform(0, 6.28), random.uniform(0.2, 0.36)
        still.add(
            blade(0.1, 0.034, 0.02, 2),
            "plume",
            random.choice(("b5ad9c", "8f8777")),
            aim(
                (
                    math.cos(a) * d * 0.9,
                    math.sin(a) * d * 0.9,
                    0.05 if d < 0.25 else 0.014,
                ),
                (random.uniform(-1, 1), random.uniform(-1, 1), 0),
            ),
        )
    return [still, moves]


def marbles():
    still, moves = Node("still"), Node("moves")

    def leather(p):
        return mix("5b3b22", "2f1e13", 0.4 + 1.4 * wob(p, 6, 3))

    # A slumped bag at the back corner, its mouth towards the middle, burst open.
    bag = place((-0.24, 0.25, 0.0), (0, 0, -42))
    spine = [
        (0, 0.17, 0.05),
        (0, 0.13, 0.09),
        (0, 0.06, 0.115),
        (0, -0.02, 0.11),
        (0, -0.08, 0.088),
        (0, -0.115, 0.07),
        (0, -0.16, 0.066),
    ]
    radii = [
        (0.05, 0.04),
        (0.135, 0.085),
        (0.168, 0.112),
        (0.15, 0.105),
        (0.095, 0.075),
        (0.055, 0.045),
        (0.11, 0.06),
    ]
    skin = tube(spine, radii, 16)
    end = min(skin.verts, key=lambda v: (v.co - Vector(spine[-1])).length)
    end.co = Vector((0, -0.10, 0.066))
    for v in skin.verts:
        v.co += noise.noise_vector(v.co * 11) * 0.026
        if v.co.y < -0.14:
            v.co.y += 0.035 * wob(v.co, 30, 4)
        v.co.z = max(v.co.z, 0.004)
    still.add(
        skin,
        "hide",
        lambda p: mix(
            leather(p), "0c0805", 1 if -0.13 < p.y < -0.085 and abs(p.x) < 0.02 else 0
        ),
        bag,
        uv=3,
    )
    still.add(
        tube(
            [
                (
                    math.cos(a) * 0.063,
                    -0.113 + 0.008 * math.sin(3 * a),
                    0.07 + math.sin(a) * 0.053,
                )
                for a in [k * math.pi / 5 for k in range(10)]
            ],
            0.011,
            5,
            True,
        ),
        "cloth",
        "8d7648",
        bag,
    )
    still.add(
        tube(
            [
                (0.05, -0.115, 0.1),
                (0.1, -0.14, 0.09),
                (0.15, -0.13, 0.03),
                (0.2, -0.19, 0.01),
            ],
            0.008,
            5,
        ),
        "cloth",
        "8d7648",
        bag,
    )
    glass = [
        ("7d1512", "e0583a"),
        ("123f6e", "58a6d8"),
        ("1c4f22", "7cc060"),
        ("8a5a0c", "f0c458"),
        ("3f1a5c", "a070c8"),
        ("1d2226", "9aa4a8"),
    ]
    # The tear down its side: a dark hole with curled lips, and marbles in it.
    slit = [
        (0.05, 0.12, 0.185),
        (0.055, 0.07, 0.206),
        (0.05, 0.0, 0.21),
        (0.04, -0.06, 0.178),
    ]
    still.add(
        tube(slit, [(0.004, 0.004), (0.058, 0.014), (0.056, 0.014), (0.004, 0.004)], 8),
        "hide",
        "060403",
        bag,
        mottle=0,
    )
    for s in (-1, 1):
        lip = [
            (
                x + s * (0.056 if 0 < i < 3 else 0.004),
                y,
                z + 0.004 - (0.022 if s > 0 and 0 < i < 3 else 0),
            )
            for i, (x, y, z) in enumerate(slit)
        ]
        still.add(tube(lip, [0.005, 0.014, 0.013, 0.005], 5), "hide", "8a6440", bag)
    for i, (x, y, z) in enumerate(
        ((0.05, 0.075, 0.212), (0.052, 0.005, 0.218), (0.078, 0.042, 0.206))
    ):
        still.add(
            blob(0.062, 0.062, 0.062, 2),
            "glass",
            glass[i * 2 % 5][1],
            bag @ place((x, y, z)),
            mottle=0.5,
        )
    spots = [(-0.06, 0.06)]
    tries = 0
    while len(spots) < 21 and tries < 4000:
        tries += 1
        p = (random.uniform(-0.4, 0.4), random.uniform(-0.4, 0.34))
        if p[0] < 0.0 and p[1] > 0.07:
            continue
        if all(math.dist(p, q) > 0.105 for q in spots):
            spots.append(p)
    for i, (x, y) in enumerate(spots):
        big = i % 4 == 0
        d = random.uniform(0.105, 0.125) if big else random.uniform(0.07, 0.092)
        dark, pale = glass[i % 6]

        def swirl(p, dark=dark, pale=pale, s=i * 1.3):
            q = p.normalized()
            w = math.sin(3.0 * math.atan2(q.y, q.x) + 5 * q.z + s)
            return mix(dark, pale, (w - 0.35) * 2.5)

        ball = blob(d, d, d, 3 if big else 2)
        moves.add(
            ball,
            "glass",
            swirl,
            place((x, y, d / 2), [random.uniform(0, 360) for _ in range(3)]),
            mottle=0.1,
        )
    return [still, moves]


def goose():
    still, moves = Node("still"), Node("moves")
    wings = {-1: Node("left"), 1: Node("right")}
    dirty = ("d3cbb9", "bdb4a1", "9b917e", "857b6a")

    def down(p):
        c = mix("d8d1c0", "8d8371", 0.35 + 1.5 * wob(p, 6, 5))
        return c.lerp(rgb("5a4630"), max(0.0, min(0.8, (0.34 - p.z) * 4.5)))

    spine = [
        (0, 0.40, 0.47),
        (0, 0.33, 0.44),
        (0, 0.24, 0.39),
        (0, 0.13, 0.35),
        (0, 0.02, 0.34),
        (0, -0.07, 0.37),
        (0, -0.125, 0.43),
        (-0.015, -0.155, 0.51),
        (-0.05, -0.195, 0.56),
        (-0.11, -0.24, 0.58),
        (-0.17, -0.275, 0.575),
    ]
    radii = [
        (0.03, 0.012),
        (0.075, 0.035),
        (0.125, 0.09),
        (0.165, 0.135),
        (0.165, 0.145),
        (0.125, 0.12),
        (0.08, 0.085),
        (0.05, 0.052),
        (0.038, 0.04),
        (0.034, 0.035),
        (0.034, 0.034),
    ]
    moves.add(tube(spine, radii, 14), "plume", down, uv=3)
    head = aim((-0.195, -0.285, 0.57), (-0.8, -0.75, -0.12), scale=1.25)
    moves.add(blob(0.096, 0.135, 0.09, 2), "plume", "cfc7b5", head)
    # Bill wide open, hissing, with a dark throat and a tongue.
    bill = head @ place((0, 0.05, 0))
    moves.add(
        tube(
            [(0, -0.01, 0.014), (0, 0.045, 0.026), (0, 0.095, 0.03), (0, 0.108, 0.022)],
            [(0.036, 0.024), (0.028, 0.014), (0.021, 0.008), 0],
            8,
        ),
        "hide",
        "8a4818",
        bill,
    )
    moves.add(
        tube(
            [(0, -0.01, -0.016), (0, 0.035, -0.044), (0, 0.078, -0.064)],
            [(0.032, 0.014), (0.024, 0.008), (0.012, 0.004)],
            8,
        ),
        "hide",
        "7a3c14",
        bill,
    )
    moves.add(
        blob(0.05, 0.05, 0.04, 1), "hide", "2a0806", bill @ place((0, 0.005, -0.006))
    )
    moves.add(
        tube(
            [(0, 0, -0.01), (0, 0.04, -0.018), (0, 0.075, -0.008)], [0.01, 0.009, 0], 5
        ),
        "hide",
        "8c2b2b",
        bill,
    )
    for s in (-1, 1):
        # Yellow eyes high on the head, under black brows that meet: seen from above.
        moves.add(
            blob(0.034, 0.036, 0.03, 2),
            "glass",
            "e0a018",
            head @ place((s * 0.032, 0.022, 0.03)),
            mottle=0,
        )
        moves.add(
            blob(0.018, 0.02, 0.016, 1),
            "glass",
            "080403",
            head @ place((s * 0.038, 0.03, 0.041)),
            mottle=0,
        )
        brow = [
            (s * 0.046, -0.02, 0.046),
            (s * 0.03, 0.012, 0.052),
            (s * 0.008, 0.05, 0.036),
        ]
        moves.add(tube(brow, [0.006, 0.011, 0.007], 5), "plume", "2e261d", head)
        # Wings: a raised arm, long flight feathers behind and two rows of cover.
        arm = [
            Vector(p)
            for p in (
                (s * 0.09, 0.0, 0.43),
                (s * 0.20, 0.03, 0.56),
                (s * 0.30, -0.03, 0.64),
            )
        ]
        wings[s].add(
            tube(arm, [(0.05, 0.05), (0.036, 0.03), (0.02, 0.016)], 7),
            "plume",
            "c4bba8",
        )
        ways = [
            (0.18, 1, -0.25),
            (0.25, 1, -0.1),
            (0.34, 1, 0.05),
            (0.42, 0.95, 0.2),
            (0.5, 0.9, 0.34),
            (0.55, 0.8, 0.5),
            (0.58, 0.66, 0.66),
            (0.58, 0.48, 0.8),
            (0.54, 0.28, 0.92),
        ]
        for row, (size, wide) in enumerate(
            ((1.0, 0.072), (0.62, 0.066), (0.36, 0.056))
        ):
            for k, w in enumerate(ways):
                t = k / (len(ways) - 1)
                at = (
                    arm[0].lerp(arm[1], t * 2)
                    if t < 0.5
                    else arm[1].lerp(arm[2], t * 2 - 1)
                )
                way = Vector((s * w[0], w[1], w[2] + 0.06 * row)).normalized()
                length = (0.24 + 0.06 * t) * size * random.uniform(0.84, 1.06)
                if row == 0 and k == (3 if s > 0 else 5):
                    length *= 0.55  # a broken one
                room = (0.425 - abs(at.x)) / max(abs(way.x), 0.01)
                length = min(length, room)
                up = Vector((-s * 0.75, -0.25, 0.65))
                tone = dirty[(3, 1, 0)[row]] if k % 3 else dirty[(2, 2, 1)[row]]
                wings[s].add(
                    blade(length, wide, -0.03 * size, 3, 0.3),
                    "plume",
                    lambda p, tone=tone, n=length: mix(
                        tone, "4b4337", (p.y / n - 0.55) * 1.3
                    ),
                    aim(at + up * 0.008 * row, way, up),
                    uv=4,
                )
        # Legs planted wide, webbed feet.
        moves.add(
            tube(
                [(s * 0.07, 0.05, 0.26), (s * 0.1, 0.07, 0.14), (s * 0.11, 0.03, 0.02)],
                [0.03, 0.016, 0.014],
                6,
            ),
            "hide",
            "8d4a1c",
        )
        foot = bmesh.new()
        heel = foot.verts.new((0, 0.03, 0.022))
        toes = [
            foot.verts.new(p)
            for p in (
                (-0.06, -0.08, 0.006),
                (-0.028, -0.07, 0.014),
                (0, -0.115, 0.006),
                (0.028, -0.07, 0.014),
                (0.06, -0.08, 0.006),
            )
        ]
        for a, b in zip(toes, toes[1:], strict=False):
            foot.faces.new((heel, a, b))
        moves.add(
            foot, "hide", "a3561d", place((s * 0.11, 0.02, 0.002), (0, 0, s * 18))
        )
    for k in range(5):  # tail
        moves.add(
            blade(0.13, 0.05, 0.02, 2, 0.3),
            "plume",
            dirty[1 + k % 3],
            aim(
                (0, 0.33, 0.45), ((k - 2) * 0.3, 1, 0.42 - 0.07 * abs(k - 2)), scale=0.8
            ),
        )
    for _ in range(64):  # feathers out of place
        i = random.randrange(1, 8)
        a = random.uniform(-0.15, 1.15) * math.pi
        c, r = Vector(spine[i]), radii[i]
        out = Vector((math.cos(a) * r[0], 0, math.sin(a) * r[1]))
        way = Vector(
            (out.x * 2.5, 0.5 if i < 6 else 0.05, out.z * 2.0 + (0 if i < 6 else -0.3))
        )
        moves.add(
            blade(random.uniform(0.05, 0.085), 0.04, 0.01, 2, 0.3),
            "plume",
            random.choice(dirty[:3]),
            aim(c + out * 0.94, way, out),
        )
    # Iron collar and chain; the stake stays.
    ring = [
        (
            math.cos(k * math.pi / 5) * 0.082,
            -0.137 + math.sin(k * math.pi / 5) * 0.05,
            0.462 + math.sin(k * math.pi / 5) * 0.066,
        )
        for k in range(10)
    ]
    moves.add(tube(ring, (0.016), 5, True), "rust", "5d534d")
    chain(
        moves,
        [
            (-0.05, -0.19, 0.41),
            (-0.11, -0.28, 0.22),
            (-0.19, -0.33, 0.06),
            (-0.26, -0.32, 0.03),
            (-0.32, -0.3, 0.1),
        ],
        0.078,
        0.0105,
        "rust",
        "8f857c",
    )
    spot = place((-0.35, -0.31, 0))
    still.add(
        tube(
            [(0, 0, -0.0), (0.008, 0, 0.14), (0.0, 0.015, 0.27)],
            [(0.026, 0.02), (0.024, 0.02), (0.028, 0.022)],
            6,
        ),
        "rust",
        "8a7d74",
        spot,
    )
    still.add(
        lathe(
            [(0, 0.262), (0.046, 0.262), (0.05, 0.275), (0.045, 0.292), (0, 0.298)],
            8,
            0.25,
        ),
        "rust",
        "a3978c",
        spot,
    )
    still.add(
        tube(
            [
                (
                    math.cos(k * math.pi / 4) * 0.038 + 0.03,
                    math.sin(k * math.pi / 4) * 0.038,
                    0.13,
                )
                for k in range(8)
            ],
            0.009,
            4,
            True,
            (0, 0, 1),
        ),
        "rust",
        "6a5f58",
        spot,
    )
    still.add(
        puddle(0.09, 0.085, lambda t: 0.045 * t**0.6, 3, 11, 0.5, 3, 0.02),
        "hide",
        "35261a",
        spot,
    )
    scatter_straw(still, 40, 0.36)
    for _ in range(5):
        still.add(
            blade(0.1, 0.035, 0.02, 2),
            "plume",
            "a59c8a",
            aim(
                (random.uniform(-0.3, 0.3), random.uniform(-0.38, 0.3), 0.02),
                (random.uniform(-1, 1), random.uniform(-1, 1), 0),
            ),
        )
    return [still, moves, wings[-1], wings[1]]


def cauldron():
    still, moves = Node("still"), Node("moves")

    def iron(p):
        c = mix("3d3b3c", "5c4230", 1.8 * wob(p, 7, 1))
        return c.lerp(
            rgb("4f6a1e"),
            max(
                0,
                min(
                    0.85,
                    (p.z - 0.09) * 5 * max(0, wob((p.x, p.y, p.z * 0.25), 11, 4)) * 3,
                ),
            ),
        )

    at = place((0, 0, 1.7), (2, -4, 0))
    wall = [
        (0, -0.3),
        (0.13, -0.285),
        (0.25, -0.22),
        (0.33, -0.11),
        (0.352, 0.01),
        (0.325, 0.13),
        (0.285, 0.2),
        (0.29, 0.222),
        (0.345, 0.24),
        (0.355, 0.262),
        (0.335, 0.28),
        (0.29, 0.268),
        (0.272, 0.22),
        (0.28, 0.17),
    ]
    moves.add(lathe(wall, 26, 0.025), "iron", iron, at, uv=2.5)
    moves.add(
        lathe(
            [(0.338, -0.06), (0.36, -0.05), (0.362, -0.02), (0.342, -0.01)], 26, 0.025
        ),
        "iron",
        "39322f",
        at,
        uv=2.5,
    )
    for k in range(10):
        a = k * math.pi / 5 + 0.2
        moves.add(
            blob(0.034, 0.034, 0.034, 1),
            "iron",
            "5a4f48",
            at @ place((math.cos(a) * 0.361, math.sin(a) * 0.361, -0.035)),
        )
    for k in range(3):
        a = k * 2.094 + 0.5
        x, y = math.cos(a), math.sin(a)
        moves.add(
            tube(
                [
                    (x * 0.2, y * 0.2, -0.22),
                    (x * 0.25, y * 0.25, -0.32),
                    (x * 0.275, y * 0.275, -0.39),
                ],
                [0.042, 0.028, 0.034],
                6,
            ),
            "iron",
            "2a2728",
            at,
        )

    def soup(p):
        return mix("37470f", "93a134", 0.4 + 1.9 * wob(p, 9, 6))

    moves.add(
        puddle(0.285, 0.285, lambda t: 0.222, 6, 26, 0, 2, 0.02), "soup", soup, at, uv=3
    )
    for x, y, d in (
        (0.1, -0.08, 0.12),
        (-0.11, 0.03, 0.15),
        (0.02, 0.14, 0.09),
        (-0.04, -0.17, 0.08),
        (0.17, 0.08, 0.07),
        (-0.17, -0.1, 0.05),
    ):
        moves.add(blob(d, d, d * 0.7, 2), "soup", "9aa83c", at @ place((x, y, 0.228)))
    # Something that used to be a dinner: bones, and an old ladle.
    moves.add(
        tube(
            [(0.05, 0.02, 0.2), (0.14, -0.13, 0.27), (0.19, -0.2, 0.31)],
            [0.016, 0.013, 0.014],
            6,
        ),
        "hide",
        "a89a78",
        at,
    )
    for dx in (-0.014, 0.014):
        moves.add(
            blob(0.04, 0.04, 0.036, 1),
            "hide",
            "b3a684",
            at @ place((0.195 + dx, -0.207 + dx, 0.318)),
        )
    for a, n in (
        (-1.9, 0.2),
        (-1.2, 0.13),
        (-0.4, 0.23),
        (-2.6, 0.12),
        (0.9, 0.16),
    ):  # spilt down the side
        x, y = math.cos(a), math.sin(a)
        line = [
            (x * 0.29, y * 0.29, 0.262),
            (x * 0.345, y * 0.345, 0.283),
            (x * 0.362, y * 0.362, 0.25),
            (x * 0.318, y * 0.318, 0.19),
            (x * 0.345, y * 0.345, 0.25 - n),
        ]
        moves.add(blob(0.05, 0.05, 0.07, 2), "soup", "66791f", at @ place(line[-1]))
        moves.add(
            tube(
                line,
                [
                    (0.05, 0.02),
                    (0.04, 0.016),
                    (0.026, 0.012),
                    (0.019, 0.01),
                    (0.022, 0.014),
                ],
                8,
                side=(-y, x, 0),
            ),
            "soup",
            "66791f",
            at,
        )
    bail = [
        (math.cos(k * math.pi / 10) * 0.35, 0, 0.23 + math.sin(k * math.pi / 10) * 0.36)
        for k in range(11)
    ]
    moves.add(tube(bail, 0.016, 6, side=(0, 1, 0)), "iron", "453d39", at)
    for s in (-1, 1):
        moves.add(
            tube(
                [
                    (
                        s * 0.35 + math.cos(k * math.pi / 3) * 0.032,
                        0,
                        0.225 + math.sin(k * math.pi / 3) * 0.032,
                    )
                    for k in range(6)
                ],
                0.011,
                4,
                True,
                (0, 1, 0),
            ),
            "iron",
            "453d39",
            at,
        )
    hook = [
        (0, 0, 2.44),
        (0, 0, 2.36),
        (0, 0.045, 2.32),
        (0, 0.045, 2.27),
        (0, 0, 2.24),
        (0, -0.04, 2.28),
    ]
    still.add(
        tube(hook, [0.016, 0.016, 0.016, 0.016, 0.014, 0.004], 6), "rust", "6a605a"
    )
    chain(still, [(0, 0, 3.45), (0, 0, 2.43)], 0.12, 0.0145, "rust", "70665e")
    # The stain below: old drips burnt into the floor.
    still.add(
        puddle(
            0.4, 0.38, lambda t: 0.002 + 0.004 * min(1, t * 3), 6, 32, 0.45, 9, 0.002
        ),
        "wet",
        lambda p: mix("15120c", "3b4716", (0.2 - p.length) * 5 + 2.2 * wob(p, 8, 3)),
        mottle=0.4,
    )
    for x, y, r in (
        (0.31, -0.28, 0.05),
        (-0.34, -0.25, 0.04),
        (-0.3, 0.33, 0.045),
        (0.05, -0.05, 0.09),
        (-0.13, 0.1, 0.05),
        (0.16, 0.12, 0.04),
    ):
        still.add(
            puddle(r, r * 0.8, lambda t: 0.012 * min(1, t * 2.5), 3, 11, 0.7, x * 9),
            "wet",
            "55671c",
            place((x, y, 0.004)),
        )
    return [still, moves]


# ---- the treasure ------------------------------------------------------------


def henrietta():
    # A Sapphire Gem olive egger: slate blue, darker at the neck, copper flecks, a puff on her head.
    # In pieces, so that she can move (scripts/hen.gd): nest and feet stay, the rest turns at its joint.
    nest, feet, hen, head, tail = (Node(n) for n in ("nest", "feet", "body", "head", "tail"))
    wings = {-1: Node("left"), 1: Node("right")}
    white = ("3a66d0", "1d48b3", "183c95")

    def down(p):
        c = mix("3c69d7", "1a41a1", 0.2 + 1.3 * wob(p, 6, 2))
        return c.lerp(rgb("112b69"), max(0.0, min(0.6, (0.3 - p.z) * 4)))

    # Nest: a ring of packed straw, with loose stalks every way round.
    ring = [
        (
            math.cos(k * math.pi / 9) * 0.27,
            math.sin(k * math.pi / 9) * 0.27,
            0.1 + 0.012 * math.sin(k * 2.3),
        )
        for k in range(18)
    ]
    nest.add(
        tube(
            ring, [(0.105 + 0.012 * math.sin(k * 1.9), 0.1) for k in range(18)], 9, True
        ),
        "plume",
        lambda p: mix("5c4520", "8d7035", 0.5 + 2 * wob(p, 14)),
        uv=3,
    )
    nest.add(puddle(0.3, 0.3, lambda t: 0.13, 2, 12, 0), "plume", "4a3719")
    for _ in range(330):
        a = random.uniform(0, 2 * math.pi)
        b = random.uniform(-0.5, 2.9)
        r = 0.27 + 0.108 * math.cos(b)
        at = Vector(
            (math.cos(a) * r, math.sin(a) * r, max(0.008, 0.1 + 0.104 * math.sin(b)))
        )
        out = Vector(
            (math.cos(a) * math.cos(b), math.sin(a) * math.cos(b), math.sin(b))
        )
        spin = 1 if random.random() < 0.75 else -1
        way = (
            Vector((-math.sin(a) * spin, math.cos(a) * spin, 0))
            + out * random.uniform(-0.12, 0.28)
            + Vector((0, 0, random.uniform(-0.25, 0.25)))
        )
        n = random.uniform(0.13, 0.25)
        end = at + way.normalized() * n
        flat = math.hypot(end.x, end.y)
        if flat > 0.41 or end.z < 0.004:
            way -= out * 0.5
            n *= 0.7
        nest.add(
            straw(n, random.uniform(0.012, 0.02), 0.014),
            "plume",
            random.choice(("a98a45", "8c6f33", "c2a55c", "6e5527", "b8994f")),
            aim(at, way, out),
        )

    spine = [
        (0, 0.29, 0.60),
        (0, 0.24, 0.53),
        (0, 0.15, 0.44),
        (0, 0.04, 0.37),
        (0, -0.06, 0.37),
        (0, -0.13, 0.43),
        (0, -0.155, 0.53),
        (0, -0.15, 0.63),
        (0, -0.15, 0.72),
        (0, -0.155, 0.78),
    ]
    radii = [
        (0.03, 0.03),
        (0.08, 0.07),
        (0.16, 0.13),
        (0.215, 0.18),
        (0.21, 0.19),
        (0.175, 0.165),
        (0.125, 0.12),
        (0.088, 0.085),
        (0.066, 0.066),
        (0.058, 0.06),
    ]
    hen.add(tube(spine[:8], radii[:8], 16), "plume", down, uv=3)
    head.add(tube(spine[6:], [(a + 0.006, b + 0.006) for a, b in radii[6:]], 16), "plume", down, uv=3)
    head.add(
        blob(0.15, 0.175, 0.155, 2),
        "plume",
        "1b44a9",
        place((0, -0.165, 0.805)),
    )
    # Breast and neck feathers in rows, lying down and back.
    for i, count in ((3, 10), (4, 11), (5, 11), (6, 10), (7, 9), (8, 8)):
        for k in range(count):
            a = (k + 0.5 * (i % 2)) / count * 2 * math.pi + random.uniform(-0.1, 0.1)
            c, r = Vector(spine[i]), radii[i]
            out = Vector((math.cos(a) * r[0], math.sin(a) * r[1], 0))
            if i < 5 and (out.y > 0.02 or abs(math.cos(a)) > 0.8):
                continue
            way = Vector((out.x * 1.6, out.y * 1.6, -0.6 + random.uniform(-0.1, 0.1)))
            (hen if i < 7 else head).add(
                blade(random.uniform(0.09, 0.12), 0.066, -0.012, 2, 0.3, 0.55),
                "plume",
                random.choice(white if i < 6 else ("14347f", "183c95", "132f74", "a8713a")),
                aim(c + out * 0.96, way, out),
                uv=4,
            )
    for s in (-1, 1):
        # Folded wing: three rows that lap over each other.
        for row, (count, n, z, tone) in enumerate(
            (
                (6, 0.24, 0.40, "16388b"),
                (6, 0.17, 0.46, "1d49b4"),
                (5, 0.12, 0.505, "3b66d1"),
            )
        ):
            for k in range(count):
                y = -0.07 + k * 0.045
                at = (s * (0.205 - 0.02 * row - 0.008 * k), y, z - 0.008 * k)
                way = (s * 0.02, 0.9, 0.16 - 0.35 * (1 - k / count))
                wings[s].add(
                    blade(n * random.uniform(0.9, 1.08), 0.075, 0.0, 3, 0.3, 0.5),
                    "plume",
                    lambda p, n=n, tone=tone: mix(tone, "102862", (p.y / n - 0.6)),
                    aim(at, way, (s, 0, 0.35)),
                    uv=4,
                )
        head.add(
            blob(0.03, 0.036, 0.036, 2),
            "glass",
            "d8801c",
            place((s * 0.066, -0.205, 0.825)),
            mottle=0,
        )
        head.add(
            blob(0.02, 0.022, 0.022, 2),
            "glass",
            "120804",
            place((s * 0.078, -0.212, 0.826)),
            mottle=0,
        )
        head.add(
            blob(0.009, 0.009, 0.009, 1),
            "glass",
            "fff0c8",
            place((s * 0.087, -0.218, 0.833)),
            mottle=0,
        )
        head.add(
            blob(0.03, 0.04, 0.075, 2, 0.2),
            "hide",
            "9c1a14",
            place((s * 0.024, -0.235, 0.735), (0, s * 8, 0)),
        )
        head.add(
            blob(0.02, 0.06, 0.06, 1),
            "hide",
            "b52a20",
            place((s * 0.067, -0.2, 0.805)),
        )
    head.add(
        tube(
            [(0, -0.225, 0.81), (0, -0.265, 0.805), (0, -0.305, 0.785)],
            [(0.03, 0.026), (0.02, 0.018), 0],
            7,
        ),
        "hide",
        "c98a2a",
    )
    # Comb: a row of points, one of them nicked.
    bm = bmesh.new()
    line = [
        (-0.25, 0.855, 0.86),
        (-0.225, 0.889, 0.87),
        (-0.205, 0.877, 0.875),
        (-0.18, 0.909, 0.875),
        (-0.155, 0.885, 0.875),
        (-0.13, 0.919, 0.87),
        (-0.105, 0.887, 0.865),
        (-0.075, 0.897, 0.85),
        (-0.06, 0.865, 0.83),
    ]
    rings = []
    for y, hi, lo in line:
        rings.append(
            [
                (0.006, y, hi),
                (0.017, y, (hi + lo) / 2),
                (0.017, y, lo - 0.03),
                (-0.017, y, lo - 0.03),
                (-0.017, y, (hi + lo) / 2),
                (-0.006, y, hi),
            ]
        )
    head.add(stitch(bm, rings), "hide", "a81c15")
    # The puff on her head, and a beard under the beak.
    for _ in range(95):
        a, b = random.uniform(0, 2 * math.pi), random.uniform(0.0, 1.45)
        out = Vector((math.cos(a) * math.sin(b), math.sin(a) * math.sin(b), math.cos(b)))
        at = Vector((0, -0.115, 0.885)) + Vector((out.x * 0.06, out.y * 0.06, out.z * 0.045))
        way = out + Vector((0, 0.25, 0.1)) + Vector([random.uniform(-0.25, 0.25) for _ in range(3)])
        side = out.cross(Vector((0, 0, 1))) + Vector((0.01, 0, 0))
        head.add(
            blade(random.uniform(0.075, 0.115), 0.042, -0.035, 2, 0.3, 0.6),
            "plume",
            random.choice(("779aee", "7fa4fe", "3964cd", "80a5ff", "1d49b4")),
            aim(at, way, side.cross(way)),
            uv=4,
        )
    for k in range(22):
        a = math.pi * (1.0 + (k + 0.5) / 22)
        out = Vector((math.cos(a), math.sin(a), 0))
        head.add(
            blade(random.uniform(0.06, 0.085), 0.045, -0.02, 2, 0.3, 0.6),
            "plume",
            random.choice(("3f6ee0", "799df3", "355cbc")),
            aim(Vector((0, -0.16, 0.765)) + out * 0.075, out * 0.9 + Vector((0, 0, -0.7)), out),
            uv=4,
        )
    for row, (count, n) in enumerate(((7, 0.27), (6, 0.18))):  # tail held high
        for k in range(count):
            f = (k / (count - 1) - 0.5) * 2
            at = (f * 0.035, 0.235 - 0.03 * row, 0.545)
            way = (f * 0.55, 0.34 - 0.1 * row, 1 - 0.3 * abs(f))
            tail.add(
                blade(n * random.uniform(0.92, 1.05), 0.088, 0.04, 3, 0.35, 0.6),
                "plume",
                lambda p, n=n, row=row: mix(
                    white[2 - row], "0f265f", (p.y / n - 0.5) * 0.9
                ),
                aim(at, way, (0, -1, 0.3)),
                uv=4,
            )
    egg = lathe(
        [
            (0, 0),
            (0.035, 0.007),
            (0.062, 0.03),
            (0.076, 0.07),
            (0.072, 0.115),
            (0.052, 0.157),
            (0.026, 0.18),
            (0, 0.187),
        ],
        16,
    )
    shell = egg.copy()
    nest.add(egg, "egg", "f2a81c", place((0.235, -0.27, 0.155), (24, 22, 0)), mottle=0.12)
    nest.add(shell, "hide", "7d8a3c", place((-0.16, -0.325, 0.16), (-58, 15, 30)), mottle=0.25)
    for s in (-1, 1):  # only seen when somebody lifts her out of the nest
        feet.add(tube([(s * 0.08, -0.01, 0.26), (s * 0.08, -0.03, 0.15), (s * 0.085, -0.02, 0.05)], [0.034, 0.02, 0.017], 7), "hide", "c98a2a")
        for a in (-0.5, 0, 0.5, math.pi):
            n = 0.07 if a < 3 else 0.04
            feet.add(tube([(s * 0.085, -0.02, 0.05), (s * 0.085 + math.sin(a) * n, -0.02 - math.cos(a) * n, 0.03), (s * 0.085 + math.sin(a) * n * 1.4, -0.02 - math.cos(a) * n * 1.4, 0.008)], [0.015, 0.012, 0.003], 5), "hide", "c98a2a")
    return [nest, feet, hen, head, tail, wings[-1], wings[1]]


# Six tools, not one in six colours. r: the pan; blade: how far out, from and to which angle; tone: dark and bright metal
PANS = [
    {"r": 0.205, "blade": (0.055, -40, 46), "chips": 0.022, "tone": ("5a3626", "9a6a48"), "back": None, "grip": "rope", "pole": 0.86},
    {"r": 0.235, "blade": (0.11, -58, 58), "chips": 0.006, "tone": ("45474c", "85888e"), "back": "spike", "grip": "hide", "pole": 0.92},
    {"r": 0.235, "blade": (0.17, -76, 68), "chips": 0.0, "tone": ("7c848e", "dfe6ee"), "back": "hook", "grip": "hide", "pole": 1.0},
    {"r": 0.25, "blade": (0.12, -52, 52), "chips": 0.0, "tone": ("39465a", "8fb0d0"), "back": "hammer", "grip": "hide", "pole": 0.95, "runes": "58b8ff"},
    {"r": 0.25, "blade": (0.16, -66, 66), "chips": 0.0, "tone": ("a87820", "ffe09a"), "back": "blade", "grip": "gold", "pole": 0.98, "heart": "e01828"},
    {"r": 0.26, "blade": (0.19, -72, 72), "chips": 0.0, "tone": ("3a2456", "c9a0ff"), "back": "blade", "grip": "gold", "pole": 1.02, "runes": "c060ff", "horns": True, "teeth": True},
    {"r": 0.24, "blade": (0.1, -50, 50), "chips": 0.0, "tone": ("2c2826", "a8703c"), "back": "spike", "grip": "hide", "pole": 0.94, "waffle": "ff7a20"},
    {"r": 0.245, "blade": (0.09, -46, 46), "chips": 0.01, "tone": ("57503f", "c8bea6"), "back": "hammer", "grip": "rope", "pole": 0.98, "spikes": True},
    {"r": 0.25, "blade": (0.17, -70, 62), "chips": 0.012, "tone": ("4f8cb4", "e8faff"), "back": "hook", "grip": "hide", "pole": 0.97, "runes": "a0f0ff", "ice": True},
    {"r": 0.255, "blade": (0.18, -74, 74), "chips": 0.0, "tone": ("5a140e", "f09a48"), "back": "blade", "grip": "gold", "pole": 1.0, "runes": "ff6a20", "horns": True, "scales": True},
]


def rank_of(how):
    return how[0] * 40


def pan_blade(nd, r, high, how, chips, tone, side):
    """An axe's edge round one side of the pan."""
    wide, low, top = how
    bm = bmesh.new()
    rings = []
    n = 20
    for k in range(n + 1):
        t = k / n
        a = math.radians(low + (top - low) * t)
        chip = chips * max(0.0, math.sin(k * 2.7) + 0.5 * math.sin(k * 5.3))
        # Poured on while the pan was half molten: it runs out of the rim and back into it, and was ground sharp afterwards
        melt = 0.03 * wide * math.sin(k * 1.9 + rank_of(how)) + 0.014 * wide * math.sin(k * 4.1)
        out = r + 0.03 + wide * math.sin(math.pi * t) ** 0.72 + melt * math.sin(math.pi * t) - chip
        x, z = math.cos(a) * side, math.sin(a)
        mid = (r + 0.02 + out) / 2
        rings.append([(x * r * 0.96, -0.026, z * r * 0.96), (x * mid, -0.016, z * mid), (x * out, 0, z * out), (x * mid, 0.016, z * mid), (x * r * 0.96, 0.026, z * r * 0.96)])
    bm = stitch(bm, rings) or bm
    far = r + wide * 0.62
    nd.add(bm, "iron", lambda p: mix(tone[0], tone[1], max(0.0, min(1.0, (Vector((p.x, 0, p.z - high)).length - far) * 22 + 0.35))), place((0, 0, high)))
    for k in range(9):  # drops that set where they ran
        a = math.radians(low + (top - low) * (k + 0.5) / 9 + 5 * math.sin(k * 7))
        n_ = 0.016 + 0.012 * abs(math.sin(k * 3.3))
        for q in (-1, 1):
            nd.add(blob(n_ * 1.5, 0.014, n_, 1, 0.1), "iron", mix(tone[0], tone[1], 0.2), place((math.cos(a) * side * (r + 0.012), q * 0.02, high + math.sin(a) * (r + 0.012)), (0, -math.degrees(a) * side, 0)))


def greatpan(rank=0):
    """Nilbog's frying pan, on a pole. The handle starts at 0 and goes up; the pan looks along -Y."""
    d = PANS[rank]
    nd = Node("pan")
    light = Node("runes")
    high, r, tone = d["pole"], d["r"], d["tone"]

    def iron(p):
        return mix(tone[0], "6a4630" if rank < 2 else mix(tone[0], "101014", 0.45), 2.2 * wob(p, 9) - (-0.35 if rank == 0 else 0.25))

    bend = 0.02 if rank == 0 else 0.006
    nd.add(tube([(0, 0, 0), (-bend, 0, 0.2), (bend, 0, 0.45), (0, 0, high - r + 0.03)], [0.026, 0.023, 0.022, 0.026], 9), "wood", ["6b4526", "6b4526", "4a3424", "30303c", "5a2018", "201628", "3a2418", "6a5436", "3c5468", "2a0e0a"][rank], uv=3)
    for k in range(13):  # what the hands hold
        z = 0.1 + k * 0.022 + (0.16 if k > 6 else 0)
        m = place((0, 0, z), (random.uniform(-9, 9), random.uniform(-9, 9), 0))
        ring = lathe([(0.024, 0), (0.033, 0.006), (0.033, 0.014), (0.024, 0.02)], 9)
        if d["grip"] == "gold" and k % 6 == 0:
            nd.add(ring, "gold", tone[1] if rank == 4 else "d8a038" if rank == 9 else "b9a6d8", m)
        else:
            nd.add(ring, "hide", {"rope": "9a8258", "hide": "4a2c18", "gold": "3a1420" if rank == 4 else "2a1a3c"}[d["grip"]], m)
    nd.add(lathe([(0, -0.012), (0.03, -0.008), (0.042, 0.016), (0.03, 0.045), (0.024, 0.05)], 10), "iron", tone[0])
    if rank == 2:
        nd.add(lathe([(0, -0.1), (0.014, -0.05), (0.02, -0.01)], 8), "iron", tone[1])
    bowl = lathe([(0, 0.0), (r * 0.78, 0.0), (r * 0.93, 0.02), (r, 0.075), (r * 1.05, 0.08), (r * 1.05, 0.094), (r * 0.97, 0.092), (r * 0.88, 0.035), (r * 0.74, 0.02), (0, 0.018)], 26, 0.045 if rank == 0 else 0.006, 3)
    nd.add(bowl, "rust" if rank == 0 else "iron", iron, place((0, 0.045, high), (90, 0, 0)))
    for s in (-1, 1):  # straps that hold the pan to the pole
        nd.add(box(0.034, 0.012, 0.3, 0.004, 1, 0.002), "rust" if rank < 2 else "iron", "7a6a58" if rank < 2 else tone[0], place((0, s * 0.028, high - r + 0.02)))
        for k in range(3):
            nd.add(blob(0.011, 0.008, 0.011, 1), "iron", tone[1], place((0, s * 0.036, high - r - 0.08 + k * 0.08)))
    if rank == 0:  # the first one is held together by rope
        for k in range(5):
            nd.add(lathe([(0.032, 0), (0.042, 0.007), (0.042, 0.013), (0.032, 0.02)], 9), "hide", "a08a5c", place((0, 0, high - r - 0.1 + k * 0.021), (random.uniform(-14, 14), random.uniform(-14, 14), 0)))
    pan_blade(nd, r, high, d["blade"], d["chips"], tone, 1)
    back = d["back"]
    if back == "blade":
        pan_blade(nd, r, high, (d["blade"][0] * 0.72, d["blade"][1], d["blade"][2]), 0.0, tone, -1)
    elif back == "spike":
        nd.add(lathe([(0, 0), (0.045, 0), (0.03, 0.05), (0, 0.15)], 7), "iron", tone[1], place((-r * 0.98, 0, high), (0, -90, 0)))
    elif back == "hook":  # pulls them closer, if it must
        nd.add(tube([(-r * 0.95, 0, high + 0.05), (-r - 0.1, 0, high + 0.07), (-r - 0.17, 0, high), (-r - 0.16, 0, high - 0.1)], [0.03, 0.026, 0.018, 0.003], 7), "iron", tone[1])
    elif back == "hammer":  # a square head, for dazing
        nd.add(box(0.13, 0.13, 0.17, 0.012, 1, 0.003), "iron", tone[0], place((-r - 0.07, 0, high)))
        nd.add(box(0.03, 0.15, 0.19, 0.008, 1, 0.002), "iron", tone[1], place((-r - 0.14, 0, high)))
    if "runes" in d:  # signs cut into both sides of the pan, and they shine
        for side in (-1, 1):
            for k in range(7):
                a = math.radians(k * 360 / 7 + 12)
                where = (math.cos(a) * r * 0.55, 0.05 if side > 0 else 0.018, high + math.sin(a) * r * 0.55)
                for q in range(3):
                    turn = math.degrees(a) + (0, 52, -52)[q]
                    light.add(box(0.008, 0.008, 0.06 if q == 0 else 0.032, 0.002, 1, 0.001), "iron", d["runes"], place((where[0] + 0.011 * (q - 1), where[1], where[2] + 0.012 * (q - 1)), (0, turn, 0)))
    if "heart" in d:  # it heals him: a heart that is not only painted on
        for s in (-1, 1):
            light.add(blob(0.05, 0.02, 0.052, 2, 0.02), "wet", d["heart"], place((s * 0.034, 0.02, high + 0.03), (0, s * 32, 0)))
        light.add(lathe([(0, -0.085), (0.062, 0.0), (0, 0.03)], 4, 0.0), "wet", d["heart"], place((0, 0.02, high + 0.012)) @ Matrix.Diagonal((1, 0.3, 1, 1)))
    if "horns" in d:
        for s in (-1, 1):
            nd.add(tube([(s * 0.06, 0, high + r * 0.98), (s * 0.15, 0, high + r + 0.1), (s * 0.13, 0, high + r + 0.2), (s * 0.05, 0, high + r + 0.26)], [0.034, 0.028, 0.017, 0.002], 8), "iron", "e8dcc4")
        light.add(blob(0.04, 0.03, 0.04, 2, 0.02), "wet", d["runes"], place((0, 0, high + r + 0.07)))
    if "waffle" in d:  # a grid of bars, and the glow between them
        for k in range(-3, 4):
            reach = math.sqrt(max(0.0, 0.18 ** 2 - (k * 0.05) ** 2)) * 2
            nd.add(box(0.016, 0.022, reach, 0.004, 1, 0.001), "iron", tone[1], place((k * 0.05, 0.022, high)))
            nd.add(box(reach, 0.022, 0.016, 0.004, 1, 0.001), "iron", tone[1], place((0, 0.022, high + k * 0.05)))
            nd.add(box(0.012, 0.014, reach, 0.003, 1, 0.001), "iron", tone[1], place((k * 0.05, 0.052, high)))
        light.add(lathe([(0, 0), (0.185, 0), (0.185, 0.006), (0, 0.006)], 24), "iron", d["waffle"], place((0, 0.03, high), (90, 0, 0)))
    if "spikes" in d:  # nails as long as a hand, all round and out of the bottom
        for k in range(12):
            a = math.radians(k * 30 + 15)
            nd.add(lathe([(0.02, 0), (0.014, 0.05), (0, 0.13)], 6), "iron", mix(tone[0], tone[1], 0.8), place((math.cos(a) * r, 0, high + math.sin(a) * r), (0, 90 - math.degrees(a), 0)))
        for k in range(7):
            a = k * math.tau / 6
            far = 0.0 if k == 6 else 0.11
            nd.add(lathe([(0.024, 0), (0.016, 0.04), (0, 0.12)], 6), "iron", tone[1], place((math.cos(a) * far, 0.04, high + math.sin(a) * far), (-90, 0, 0)))
    if "ice" in d:  # it hangs from the rim and never melts
        for k in range(9):
            x = -0.2 + k * 0.05
            z = high - math.sqrt(max(0.0, r * r - x * x))
            light.add(lathe([(0.022, 0), (0.013, -0.05), (0, -0.1 - 0.08 * abs(math.sin(k * 2.3)))], 6), "wet", "c8f4ff", place((x, 0.0, z + 0.01)))
        for k in range(5):
            a = math.radians(40 + k * 25)
            light.add(lathe([(0.03, 0), (0.024, 0.06), (0, 0.15 + 0.05 * (k % 2))], 5), "wet", "d8f8ff", place((math.cos(a) * r, 0, high + math.sin(a) * r), (0, 90 - math.degrees(a), 0)))
    if "scales" in d:  # the hide of a dragon round the rim, two eyes and a row of teeth
        for k in range(12):
            a = math.radians(k * 360 / 12)
            nd.add(blob(0.056, 0.024, 0.06, 1, 0.1), "hide", ("7a1c12", "a83018")[k % 2], place((math.cos(a) * r * 1.0, 0.0, high + math.sin(a) * r * 1.0), (0, 90 - math.degrees(a), 0)))
        for s in (-1, 1):
            for q in (-0.03, 0.055):
                light.add(blob(0.034, 0.018, 0.022, 1, 0.02), "wet", "ffc030", place((s * 0.085, q, high + 0.06), (0, s * 20, 0)))
        for k in range(7):
            nd.add(lathe([(0.013, 0), (0.009, -0.02), (0, -0.055)], 6), "iron", "f4e8cc", place((-0.1 + k * 0.0286, 0.05, high - 0.05 - 0.02 * math.cos((k - 3.5) * 0.5))))
    if "teeth" in d:  # the rim bites
        for k in range(14):
            a = math.radians(k * 360 / 14)
            nd.add(lathe([(0.016, 0), (0.011, 0.02), (0, 0.055)], 6), "iron", "e8dcc4", place((math.cos(a) * r * 0.98, -0.045, high + math.sin(a) * r * 0.98), (90, 0, 0)))
    if rank < 2:
        nd.add(blob(0.05, 0.004, 0.035, 2, 0.3), "wet", "5a0d08", place((0.08, -0.0, high + 0.07)))
    return [nd, light] if light.mats else [nd]


def hardhat():
    """What everybody wears who works for Nilbog. Half a metre wide would be too big: it is made for a head of 0.3."""
    nd = Node("moves")
    shell = lathe([(0.178, 0.0), (0.18, 0.012), (0.152, 0.02), (0.15, 0.05), (0.132, 0.1), (0.092, 0.138), (0.04, 0.155), (0, 0.158)], 22, 0.012, 5)
    nd.add(shell, "iron", "e8b418", mottle=0.16)
    nd.add(lathe([(0.17, 0.004), (0.14, 0.006), (0.12, 0.08), (0, 0.12)], 16), "hide", "3a2414")
    nd.add(blob(0.1, 0.075, 0.012, 2, 0.02), "iron", "e8b418", place((0, -0.15, 0.012), (-10, 0, 0)))  # the peak
    for x in (-0.05, 0.0, 0.05):  # three ribs over the top
        pts = [(x, math.cos(a) * 0.146, 0.022 + math.sin(a) * (0.142 - abs(x) * 0.4)) for a in [math.pi * k / 10 for k in range(11)]]
        nd.add(tube(pts, [0.011 if x else 0.016] * 11, 6), "iron", "f4c838")
    nd.add(lathe([(0.03, 0), (0.034, 0.02), (0.03, 0.03), (0, 0.03)], 10), "iron", "6a5a40", place((0, -0.142, 0.07), (78, 0, 0)))
    nd.add(blob(0.024, 0.012, 0.024, 2), "wet", "fff0b0", place((0, -0.172, 0.076)))
    nd.add(box(0.04, 0.004, 0.02, 0.002, 1), "hide", "8a2018", place((0.095, -0.1, 0.07), (0, 30, 45)))  # a scratch of somebody's paint
    return [nd]


GOLD, BRASS, SILVER, COPPER = "d09a2c", "a87b34", "a9a69c", "9a5a34"


def coin(nd, m, tone):
    nd.add(
        lathe([(0.037, 0), (0.04, 0.01), (0, 0.011)], 7), "gold", tone, m, mottle=0.15
    )


def mound(nd, high, tone, seed, coins=9, rx=0.33, ry=0.32):
    def rise(t):
        return high * math.sin(t * math.pi / 2) ** 0.85

    nd.add(
        puddle(rx, ry, rise, 5, 14, 0.14, seed, 0.03),
        "coins",
        tone,
        uv=2.4,
        mottle=0.25,
    )
    for k in range(coins):
        a = k * 2.4 + seed
        t = math.sqrt((k + 0.5) / coins)
        x, y = math.cos(a) * rx * t * 0.97, math.sin(a) * ry * t * 0.97
        z = rise(1 - t) + 0.012
        tip = 32 * min(1, t * 1.5)
        coin(
            nd,
            place(
                (x, y, z),
                (
                    random.uniform(-16, 16) + tip * -math.sin(a) * -1,
                    random.uniform(-16, 16) + tip * math.cos(a),
                    0,
                ),
            ),
            random.choice((tone, GOLD, tone, BRASS)),
        )


def goblet(nd, m, tone, gem=None):
    cup = [
        (0.064, 0.0),
        (0.06, 0.012),
        (0.014, 0.04),
        (0.025, 0.07),
        (0.014, 0.095),
        (0.064, 0.145),
        (0.072, 0.19),
        (0.074, 0.235),
        (0.06, 0.23),
        (0.05, 0.15),
        (0, 0.135),
    ]
    nd.add(
        lathe(cup, 10, 0.07),
        "gold",
        lambda p: mix(tone, "140c05", 1 if p.z > 0.13 and p.xy.length < 0.058 else 0),
        m,
        uv=3,
    )
    for k in range(4 if gem else 0):
        a = k * math.pi / 2 + 0.3
        nd.add(
            blob(0.026, 0.026, 0.03, 1),
            "glass",
            gem,
            m @ place((math.cos(a) * 0.07, math.sin(a) * 0.07, 0.18)),
        )


def candlestick(nd, m, tone, lit=0.09):
    stem = [
        (0.078, 0),
        (0.078, 0.014),
        (0.02, 0.045),
        (0.032, 0.075),
        (0.015, 0.1),
        (0.014, 0.17),
        (0.03, 0.19),
        (0.016, 0.205),
        (0.054, 0.235),
        (0, 0.232),
    ]
    nd.add(lathe(stem, 8, 0.05), "gold", tone, m, uv=3)
    nd.add(
        lathe(
            [
                (0.021, 0.23),
                (0.023, 0.235 + lit * 0.6),
                (0.016, 0.235 + lit),
                (0, 0.228 + lit),
            ],
            6,
            0.3,
        ),
        "hide",
        "b9a981",
        m,
    )


def boot(nd, m, tone):
    line = [
        (0, 0.02, 0.33),
        (0, 0.012, 0.3),
        (0, 0.0, 0.2),
        (0, 0.0, 0.11),
        (0, -0.03, 0.065),
        (0, -0.1, 0.05),
        (0, -0.16, 0.046),
        (0, -0.2, 0.04),
    ]
    size = [
        (0.082, 0.088),
        (0.077, 0.083),
        (0.062, 0.07),
        (0.056, 0.07),
        (0.055, 0.066),
        (0.055, 0.045),
        (0.05, 0.04),
        (0.022, 0.02),
    ]
    leg = tube(line, size, 9)
    hole = min(leg.verts, key=lambda v: (v.co - Vector(line[0])).length)
    hole.co.z -= 0.09
    for v in leg.verts:
        v.co += noise.noise_vector(v.co * 13) * 0.011
    nd.add(
        leg,
        "hide",
        lambda p: mix(
            tone,
            "0a0604",
            1
            if p.z < 0.26 and abs(p.y - 0.02) < 0.02 and p.z > 0.21 and abs(p.x) < 0.02
            else 0,
        ),
        m,
        uv=3,
    )
    nd.add(box(0.108, 0.2, 0.022), "hide", "17100b", m @ place((0, -0.1, 0.008)))
    nd.add(box(0.1, 0.075, 0.04), "hide", "17100b", m @ place((0, 0.028, 0.0)))
    nd.add(
        box(0.135, 0.15, 0.025, 0.005), "hide", "2b1c10", m @ place((0, -0.004, 0.12))
    )
    nd.add(box(0.045, 0.012, 0.045), "gold", BRASS, m @ place((0.02, -0.082, 0.12)))


def key(nd, m, tone, mat="rust"):
    bow = [
        (math.cos(k * math.pi / 4) * 0.046, 0.05 + math.sin(k * math.pi / 4) * 0.046, 0)
        for k in range(8)
    ]
    nd.add(tube(bow, 0.012, 4, True, (0, 0, 1)), mat, tone, m, uv=4)
    nd.add(tube([(0, 0.09, 0), (0, 0.31, 0)], 0.013, 6), mat, tone, m, uv=4)
    nd.add(tube([(0, 0.1, 0), (0, 0.115, 0)], 0.021, 6), mat, tone, m, uv=4)
    for y, w in ((0.285, 0.062), (0.245, 0.048)):
        nd.add(box(w, 0.022, 0.018), mat, tone, m @ place((w / 2, y, 0)), uv=4)


def crown(nd, m):
    rings = []
    n = 24
    for z, r in ((0, 0.128), (0.02, 0.136), (0.03, 0.13), (0.075, 0.136)):
        rings.append(
            [
                (
                    math.cos(k * 2 * math.pi / n) * r,
                    math.sin(k * 2 * math.pi / n) * r,
                    z,
                )
                for k in range(n)
            ]
        )
    spike = []
    for k in range(n):
        a = k * 2 * math.pi / n
        high = (0.19, 0.11, 0.078, 0.11)[k % 4]
        r = 0.136 + (high - 0.075) * 0.25
        spike.append((math.cos(a) * r, math.sin(a) * r, high))
    rings.append(spike)
    rings.append([(x * 0.93, y * 0.93, z * 0.98) for x, y, z in spike])
    rings.append(
        [
            (
                math.cos(k * 2 * math.pi / n) * 0.122,
                math.sin(k * 2 * math.pi / n) * 0.122,
                0.002,
            )
            for k in range(n)
        ]
    )
    bm = stitch(bmesh.new(), rings)
    for v in bm.verts:  # somebody sat on it
        side = max(0, math.cos(math.atan2(v.co.y, v.co.x) + 1.1))
        v.co.xy *= 1 - 0.3 * side**4
        v.co.x *= 1.06
    nd.add(
        bm,
        "gold",
        lambda p: mix(GOLD, "3a2409", 1 if p.xy.length < 0.124 else 0),
        m,
        uv=3,
    )
    for k in range(6):
        a = k * math.pi / 3
        if k == 2:
            continue  # one stone is gone
        r = 0.172 * (1 - 0.3 * max(0, math.cos(a + 1.1)) ** 4)
        nd.add(
            blob(0.03, 0.03, 0.03, 1),
            "gold",
            GOLD,
            m @ place((math.cos(a) * r * 1.05, math.sin(a) * r, 0.195)),
        )
        r = 0.138 * (1 - 0.3 * max(0, math.cos(a + 1.1)) ** 4)
        nd.add(
            blob(0.042, 0.042, 0.042, 1),
            "glass",
            ("8c0f12", "0f5a2c")[k % 2],
            m @ place((math.cos(a) * r * 1.05, math.sin(a) * r, 0.052)),
        )


def chest(nd, m):
    for i in range(3):
        nd.add(
            box(0.44, 0.27, 0.062, 0.005, 0, 0.003, i),
            "wood",
            ("5a3f26", "4d3621", "63472c")[i],
            m @ place((0, 0, 0.033 + i * 0.064)),
            uv=3,
        )
    for x in (-0.19, 0, 0.19):
        nd.add(box(0.042, 0.29, 0.2), "rust", "6b5c50", m @ place((x, 0, 0.1)), uv=3)
    nd.add(box(0.075, 0.03, 0.085, 0.006), "gold", BRASS, m @ place((0, -0.15, 0.16)))
    nd.add(
        puddle(
            0.215,
            0.13,
            lambda t: 0.19 + 0.085 * min(1, t * 2) ** 0.6,
            4,
            14,
            0,
            2,
            0.02,
        ),
        "coins",
        GOLD,
        m,
        uv=2.4,
    )
    lid = m @ place((0, 0.135, 0.195), (-72, 0, 0))

    def bow(x, r, mat, tone):
        rings = []
        for side in (-x[0] / 2 + x[1], x[0] / 2 + x[1]):
            rings.append(
                [
                    (
                        side,
                        -0.135 - math.cos(k * math.pi / 6) * r * 1.0,
                        math.sin(k * math.pi / 6) * r * 0.75,
                    )
                    for k in range(7)
                ]
            )
        rings = [[(rings[0][0][0], -0.135, 0)], *rings, [(rings[1][0][0], -0.135, 0)]]
        nd.add(stitch(bmesh.new(), rings), mat, tone, lid, uv=3)

    bow((0.44, 0), 0.135, "wood", "573d25")
    for x in (-0.19, 0, 0.19):
        bow((0.044, x), 0.145, "rust", "6b5c50")


def hoard():
    heaps = [Node(f"heap{i}") for i in range(6)]
    a, b, c, d, e, f = heaps
    mound(a, 0.27, GOLD, 1, 11)
    goblet(a, place((0.03, 0.05, 0.25), (6, -8, 0), 1.08), GOLD, "8c0f12")
    goblet(a, place((-0.14, -0.1, 0.2), (70, 0, -55)), SILVER)
    goblet(a, place((0.21, -0.1, 0.13), (-25, 40, 0), 0.9), COPPER)

    mound(b, 0.2, BRASS, 5, 10)
    candlestick(b, place((0.05, 0.08, 0.17), (5, 6, 0), 1.02), BRASS)
    candlestick(b, place((-0.17, 0.02, 0.13), (-4, -14, 0), 0.9), SILVER, 0.05)
    candlestick(b, place((0.1, -0.2, 0.13), (96, 0, 62)), GOLD, 0.04)
    b.add(
        lathe(
            [
                (0, 0),
                (0.07, 0.004),
                (0.12, 0.018),
                (0.125, 0.024),
                (0.07, 0.012),
                (0, 0.01),
            ],
            14,
            0.08,
        ),
        "gold",
        SILVER,
        place((-0.12, -0.2, 0.1), (28, -12, 0)),
    )

    mound(c, 0.07, GOLD, 9, 14, 0.34, 0.33)
    chest(c, place((0, 0.04, 0.04), (5, -4, 9), (1, 1, 1.05)))

    mound(d, 0.24, GOLD, 13, 8)
    d.add(
        blob(0.33, 0.3, 0.15, 2, 0.5, 3),
        "hide",
        "551a20",
        place((0.01, 0.0, 0.25)),
        uv=4,
    )
    crown(d, place((0.0, -0.01, 0.285), (17, -8, 20), 1.12))
    goblet(d, place((0.17, 0.17, 0.12), (-50, 40, 0), 0.85), BRASS)

    mound(e, 0.13, COPPER, 17, 9)
    boot(e, place((-0.09, 0.05, 0.13), (4, -5, -14), 1.05), "4f3320")
    boot(e, place((0.1, 0.1, 0.15), (78, 12, 48), 0.92), "3b2a20")
    boot(e, place((-0.13, -0.16, 0.13), (-6, 80, 12), 0.85), "5a2f1c")

    mound(f, 0.24, SILVER, 21, 9)
    ring = [
        (math.cos(k * math.pi / 8) * 0.14, math.sin(k * math.pi / 8) * 0.14, 0)
        for k in range(16)
    ]
    big = place((0.0, 0.06, 0.36), (62, 0, 8))
    f.add(tube(ring, 0.014, 5, True, (0, 0, 1)), "rust", "7d6c60", big, uv=4)
    for k, w in enumerate((-150, -112, -84, -52, -20)):
        at = big @ Vector(
            (math.cos(math.radians(w)) * 0.14, math.sin(math.radians(w)) * 0.14, 0)
        )
        way = (math.cos(math.radians(w)) * 0.9, -0.75, -0.42 + 0.1 * (k % 2))
        key(
            f,
            aim(at, way, (0, -0.4, 1))
            @ place((0, -0.03, 0.01 * k), scale=(1.0, 0.86, 1.05)),
            ("8d7c70", GOLD, "776a60", COPPER, BRASS)[k],
            ("rust", "gold", "rust", "gold", "gold")[k],
        )
    return heaps


# ---- traps that need more than one square -------------------------------------


def planks(nd, wide, deep, n, slit=0.0, seed=3):
    """A floor of boards, `n` of them side by side, with room for something in the middle."""
    step_ = deep / n
    for i in range(n):
        y = -deep / 2 + step_ * (i + 0.5)
        if slit and abs(y) < slit:
            continue
        nd.add(box(wide * (0.97 + 0.03 * math.sin(i * 7 + seed)), step_ * 0.92, 0.035, 0.008, 6, 0.006, i + seed), "wood", lambda p: mix("5a3c20", "8a6234", 0.5 + wob(p, 5, seed)), place((0.01 * math.sin(i * 3), y, 0.022), (0, 0, 0.8 * math.sin(i * 5))))


def saw():
    """Two squares: the bread knife, as long as a door, on a rail under the boards."""
    still, moves = Node("still"), Node("moves")
    planks(still, 1.84, 0.86, 7, 0.07)
    for y in (-0.085, 0.085):
        still.add(box(1.86, 0.03, 0.05, 0.006, 5, 0.003), "rust", "7a5230", place((0, y, 0.035)))
    for x in (-0.9, 0.9):
        still.add(box(0.07, 0.34, 0.1, 0.012, 2, 0.004), "iron", "5a5048", place((x, 0, 0.05)))
        for y in (-0.13, 0.13):
            still.add(blob(0.05, 0.05, 0.04, 1), "rust", "8a6030", place((x, y, 0.1)))
    for k in range(9):
        a = k * 2.4
        still.add(blob(0.07, 0.05, 0.02, 1, 0.3, k), "hide", "b08040", place((0.75 * math.sin(a * 1.3), 0.3 * math.cos(a), 0.045), (0, 0, k * 40)))
    # the blade: a back of steel, then teeth
    edge, back = [], []
    n = 46
    for i in range(n + 1):
        t = i / n
        x = -0.78 + 1.5 * t
        high = 0.5 - 0.26 * max(0, t - 0.72) ** 2 * 12
        back.append((x, high - 0.16 - 0.1 * t ** 5))
        edge.append((x, high + (0.05 if i % 2 else 0.0)))
    rings = []
    for (x, b), (_, e) in zip(back, edge, strict=True):
        rings.append([(x, -0.014, b), (x, 0.014, b), (x, 0.01, (b + e) / 2), (x, 0, e), (x, -0.01, (b + e) / 2)])
    moves.add(stitch(bmesh.new(), rings), "iron", lambda p: mix("8c8478", "e4dccb", (p.z - 0.3) * 5).lerp(rgb("7a2410"), max(0, min(0.7, 2.5 * wob(p, 5, 9) - 0.25))), None, uv=2)
    moves.add(tube([(-0.9, 0, 0.3), (-0.84, 0, 0.36), (-0.7, 0, 0.38)], [0.05, 0.06, 0.045], 8), "wood", "6a4020")
    for x in (-0.45, 0.35):
        moves.add(box(0.06, 0.05, 0.3, 0.01), "iron", "5e5248", place((x, 0, 0.2)))
    return [moves, still]


def eels():
    """Two squares: a tin bath with what was going to be supper."""
    still, moves = Node("still"), Node("moves")
    rings, n = [], 30
    for out, z in ((0.8, 0.0), (0.86, 0.06), (0.94, 0.24), (0.97, 0.27), (0.95, 0.285), (0.9, 0.25), (0.83, 0.1)):
        ring = []
        for k in range(n):
            a = math.tau * k / n
            c, d = math.cos(a), math.sin(a)
            ring.append((out * math.copysign(abs(c) ** 0.6, c), out * 0.47 * math.copysign(abs(d) ** 0.6, d), z))
        rings.append(ring)
    still.add(stitch(bmesh.new(), rings), "iron", lambda p: mix("7a7466", "a88a5a", 0.4 + 1.5 * wob(p, 4, 2)), None, uv=2)
    still.add(puddle(0.9, 0.42, lambda t: 0.19, 6, 30, 0, 2, 0.02), "soup", lambda p: mix("1c4a3c", "3c8a5a", 0.5 + 2 * wob(p, 6, 3)), None, uv=3)
    for x in (-0.97, 0.97):
        still.add(tube([(x, -0.1, 0.2), (x * 1.015, -0.07, 0.27), (x * 1.015, 0.07, 0.27), (x, 0.1, 0.2)], 0.014, 6), "rust", "8a5a2c")
    for k in range(6):   # eels: out of the water, over, and in again
        x = -0.68 + 0.27 * k
        y = 0.13 * (-1) ** k
        s = 0.9 + 0.35 * math.sin(k * 2.2)
        lean = 0.1 * math.sin(k * 1.7)
        pts = [(x - 0.14, y, 0.14), (x - 0.11, y + lean, 0.3 * s), (x - 0.02, y + lean * 1.6, 0.44 * s), (x + 0.1, y + lean, 0.43 * s), (x + 0.17, y, 0.34 * s), (x + 0.2, y - 0.03, 0.27 * s)]
        moves.add(tube(pts, [0.035, 0.042, 0.045, 0.045, 0.05, 0.02], 8), "soup", lambda p: mix("20382c", "6a8a3a", 0.3 + 2 * wob(p, 9, 4)).lerp(rgb("e8d850"), 0.55 * (math.sin(p.x * 60) > 0.75)))
        for q in (-1, 1):
            moves.add(blob(0.022, 0.022, 0.022, 1), "soup", "f0e060", place((x + 0.165, y + q * 0.042, 0.37 * s)))
    return [moves, still]


def pickle():
    """Four squares: a vat let into the floor. Nobody remembers what was in it first."""
    still, moves = Node("still"), Node("moves")
    n = 30
    for k in range(n):   # staves
        a = math.tau * k / n
        still.add(box(0.19, 0.05, 0.2 + 0.03 * math.sin(k * 5), 0.01, 1, 0.004, k), "wood", lambda p: mix("4a3018", "84602e", 0.5 + wob(p, 5, 5)), place((math.cos(a) * 0.9, math.sin(a) * 0.9, 0.1), (0, 0, math.degrees(a) + 90)))
    for z in (0.06, 0.15):
        still.add(tube([(math.cos(math.tau * k / 40) * 0.935, math.sin(math.tau * k / 40) * 0.935, z) for k in range(40)], [(0.012, 0.02)] * 40, 6, True), "rust", "7a4e28")
    still.add(puddle(0.89, 0.89, lambda t: 0.12 + 0.01 * t, 8, 36, 0, 4, 0.025), "soup", lambda p: mix("5a7a08", "b8d82a", 0.5 + 2.2 * wob(p, 4, 6)), None, uv=2.5)
    for k in range(13):   # gherkins
        a, r = k * 2.4, 0.18 + 0.045 * k
        r = min(r, 0.72)
        x, y = math.cos(a) * r, math.sin(a) * r
        b = k * 1.1
        d = (math.cos(b) * 0.1, math.sin(b) * 0.1)
        moves.add(tube([(x - d[0], y - d[1], 0.12), (x - d[0] * 0.6, y - d[1] * 0.6, 0.16), (x, y, 0.18), (x + d[0] * 0.6, y + d[1] * 0.6, 0.165), (x + d[0], y + d[1], 0.13)], [0.01, 0.045, 0.055, 0.045, 0.01], 8), "soup", lambda p: mix("2e4a10", "6a9020", 0.5 + 3 * wob(p, 24, 7)))
    for k in range(16):   # bubbles
        a, r = k * 3.9, 0.1 + 0.05 * k
        d = 0.05 + 0.05 * abs(math.sin(k * 3))
        moves.add(blob(d, d, d * 0.8, 2), "soup", "c8e840", place((math.cos(a) * r, math.sin(a) * r, 0.14)))
    moves.add(tube([(-0.3, 0.45, 0.14), (-0.2, 0.52, 0.4), (-0.14, 0.56, 0.6)], [0.02, 0.018, 0.022], 6), "wood", "7a5628")   # the stirring spoon
    return [moves, still]


def bell():
    """Four squares: out of the church tower. It hangs under the roof, and then it does not."""
    still, moves = Node("still"), Node("moves")
    for k in range(4):   # the mark it has left in the floor, and stones it has broken
        a = math.tau * k / 4 + 0.4
        still.add(blob(0.3, 0.2, 0.09, 2, 0.5, k), "hide", "7a6a50", place((math.cos(a) * 0.74, math.sin(a) * 0.74, 0.03), (0, 0, k * 70)))
    still.add(tube([(math.cos(math.tau * k / 36) * 0.72, math.sin(math.tau * k / 36) * 0.72, 0.012) for k in range(36)], [(0.05, 0.012)] * 36, 6, True), "hide", "4a3a28")
    at = place((0, 0, 2.35), (1.5, 2, 0))
    wall = [(0, 0.98), (0.2, 0.97), (0.33, 0.9), (0.39, 0.78), (0.42, 0.6), (0.46, 0.4), (0.53, 0.22), (0.64, 0.08), (0.7, 0.0), (0.68, -0.03), (0.61, 0.0), (0.52, 0.12), (0.43, 0.3), (0.38, 0.6), (0.3, 0.82), (0, 0.88)]

    def bronze(p):
        c = mix("7a5420", "d8a850", 0.5 + 1.4 * wob(p, 4, 8))
        return c.lerp(rgb("3a7a58"), max(0, min(0.75, 2.4 * wob(p, 6, 9) + 0.5 * (0.35 - p.z))))

    moves.add(lathe(wall, 34, 0.012), "iron", bronze, at, uv=2)
    for r, z in ((0.43, 0.56), (0.45, 0.47), (0.58, 0.17), (0.66, 0.06)):
        moves.add(tube([(math.cos(math.tau * k / 36) * r, math.sin(math.tau * k / 36) * r, z) for k in range(36)], 0.016, 6, True), "iron", "c89a48", at)
    for k in range(8):   # little suns all round
        a = math.tau * k / 8
        moves.add(blob(0.06, 0.1, 0.1, 1), "iron", "f0cc70", at @ place((math.cos(a) * 0.49, math.sin(a) * 0.49, 0.33), (0, 0, math.degrees(a))))
    moves.add(tube([(0, 0, 0.8), (0.02, 0, 0.3), (0.03, 0, 0.02)], [0.02, 0.025, 0.03], 8), "iron", "6a5a48", at)
    moves.add(blob(0.2, 0.2, 0.22, 2), "iron", "8a7050", at @ place((0.03, 0, -0.03)))
    moves.add(tube([(-0.12, 0, 0.96), (-0.1, 0, 1.12), (0, 0, 1.18), (0.1, 0, 1.12), (0.12, 0, 0.96)], 0.04, 8), "iron", "a07a3c", at)
    return [moves, still]


# what to make, how many triangles are too few to be real, and the room it may
# fill: (half width, lowest top, highest top)

# ---- the road of the first mission: out of doors, and nothing of it is his yet ---------------


def wheel(nd, x, r, z):
    ring = [(x, r * math.cos(a), z + r * math.sin(a)) for a in [2 * math.pi * k / 22 for k in range(22)]]
    nd.add(tube(ring, [(0.035, 0.045)] * 22, 6, loop=True), "wood", "5a3a1e")
    nd.add(tube([(x + 0.0, p[1] * 1.06, z + (p[2] - z) * 1.06) for p in ring], [(0.04, 0.012)] * 22, 5, loop=True), "rust", "6a5444")
    for k in range(8):
        nd.add(box(0.035, 0.05, r * 0.95, 0.006), "wood", "7a5430", place((x, 0, z)) @ Matrix.Rotation(k * math.pi / 4, 4, "X") @ Matrix.Translation((0, 0, r * 0.47)))
    nd.add(lathe([(0.0, -0.07), (0.07, -0.07), (0.085, 0.0), (0.07, 0.07), (0.0, 0.07)], 10), "wood", "4a2e18", place((x, 0, z), (0, 90, 0)))


def cart():
    """The king's washing, on its way home. The wheels are "moves"."""
    still, moves = Node("still"), Node("moves")
    for i in range(6):
        still.add(box(0.19, 2.1, 0.05, 0.01, 4, 0.006, i), "wood", "7a5430", place((-0.5 + i * 0.2, 0.1, 0.62)))
    for x in (-0.6, 0.6):
        for z in (0.78, 0.98):
            still.add(box(0.05, 2.1, 0.15, 0.01, 4, 0.006, x + z), "wood", "6a2c3c", place((x, 0.1, z)))
        for y in (-0.9, 0.1, 1.1):
            still.add(box(0.07, 0.07, 0.5, 0.01), "wood", "4a2e18", place((x, y, 0.84)))
        still.add(tube([(x * 0.8, -0.9, 0.6), (x * 0.7, -1.5, 0.55), (x * 0.55, -2.2, 0.5)], [0.035] * 3, 7), "wood", "5a3a1e")
    for z in (0.78, 0.98):
        still.add(box(1.2, 0.05, 0.15, 0.01), "wood", "6a2c3c", place((0, -0.95, z)))
    still.add(tube([(-0.75, 0, 0.45), (0.75, 0, 0.45)], [0.04, 0.04], 7), "wood", "4a2e18")
    still.add(box(1.0, 0.36, 0.07, 0.01), "wood", "6a2c3c", place((0, -0.86, 1.1)))
    tones = ("e6dcc8", "d8c8b0", "a04050", "ece4d4", "c8a848")
    for i in range(13):
        a = i * 2.4
        still.add(blob(0.56, 0.6, 0.36, 2, 0.24, i), "cloth", tones[i % 5], place((0.3 * math.cos(a), 0.2 + 0.62 * math.sin(a * 1.3), 0.86 + 0.045 * (i % 6)), (i * 31, i * 17, i * 40)))
    still.add(tube([(0.5, 1.15, 1.0), (0.52, 1.28, 0.9), (0.5, 1.3, 0.66)], [(0.12, 0.015), (0.13, 0.015), (0.08, 0.012)], 8), "cloth", "ece4d4")
    for x in (-0.68, 0.68):  # a crown on both sides, so that everybody knows
        still.add(box(0.02, 0.3, 0.09, 0.004), "gold", GOLD, place((x * 0.94, 0.1, 0.86)))
        for y in (-0.1, 0.1, 0.3):
            still.add(box(0.02, 0.06, 0.12, 0.004), "gold", GOLD, place((x * 0.94, y, 0.95)))
        wheel(moves, x * 1.14, 0.45, 0.45)
    return [moves, still]


def basket():
    still, moves = Node("still"), Node("moves")
    still.add(lathe([(0, 0.01), (0.26, 0.01), (0.32, 0.1), (0.37, 0.24), (0.39, 0.34), (0.36, 0.35), (0.33, 0.24), (0.27, 0.1), (0, 0.08)], 22, 0.03, 2), "cloth", lambda p: mix("7a5426", "b88a4a", 0.5 + 0.5 * math.sin(p.z * 110) * math.sin(math.atan2(p.y, p.x) * 11)), uv=4)
    ring = [(0.385 * math.cos(a), 0.385 * math.sin(a), 0.35 + 0.008 * math.sin(a * 11)) for a in [2 * math.pi * k / 24 for k in range(24)]]
    still.add(tube(ring, [0.022] * 24, 6, loop=True), "cloth", "a87a3c")
    for i in range(6):
        still.add(blob(0.3, 0.32, 0.14, 2, 0.25, i), "cloth", ("ece4d4", "dccfb8")[i % 2], place((0.16 * math.cos(i), 0.16 * math.sin(i), 0.2)))
    arc = [(0.385 * math.cos(a), 0, 0.34 + 0.34 * math.sin(a)) for a in [math.pi * k / 12 for k in range(13)]]
    moves.add(tube(arc, [0.02] * 13, 6), "cloth", "a87a3c")
    return [moves, still]


def bucket():
    still, moves = Node("still"), Node("moves")
    still.add(lathe([(0, 0.01), (0.2, 0.01), (0.27, 0.36), (0.245, 0.37), (0.22, 0.28), (0, 0.27)], 16, 0.01), "wood", lambda p: mix("5a3a1e", "8a6234", 0.5 + 0.5 * math.sin(math.atan2(p.y, p.x) * 14)))
    for z, r in ((0.08, 0.219), (0.28, 0.258)):
        still.add(tube([(r * math.cos(a), r * math.sin(a), z) for a in [2 * math.pi * k / 18 for k in range(18)]], [(0.008, 0.02)] * 18, 5, loop=True), "rust", "7a6450")
    still.add(blob(0.46, 0.46, 0.14, 2, 0.2, 3), "wet", "c8b48c", place((0, 0, 0.32)))
    still.add(blob(0.05, 0.03, 0.15, 2, 0.2, 5), "wet", "c8b48c", place((0.24, 0.05, 0.27)))
    moves.add(tube([(-0.26, 0, 0.33), (-0.24, -0.16, 0.42), (0, -0.24, 0.45), (0.24, -0.16, 0.42), (0.26, 0, 0.33)], [0.01] * 5, 6), "rust", "6a5a50")
    return [moves, still]


def cottage():
    """One of the village. It turns its back on him, like all of it."""
    still, moves = Node("still"), Node("moves")
    still.add(box(4.0, 3.0, 2.3, 0.03, 7, 0.03, 2), "cloth", lambda p: mix("b8a482", "857050", 0.4 + 1.2 * wob(p, 1.5, 3)), place((0, 0, 1.15)), uv=0.8)
    beams = [(-2, 0), (2, 0), (-0.95, 0), (0.75, 0)]
    for y in (-1.5, 1.5):
        for x, _ in beams:
            still.add(box(0.17, 0.12, 2.3, 0.02, 3, 0.012, x), "wood", "3e2817", place((x, y, 1.15)))
        for z in (0.1, 1.5, 2.25):
            still.add(box(4.15, 0.13, 0.17, 0.02, 5, 0.012, z), "wood", "3e2817", place((0, y, z)))
        still.add(box(0.13, 0.11, 1.5, 0.02, 3, 0.01), "wood", "3e2817", place((-1.48, y, 0.8), (0, 36, 0)))
        still.add(box(0.13, 0.11, 1.5, 0.02, 3, 0.01), "wood", "3e2817", place((1.38, y, 0.8), (0, -38, 0)))
    for x in (-2, 2):
        for y in (-0.5, 0.5):
            still.add(box(0.1, 0.15, 2.3, 0.02, 3, 0.012), "wood", "3e2817", place((x, y, 1.15)))
        gable = bmesh.new()
        ends = [[gable.verts.new((x * (0.97 if k else 0.99), y, z)) for y, z in ((-1.5, 2.25), (1.5, 2.25), (0, 3.75))] for k in (0, 1)]
        gable.faces.new(ends[0])
        gable.faces.new(reversed(ends[1]))
        still.add(gable, "wood", "5a3c22")
    for s in (-1, 1):  # thatch, in rows that overlap
        for row in range(6):
            t = row / 5
            still.add(box(4.7, 0.62, 0.2, 0.05, 9, 0.05, row + s), "plume", lambda p: mix("6e5628", "a58a4a", 0.5 + 1.4 * wob(p, 4, 6)), place((0, s * (1.84 - 1.72 * t), 2.16 + 1.62 * t), (s * -43, 0, 0)), uv=3)
    still.add(tube([(-2.35, 0, 3.92), (0, 0, 3.86), (2.35, 0, 3.92)], [0.17, 0.16, 0.17], 8), "plume", "7a6232")
    still.add(box(0.6, 0.6, 1.7, 0.03, 4, 0.05, 4), "hide", "6e5e50", place((1.2, 0.5, 3.6)))
    moves.add(box(0.9, 0.08, 1.75, 0.015, 4, 0.006), "wood", "6a4424", place((-0.1, -1.54, 0.88)))
    for z in (0.45, 1.35):
        moves.add(box(0.82, 0.03, 0.07, 0.006), "rust", "5a4a3c", place((-0.1, -1.6, z)))
    moves.add(blob(0.04, 0.04, 0.04, 1), "gold", BRASS, place((0.24, -1.62, 0.9)))
    for x in (-1.45, 1.35):
        moves.add(box(0.62, 0.05, 0.6, 0.01), "egg", "e0a040", place((x, -1.53, 1.85 if x > 9 else 1.02)))
        for d in (-0.16, 0.16):
            moves.add(box(0.04, 0.08, 0.64, 0.005), "wood", "3e2817", place((x + d, -1.56, 1.02)))
        moves.add(box(0.72, 0.09, 0.05, 0.005), "wood", "3e2817", place((x, -1.56, 1.02)))
        moves.add(box(0.8, 0.16, 0.07, 0.01), "wood", "3e2817", place((x, -1.58, 0.68)))
    return [moves, still]


def fence():
    still, moves = Node("still"), Node("moves")
    for x in (-0.95, 0.0, 0.95):
        still.add(tube([(x, 0, 0), (x + 0.02, 0.01, 0.5), (x - 0.02, 0, 0.98 + 0.06 * x)], [0.055, 0.05, 0.03], 7), "wood", "5a4228")
    for z, lean in ((0.4, 0.05), (0.74, -0.04)):
        moves.add(tube([(-1.02, -0.05, z - lean), (0, -0.06, z + 0.02), (1.02, -0.05, z + lean)], [(0.03, 0.05)] * 3, 7), "wood", "6a4e30")
    return [moves, still]


def leaves(nd, at, wide, many, seed):
    """Single leaves, each where it likes, in a ball that is a little flat."""
    rng = random.Random(seed)
    for _ in range(many):
        d = Vector((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 0.7))).normalized() * wide * rng.uniform(0.25, 1.0) ** 0.6
        leaf = bmesh.new()
        w, h = rng.uniform(0.09, 0.15), rng.uniform(0.15, 0.24)
        leaf.faces.new([leaf.verts.new(p) for p in ((-w, 0, 0), (0, -h, 0.02), (w, 0, 0), (0, h, 0.02))])
        nd.add(leaf, "plume", mix("3e4a1a", rng.choice(("b0641c", "8a3a14", "7a7a24")), rng.random()), place(Vector(at) + d, (rng.uniform(-70, 70), rng.uniform(-70, 70), rng.uniform(0, 360))))


def tree():
    still, moves = Node("still"), Node("moves")
    still.add(tube([(0, 0, 0), (0.05, 0.02, 0.5), (-0.08, 0.05, 1.3), (0.1, 0, 2.2), (0.0, -0.06, 3.2), (0.12, 0, 4.0)], [0.34, 0.2, 0.17, 0.14, 0.09, 0.03], 9), "wood", "3c2a1c")
    for i in range(7):
        a = i * 2.4
        z = 1.5 + i * 0.3
        far = 1.35 - i * 0.1
        tip = (far * math.cos(a), far * math.sin(a), z + 0.9)
        still.add(tube([(0, 0, z), (far * 0.5 * math.cos(a + 0.2), far * 0.5 * math.sin(a + 0.2), z + 0.35), tip], [0.07, 0.05, 0.02], 6), "wood", "3c2a1c")
        leaves(moves, tip, 0.85, 62, i)
    leaves(moves, (0.1, 0, 4.0), 0.9, 80, 9)
    return [moves, still]


def teapot():
    """It has no lid. That is how one knows it."""
    still, moves = Node("still"), Node("moves")
    still.add(lathe([(0, 0.0), (0.09, 0.0), (0.16, 0.07), (0.17, 0.14), (0.12, 0.22), (0.085, 0.235), (0.07, 0.22), (0.12, 0.13), (0, 0.06)], 18), "wet", "b8482c")
    moves.add(tube([(0.15, 0, 0.1), (0.23, 0, 0.14), (0.27, 0, 0.23), (0.31, 0, 0.25)], [0.035, 0.026, 0.02, 0.022], 8), "wet", "b8482c")
    moves.add(tube([(-0.13, 0, 0.2), (-0.23, 0, 0.2), (-0.26, 0, 0.13), (-0.15, 0, 0.07)], [0.016] * 4, 7), "wet", "b8482c")
    return [moves, still]


def leftboot():
    still, moves = Node("still"), Node("moves")
    boot(still, place(), "5a3a22")
    moves.add(tube([(-0.05, -0.08, 0.12), (0.06, -0.1, 0.13), (0.1, -0.16, 0.05)], [0.011] * 3, 14), "hide", "a08050")
    return [moves, still]


def goodspoon():
    still, moves = Node("still"), Node("moves")
    still.add(tube([(0, 0.2, 0.03), (0, 0.0, 0.035), (0, -0.16, 0.03)], [0.016, 0.01, 0.014], 12), "iron", "c8b894")
    moves.add(blob(0.1, 0.15, 0.035, 2), "iron", "d8c8a0", place((0, -0.23, 0.03)))
    return [moves, still]


def cabbage():
    still, moves = Node("still"), Node("moves")
    still.add(blob(0.25, 0.25, 0.24, 3, 0.1, 2), "plume", "8aa848", place((0, 0, 0.12)))
    for i in range(7):
        a = i * 0.9
        moves.add(blob(0.19, 0.05, 0.2, 2, 0.2, i), "plume", "5c8030", place((0.11 * math.cos(a), 0.11 * math.sin(a), 0.11), (18, 0, math.degrees(a) + 90)))
    return [moves, still]


def bridge():
    """Six metres of it, along x."""
    still, moves = Node("still"), Node("moves")
    for i in range(17):
        x = -3.2 + i * 0.4
        moves.add(box(0.36, 3.3 + 0.1 * math.sin(i * 5), 0.08, 0.015, 3, 0.012, i), "wood", lambda p: mix("5a4630", "8a6c46", 0.5 + wob(p, 4, 2)), place((x, 0.04 * math.sin(i * 3), 0.06), (0, 0, 1.5 * math.sin(i * 7))))
    for y in (-1.66, 1.66):
        for x in (-3.1, -1.0, 1.0, 3.1):
            still.add(tube([(x, y, 0), (x, y, 1.0)], [0.08, 0.06], 7), "wood", "4a3420")
        still.add(tube([(-3.2, y, 0.9), (0, y, 0.86), (3.2, y, 0.9)], [0.045] * 3, 7), "wood", "6a4e30")
        still.add(tube([(-3.2, y, 0.5), (0, y, 0.48), (3.2, y, 0.5)], [0.035] * 3, 7), "wood", "6a4e30")
    return [moves, still]


def board():
    """LOST & FOUND goes on it. The words come from the game."""
    still, moves = Node("still"), Node("moves")
    for x in (-0.55, 0.55):
        still.add(tube([(x, 0, 0), (x * 1.02, 0, 1.35)], [0.05, 0.04], 7), "wood", "4a3420")
    for i, z in enumerate((0.78, 0.99, 1.2)):
        moves.add(box(1.5 - 0.08 * i, 0.06, 0.2, 0.012, 5, 0.008, i), "wood", "7a5a34", place((0.02 * i, -0.06, z), (0, 2 * math.sin(i * 2), 0)))
    return [moves, still]


def perch():
    """Where a hen used to sit: gold, and empty."""
    still, moves = Node("still"), Node("moves")
    still.add(lathe([(0, 0), (0.3, 0), (0.26, 0.06), (0.06, 0.1), (0.04, 0.5), (0.055, 0.56), (0.035, 0.62), (0.035, 1.15), (0, 1.18)], 14), "gold", GOLD)
    still.add(tube([(-0.38, 0, 1.15), (0, 0, 1.17), (0.38, 0, 1.15)], [0.028] * 3, 8), "gold", GOLD)
    still.add(blob(0.5, 0.3, 0.12, 2, 0.1), "cloth", "8a2040", place((0, 0, 1.2)))
    moves.add(tube([(0.3, 0, 1.14), (0.32, 0.01, 0.96), (0.29, 0, 0.8)], [0.006] * 3, 5), "gold", GOLD)
    moves.add(box(0.14, 0.01, 0.09, 0.004), "cloth", "d8c8a0", place((0.29, 0, 0.75)))
    return [moves, still]


PROPS = {
    "spikes": (spikes, (0.46, 0.35, 0.65)),
    "glue": (glue, (0.46, 0.2, 0.45)),
    "feathers": (feathers, (0.47, 2.9, 3.2)),
    "marbles": (marbles, (0.46, 0.15, 0.4)),
    "goose": (goose, (0.47, 0.7, 1.1)),
    "cauldron": (cauldron, (0.46, 3.2, 3.6)),
    "saw": (saw, (1.0, 0.5, 0.75)),
    "eels": (eels, (1.0, 0.35, 0.65)),
    "pickle": (pickle, (1.0, 0.5, 0.75)),
    "bell": (bell, (1.0, 3.4, 3.7)),
    "hardhat": (hardhat, (0.25, 0.12, 0.2)),
    "henrietta": (henrietta, (0.46, 0.9, 1.05)),
    **{f"pan{i}": (lambda i=i: greatpan(i), (0.56, 1.05, 1.62)) for i in range(10)},
    "hoard": (hoard, (0.42, 0.4, 0.58)),
    "cart": (cart, (2.3, 1.0, 1.6)),
    "basket": (basket, (0.46, 0.6, 0.75)),
    "bucket": (bucket, (0.35, 0.4, 0.5)),
    "cottage": (cottage, (2.6, 3.9, 4.7)),
    "fence": (fence, (1.15, 0.9, 1.1)),
    "tree": (tree, (2.3, 4.0, 5.2)),
    "teapot": (teapot, (0.36, 0.2, 0.3)),
    "leftboot": (leftboot, (0.3, 0.3, 0.45)),
    "goodspoon": (goodspoon, (0.36, 0.03, 0.1)),
    "cabbage": (cabbage, (0.25, 0.2, 0.32)),
    "bridge": (bridge, (3.6, 0.9, 1.1)),
    "board": (board, (0.85, 1.2, 1.45)),
    "perch": (perch, (0.45, 1.1, 1.3)),
}


def names_of(prop):
    if prop.startswith("pan"):
        return ["pan"] + ["runes"] * bool({"runes", "heart", "waffle"} & set(PANS[int(prop[3])]))
    if prop == "hardhat":
        return ["moves"]
    if prop == "henrietta":
        return ["nest", "feet", "body", "head", "tail", "left", "right"]
    if prop == "goose":
        return ["moves", "still", "left", "right"]
    return [f"heap{i}" for i in range(6)] if prop == "hoard" else ["moves", "still"]


def make(prop, folder):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    random.seed(prop)
    nodes = PROPS[prop][0]()
    for group in [[n] for n in nodes] if prop == "hoard" else [nodes]:
        grime(group)
    for nd in nodes:
        finish(nd)
    bpy.ops.export_scene.gltf(
        filepath=str(folder / f"{prop}.glb"),
        export_format="GLB",
        export_image_format="JPEG",
        export_image_quality=78,
        export_animations=False,
        export_yup=True,
    )


# ---- checks ------------------------------------------------------------------


def check(prop, folder):
    """Loads the file again and returns what is wrong with it."""
    path = folder / f"{prop}.glb"
    if not path.is_file():
        return [f"{path} is missing"]
    wrong = []
    raw = path.read_bytes()
    gltf = json.loads(raw[20 : 20 + struct.unpack("<I", raw[12:16])[0]])
    if len(raw) > MAX_BYTES:
        wrong.append(f"{len(raw)} bytes, more than {MAX_BYTES}")
    roots = gltf["scenes"][0]["nodes"]
    for i in roots:
        if any(
            k in gltf["nodes"][i]
            for k in ("translation", "rotation", "scale", "matrix")
        ):
            wrong.append(f"{gltf['nodes'][i]['name']} is not at the origin")
    for m in gltf.get("meshes", []):
        for p in m["primitives"]:
            if "COLOR_0" not in p["attributes"]:
                wrong.append(f"{m['name']} lost its colours")
            if "material" not in p:
                wrong.append(f"{m['name']} has a part with no material")
    for m in gltf.get("materials", []):
        pbr = m.get("pbrMetallicRoughness", {})
        want = MATERIALS[m["name"]]
        if want[0] and ("baseColorTexture" not in pbr or "normalTexture" not in m):
            wrong.append(f"material {m['name']} lost its texture")
        if (
            abs(pbr.get("metallicFactor", 1) - want[1]) > 0.01
            or abs(pbr.get("roughnessFactor", 1) - want[2]) > 0.01
        ):
            wrong.append(f"material {m['name']} lost its metal or roughness")
        if min(pbr.get("baseColorFactor", [1])) < 0.99:
            wrong.append(
                f"material {m['name']} is tinted, which darkens the vertex colours"
            )

    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(path))
    tops = sorted(o.name for o in bpy.data.objects if o.parent is None)
    if tops != sorted(names_of(prop)):
        wrong.append(f"top nodes are {tops}, not {names_of(prop)}")
    bpy.context.view_layer.update()
    half, low, high = PROPS[prop][1]
    total = 0
    top = 0.0
    shape = []
    for name in tops:
        ob = bpy.data.objects[name]
        family = [o for o in (ob, *ob.children_recursive) if o.type == "MESH"]
        pts = [o.matrix_world @ v.co for o in family for v in o.data.vertices]
        tris = 0
        for o in family:
            paint = (
                np.zeros(len(o.data.color_attributes[0].data) * 4, np.float32)
                if o.data.color_attributes
                else np.zeros(4)
            )
            if o.data.color_attributes:
                o.data.color_attributes[0].data.foreach_get("color", paint)
            red, green, blue = paint.reshape(-1, 4)[:, :3].mean(axis=0)
            if (
                red < 0.02 or max(red, green) - blue < 0.01
            ) and prop != "henrietta" and prop[:3] != "pan":  # everything here is warm or green, except her and steel
                wrong.append(
                    f"{name} has black or grey paint: {red:.3f} {green:.3f} {blue:.3f}"
                )
            o.data.calc_loop_triangles()
            tris += len(o.data.loop_triangles)
        if not pts or tris < 50:
            wrong.append(f"{name} is empty or nearly so ({tris} triangles)")
            continue
        total += tris
        lo = [min(p[i] for p in pts) for i in range(3)]
        hi = [max(p[i] for p in pts) for i in range(3)]
        shape.append(
            f"{name} {tris} tris {hi[0] - lo[0]:.2f}x{hi[1] - lo[1]:.2f}, {lo[2]:.2f} to {hi[2]:.2f}"
        )
        if max(-lo[0], -lo[1], hi[0], hi[1]) > half:
            wrong.append(
                f"{name} sticks out of its square: {lo[0]:.3f} {lo[1]:.3f} to {hi[0]:.3f} {hi[1]:.3f}"
            )
        if lo[2] < (-0.12 if prop[:3] == "pan" else -0.02):
            wrong.append(f"{name} goes {-lo[2]:.3f} m under the floor")
        if name not in ("moves", "runes") and prop != "cart" and lo[2] > 0.02 and (prop != "henrietta" or name == "nest"):
            wrong.append(f"{name} floats {lo[2]:.3f} m up")
        if prop == "hoard" and not low <= hi[2] <= high:
            wrong.append(f"{name} is {hi[2]:.2f} m high, not {low} to {high}")
        top = max(top, hi[2])
    if not low <= top <= high:
        wrong.append(f"{top:.2f} m high, not {low} to {high}")
    if total > MAX_TRIS:
        wrong.append(f"{total} triangles, more than {MAX_TRIS}")
    print(
        f"PROP {prop}: {total} tris, {len(raw) // 1000} KB, {len(gltf.get('materials', []))} materials | "
        + " | ".join(shape)
    )
    return wrong


# ---- pictures ----------------------------------------------------------------


def render(prop, folder, out):
    """The saved file under one torch, seen as the game sees it."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(folder / f"{prop}.glb"))
    scene = bpy.context.scene
    tall = PROPS[prop][1][2] > 2
    if prop == "hoard":
        for i in range(6):
            bpy.data.objects[f"heap{i}"].location = (
                (i % 3 - 1) * 0.78,
                0.42 - 0.84 * (i // 3),
                0,
            )
    look = Vector(
        (0, 0, 1.15 if tall else 0.45 if prop in ("henrietta", "goose") else 0.15)
    )
    wide = 2.45 if tall else 2.5 if prop == "hoard" else 1.35
    down = math.radians(53)
    cam = bpy.data.cameras.new("cam")
    eye = bpy.data.objects.new("cam", cam)
    eye.location = look + Vector((0, -math.cos(down), math.sin(down))) * 15
    eye.rotation_euler = (math.pi / 2 - down, 0, 0)
    cam.angle = 2 * math.atan(wide / 2 / 15)
    scene.collection.objects.link(eye)
    scene.camera = eye
    bpy.ops.mesh.primitive_plane_add(size=20)
    ground = bpy.data.materials.new("ground")
    ground.use_nodes = True
    bsdf = ground.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = 0.95
    dirt = ground.node_tree.nodes.new("ShaderNodeTexNoise")
    dirt.inputs["Scale"].default_value = 40
    dirt.inputs["Detail"].default_value = 6
    ramp = ground.node_tree.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].color = (0.018, 0.012, 0.008, 1)
    ramp.color_ramp.elements[1].color = (0.075, 0.05, 0.032, 1)
    ground.node_tree.links.new(dirt.outputs["Fac"], ramp.inputs[0])
    ground.node_tree.links.new(ramp.outputs[0], bsdf.inputs["Base Color"])
    bpy.context.object.data.materials.append(ground)
    for at, power, color, size in (
        ((-1.9, -0.9, 2.2 if tall else 1.7), 240, (1, 0.55, 0.22), 0.12),
        ((2.5, 2.0, 3.0), 30, (0.45, 0.55, 1), 0.6),
    ):
        lamp = bpy.data.lights.new("lamp", "POINT")
        lamp.energy, lamp.color, lamp.shadow_soft_size = power, color, size
        ob = bpy.data.objects.new("lamp", lamp)
        ob.location = at
        scene.collection.objects.link(ob)
    world = bpy.data.worlds.new("world")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.02, 0.022, 0.03, 1)
    scene.world = world
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 32
    scene.cycles.use_denoising = False
    scene.cycles.max_bounces = 3
    scene.render.threads_mode, scene.render.threads = "FIXED", 3
    scene.render.resolution_x = scene.render.resolution_y = 400
    scene.view_settings.view_transform = "Filmic"
    scene.render.filepath = str(out / f"{prop}.png")
    bpy.ops.render.render(write_still=True)


def main(args):
    pictures = None
    if "--render" in args:
        i = args.index("--render")
        pictures = Path(args[i + 1]).resolve()
        del args[i : i + 2]
    only_check = "--check" in args
    args = [a for a in args if a != "--check"]
    if not args:
        raise SystemExit(__doc__)
    folder = Path(args[0]).resolve()
    props = args[1:] or list(PROPS)
    unknown = [p for p in props if p not in PROPS]
    if unknown:
        raise SystemExit(f"no such prop: {unknown}; there are {list(PROPS)}")
    if pictures:
        pictures.mkdir(parents=True, exist_ok=True)
        for prop in props:
            render(prop, folder, pictures)
        return
    bad = 0
    for prop in props:
        if not only_check:
            folder.mkdir(parents=True, exist_ok=True)
            make(prop, folder)
        for line in check(prop, folder):
            print(f"WRONG {prop}: {line}")
            bad += 1
    if bad:
        raise SystemExit(f"{bad} things are wrong")
    print(f"ALL GOOD: {len(props)} props")


if __name__ == "__main__":
    try:
        main(sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else [])
    except SystemExit:
        raise
    except BaseException:  # Blender would print this and still end with 0
        import traceback

        traceback.print_exc()
        sys.exit(1)
