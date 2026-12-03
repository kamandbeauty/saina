"""Render Saina's glass kite and color crystal using Blender and ImageMagick.

Run from the repository root:
  blender --background --python tools/power_v18_crystal.py
An optional argument after -- overrides the WebP destination directory.
Only the final 192×192, lossless-alpha sprites are saved in the checkout.
"""

import math
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

import bpy
from mathutils import Vector


ROOT = Path(__file__).resolve().parents[1]
OUT = Path(sys.argv[sys.argv.index("--") + 1]) if "--" in sys.argv and len(sys.argv) > sys.argv.index("--") + 1 else ROOT / "assets/power-v18"
MAGICK = shutil.which("magick") or shutil.which("convert")


def rgb(hex_code):
    """Color from sRGB hex; Blender's shader inputs are scene-linear."""
    values = (int(hex_code[i : i + 2], 16) / 255.0 for i in (0, 2, 4))
    return tuple(c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4 for c in values)


def material(name, tint, *, transmission=0, rough=.15, metal=0, coat=.32, glow=0, ior=1.48):
    result = bpy.data.materials.new(name)
    result.diffuse_color = (*rgb(tint), 1.0)
    result.use_nodes = True
    shader = result.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*rgb(tint), 1)
    shader.inputs["Metallic"].default_value = metal
    shader.inputs["Roughness"].default_value = rough
    shader.inputs["IOR"].default_value = ior
    shader.inputs["Transmission Weight"].default_value = transmission
    shader.inputs["Coat Weight"].default_value = coat
    shader.inputs["Coat Roughness"].default_value = .11
    shader.inputs["Emission Color"].default_value = (*rgb(tint), 1)
    shader.inputs["Emission Strength"].default_value = glow
    return result


def mesh(name, verts, faces, mat, bevel=0):
    data = bpy.data.meshes.new(f"{name} Mesh")
    data.from_pydata(verts, [], faces)
    data.update()
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
    if bevel:
        edge = obj.modifiers.new("Polished bevel", "BEVEL")
        edge.width = bevel
        edge.segments = 3
        edge.limit_method = "ANGLE"
    return obj


def signed_area(points):
    return sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(points, points[1:] + points[:1]))


def slab(name, face, back_z, mat, bevel=.025, peak=None):
    """Watertight cut glass slab, with an optionally faceted convex crown."""
    points = list(face)
    if signed_area(points) < 0:
        points.reverse()
    n = len(points)
    verts = [(x, y, back_z) for x, y, _ in points] + points
    faces = [tuple(reversed(range(n)))]
    for i in range(n):
        j = (i + 1) % n
        faces.append((i, j, n + j, n + i))
    if peak:
        verts.append(peak)
        faces.extend((n + i, n + (i + 1) % n, 2 * n) for i in range(n))
    else:
        faces.append(tuple(range(n, 2 * n)))
    return mesh(name, verts, faces, mat, bevel)


def curve(name, points, radius, mat, resolution=5):
    path = bpy.data.curves.new(name, 'CURVE')
    path.dimensions = '3D'
    path.resolution_u = 18
    path.bevel_resolution = resolution
    path.bevel_depth = radius
    path.use_fill_caps = True
    segment = path.splines.new('BEZIER')
    segment.bezier_points.add(len(points) - 1)
    for position, point in zip(points, segment.bezier_points):
        point.co = position
        point.handle_left_type = 'AUTO'
        point.handle_right_type = 'AUTO'
    obj = bpy.data.objects.new(name, path)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
    return obj


def orb(name, location, scales, mat):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=12, radius=1, location=location)
    obj = bpy.context.object
    obj.name = name
    obj.scale = scales
    obj.data.materials.append(mat)
    for face in obj.data.polygons:
        face.use_smooth = True
    return obj


def inset(points, fraction):
    center = tuple(sum(p[axis] for p in points) / len(points) for axis in (0, 1, 2))
    return [tuple(p[axis] * fraction + center[axis] * (1 - fraction) for axis in (0, 1, 2)) for p in points]


