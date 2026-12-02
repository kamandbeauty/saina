"""Render transparent game sprites from the estate Blender exports."""
import argparse
import math
from pathlib import Path
import sys

import bpy
from mathutils import Vector

CORE = """
courtyard_planter courtyard_fountain courtyard_lantern hall_carpet hall_bench
hall_floor_lamp library_bookcase library_desk library_chair courtyard_bench
courtyard_birdbath hall_tea_table hall_vase library_round_rug library_side_table_lamp
kitchen_spice_rack kitchen_pottery kitchen_kneading_table kitchen_copper_lamp kitchen_bread_basket
""".split()

parser = argparse.ArgumentParser()
parser.add_argument("models", type=Path)
parser.add_argument("output", type=Path)
parser.add_argument("--count", type=int, default=115)
parser.add_argument("--start", type=int, default=0)
args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
args.models = args.models.resolve()
args.output = args.output.resolve()
args.output.mkdir(parents=True, exist_ok=True)

view = Vector((1, -1, math.sqrt(2 / 3))).normalized()
rotation = view.to_track_quat("Z", "Y")
inverse = rotation.inverted()

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.engine = "BLENDER_EEVEE"
scene.eevee.taa_render_samples = 12
scene.render.resolution_x = 192
scene.render.resolution_y = 192
scene.render.resolution_percentage = 100
scene.render.film_transparent = True
scene.render.image_settings.file_format = "WEBP"
scene.render.image_settings.color_mode = "RGBA"
scene.render.image_settings.quality = 94
scene.view_settings.view_transform = "AgX"
scene.view_settings.look = "AgX - Medium High Contrast"
world = bpy.data.worlds.new("Ambient")
world.use_nodes = True
world.node_tree.nodes["Background"].inputs[0].default_value = (.58, .69, 1, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = .35
scene.world = world

bpy.ops.object.camera_add()
camera = bpy.context.object
camera.data.type = "ORTHO"
camera.rotation_euler = rotation.to_euler()
scene.camera = camera

def light(name, direction, color, energy):
    data = bpy.data.lights.new(name, "SUN")
    data.color = color
    data.energy = energy
    data.angle = math.radians(22)
    obj = bpy.data.objects.new(name, data)
    scene.collection.objects.link(obj)
    obj.rotation_euler = Vector(direction).to_track_quat("Z", "Y").to_euler()

light("Warm key", (-3, -4, 7), (1, .84, .64), 2.8)
light("Cool fill", (5, -2, 4), (.70, .83, 1), 1.15)
light("Rim", (2, 5, 6), (1, .91, .76), 1.55)
rig = set(scene.objects)

for index in range(args.start, min(115, args.start + args.count)):
    name = CORE[index] if index < len(CORE) else f"prop_{index:03d}"
    bpy.ops.import_scene.gltf(filepath=str(args.models / (name + ".glb")))
    imported = set(scene.objects) - rig
    points = [inverse @ (obj.matrix_world @ Vector(corner))
              for obj in imported if obj.type == "MESH" for corner in obj.bound_box]
    left = min(point.x for point in points)
    right = max(point.x for point in points)
    bottom = min(point.y for point in points)
    top = max(point.y for point in points)
    frame = max(right - left, top - bottom) / .91
    camera.data.ortho_scale = frame
    camera.location = rotation @ Vector(((left + right) / 2, bottom + frame * .48, 15))
    scene.render.filepath = str(args.output / f"prop-{index:03d}.webp")
    bpy.ops.render.render(write_still=True)
    for obj in imported:
        bpy.data.objects.remove(obj, do_unlink=True)
    bpy.data.orphans_purge(do_recursive=True)
