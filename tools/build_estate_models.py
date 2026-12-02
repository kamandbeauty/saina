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
def surface_material(role, name, color, roughness):
    material = mat(name, color, roughness)
    nodes = material.node_tree.nodes
    links = material.node_tree.links
    shader = nodes.get('Principled BSDF')
    for suffix, socket in [('', 'Base Color'), ('_roughness', 'Roughness'), ('_normal', 'Normal')]:
        path = out.parent / 'materials' / (role + suffix + '.jpg')
        if not path.is_file():
            continue
        image = nodes.new('ShaderNodeTexImage')
        image.image = bpy.data.images.load(str(path), check_existing=True)
        if suffix:
            image.image.colorspace_settings.name = 'Non-Color'
        if socket == 'Normal':
            normal = nodes.new('ShaderNodeNormalMap')
            normal.inputs['Strength'].default_value = .55
            links.new(image.outputs['Color'], normal.inputs['Color'])
            links.new(normal.outputs['Normal'], shader.inputs[socket])
        else:
            links.new(image.outputs['Color'], shader.inputs[socket])
    return material

courtyard_floor = surface_material('courtyard_stone', 'Courtyard paving', (.68,.48,.30), .76)
hall_floor = surface_material('hall_marble', 'Hall marble', (.78,.68,.55), .32)
wood_floor = surface_material('hall_wood', 'Estate timber flooring', (.34,.16,.08), .55)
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
box('Courtyard foundation',(0,0,-.12),(6,5.5,.24),stone)
for x in range(12):
    for y in range(11):
        box('Paving',(-2.75+x*.5,-2.5+y*.5,.015),(.485,.485,.035),courtyard_floor,.008)
export('courtyard_architecture')
reset()
box('Hall foundation',(0,0,-.12),(6,5.5,.24),stone)
for x in range(12):
    for y in range(11):
        box('Marble paving',(-2.75+x*.5,-2.5+y*.5,.015),(.485,.485,.035),hall_floor,.008)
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
        box('Walnut parquet',(-2.75+x*.5,-2.5+y*.5,.02),(.485,.485,.04),wood_floor,.008)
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

