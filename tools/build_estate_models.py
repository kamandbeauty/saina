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

reset()
# Independent carved walnut tea table.
box('Inlaid tabletop',(0,0,.76),(1.2,.8,.09),wood)
for x in [-.48,.48]:
    for y in [-.28,.28]:
        cyl('Turned leg',(x,y,.37),.055,.7,wood,.075)
for i in range(-4,5):
    for j in range(-2,3):
        o=box('Khatam brass diamond',(i*.11,j*.11,.809),(.065,.065,.008),gold,.001)
        o.rotation_euler.z=math.pi/4
# Small accessories are part of the purchased tea-table set.
cyl('Brass serving tray',(0,0,.825),.22,.025,gold)
for x in [-.09,.09]:
    cyl('Tea saucer',(x,0,.85),.065,.018,cream)
    cyl('Tea glass',(x,0,.91),.035,.10,glass,.045)
for x in [-.10,0,.10]:
    sphere('Sweet',(x,.22,.85),(.045,.035,.025),cream)
export('hall_tea_table')
reset()
# Ceramic vase: continuous lathed profile with glazed decorative bands.
profile=[(.12,0),(.23,.04),(.33,.22),(.36,.43),(.29,.64),(.14,.81),(.13,.96),(.18,1.0),(.15,1.02),(.10,.96),(.10,.82),(.25,.62),(.31,.43),(.28,.22),(.10,.05)]
verts=[];faces=[];segments=96
for radius,z in profile:
    for k in range(segments):
        a=k*math.tau/segments
        verts.append((radius*math.cos(a),radius*math.sin(a),z))
for j in range(len(profile)-1):
    for k in range(segments):
        faces.append((j*segments+k,j*segments+(k+1)%segments,(j+1)*segments+(k+1)%segments,(j+1)*segments+k))
mesh=bpy.data.meshes.new('Lathed ceramic');mesh.from_pydata(verts,[],faces);mesh.update()
obj=bpy.data.objects.new('Persian vase',mesh);bpy.context.collection.objects.link(obj);mesh.materials.append(blue);mesh.materials.append(gold)
for p in mesh.polygons:
    p.use_smooth=True
    if p.index//segments in [1,4,7]:p.material_index=1
export('hall_vase')

# Remaining six independent purchasable props for the first two districts.
def sphere(n,loc,scale,m):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=24,ring_count=12,location=loc)
    o=bpy.context.object;o.name=n;o.scale=scale;o.data.materials.append(m)
    for p in o.data.polygons:p.use_smooth=True
    return o
def rod(n,a,b,r,m):
    a,b=Vector(a),Vector(b)
    o=cyl(n,(a+b)/2,r,(b-a).length,m)
    o.rotation_euler=(b-a).to_track_quat('Z','Y').to_euler()
    return o
leaf=mat('Olive foliage',(.16,.29,.075));petal=mat('Bougainvillea',(.76,.075,.29));soil=mat('Soil',(.13,.07,.035));glass=mat('Amber glass',(.95,.65,.22),.23);red=mat('Crimson wool',(.36,.035,.055));cream=mat('Ivory wool',(.85,.69,.43));navy=mat('Indigo wool',(.025,.12,.19))
reset()
cyl('Terracotta planter',(0,0,.24),.26,.48,stone,.39)
cyl('Soil',(0,0,.48),.35,.025,soil)
for k in range(24):
    a=k*2.399963;rad=.24+.035*(k%5);z=.72+.08*(k%7)
    tip=(rad*math.cos(a),rad*math.sin(a),z)
    rod('Branch',(0,0,.45),tip,.012,wood)
    sphere('Leaf',tip,(.11,.055,.025),leaf)
    for j in range(3):
        t=a+j*math.tau/3
        sphere('Flower bract',(tip[0]+.045*math.cos(t),tip[1]+.045*math.sin(t),z+.035),(.06,.035,.018),petal)
export('courtyard_planter')
reset()
cyl('Lantern foot',(0,0,.055),.22,.11,gold)
cyl('Post',(0,0,.48),.035,.85,gold)
cyl('Lantern base',(0,0,.95),.18,.09,gold)
cyl('Amber chamber',(0,0,1.13),.145,.32,glass)
for k in range(6):
    a=k*math.tau/6;x=.16*math.cos(a);y=.16*math.sin(a)
    rod('Metal frame',(x,y,.98),(x,y,1.30),.014,gold)
cyl('Lantern roof',(0,0,1.37),.22,.16,gold,.045)
sphere('Finial',(0,0,1.48),(.045,.045,.06),gold)
export('courtyard_lantern')
reset()
cyl('Foot',(0,0,.08),.29,.16,stone)
cyl('Carved pedestal',(0,0,.43),.12,.62,stone,.09)
cyl('Bowl',(0,0,.79),.23,.16,stone,.48)
cyl('Water',(0,0,.88),.40,.025,water)
bpy.ops.mesh.primitive_torus_add(major_radius=.44,minor_radius=.035,location=(0,0,.89))
bpy.context.object.data.materials.append(stone)
export('courtyard_birdbath')
reset()
box('Woven carpet',(0,0,.018),(2.3,1.55,.036),red,.012)
for x in [-1.04,1.04]:box('Border',(x,0,.039),(.12,1.48,.006),navy,.001)
for y in [-.67,.67]:box('Border',(0,y,.039),(2.1,.12,.006),navy,.001)
for k in range(16):
    a=k*math.tau/16
    o=box('Medallion petal',(.35*math.cos(a),.35*math.sin(a),.042),(.35,.10,.005),cream,.001);o.rotation_euler.z=a