def room(label):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 96
    scene.cycles.use_denoising = False  # Works with distro Blender builds without OpenImageDenoise.
    scene.cycles.max_bounces = 12
    scene.cycles.transmission_bounces = 10
    scene.render.threads_mode = "FIXED"
    scene.render.threads = 5
    scene.render.resolution_x = 286
    scene.render.resolution_y = 286
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.film_transparent = True
    scene.view_settings.view_transform = "Standard"

    scene.world = bpy.data.worlds.new("Navy glass studio")
    scene.world.use_nodes = True
    background = scene.world.node_tree.nodes.get("Background")
    background.inputs["Color"].default_value = (*rgb("889fbc"), 1)
    background.inputs["Strength"].default_value = .39

    def softbox(name, xyz, energy, color, width, height):
        data = bpy.data.lights.new(name, "AREA")
        data.energy = energy
        data.shape = "RECTANGLE"
        data.size = width
        data.size_y = height
        data.color = rgb(color)
        obj = bpy.data.objects.new(name, data)
        bpy.context.collection.objects.link(obj)
        obj.location = xyz
        obj.rotation_euler = (Vector((0, 0, .08)) - obj.location).to_track_quat("-Z", "Y").to_euler()

    softbox("Large key", (-3.7, 4.2, 5.2), 500, "fff4e8", 3.2, 2.9)
    softbox("Slim right reflection", (3.4, .8, 4.0), 395, "d2e6ff", 1.05, 3.6)
    softbox("Long upper rim", (.0, 4.8, -1.6), 460, "e3fdff", 3.5, 1.4)
    softbox("Warm low bounce", (1.1, -3.1, 3.8), 175, "ffe0b7", 2.7, 1.4)
    softbox("Muted cool backing", (-1.6, -1.3, -3.1), 140, "9fd7ff", 3.8, 3.6)

    bpy.ops.object.camera_add(location=(.34, -.02, 10.1))
    camera = bpy.context.object
    camera.name = f"Studio camera, {label}"
    camera.rotation_euler = (Vector((0, -.09, 0)) - camera.location).to_track_quat("-Z", "Y").to_euler()
    camera.data.type = 'ORTHO'
    camera.data.ortho_scale = 4.45
    scene.camera = camera
    return scene


def kite():
    scene = room("glass kite")
    dark = material("Bottle green polished glass", "077c89", transmission=.70, rough=.12, glow=.05)
    edge = material("Cerulean gasket", "084f69", transmission=.18, rough=.14, metal=.16, glow=.10)
    rib = material("Light cyan glass frame", "75e0df", transmission=.55, rough=.105, metal=.12, glow=.07)
    gold = material("Champagne accent", "d7a866", metal=.67, rough=.25, glow=.055)
    colors = ("2086a8", "6becea", "0bbdc6", "105f9f")
    panes = [material(f"Crown pane {i + 1}", color, transmission=.58, rough=.114 + i * .012, glow=.15, ior=1.51) for i, color in enumerate(colors)]

    top, right, bottom, left = ((-.16, 1.50, .09), (1.48, .57, .10), (.10, -1.02, .10), (-1.48, .43, .04))
    tips = [top, right, bottom, left]
    center = (-.03, .32, .43)
    slab("Sealed thick diamond outline", tips, -.29, edge, .095, (-.01, .30, .30))
    slab("Main hand-cut jewel", [tuple(p[:2]) + (p[2] + .02,) for p in tips], -.185, dark, .08, center)
    for i in range(4):
        pane = inset([center, tips[i], tips[(i + 1) % 4]], .968)
        pane = [(x, y, z + .026) for x, y, z in pane]
        slab(f"Translucent kite pane {i + 1}", pane, -.10, panes[i], .028)
    for i in range(4):
        a, b = tips[i], tips[(i + 1) % 4]
        middle = ((a[0] + b[0]) * .5, (a[1] + b[1]) * .5, .15)
        curve(f"Polished pane edge {i + 1}", [(a[0] * .985, a[1] * .985, .105), middle, (b[0] * .985, b[1] * .985, .105)], .027, rib)
    for i, (x, y, z) in enumerate(tips):
        curve(f"Inlaid glass spar {i + 1}", [(x * .985, y * .985, max(z, .10)), ((x + center[0])*.5, (y + center[1])*.5, .318), center], .035, rib)
    orb("Pressed champagne center pin", (-.03, .32, .485), (.104, .10, .061), gold)

    tail = [
        (.10, -1.02, .11), (.30, -1.32, .02), (.73, -1.49, .025), (1.20, -1.54, .12),
        (1.46, -1.76, .12), (1.28, -1.99, .14), (.99, -2.03, .16),
    ]
    curve("Raised curled turquoise ribbon cord", tail, .045, edge)
    # Thick glass bows, not flat ink: their convex faces catch two highlights.
    bow_materials = [
        material("Soft cyan glass ribbon bow", "52dad5", transmission=.49, rough=.13, glow=.17),
        material("Deep sea glass ribbon bow", "118da6", transmission=.41, rough=.15, glow=.19),
    ]
    for bow_index, (cx, cy, tilt, size) in enumerate(((.50, -1.43, -.17, 1.0), (1.40, -1.74, .91, .85))):
        def place(x, y, z):
            return cx + size * (x * math.cos(tilt) - y * math.sin(tilt)), cy + size * (x * math.sin(tilt) + y * math.cos(tilt)), z
        for sign in (-1, 1):
            wing = [place(sign*x, y, z) for x,y,z in [(0,0,.165), (.19,.16,.17), (.30,.126,.11), (.30,-.13,.12), (.19,-.158,.17)]]
            slab(f"Glass ribbon {bow_index + 1}:{sign:+d}", wing, -.015, bow_materials[bow_index], .033, place(sign * .175, .006, .245))
        orb(f"Ribbon knot {bow_index + 1}", (cx, cy, .228), (.087*size, .076*size, .05), gold)
    return scene


