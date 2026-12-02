"""Assemble editable Saina estate and prop library in Blender 4.x.

Run from anywhere:
    blender --background --python tools/blender_estate_master.py -- output.blend
The individual GLBs stay compatible with Godot; this scene lays them out for
review and further modelling, with a camera and lights on the main hall.
"""
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector


ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets" / "3d"
OUT = Path(sys.argv[sys.argv.index("--") + 1]).resolve() if "--" in sys.argv else ROOT / "saina-estate-master.blend"
CELLS = [(2,4),(2,2),(1,1),(3,1),(0,1),(4,3),(3,2),(1,2),(0,0),(4,4),(1,0),(3,0),(4,0),
         (0,3),(4,1),(0,2),(0,4),(1,3),(2,0),(3,4),(2,5),(4,5),(2,3)]


def import_group(filename, name):
    scene = bpy.context.scene
    group = bpy.data.collections.new(name)
    scene.collection.children.link(group)
    previous = set(scene.objects)
    bpy.ops.import_scene.gltf(filepath=str(ASSETS / filename))
    new = set(scene.objects) - previous
    for obj in new:
        for parent in list(obj.users_collection):
            parent.objects.unlink(obj)
        group.objects.link(obj)
    return group, sorted((obj for obj in new if obj.parent not in new), key=lambda obj: obj.name)


def spot(name, position, target, energy, color, size):
    data = bpy.data.lights.new(name, "AREA")
    data.energy, data.color, data.shape, data.size = energy, color, "DISK", size
    obj = bpy.data.objects.new(name, data)
    bpy.context.scene.collection.objects.link(obj)
    obj.location = position
    obj.rotation_euler = (Vector(target)-obj.location).to_track_quat("-Z","Y").to_euler()


bpy.ops.wm.read_factory_settings(use_empty=True)
ground, _ = import_group("estate-ground.glb", "01 • Gardens and paths")
rooms, room_roots = import_group("estate-districts.glb", "02 • Editable districts")
catalog, furniture = import_group("estate-props.glb", "03 • 115 furnishings")
if len(room_roots) != 23 or len(furniture) != 115:
    raise RuntimeError(f"Unexpected district/prop counts: {len(room_roots)} / {len(furniture)}")
for obj in room_roots:
    idx = int(obj.name.split("_")[1])
    col, row = CELLS[idx]
    obj.location.x += (col-2)*4.6
    obj.location.y -= (row-2.5)*4.6
for i, obj in enumerate(furniture):
    obj.location.x += 19 + (i%12)*2.7
    obj.location.y += (i//12)*2.7-13.5
catalog.hide_render = True

scene = bpy.context.scene
studio = bpy.data.collections.new("04 • Hall lighting")
scene.collection.children.link(studio)
data = bpy.data.cameras.new("Reception • Isometric")
data.type, data.ortho_scale = "ORTHO", 6.8
camera = bpy.data.objects.new(data.name, data)
studio.objects.link(camera)
# Same yaw and elevation as the gameplay camera in Blender coordinates.
target = Vector((0, 2.3, .84))
pitch, yaw = .78, .52
camera.location = target + 10*Vector((math.cos(pitch)*math.sin(yaw),-math.cos(pitch)*math.cos(yaw),math.sin(pitch)))
camera.rotation_euler = (target-camera.location).to_track_quat("-Z","Y").to_euler()
scene.camera = camera
spot("Warm key", (2,-2,5), target, 460, (1,.79,.57), 3)
spot("Soft skylight", (-3,1,5), target, 290, (.60,.78,1), 5)
world = bpy.data.worlds.new("Soft daylight")
world.use_nodes = True
world.node_tree.nodes["Background"].inputs["Color"].default_value = (.29,.34,.42,1)
world.node_tree.nodes["Background"].inputs["Strength"].default_value = .45
scene.world = world
scene.render.engine = "CYCLES"
scene.cycles.samples = 24
scene.cycles.use_denoising = False
scene.render.resolution_x, scene.render.resolution_y = 1280, 960
scene.render.resolution_percentage = 100
scene.view_settings.view_transform = "AgX"
bpy.ops.object.select_all(action="DESELECT")
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type == "VIEW_3D":
            area.spaces.active.region_3d.view_distance = 32
            area.spaces.active.region_3d.view_rotation = camera.rotation_euler.to_quaternion()
OUT.parent.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.save_as_mainfile(filepath=str(OUT), compress=True)
print(f"Saved editable estate and prop catalog: {len(room_roots)} districts, {len(furniture)} props → {OUT}")