for k in range(32):
    x=-1.05+k*.067
    for y in [-.80,.80]:box('Fringe',(x,y,.014),(.018,.12,.018),cream,.003)
export('hall_carpet')
reset()
for x in [-.85,.85]:
    for y in [-.26,.26]:cyl('Turned leg',(x,y,.23),.065,.46,wood,.09)
box('Carved seat',(0,0,.49),(2,.72,.15),wood)
box('Velvet cushion',(0,0,.60),(1.85,.65,.13),red,.055)
box('Back rail',(0,.30,.99),(2,.12,.14),wood)
for k in range(9):
    x=-.8+k*.2
    cyl('Back spindle',(x,.30,.80),.035,.40,wood)
    sphere('Carved rosette',(x,.225,1.0),(.07,.025,.07),gold)
for x in [-.94,.94]:
    box('Armrest',(x,0,.83),(.12,.65,.10),wood)
export('hall_bench')
reset()
cyl('Weighted brass base',(0,0,.055),.27,.11,gold)
cyl('Stem',(0,0,.76),.035,1.4,gold)
cyl('Fabric shade',(0,0,1.48),.38,.40,cream,.21)
for k in range(16):
    a=k*math.tau/16
    rod('Shade rib',(.38*math.cos(a),.38*math.sin(a),1.28),(.21*math.cos(a),.21*math.sin(a),1.68),.009,gold)
sphere('Top finial',(0,0,1.71),(.045,.045,.045),gold)
export('hall_floor_lamp')

# District 3: library, independent architecture and five purchasable assets.
reset()
box('Library foundation',(0,0,-.12),(6,5.5,.24),stone)
for x in range(12):
    for y in range(11):
        box('Walnut parquet',(-2.75+x*.5,-2.5+y*.5,.02),(.485,.485,.04),wood,.008)
for loc,size in [((0,2.68,1.45),(6,.24,2.9)),((-2.88,0,1.45),(.24,5.5,2.9))]:
    box('Library cutaway wall',loc,size,stone)
for x in [-2.7,0,2.7]:pillar(x,2.5)
for z in [.18,.85,2.65]:
    box('Walnut wall molding',(0,2.51,z),(6,.12,.12),wood)
    box('Walnut wall molding',(-2.71,0,z),(.12,5.5,.12),wood)
export('library_architecture')
reset()
for x in [-.92,.92]:box('Bookcase side',(x,0,1.1),(.12,.48,2.2),wood)
box('Bookcase back',(0,.21,1.1),(1.85,.08,2.2),wood)
for j in range(5):
    z=.12+j*.49
    box('Shelf',(0,0,z),(1.85,.48,.08),wood)
    if j<4:
        for k in range(13):
            h=.23+.025*((k*7+j)%7)
            box('Bound volume',(-.81+k*.13,-.04,z+.04+h/2),(.105,.29,h),[red,navy,cream,wood][(k+j)%4],.008)
box('Carved crown',(0,0,2.22),(2.02,.58,.13),wood)
export('library_bookcase')
reset()
box('Writing desk top',(0,0,.79),(1.65,.85,.10),wood)
for x in [-.69,.69]:
    for y in [-.32,.32]:cyl('Turned desk leg',(x,y,.37),.055,.74,wood,.075)
for x in [-.51,0,.51]:
    box('Drawer',(x,-.35,.67),(.46,.20,.17),wood)
    sphere('Brass drawer pull',(x,-.47,.67),(.045,.025,.025),gold)
box('Leather writing pad',(0,0,.85),(.65,.42,.015),red)
for i in range(3):
    box('Notebook',(.48,.16,.87+i*.045),(.25,.33,.04),[navy,cream,red][i],.008)
cyl('Ink pot',(-.48,.20,.89),.055,.10,navy)
rod('Writing pen',(-.22,-.12,.87),(.08,-.06,.87),.009,gold)
export('library_desk')
reset()
for x in [-.28,.28]:
    for y in [-.25,.25]:cyl('Chair leg',(x,y,.23),.045,.46,wood,.06)
box('Seat',(0,0,.49),(.68,.65,.13),wood)
box('Upholstery',(0,0,.57),(.60,.57,.10),red,.045)
for x in [-.28,.28]:rod('Back upright',(x,.27,.5),(x,.32,1.16),.045,wood)
box('Padded back',(0,.31,.94),(.58,.13,.43),red,.045)
export('library_chair')
reset()
cyl('Round woven rug',(0,0,.018),.93,.036,navy)
cyl('Ivory center',(0,0,.038),.70,.008,cream)
for k in range(24):
    a=k*math.tau/24
    o=box('Radial woven motif',(.79*math.cos(a),.79*math.sin(a),.042),(.18,.075,.006),red,.001);o.rotation_euler.z=a