# Remaining districts: distinct asset identifiers, reusable geometry families.
def furniture(kind):
    if kind in ('table','desk','workbench'):
        box('Top',(0,0,.8),(1.6,.8,.12),wood)
        for x in [-.65,.65]:
            for y in [-.3,.3]:box('Leg',(x,y,.37),(.12,.12,.74),wood)
        for k in range(3):box('Accessory',(-.4+k*.4,.15,.9),(.18,.22,.08),[cream,blue,red][k])
    elif kind in ('shelf','cabinet','chest'):
        h=1.65 if kind!='chest' else .65
        box('Back',(0,.24,h/2),(1.5,.1,h),wood)
        for x in [-.7,.7]:box('Side',(x,0,h/2),(.1,.5,h),wood)
        for j in range(3 if kind=='shelf' else 2):
            z=.1+j*(h-.2)/(2 if kind=='shelf' else 1)
            box('Shelf',(0,0,z),(1.5,.5,.08),wood)
            if kind=='shelf':
                for k in range(5):box('Stored item',(-.55+k*.27,0,z+.15),(.20,.30,.22),[cream,blue,red][k%3])
        if kind!='shelf':
            box('Front',(0,-.25,h/2),(1.4,.08,h-.1),wood)
            for x in [-.3,.3]:sphere('Handle',(x,-.31,h/2),(.045,.025,.025),gold)
    elif kind in ('chair','bench','sofa','bed'):
        w={'chair':.65,'bench':1.8,'sofa':1.9,'bed':1.6}[kind];d=2.1 if kind=='bed' else .72
        for x in [-w*.4,w*.4]:
            for y in [-d*.4,d*.4]:box('Leg',(x,y,.2),(.12,.12,.4),wood)
        box('Frame',(0,0,.44),(w,d,.15),wood)
        box('Cushion',(0,0,.58),(w*.92,d*.9,.16),red,.05)
        box('Back',(0,d*.43,.85),(w,.14,.6),wood)
        for x in [-w*.25,w*.25]:box('Pillow',(x,d*.25,.75),(w*.35,.25,.23),cream,.07)
    elif kind in ('lamp','clock','sign','frame','mirror','tv','curtain','door'):
        if kind=='lamp':
            cyl('Base',(0,0,.06),.25,.12,gold);cyl('Stem',(0,0,.7),.035,1.3,gold);cyl('Shade',(0,0,1.4),.33,.35,cream,.18)
        else:
            w,h=(1.1,1.7) if kind in ('door','curtain') else (.9,.65)
            box('Frame',(0,0,h/2),(w,.13,h),wood)
            box('Inset',(0,-.08,h/2),(w*.85,.04,h*.85),navy if kind=='tv' else cream)
            if kind=='clock':
                cyl('Clock face',(0,-.12,h/2),.22,.05,gold).rotation_euler.x=math.pi/2
                rod('Hand',(0,-.16,h/2),(0,-.16,h/2+.15),.012,wood)
    elif kind in ('tree','plant'):
        cyl('Pot',(0,0,.2),.25,.4,stone,.34)
        rod('Trunk',(0,0,.4),(0,0,1.4),.055,wood)
        for k in range(12):
            a=k*2.399963;z=1.0+.06*k
            tip=(.35*math.cos(a),.35*math.sin(a),z)
            rod('Branch',(0,0,z-.2),tip,.018,wood)
            sphere('Foliage',tip,(.23,.20,.18),leaf)
            if kind=='tree':sphere('Fruit',(tip[0],tip[1],z-.14),(.065,.065,.065),red)
    elif kind in ('rug','tile','cushion'):
        box('Textile',(0,0,.035),(1.8,1.2,.07),blue if kind=='tile' else red)
        for k in range(12):
            a=k*math.tau/12
            o=box('Motif',(.4*math.cos(a),.3*math.sin(a),.075),(.25,.07,.008),cream,.001);o.rotation_euler.z=a
    elif kind in ('fountain','basin'):
        cyl('Stone basin',(0,0,.15),.72,.3,stone)
        cyl('Water',(0,0,.31),.62,.02,water)
        cyl('Central pedestal',(0,0,.53),.14,.45,blue)
        cyl('Upper bowl',(0,0,.78),.22,.1,blue,.35)
    elif kind in ('canopy','dock','boat','loom','mill'):
        if kind=='mill':
            cyl('Mill base',(0,0,.2),.7,.4,stone);cyl('Millstone',(0,0,.48),.62,.16,stone);rod('Handle',(0,0,.6),(.6,0,.8),.05,wood)
        elif kind=='boat':
            sphere('Hull',(0,0,.25),(1.15,.42,.25),wood)
            for x in [-.45,.45]:box('Seat',(x,0,.48),(.18,.68,.08),wood)
        elif kind=='dock':
            for k in range(10):box('Plank',(-.9+k*.2,0,.15),(.19,1.0,.12),wood)
        else:
            for x in [-.7,.7]:
                for y in [-.4,.4]:box('Post',(x,y,.9),(.1,.1,1.8),wood)
            box('Top',(0,0,1.85),(1.65,1.05,.12),red if kind=='canopy' else wood)
            if kind=='loom':
                for k in range(20):rod('Warp',(-.6+k*.06,0,.3),(-.6+k*.06,0,1.75),.008,cream)
    elif kind in ('basket','box','tools','fruit','seed'):
        box('Container',(0,0,.15),(.75,.55,.3),wood)
        for k in range(8):
            x=-.25+(k%4)*.16;y=-.13+(k//4)*.26
            sphere('Contents',(x,y,.34),(.08,.08,.08),red if kind=='fruit' else cream)
    else:
        cyl('Base',(0,0,.06),.22,.12,copper)
        sphere('Body',(0,0,.35),(.25,.25,.28),blue if kind=='vase' else copper)
        cyl('Neck',(0,0,.65),.11,.22,gold)
        if kind in ('samovar','kettle','watering_can'):
            rod('Spout',(.18,0,.35),(.46,0,.52),.045,copper)
            bpy.ops.mesh.primitive_torus_add(major_radius=.18,minor_radius=.025,location=(-.27,0,.4),rotation=(math.pi/2,0,0))
            bpy.context.object.data.materials.append(copper)
def tar_instrument():
    # Persian tar: double-bowl body, long fretted neck, six strings.
    sphere('Large mulberry bowl',(0,-.18,.18),(.25,.32,.18),wood)
    sphere('Small mulberry bowl',(0,.19,.15),(.18,.22,.14),wood)
    sphere('Large skin soundboard',(0,-.18,.31),(.23,.29,.035),cream)
    sphere('Small skin soundboard',(0,.19,.25),(.16,.19,.025),cream)
    box('Long neck',(0,.73,.23),(.095,.92,.085),wood,.015)
    box('Pegbox',(0,1.27,.23),(.15,.23,.10),wood)
    for k in range(25):
        y=.32+.84*(1-2**(-k/24))*2
        rod('Tied fret',(-.052,y,.28),(.052,y,.28),.004,cream)
    for k in range(6):
        x=(k-2.5)*.009
        rod('String',(x,-.30,.35),(x,1.30,.30),.0018,gold)
        side=-1 if k%2==0 else 1
        rod('Tuning peg',(0,1.16+k*.032,.23),(side*.12,1.16+k*.032,.23),.012,wood)
    box('Bridge',(0,-.26,.33),(.12,.025,.055),cream,.004)
def detailed_prop(item,kind):
    if item==90:
        tar_instrument()
    elif item in (80,81):
        # Orchard saplings: distinct apple and pomegranate fruit shapes.
        rod('Trunk',(0,0,0),(0,0,1.65),.075,wood)
        for k in range(18):
            a=k*2.399963;z=.85+.05*k
            tip=(.55*math.cos(a),.55*math.sin(a),z+.22)
            rod('Branch',(0,0,z),tip,.025,wood)
            for j in range(5):
                t=a+j*1.25
                sphere('Leaf',(tip[0]+.14*math.cos(t),tip[1]+.14*math.sin(t),tip[2]),(.14,.075,.035),leaf)
            if k%2==0:
                sphere('Apple' if item==80 else 'Pomegranate',(tip[0],tip[1],tip[2]-.12),(.075,.075,.08),red)
                if item==81:cyl('Calyx',(tip[0],tip[1],tip[2]-.04),.026,.035,red,.04)
    elif item==85:
        cyl('Samovar foot',(0,0,.06),.24,.12,copper)
        cyl('Pedestal',(0,0,.19),.12,.16,copper)
        sphere('Samovar reservoir',(0,0,.49),(.29,.29,.32),copper)
        cyl('Lid',(0,0,.81),.24,.065,gold,.17)
        cyl('Chimney',(0,0,.94),.075,.20,copper)
        for x in [-.32,.32]:
            bpy.ops.mesh.primitive_torus_add(major_radius=.10,minor_radius=.025,location=(x,0,.56),rotation=(math.pi/2,0,0))
            bpy.context.object.data.materials.append(gold)
        rod('Tap',(0,-.25,.36),(0,-.44,.36),.035,gold)
        rod('Tap outlet',(0,-.44,.36),(0,-.44,.27),.027,gold)
        rod('Tap handle',(-.07,-.39,.42),(.07,-.39,.42),.016,wood)
        sphere('Teapot',(0,0,1.10),(.16,.16,.13),blue)
        rod('Teapot spout',(.13,0,1.10),(.28,0,1.19),.035,blue)
    else:
        furniture(kind)
districts=[
('grandmother',20,['chest','curtain','lamp','rug','frame']),
('greenhouse',25,['plant','seed','shelf','watering_can','bench']),
('poolhouse',30,['tile','fountain','plant','lamp','bench']),
('guesthouse',35,['cushion','lamp','table','rug','frame']),
('treasury',40,['chest','shelf','lamp','box','desk']),
('persian_garden',45,['bench','lamp','plant','canopy','table']),
('saina_bedroom',50,['bed','desk','mirror','cabinet','lamp']),
('living_room',55,['sofa','table','tv','rug','shelf']),
('storage',60,['shelf','chest','tools','basket','lamp']),
('garage',65,['workbench','shelf','lamp','cabinet','door']),
('oil_mill',70,['mill','vase','table','seed','lamp']),
('craft_workshop',75,['workbench','loom','shelf','chair','lamp']),
('orchard',80,['tree','tree','bench','fruit','fountain']),
('teahouse',85,['samovar','table','chair','kettle','rug']),
('music_room',90,['instrument','chair','shelf','table','lamp']),
('pond',95,['boat','dock','bench','plant','lamp']),
('bus_stop',100,['sign','bench','canopy','lamp','plant']),
('tram_stop',105,['sign','bench','canopy','lamp','clock']),
('celebration',110,['table','lamp','plant','chair','sign'])]
outdoors={'persian_garden','orchard','pond','bus_stop','tram_stop','celebration'}
for index,(name,start,kinds) in enumerate(districts):
    reset()
    box('Foundation',(0,0,-.12),(6,5.5,.24),stone)
    for x in range(12):
        for y in range(11):
            box('Paving',(-2.75+x*.5,-2.5+y*.5,.02),(.485,.485,.04),[courtyard_floor,hall_floor,wood_floor][(index+(x+y)%2)%3],.008)
    if name not in outdoors:
        for loc,size in [((0,2.68,1.45),(6,.24,2.9)),((-2.88,0,1.45),(.24,5.5,2.9))]:box('Rear wall',loc,size,stone)
        for x in [-2.7,0,2.7]:pillar(x,2.5)
        for z in [.2,2.65]:
            box('Decorative frieze',(0,2.51,z),(6,.1,.12),blue)
            box('Decorative frieze',(-2.71,0,z),(.1,5.5,.12),blue)
    export(name+'_architecture')
    for offset,kind in enumerate(kinds):
        reset()
        detailed_prop(start+offset,kind)
        export('prop_%03d'%(start+offset))
