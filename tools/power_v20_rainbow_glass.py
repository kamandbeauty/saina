"""Reproduce the original Rainbow Glass game icon.

blender -b -t 6 --python tools/power_v20_rainbow_glass.py -- assets/power-v20/color-bomb.webp
System Python 3 + Pillow encode the transparent lossless WebP.
"""
import bpy
import sys
import subprocess
from pathlib import Path
from tempfile import TemporaryDirectory
from mathutils import Vector

output = Path(sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else
              "assets/power-v20/color-bomb.webp").resolve()
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
s = bpy.context.scene
s.render.engine = "CYCLES"
s.cycles.samples = 96
s.cycles.use_denoising = False
s.cycles.transmission_bounces = 9
s.render.resolution_x = s.render.resolution_y = 512
s.render.resolution_percentage = 100
s.render.image_settings.file_format = "PNG"
s.render.image_settings.color_mode = "RGBA"
s.render.film_transparent = True
s.view_settings.view_transform = "AgX"
s.view_settings.look = "AgX - Medium High Contrast"
s.world.use_nodes = True
s.world.node_tree.nodes["Background"].inputs[0].default_value = (.31, .40, .59, 1)
s.world.node_tree.nodes["Background"].inputs[1].default_value = .52

def material(name):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    return m, b

def sphere(name, scale, material, center=(0, 0, 0)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=128, ring_count=80, location=center)
    o = bpy.context.object
    o.name = name
    o.scale = scale
    o.data.materials.append(material)
    for p in o.data.polygons:
        p.use_smooth = True

shell, glass = material("Outer cast crystal shell")
glass.inputs["Base Color"].default_value = (.92, .97, 1, 1)
glass.inputs["Transmission Weight"].default_value = 1.0
glass.inputs["Roughness"].default_value = .065
glass.inputs["IOR"].default_value = 1.46

core, jeweled = material("Ribbon-cut rainbow glass core")
tree = core.node_tree
nodes = tree.nodes
def link(a, output, b, slot):
    tree.links.new(a.outputs[output], b.inputs[slot])
def sn(op, a=None, b=None):
    n = nodes.new("ShaderNodeMath")
    n.operation = op
    if isinstance(a, (int,float)): n.inputs[0].default_value = a
    if isinstance(b, (int,float)): n.inputs[1].default_value = b
    return n

uv = nodes.new("ShaderNodeTexCoord")
sep = nodes.new("ShaderNodeSeparateXYZ")
link(uv, "Generated", sep, 0)
dist = nodes.new("ShaderNodeTexNoise")
dist.inputs["Scale"].default_value = 2.45
dist.inputs["Detail"].default_value = 2.0
dist.inputs["Roughness"].default_value = .51
link(uv, "Generated", dist, "Vector")
wx, wz = sn("MULTIPLY", b=.69), sn("MULTIPLY", b=.54)
wn = sn("MULTIPLY", b=.28)
link(sep,"X",wx,0)
link(sep,"Z",wz,0)
link(dist,"Fac",wn,0)
w1, w2, offset, wrap = sn("ADD"),sn("ADD"),sn("SUBTRACT", b=.235),sn("FRACT")
link(wx,0,w1,0);link(wz,0,w1,1)
link(w1,0,w2,0);link(wn,0,w2,1)
link(w2,0,offset,0);link(offset,0,wrap,0)
r = nodes.new("ShaderNodeValToRGB")
link(wrap,0,r,"Fac")
palette = [
    (0.00, (.88,.006,.052)), (.135,(.95,.016,.045)), (.235,(.98,.16,.008)),
    (.345,(.99,.64,.011)), (.455,(.10,.65,.012)), (.55,(.008,.55,.21)),
    (.655,(.005,.46,.81)), (.76,(.022,.059,.86)), (.86,(.29,.014,.77)),
    (.945,(.77,.018,.38)), (1.,(.88,.006,.052)),
]
r.color_ramp.interpolation = "EASE"
first, last = r.color_ramp.elements[0],r.color_ramp.elements[1]
first.color = (*palette[0][1],1)
last.color = (*palette[-1][1],1)
for p, col in palette[1:-1]:
    r.color_ramp.elements.new(p).color = (*col,1)
link(r,"Color",jeweled,"Base Color")
link(r,"Color",jeweled,"Emission Color")
jeweled.inputs["Emission Strength"].default_value = .20
jeweled.inputs["Transmission Weight"].default_value = .26
jeweled.inputs["Roughness"].default_value = .22
jeweled.inputs["Metallic"].default_value = .15
jeweled.inputs["Coat Weight"].default_value = .32
jeweled.inputs["Coat Roughness"].default_value = .16
sphere("Round crystal exterior", (1,1,1),shell)
sphere("Chromatic inner crystal", (.902,.902,.902),core,(0,.015,0))

def light(name, p, size, size_y, power, color, shape="RECTANGLE"):
    bpy.ops.object.light_add(type="AREA", location=p)
    o = bpy.context.object
    o.name = name
    o.rotation_euler = (-o.location).to_track_quat("-Z","Y").to_euler()
    o.data.shape = shape
    o.data.size = size
    if shape == "RECTANGLE": o.data.size_y = size_y
    o.data.energy, o.data.color = power, color

light("Upper softbox", (-3.7,-4.5,4.0), 3.8, .83, 480, (.90,.96,1))
light("Tall silk edge reflector", (3.15,-.32,1.56), .58, 4.4, 420, (.74,.88,1))
light("Warm low reflector", (-2.15,-.15,-2.8), 3.0,.62, 155,(1,.80,.62))
light("Backlit crystal", (1.3,3.8,2.4), 3.3,3.3, 500,(.72,.86,1),"DISK")
bpy.ops.object.camera_add(location=(0,-7,0))
cam = bpy.context.object
cam.rotation_euler = Vector((0,1,0)).to_track_quat("-Z","Y").to_euler()
cam.data.type, cam.data.ortho_scale = "ORTHO", 2.26
s.camera = cam

output.parent.mkdir(parents=True, exist_ok=True)
with TemporaryDirectory(prefix="saina-rainbow-") as work:
    img = str(Path(work) / "rainbow.png")
    s.render.filepath = img
    bpy.ops.render.render(write_still=True)
    subprocess.run(["python3", "-c",
        "from PIL import Image, ImageFilter; import sys; im=Image.open(sys.argv[1]).convert('RGBa').filter(ImageFilter.GaussianBlur(1.05)).convert('RGBA'); im.resize((256,256), Image.Resampling.LANCZOS).save(sys.argv[2], 'WEBP', lossless=True, method=6)",
        img, str(output)], check=True)
