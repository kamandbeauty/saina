"""Reproduce the decorative black glass rocket. blender -b -t 4 -P tools/power_v18_rocket.py"""
from pathlib import Path
import math
import os
import subprocess
import tempfile
import bpy
from mathutils import Vector

BASE = Path(__file__).resolve().parents[1]
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
def mat(name, rgb, rough, metallic=0, trans=0, coat=0):
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    p=m.node_tree.nodes.get('Principled BSDF')
    for key,val in {'Base Color':(*rgb,1),'Metallic':metallic,'Roughness':rough,'Transmission Weight':trans,'IOR':1.49,'Coat Weight':coat,'Coat Roughness':.14}.items():
        p.inputs[key].default_value=val
    return m

glass=mat("Smoked black lead crystal",(.020,.021,.027),.15,.22,.38,.72)
fins=mat("Dark bevel smoked crystal",(.008,.009,.012),.32,.37,.14,.12)
core=mat("Obsidian core",(.010,.010,.015),.27,.20,0,.34)
gold=mat("Muted brushed jewel brass",(.36,.195,.065),.29,.70,0,.27)
gold_dark=mat("Bronzed glass mount",(.21,.105,.037),.28,.65)
def lathe(name, profile, material, y=0, z=0):
    sides=64
    v=[(x,y+r*math.cos(2*math.pi*j/sides),z+r*math.sin(2*math.pi*j/sides)) for x,r in profile for j in range(sides)]
    faces=[(i*sides+j,i*sides+(j+1)%sides,(i+1)*sides+(j+1)%sides,(i+1)*sides+j) for i in range(len(profile)-1) for j in range(sides)]
    faces += [tuple(reversed(range(sides))),tuple((len(profile)-1)*sides+j for j in range(sides))]
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(v,[],faces)
    mesh.update()
    obj=bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(obj)
    mesh.materials.append(material)
    for p in mesh.polygons: p.use_smooth=True
    mod=obj.modifiers.new("Round crystal tooling","SUBSURF")
    mod.levels=2
    return obj

shape=[(-1.25,.04),(-1.246,.21),(-1.18,.36),(-.98,.49),(-.70,.57),(-.39,.60),(-.05,.59),(.29,.54),(.59,.43),(.86,.30),(1.07,.188),(1.249,.106),(1.336,.059),(1.355,.019),(1.356,.004)]
lathe("Pressure formed decorative crystal capsule",shape,glass)
lathe("Dark jewel center",[(x*.94,r*.88) for x,r in shape],core)
lathe("Tiny rounded toy stopper",[(-1.50,.085),(-1.498,.133),(-1.47,.175),(-1.38,.208),(-1.27,.202),(-1.20,.185),(-1.195,.089)],gold_dark)
lathe("Thin brass tail band",[(-1.262,.19),(-1.263,.29),(-1.256,.336),(-1.232,.373),(-1.206,.381),(-1.171,.37),(-1.164,.34),(-1.168,.28),(-1.18,.19)],gold)
lathe("Thin embedded brass collar",[(-.995,.415),(-.995,.468),(-.986,.505),(-.963,.516),(-.943,.519),(-.920,.505),(-.916,.47),(-.923,.42)],gold)
def fin(sign):
    pts=[(-1.12,.29),(-1.275,.80),(-1.28,.83),(-1.036,.805),(-.87,.70),(-.50,.43),(-.49,.38)]
    coords=[(x,sign*y,z) for z in (-.17,-.035) for x,y in pts]
    n=len(pts)
    cap=[tuple(reversed(range(n))),tuple(range(n,n*2))]
    faces=cap+[(j,(j+1)%n,(j+1)%n+n,j+n) for j in range(n)]
    if sign < 0: faces=[tuple(reversed(f)) for f in faces]
    mm=bpy.data.meshes.new("fin")
    mm.from_pydata(coords,[],faces)
    ob=bpy.data.objects.new("Sculpted smoky fin",mm)
    bpy.context.collection.objects.link(ob)
    mm.materials.append(fins)
    bevel=ob.modifiers.new("Wide smoked bevel","BEVEL")
    bevel.width=.071; bevel.segments=5
    ob.modifiers.new("Weighted rounded highlight","WEIGHTED_NORMAL")
fin(1); fin(-1)

def area(name, location, energy, size, size_y, rgb, at=(0,0,0)):
    bpy.ops.object.light_add(type='AREA', location=location)
    o=bpy.context.object; o.name=name
    o.rotation_euler=(Vector(at)-o.location).to_track_quat('-Z','Y').to_euler()
    o.data.shape='RECTANGLE'; o.data.size=size; o.data.size_y=size_y
    o.data.color=rgb; o.data.energy=energy
area("Long top reflection",(-.10,2.50,3.8),440,4.0,.38,(.91,.96,1))
area("Narrow bottom reflection",(.22,-2.62,2.6),300,3.8,.24,(1,.86,.72))
area("Pale contour",(.3,2.10,-1.3),240,3.4,.75,(.80,.88,1))
area("Soft frontal shape",(-1.8,.6,4.8),37,2.0,1.6,(.79,.85,1))
area("Nose softbox",(3.15,-.12,2.6),83,1.2,1.8,(1,.93,.84))
bpy.ops.object.camera_add(location=(-.072,-.025,7.8))
cam=bpy.context.object
cam.data.type="ORTHO"; cam.data.ortho_scale=3.12
scene=bpy.context.scene
scene.camera=cam
scene.render.engine='CYCLES'; scene.cycles.samples=56; scene.cycles.use_denoising=False
scene.world.color=(.056,.056,.056)
scene.render.resolution_x=384; scene.render.resolution_y=384; scene.render.resolution_percentage=100
scene.render.film_transparent=True
scene.view_settings.view_transform="AgX"
scene.render.image_settings.file_format='PNG'; scene.render.image_settings.color_mode='RGBA'
with tempfile.TemporaryDirectory(prefix='saina-glass-rocket-') as td:
    scene.render.filepath=os.path.join(td,'render.png')
    bpy.ops.render.render(write_still=True)
    subprocess.run(['python3','-c','from PIL import Image; import sys; im=Image.open(sys.argv[1]).convert("RGBA"); im.resize((192,192),Image.Resampling.LANCZOS).save(sys.argv[2],lossless=True,method=6)',scene.render.filepath,str(BASE/'assets/power-v18/rocket.webp')],check=True)
