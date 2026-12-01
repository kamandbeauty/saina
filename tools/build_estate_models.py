import bpy, math, pathlib
from mathutils import Vector
out=pathlib.Path(__file__).resolve().parents[1]/'assets'/'models'
out.mkdir(parents=True,exist_ok=True)
def reset():
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)
def mat(name,c,rough=.65,metal=0):
    m=bpy.data.materials.new(name);m.diffuse_color=(*c,1);m.use_nodes=True
    p=m.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=(*c,1);p.inputs['Roughness'].default_value=rough;p.inputs['Metallic'].default_value=metal
    return m
stone=mat('Sandstone',(.68,.48,.30));gold=mat('Brass',(.72,.43,.13),.3,.65);blue=mat('Turquoise glaze',(.025,.35,.42),.22);wood=mat('Walnut',(.23,.095,.035));water=mat('Water',(.04,.40,.48),.12)
def box(n,loc,size,m,bevel=.025):
    bpy.ops.mesh.primitive_cube_add(size=1,location=loc);o=bpy.context.object;o.name=n;o.dimensions=size;bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);o.data.materials.append(m)
    if bevel:
        b=o.modifiers.new('Rounded edges','BEVEL');b.width=bevel;b.segments=3;o.modifiers.new('Normals','WEIGHTED_NORMAL')
    return o
def cyl(n,loc,r,h,m,r2=None):
    bpy.ops.mesh.primitive_cone_add(vertices=64,radius1=r,radius2=r if r2 is None else r2,depth=h,location=loc);o=bpy.context.object;o.name=n;o.data.materials.append(m)
    for p in o.data.polygons:p.use_smooth=True
    return o
def export(n):
    bpy.ops.export_scene.gltf(filepath=str(out/(n+'.glb')),export_format='GLB',export_apply=True)
def pillar(x,y):
    for z,w,h in [(.09,.55,.18),(.24,.43,.12),(2.65,.43,.12),(2.8,.58,.18)]:
        box('Carved molding',(x,y,z),(w,w,h),stone)
    cyl('Column shaft',(x,y,1.45),.17,2.4,stone,.14)
    for k in range(12):
        a=k*math.tau/12
        cyl('Fluting',(x+.16*math.cos(a),y+.16*math.sin(a),1.45),.018,2.3,gold)
reset()
box('Courtyard foundation',(0,0,-.12),(6,5.5,.24),stone)
for x in range(12):
    for y in range(11):
        box('Paving',(-2.75+x*.5,-2.5+y*.5,.015),(.485,.485,.035),stone,.008)
export('courtyard_architecture')
reset()
box('Hall foundation',(0,0,-.12),(6,5.5,.24),stone)
for x in range(12):
    for y in range(11):
        box('Marble paving',(-2.75+x*.5,-2.5+y*.5,.015),(.485,.485,.035),stone,.008)
for x in [-2.7,0,2.7]:pillar(x,2.5)
for y in [-2.4,0]:pillar(-2.7,y)
for loc,size in [((0,2.68,1.45),(6,.24,2.9)),((-2.88,0,1.45),(.24,5.5,2.9))]:
    box('Cutaway rear wall',loc,size,stone)
for z in [.2,.45,2.65,2.85]:
    box('Glazed frieze',(0,2.51,z),(6,.1,.12),blue)
    box('Glazed frieze',(-2.71,0,z),(.1,5.5,.12),blue)
export('hall_architecture')
reset()
cyl('Basin base',(0,0,.12),1.05,.24,stone)
cyl('Water surface',(0,0,.25),.91,.04,water)
bpy.ops.mesh.primitive_torus_add(major_radius=.99,minor_radius=.09,major_segments=96,minor_segments=16,location=(0,0,.31))
bpy.context.object.data.materials.append(blue)
cyl('Fountain pedestal',(0,0,.57),.22,.65,stone,.12)
cyl('Upper bowl',(0,0,.92),.38,.13,blue,.48)
cyl('Finial',(0,0,1.08),.09,.22,gold,.045)
export('courtyard_fountain')
reset()
for x in [-.8,.8]:
    for y in [-.23,.23]:box('Bench leg',(x,y,.23),(.16,.16,.46),stone)
box('Bench seat',(0,0,.51),(2,.72,.15),stone)
export('courtyard_bench')
