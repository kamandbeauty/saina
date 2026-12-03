"""Render original black glass toy puzzle icon.
Run: blender -b -t 6 --python tools/power_v18_bomb.py -- assets/power-v18/bomb.webp
Requires system Python 3 + Pillow for lossless RGBA WebP encoding.
"""
import bpy
import sys
import subprocess
from pathlib import Path
from tempfile import TemporaryDirectory
from mathutils import Vector

OUT = Path(sys.argv[sys.argv.index("--") + 1]).resolve() if "--" in sys.argv else Path("assets/power-v18/bomb.webp").resolve()
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
s = bpy.context.scene
s.render.engine = "CYCLES"
s.cycles.samples = 80
s.cycles.use_denoising = False
s.render.resolution_x = s.render.resolution_y = 384
s.render.resolution_percentage = 100
s.render.film_transparent = True
s.render.image_settings.file_format = "PNG"
s.render.image_settings.color_mode = "RGBA"
s.world.use_nodes = True
s.world.node_tree.nodes["Background"].inputs[0].default_value = (.085, .12, .17, 1)
s.world.node_tree.nodes["Background"].inputs[1].default_value = .35
s.view_settings.view_transform = "AgX"

def mat(name, rgb, rough=.25, metal=0, transmission=0, emission=None):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes.get("Principled BSDF")
    b.inputs["Base Color"].default_value = (*rgb, 1)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    b.inputs["Transmission Weight"].default_value = transmission
    b.inputs["IOR"].default_value = 1.49
    if emission:
        b.inputs["Emission Color"].default_value = (*rgb, 1)
        b.inputs["Emission Strength"].default_value = emission
    return m, b

glass, g = mat("Smoked obsidian glass", (.009, .013, .023), .10, .16, .37)
g.inputs["Coat Weight"].default_value = .65
g.inputs["Coat Roughness"].default_value = .095
dark, _ = mat("Deep obsidian core", (.012, .015, .021), .31)
gold, _ = mat("Restrained brushed gold", (.48, .222, .052), .23, .79)
cord, _ = mat("Copper-brown decorative cord", (.10, .042, .027), .45, .22)
stripe, _ = mat("Decorative cord glint", (.31, .12, .038), .43, .29)
ember, _ = mat("Golden ember", (1.0, .225, .016), .29, emission=2.8)
hot, _ = mat("Ember heart", (1.0, .69, .2), .27, emission=4.2)

def finish(name, material):
    o = bpy.context.object
    o.name = name
    o.data.materials.append(material)
    if o.type == "MESH":
        for p in o.data.polygons:
            p.use_smooth = True
    return o

def orb(name, p, scale, material, segments=64, rings=32):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segments, ring_count=rings, location=p)
    finish(name, material).scale = scale

def tube(name, points, radius, material):
    c = bpy.data.curves.new(name, "CURVE")
    c.dimensions, c.resolution_u, c.bevel_depth, c.bevel_resolution = "3D", 18, radius, 4
    path = c.splines.new("BEZIER")
    path.bezier_points.add(len(points)-1)
    for b, p in zip(path.bezier_points, points):
        b.co = p
        b.handle_left_type = b.handle_right_type = "AUTO"
    obj = bpy.data.objects.new(name, c)
    bpy.context.collection.objects.link(obj)
    c.materials.append(material)

def disk(name, p, radius, depth, axis, material):
    bpy.ops.mesh.primitive_cylinder_add(vertices=64, radius=radius, depth=depth, location=p)
    o = finish(name, material)
    o.rotation_euler = Vector(axis).to_track_quat("Z", "Y").to_euler()
    mod = o.modifiers.new("Soft cast-metal edges", "BEVEL")
    mod.width, mod.segments = .018, 3

orb("Thick polished glass shell", (0, 0, -.04), (1.15, 1.015, 1.09), glass, 128, 80)
orb("Smoky dark interior", (0, .045, -.04), (.99, .85, .95), dark)
axis = Vector((.44, -.09, .89)).normalized()
mount = Vector((.44, -.13, .86))
disk("Single gilt collar", mount + .053 * axis, .158, .115, axis, gold)
disk("Inset glass seat", mount + .127 * axis, .115, .063, axis, dark)
tip = (.7875, -.245, 1.2829166667)
tube("Curved toy wick", [( .491, -.14, .978), (.53,-.154,1.094), (.603,-.182,1.197), (.694,-.22,1.254), tip], .041, cord)
tube("Copper ridge", [( .486, -.176, 1.001), (.523,-.192,1.092), (.591,-.217,1.188), (.683,-.254,1.249), (.77,-.276,1.279)], .012, stripe)
orb("Glowing wick end", tip, (.067,.042,.063), ember, 24, 16)
orb("Hot point", (.789,-.277,1.285), (.035,.020,.034), hot, 20, 12)

def area(name, p, size_x, size_y, power, color, aim=(0, 0, 0)):
    bpy.ops.object.light_add(type="AREA", location=p)
    o = bpy.context.object
    o.name = name
    o.rotation_euler = (Vector(aim) - o.location).to_track_quat("-Z","Y").to_euler()
    o.data.shape = "RECTANGLE"
    o.data.size, o.data.size_y, o.data.energy, o.data.color = size_x, size_y, power, color

area("Primary sweeping window reflection", (-3.5,-4.3,4.0), 3.8, 1.1, 650, (.84, .93, 1))
area("Tall blue edge strip", (3.15,-.55,1.6), .82, 4.4, 480, (.55,.72,1))
area("Warm subtle low reflector", (-2.15,-2.1,-3.0), 2.9, .8, 115, (1,.67,.40))
area("Hairline upper-left rim", (-2.8,1.3,2.4), 2.7,.45, 490, (.72,.87,1))

bpy.ops.object.camera_add(location=(0, -7, .16))
cam = bpy.context.object
cam.rotation_euler = Vector((0,1,0)).to_track_quat("-Z", "Y").to_euler()
cam.data.type, cam.data.ortho_scale = "ORTHO", 2.8
s.camera = cam

OUT.parent.mkdir(parents=True, exist_ok=True)
with TemporaryDirectory(prefix="saina-bomb-") as work:
    img = str(Path(work) / "bomb.png")
    s.render.filepath = img
    bpy.ops.render.render(write_still=True)
    subprocess.run(["python3", "-c",
        "from PIL import Image; import sys; im=Image.open(sys.argv[1]).convert('RGBA'); im.resize((192,192), Image.Resampling.LANCZOS).save(sys.argv[2], 'WEBP', lossless=True, method=6)",
        img, str(OUT)], check=True)