def polar(angle, radius, z):
    return radius * math.cos(angle), radius * math.sin(angle), z


def color_crystal():
    scene = room("rainbow color crystal")
    frame = material("Deep violet obsidian glass frame", "444783", transmission=.48, rough=.105, metal=.09, glow=.13, ior=1.53)
    iris = material("Clear lilac iridescent edging", "b6a8fe", transmission=.55, rough=.12, metal=.10, glow=.10, ior=1.55)
    clasp = material("Pearl-violet beveled glass core", "bbd9fa", transmission=.56, rough=.14, metal=.07, glow=.15, ior=1.51)
    outer, inner = 1.78, 1.17
    start = math.pi / 2 + math.pi / 16
    rays = [start + i * math.tau / 6 for i in range(6)]
    outline = [polar(angle + delta, radius, .19) for angle in rays for delta, radius in [(-math.pi/6, inner), (0, outer)]]
    slab("Heavy transparent faceted star-cut body", outline, -.40, frame, .077, (0, 0, .395))
    pigments = (
        ("cerise", "fa517b", "b3126e"),
        ("sunstone", "ffc74a", "e37428"),
        ("peridot", "a4f455", "65a92b"),
        ("aqua", "39eadc", "168d9d"),
        ("cornflower", "688dff", "4139d2"),
        ("amethyst", "cc73f5", "8430b6"),
    )
    for i, (angle, color_info) in enumerate(zip(rays, pigments)):
        title, pigment, underside = color_info
        vivid = material(f"{title} prismatic glass", pigment, transmission=.45, rough=.11, coat=.47, glow=.16, ior=1.57)
        shade = material(f"{title} dark inset dielectric", underside, transmission=.17, rough=.23, glow=.11)
        # Each petal is a thick separate beveled crystal with a convex cut table.
        boundary = [
            polar(angle - math.pi / 6, .59, .50),
            polar(angle - math.pi / 6, 1.14, .26),
            polar(angle, 1.72, .29),
            polar(angle + math.pi / 6, 1.14, .26),
            polar(angle + math.pi / 6, .59, .50),
        ]
        inset_pet = inset(boundary, .935)
        slab(f"{title} glass back plane", [(x, y, z * .50) for x, y, z in inset_pet], -.26, shade, .047, polar(angle, .96, .275))
        slab(f"{title} convex crystal facet", inset_pet, .065, vivid, .038, polar(angle, 1.00, .526))
        # One visible bezel per petal is real geometry, not painted streaks.
        edge = polar(angle, 1.696, .29)
        flank = polar(angle - math.pi / 6, 1.111, .269)
        high = ((edge[0] + flank[0])*.5, (edge[1] + flank[1])*.5, .312)
        curve(f"{title} chamfered prism edge", [flank, high, edge], .018, iris)

    core = [polar(angle + math.pi / 6, .655, .48) for angle in rays]
    slab("High crown opal, hexagonal table", core, .23, clasp, .063, (0, 0, .64))
    brilliant = material("Icy clear small center bevel", "e6f4ff", transmission=.57, rough=.13, glow=.12, ior=1.54)
    glass_table = [polar(angle, .335, .651) for angle in rays]
    slab("Six-sided faceted center", glass_table, .42, brilliant, .033, (0, 0, .743))
    return scene


def output(name, create_scene, work):
    scene = create_scene()
    raw = Path(work) / f"{name}.png"
    scene.render.filepath = str(raw)
    bpy.ops.render.render(write_still=True)
    destination = OUT / f"{name}.webp"
    subprocess.run(
        [
            MAGICK, str(raw), "-alpha", "on", "-trim", "+repage", "-filter", "Lanczos",
            "-resize", "176x176", "-gravity", "center", "-background", "none", "-extent", "192x192",
            "-define", "webp:lossless=true", "-define", "webp:exact=true", "-define", "webp:method=6", str(destination),
        ],
        check=True,
    )
    print(f"POWER-V18: {destination} ({destination.stat().st_size} bytes)")


if __name__ == "__main__":
    if not MAGICK:
        raise RuntimeError("ImageMagick is required to encode the Blender renders as WebP.")
    OUT.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="saina-true-glass-") as work:
        output("kite", kite, work)
        output("color-bomb", color_crystal, work)