cyl('Central medallion',(0,0,.045),.23,.009,red)
export('library_round_rug')
reset()
cyl('Side table foot',(0,0,.06),.32,.12,wood)
cyl('Turned pedestal',(0,0,.32),.085,.52,wood,.12)
cyl('Round tabletop',(0,0,.62),.38,.09,wood)
cyl('Lamp base',(0,0,.70),.13,.07,gold)
cyl('Lamp stem',(0,0,.87),.025,.30,gold)
cyl('Lamp shade',(0,0,1.10),.22,.25,cream,.12)
box('Closed book',(.18,-.12,.69),(.18,.24,.055),navy,.006)
export('library_side_table_lamp')

# District 4: traditional kitchen.
copper=mat('Hammered copper',(.62,.27,.12),.34,.7)
dough=mat('Bread dough',(.78,.61,.38))
reset()
box('Kitchen foundation',(0,0,-.12),(6,5.5,.24),stone)
for x in range(12):
    for y in range(11):
        box('Terracotta tile',(-2.75+x*.5,-2.5+y*.5,.02),(.485,.485,.04),stone,.008)
for loc,size in [((0,2.68,1.45),(6,.24,2.9)),((-2.88,0,1.45),(.24,5.5,2.9))]:
    box('Kitchen wall',loc,size,stone)
for x in range(24):
    for z in range(4):
        box('Glazed backsplash',(-2.875+x*.25,2.54,.65+z*.25),(.235,.035,.235),[blue,cream,navy][(x+z)%3],.005)
export('kitchen_architecture')
reset()
for x in [-.72,.72]:box('Spice cabinet side',(x,0,.85),(.10,.36,1.7),wood)
box('Back panel',(0,.17,.85),(1.4,.06,1.7),wood)
for j in range(4):
    z=.12+j*.48
    box('Spice shelf',(0,0,z),(1.45,.38,.07),wood)
    for k in range(5):
        x=-.55+k*.27
        cyl('Spice jar',(x,0,z+.17),.095,.24,[cream,blue,copper][(j+k)%3],.085)
        cyl('Jar lid',(x,0,z+.30),.10,.035,wood)
export('kitchen_spice_rack')
reset()
for x,y,s in [(-.36,.1,1),(.30,.12,.8),(0,-.27,.55)]:
    cyl('Pot foot',(x,y,.04*s),.16*s,.08*s,stone)
    sphere('Earthenware body',(x,y,.27*s),(.28*s,.28*s,.24*s),stone)
    cyl('Pot neck',(x,y,.48*s),.13*s,.14*s,blue)
    cyl('Pot rim',(x,y,.56*s),.17*s,.045*s,blue)
export('kitchen_pottery')
reset()
box('Kneading worktop',(0,0,.80),(1.8,.85,.13),wood)
for x in [-.75,.75]:
    for y in [-.30,.30]:box('Table leg',(x,y,.36),(.12,.12,.72),wood)
box('Lower storage shelf',(0,0,.22),(1.55,.65,.08),wood)
sphere('Dough mound',(-.25,0,.90),(.26,.20,.09),dough)
rod('Rolling pin',(.15,-.15,.91),(.65,-.15,.91),.045,wood)
cyl('Flour bowl',(.55,.22,.93),.13,.13,cream,.19)
for k in range(3):cyl('Storage bowl',(-.48+k*.48,0,.33),.17,.14,stone,.21)
export('kitchen_kneading_table')
reset()
cyl('Copper foot',(0,0,.055),.23,.11,copper)
cyl('Lamp stem',(0,0,.40),.055,.65,copper)
sphere('Oil reservoir',(0,0,.73),(.23,.23,.15),copper)
cyl('Glass chimney',(0,0,.98),.085,.35,glass,.11)
cyl('Copper cap',(0,0,1.17),.14,.07,copper,.07)
export('kitchen_copper_lamp')
reset()
cyl('Basket base',(0,0,.04),.35,.08,wood)
for j in range(7):
    bpy.ops.mesh.primitive_torus_add(major_radius=.35+j*.015,minor_radius=.018,major_segments=64,minor_segments=8,location=(0,0,.07+j*.045))
    bpy.context.object.data.materials.append(stone)
for k in range(32):
    a=k*math.tau/32
    rod('Wicker upright',(.35*math.cos(a),.35*math.sin(a),.04),(.45*math.cos(a),.45*math.sin(a),.37),.012,wood)
for k in range(5):
    a=k*math.tau/5
    o=sphere('Flatbread',(.20*math.cos(a),.20*math.sin(a),.34+k*.018),(.25,.13,.055),dough)
    o.rotation_euler.z=a
export('kitchen_bread_basket')
