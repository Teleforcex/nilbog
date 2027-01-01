"""Makes models/*.glb from CC0 files (see CREDITS.md).
blender -b --factory-startup -Y <file.blend> --python tools/models.py -- goblin|fighter <texture folder> <out.glb>"""

import math
import os
import sys

import bpy

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
kind, textures, out = sys.argv[sys.argv.index("--") + 1 :]
scene = bpy.context.scene


def surface(name, image=None, color=(1, 1, 1, 1), metal=0.0, rough=0.8, normal=None):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    links = m.node_tree.links
    p = m.node_tree.nodes["Principled BSDF"]
    p.inputs["Base Color"].default_value = color
    p.inputs["Metallic"].default_value = metal
    p.inputs["Roughness"].default_value = rough
    if image:
        t = m.node_tree.nodes.new("ShaderNodeTexImage")
        t.image = image
        links.new(t.outputs["Color"], p.inputs["Base Color"])
    if normal:
        t = m.node_tree.nodes.new("ShaderNodeTexImage")
        t.image = normal
        normal.colorspace_settings.name = "Non-Color"
        n = m.node_tree.nodes.new("ShaderNodeNormalMap")
        links.new(t.outputs["Color"], n.inputs["Color"])
        links.new(n.outputs["Normal"], p.inputs["Normal"])
    return m


def dress(o, *materials):
    for i, m in enumerate(materials):
        o.material_slots[i].material = m


def rig(o, arm):
    for m in [m for m in o.modifiers if m.type == "ARMATURE"]:
        m.object = arm
        break
    else:
        o.modifiers.new("rig", "ARMATURE").object = arm
    for m in [m for m in o.modifiers if m.type != "ARMATURE"]:
        o.modifiers.remove(m)


def keep_actions(names):
    for a in list(bpy.data.actions):
        if a.name in names:
            a.name = names[a.name]
            a.use_fake_user = True
        else:
            bpy.data.actions.remove(a)


def greener(image):
    px = list(image.pixels)
    for i in range(0, len(px), 4):
        r, g, b = px[i : i + 3]
        px[i], px[i + 1], px[i + 2] = r * 0.74, g * 0.98, b * 0.58
    image.pixels = px


def hearts(size=256, across=4):
    """White cloth with red hearts."""
    image = bpy.data.images.new("hearts", size, size)
    px = []
    for y in range(size):
        for x in range(size):
            u = (x / size * across) % 1 * 2.6 - 1.3
            v = (y / size * across) % 1 * 2.6 - 1.2
            red = (u * u + v * v - 1) ** 3 - u * u * v**3 < 0
            px += [0.8, 0.01, 0.03, 1] if red else [0.95, 0.92, 0.86, 1]
    image.pixels = px
    return image


if kind == "goblin":
    greener(bpy.data.images["gobli-tex"])
    arm = bpy.data.objects["Armature"]
    skin = surface(
        "skin",
        bpy.data.images["gobli-tex"],
        rough=0.7,
        normal=bpy.data.images["goblin-norm"],
    )
    gold = surface("gold", color=(0.8, 0.5, 0.12, 1), metal=0.9, rough=0.35)
    eyes = surface("eyes", color=(1, 0.55, 0.05, 1), rough=0.2)
    keep = {
        "Body": skin,
        "Neck": skin,
        "Tooth": skin,
        "Ear": gold,
        "Eyes": eyes,
    }
    import nilbog_body

    arm.hide_set(False)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="OBJECT")
    for n in ("Cloth", "Belt"):
        bpy.data.objects.remove(bpy.data.objects[n])
    parts = [bpy.data.objects[n] for n in keep]
    for o in parts:
        o.hide_set(False)
        rig(o, arm)
        for name in [u.name for u in o.data.uv_layers if u.name != "UV"]:
            if "UV" in o.data.uv_layers:
                o.data.uv_layers.remove(o.data.uv_layers[name])
    nilbog_body.reshape(parts[0], parts[1:])
    for o in nilbog_body.dress(parts[0], arm, surface, hearts()):
        keep[o.name] = None
    # The idle of the file is one long take; the short pieces are enough.
    keep_actions(
        {
            "Attack.000": "heavy",
            "Attack.001": "left",
            "Attack.002": "right",
            "Die": "die",
            "Idle.000": "idle",
            "Run": "run",
            "Walk": "walk",
        }
    )
else:
    arm = bpy.data.objects["human_male"]
    p = "human_male_"

    def tex(name):
        return bpy.data.images.load(os.path.join(textures, "tex_%s.png" % name))

    keep = {
        p + "body_default": surface("body", tex("human_male_body_1")),
        p + "feet_default": surface("feet", tex("human_male_feet_1")),
        p + "hands_default": surface("hands", tex("human_male_hands_1")),
        p + "head_default": surface("head", tex("human_male_head_1")),
        p + "hair_3": surface("hair", tex("human_male_hair_3")),
    }
    for part in ("armor", "boots", "gloves", "helmet"):
        keep[p + "heavy_" + part] = surface(
            "steel_" + part, tex("human_female_heavy_" + part), metal=0.55, rough=0.45
        )
    keep_actions(
        {
            p + "idle_combat_main_hand_melee": "idle",
            p + "run": "run",
            p + "cast_main_hand_melee": "strike",
            p + "cast_main_hand_melee_2": "strike2",
            p + "channel_main_hand_melee": "ready",
            p + "death": "die",
            p + "power_up": "cheer",
        }
    )

for o in list(bpy.data.objects):
    if o.name in keep:
        o.hide_set(False)
        o.hide_viewport = False
        if o.parent is None or o.parent_type != "BONE":
            rig(o, arm)
        layers = o.data.uv_layers
        if kind == "goblin" and "UV" in layers:
            for name in [u.name for u in layers if u.name != "UV"]:
                layers.remove(layers[name])
        for i in range(len(o.material_slots)):
            if keep[o.name]:
                o.material_slots[i].material = keep[o.name]
    elif o is not arm:
        bpy.data.objects.remove(o)
if arm.animation_data is None:
    arm.animation_data_create()
for t in list(arm.animation_data.nla_tracks):
    arm.animation_data.nla_tracks.remove(t)
if os.environ.get("LOOK"):  # front, side and back, as plain pictures
    from mathutils import Vector

    arm.data.pose_position = "REST"
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.color_type = "TEXTURE"
    scene.display.shading.show_cavity = True
    scene.render.resolution_x, scene.render.resolution_y = 520, 640
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.type, cam.data.ortho_scale = "ORTHO", 17
    scene.collection.objects.link(cam)
    scene.camera = cam
    shown = os.environ["LOOK"].split(",")
    for o in list(bpy.data.objects):
        o.hide_render = any(o.name.startswith(k) for k in ("pan", "rock", "hex", "king")) and not any(o.name.startswith(k) for k in shown if k)
    for name, at in (("front", (3, -30, 9)), ("side", (30, -4, 9)), ("back", (-12, 28, 12))):
        cam.location = at
        cam.rotation_euler = (Vector((0, 0, 7)) - Vector(at)).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = os.environ["LOOK_TO"] + "-" + name + ".png"
        bpy.ops.render.render(write_still=True)
    sys.exit()
bpy.ops.export_scene.gltf(
    filepath=out,
    export_format="GLB",
    export_animation_mode="ACTIONS",
    export_image_format="JPEG",
    export_jpeg_quality=85,
    export_force_sampling=True,
    export_def_bones=False,
    export_yup=True,
)
print(
    "made",
    out,
    os.path.getsize(out) // 1024,
    "KB",
    [round(math.fabs(x), 2) for x in arm.dimensions],
)
