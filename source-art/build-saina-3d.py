import bpy, math, sys
from pathlib import Path
from mathutils import Vector
from math import sin, cos, pi, tau

root=Path(sys.argv[sys.argv.index("--")+1])
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
def mat(name, rgb, rough=.62):
    m=bpy.data.materials.new(name)
    m.diffuse_color=(*rgb,1)
    m.use_nodes=True
    p=m.node_tree.nodes.get('Principled BSDF')
    p.inputs['Base Color'].default_value=(*rgb,1)
    p.inputs['Roughness'].default_value=rough
    return m
skin=mat('Warm skin',(.65,.335,.20))
blush=mat('Cheek warmth',(.66,.27,.18))
cream=mat('Ivory linen',(.87,.75,.53))
pink=mat('Raspberry brocade',(.39,.039,.096))
gold=mat('Gold thread',(.80,.46,.14))
teal=mat('Deep teal fabric',(.023,.155,.16))
seam=mat('Teal folds',(.044,.23,.22))
rose=mat('Rose embroidery',(.65,.125,.195))
rose_light=mat('Coral embroidery',(.91,.28,.31))
leaf=mat('Sage embroidery',(.18,.31,.11))
band=mat('Turquoise headband',(.03,.31,.30))
hair=mat('Dark chestnut',(.04,.023,.020),.42)
glint=mat('Chestnut curls highlight',(.091,.045,.029),.45)
eye=mat('Warm ivory sclera',(.89,.82,.67),.4)
dark=mat('Deep brown iris',(.063,.029,.017),.28)
shine=mat('Eye sparkle',(.97,.94,.84),.32)
mouth=mat('Rose lips',(.36,.085,.081))
shoe=mat('Warm leather',(.40,.23,.10))

arm=bpy.data.armatures.new('Saina Skeleton')
rig=bpy.data.objects.new('Saina Rig',arm)
bpy.context.collection.objects.link(rig)
bpy.context.view_layer.objects.active=rig
rig.select_set(True)
rig.show_in_front=True
bpy.ops.object.mode_set(mode='EDIT')
def bone(n,h,t,p=None):
    b=arm.edit_bones.new(n);b.head=h;b.tail=t
    if p:b.parent=arm.edit_bones[p]
bone('hips',(0,0,.91),(0,0,1.08))
bone('spine',(0,0,1.08),(0,0,1.38),'hips')
bone('head',(0,0,1.38),(0,0,1.75),'spine')
for sign,s in [(-1,'L'),(1,'R')]:
    x=sign
    bone('upper_arm.'+s,(x*.205,0,1.352),(x*.255,0,1.123),'spine')
    bone('forearm.'+s,(x*.255,0,1.123),(x*.274,0,.923),'upper_arm.'+s)
    bone('hand.'+s,(x*.274,0,.923),(x*.285,0,.836),'forearm.'+s)
    bone('thigh.'+s,(x*.107,0,.95),(x*.111,0,.515),'hips')
    bone('shin.'+s,(x*.111,0,.515),(x*.115,0,.095),'thigh.'+s)
    bone('foot.'+s,(x*.115,0,.095),(x*.115,-.165,.046),'shin.'+s)
bpy.ops.object.mode_set(mode='OBJECT')

def attach(obj,m,bn,weights=None):
    obj.data.materials.append(m)
    for p in obj.data.polygons:p.use_smooth=True
    obj.parent=rig
    if weights:
        groups={}
        for i,v in enumerate(obj.data.vertices):
            for name,w in weights(v.co).items():
                if w>.0001:
                    if name not in groups: groups[name]=obj.vertex_groups.new(name=name)
                    groups[name].add([i],w,"REPLACE")
    else:
        vg=obj.vertex_groups.new(name=bn)
        vg.add(range(len(obj.data.vertices)),1,'REPLACE')
    mod=obj.modifiers.new('Skin','ARMATURE')
    mod.object=rig
    return obj

def ell(name,c,s,m,bn,detail=16):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=detail,ring_count=max(10,detail//2),location=c)
    obj=bpy.context.object;obj.name=name;obj.scale=s
    bpy.ops.object.transform_apply(location=True,rotation=False,scale=True)
    return attach(obj,m,bn)

def mesh(name,vs,fs,m,bn,weights=None):
    d=bpy.data.meshes.new(name);d.from_pydata(vs,[],fs);d.update()
    obj=bpy.data.objects.new(name,d);bpy.context.collection.objects.link(obj)
    return attach(obj,m,bn,weights)

def loft(name,rings,m,bn,fold=0,weights=None,n=36,open_hem=False):
    vs=[];fs=[]
    for z,rx,ry,cx,cy in rings:
        for i in range(n):
            t=tau*i/n
            f=1+fold*(cos(t*11+z*2)+.32*sin(t*7-z*3))
            hem=min(1.,max(0.,(.42-z)*6.0))*fold
            vs.append((cx+rx*cos(t)*f,cy+ry*sin(t)*f,z+hem*.075*sin(t*7+z)))
    for j in range(len(rings)-1):
        for i in range(n):
            a=j*n+i;b=j*n+(i+1)%n;fs.append((a,b,b+n,a+n))
    if not open_hem:
        fs.append(tuple(reversed(range(n))))
    fs.append(tuple(range((len(rings)-1)*n,len(rings)*n)))
    return mesh(name,vs,fs,m,bn,weights)

def tube(name,points,radii,m,bn,sides=8):
    vs=[];fs=[]
    for i,pt in enumerate(points):
        p=Vector(pt)
        tangent=(Vector(points[min(i+1,len(points)-1)])-Vector(points[max(0,i-1)])).normalized()
        axis=tangent.cross(Vector((0,0,1)))
        if axis.length<.05:axis=tangent.cross(Vector((1,0,0)))
        axis.normalize();other=tangent.cross(axis).normalized()
        r=radii[i] if isinstance(radii,list) else radii
        for j in range(sides):
            ang=tau*j/sides
            vs.append(p+r*(axis*cos(ang)+other*sin(ang)))
    for i in range(len(points)-1):
        for j in range(sides):
            a=i*sides+j;b=i*sides+(j+1)%sides;fs.append((a,b,b+sides,a+sides))
    fs.extend((tuple(reversed(range(sides))),tuple(range((len(points)-1)*sides,len(points)*sides))))
    return mesh(name,vs,fs,m,bn)

white=mat('White cotton',(.91,.92,.94))
denim=mat('Mid blue denim',(.065,.19,.34),.83)
stitch=mat('Denim topstitch',(.39,.50,.61),.82)
button_mat=mat('Pearl buttons',(.72,.76,.81))
loft("Jeans waist",[(.89,.178,.117,0,0),(.96,.176,.121,0,0),(1.044,.159,.112,0,0)],denim,'hips',n=40)
loft("White shirt",[(1.018,.163,.116,0,0),(1.07,.157,.109,0,0),(1.18,.174,.12,0,0),(1.28,.197,.129,0,0),(1.35,.20,.116,0,0),(1.411,.096,.081,0,0)],white,'spine',.018,n=48)
for side in [-1,1]:
    mesh("Folded collar",[(side*.034,-.077,1.411),(side*.071,-.056,1.398),(side*.084,-.110,1.358),(side*.022,-.131,1.332)],[(0,1,2,3),(3,2,1,0)],white,'spine')
for z,y in [(1.31,-.129),(1.25,-.131),(1.19,-.122),(1.13,-.116),(1.07,-.113)]:
    ell("Shirt button",(0,y,z),(.009,.004,.009),button_mat,'spine')

ell("Neck",(0,-.001,1.414),(.067,.064,.089),skin,'head')
ell("Face",(0,-.009,1.592),(.138,.118,.165),skin,'head',48)
ell("Chin",(0,-.064,1.509),(.089,.078,.073),skin,'head')
for x in (-1,1):
    ell("Ear",(x*.132,.003,1.59),(.025,.034,.045),skin,'head')
    ell("Gold earring setting",(x*.145,-.009,1.545),(.013,.012,.023),gold,'head')
    ell("Turquoise drop",(x*.150,-.017,1.541),(.008,.010,.015),band,'head')
    ell("Cheek",(x*.078,-.102,1.570),(.040,.02,.026),skin,'head')
    ell("Eye",(x*.055,-.110,1.625),(.037,.013,.020),eye,'head',24)
    ell("Iris rim",(x*.055,-.123,1.625),(.017,.008,.017),dark,'head',26)
    ell("Amber iris",(x*.055,-.128,1.625),(.013,.005,.014),shoe,'head',24)
    ell("Pupil",(x*.055,-.132,1.625),(.008,.003,.009),hair,'head',20)
    ell("Eye shine",(x*.053-.004,-.135,1.633),(.004,.002,.004),shine,'head')
    tube("Upper lashes",[(x*.020,-.115,1.623),(x*.038,-.126,1.639),(x*.064,-.127,1.645),(x*.086,-.113,1.638),(x*.098,-.101,1.639)],[.0018,.0031,.0039,.0038,.0013],hair,'head',8)
    tube("Lower lid",[(x*.021,-.116,1.623),(x*.043,-.124,1.613),(x*.070,-.119,1.614),(x*.089,-.109,1.625)],.0032,blush,'head',8)
    tube("Eyebrow",[(x*.024,-.122,1.66),(x*.049,-.129,1.669),(x*.072,-.119,1.670),(x*.095,-.103,1.659)],[.004,.007,.006,.0017],hair,'head')
ell("Nose bridge",(0,-.120,1.596),(.021,.022,.038),skin,'head')
ell("Nose tip",(0,-.142,1.579),(.025,.021,.015),skin,'head')
tube("Smile",[(-.038,-.126,1.535),(-.019,-.143,1.525),(0,-.148,1.523),(.018,-.143,1.525),(.038,-.126,1.538)],[.003,.005,.006,.005,.003],mouth,'head')
ell("Lower lip",(0,-.142,1.519),(.024,.012,.008),mouth,'head',26)
ell("Smile highlight",(0,-.150,1.525),(.019,.004,.003),shine,'head')
ell("Hair cap",(0,.032,1.674),(.151,.123,.123),hair,'head',38)
ell("Back hair",(0,.091,1.558),(.157,.088,.17),hair,'head')
for i in range(35):
    a=tau*i/35
    front=sin(a)<-.35
    if front and abs(cos(a))<.58:continue
    for j in range(3 if front else 4):
        spread=.013+.003*(i%3)
        z=1.700-j*.070 + .019*sin(i*1.6+j*.4)
        start=Vector((.141*cos(a),.024+.113*sin(a),z))
        points=[]
        for k in range(36):
            t=k/35
            angle=t*tau*1.74+i*.39
            travel=.079 if front else .091
            points.append(start+Vector((spread*cos(angle)+.020*cos(a)*t,spread*sin(angle)+.017*sin(a)*t,-travel*t)))
        tube("Ringlet",points,.011 if j==0 else .0088,hair if i%5 else glint,'head',9)
        if i%3==0:
            tube("Fine curl highlight",[p+Vector((.003*cos(a),.002*sin(a),.0014)) for p in points],.0025,glint,'head',5)
def band_point(t,z_offset=0):
    return (.148*cos(t),-.040-.091*sin(t),1.66+.115*sin(t)+z_offset)
band_points=[pi*i/48 for i in range(49)]
mesh("Hairband ribbon",[band_point(t,z) for t in band_points for z in (-.014,.016)],[(i*2,i*2+1,i*2+3,i*2+2) for i in range(48)],band,'head')
for z in (-.013,.015):
    tube("Gold hairband edge",[band_point(t,z) for t in band_points],.0025,gold,'head',6)
for i in range(9):
    t=.22+i*.332
    c=Vector(band_point(t))
    for angle in [0,pi/2,pi,1.5*pi]:
        p=c+Vector((.004*cos(angle),-.003,.004*sin(angle)))
        ell("Gold hairband flower",p,(.004,.003,.0038),gold,'head')
for x,s in [(-1,'L'),(1,'R')]:
    loft("Gathered sleeve "+s,[(1.112,.055,.054,x*.254,0),(1.175,.069,.061,x*.242,0),(1.273,.064,.065,x*.219,0),(1.355,.051,.056,x*.199,0)],white,'upper_arm.'+s,.035,n=20)
    loft("Lower sleeve "+s,[(.944,.034,.032,x*.272,0),(1.00,.046,.048,x*.270,0),(1.095,.055,.051,x*.255,0),(1.142,.052,.050,x*.250,0)],white,'forearm.'+s,.035,n=20)
    loft("White cuff "+s,[(.937,.035,.034,x*.274,0),(.961,.037,.036,x*.271,0)],white,'forearm.'+s,n=20)
    ell("Hand "+s,(x*.279,-.002,.902),(.030,.021,.053),skin,'hand.'+s)
    ell("Thumb "+s,(x*.258,-.017,.904),(.012,.015,.031),skin,'hand.'+s)
    def jeans_weights(v):
        shin=max(0,min(1,(.60-v.z)/.17))
        hip=max(0,min(1,(v.z-.86)/.13))
        return {'hips':hip,'thigh.'+s:(1-hip)*(1-shin),'shin.'+s:(1-hip)*shin}
    loft("Relaxed jeans "+s,[(.108,.066,.071,x*.115,0),(.16,.073,.079,x*.115,0),(.32,.078,.079,x*.114,0),(.51,.083,.086,x*.111,0),(.68,.092,.098,x*.107,0),(.84,.099,.111,x*.094,0),(.988,.093,.109,x*.079,0)],denim,'thigh.'+s,.018,jeans_weights,n=40,open_hem=True)
    loft("Jean hem stitch "+s,[(.124,.068,.074,x*.115,0),(.132,.069,.075,x*.115,0)],stitch,'shin.'+s,n=40,open_hem=True)
    ell("Slipper "+s,(x*.115,-.071,.058),(.052,.109,.046),shoe,'foot.'+s)
    for d in (-.018,0,.018):
        ell("Shoe stitching "+s,(x*.115+d,-.129,.091),(.003,.011,.0023),gold,'foot.'+s)

by_material={}
for obj in list(bpy.context.scene.objects):
    if obj.type=='MESH':
        by_material.setdefault(obj.data.materials[0].name,[]).append(obj)
for name, meshes in by_material.items():
    bpy.ops.object.select_all(action='DESELECT')
    for obj in meshes: obj.select_set(True)
    bpy.context.view_layer.objects.active=meshes[0]
    if len(meshes)>1: bpy.ops.object.join()
    bpy.context.object.name=name

scene=bpy.context.scene
scene.render.fps=30
scene.frame_start=1
scene.frame_end=36
pb=rig.pose.bones
for b in pb:b.rotation_mode='XYZ'

def clear_pose():
    for b in pb:b.location=(0,0,0);b.rotation_euler=(0,0,0)
def key(frame):
    for b in pb:
        b.keyframe_insert(data_path='rotation_euler',frame=frame,group=b.name)
    pb['hips'].keyframe_insert(data_path='location',frame=frame,group='hips')
def action(name,frames,fn):
    act=bpy.data.actions.new(name)
    rig.animation_data_create()
    rig.animation_data.action=act
    for frame in frames:
        clear_pose()
        fn(frame)
        key(frame)
    act.use_fake_user=True
    rig.animation_data.action=None
    return act

def walking(frame):
    phase=tau*(frame-1)/34
    pelvis=-.047+.012*cos(2*phase)
    pb['hips'].location.y=pelvis
    pb['hips'].rotation_euler.z=.034*sin(phase)
    pb['hips'].rotation_euler.y=.045*sin(phase)
    pb['spine'].rotation_euler.x=-.048
    pb['spine'].rotation_euler.z=-.048*sin(phase)
    pb['head'].rotation_euler.x=.023+.014*sin(2*phase)
    pb['head'].rotation_euler.z=.025*sin(phase)
    for s,off in [('L',0),('R',pi)]:
        t=((phase+off)/tau)%1
        reach=.237
        if t<.61:
            stance=t/.61
            stride=-reach+2*reach*stance
            lift=.025*max(0,(stance-.76)/.24)**2
            pitch=.135*(1-stance)**5-.50*max(0,(stance-.75)/.25)**2
        else:
            swing=(t-.61)/.39
            stride=reach-2*reach*(swing*swing*(3-2*swing))
            lift=.091*sin(pi*swing)**.85
            pitch=-.50*(1-swing)**2+.135*swing**3
        upper=.435
        lower=.420
        down=.855+pelvis-lift
        r=min(.854,math.hypot(stride,down))
        bend=pi-math.acos(max(-1,min(1,(upper**2+lower**2-r**2)/(2*upper*lower))))
        thigh=math.atan2(stride,down)-math.acos(max(-1,min(1,(upper**2+r**2-lower**2)/(2*upper*r))))
        arm=-.32*cos(tau*t)
        pb['upper_arm.'+s].rotation_euler.x=arm
        pb['forearm.'+s].rotation_euler.x=-.17-.10*max(0,arm)
        pb['thigh.'+s].rotation_euler.x=thigh
        pb['shin.'+s].rotation_euler.x=bend
        pb['foot.'+s].rotation_euler.x=pitch-thigh-bend

def idle(frame):
    phase=tau*(frame-1)/74
    pb['hips'].location.y=.007*sin(phase)
    pb['spine'].rotation_euler.x=.022*sin(phase)-.026
    pb['head'].rotation_euler.z=.035*sin(phase)
    for s,sign in [('L',-1),('R',1)]:
        pb['upper_arm.'+s].rotation_euler.x=.04*sin(phase+sign*.4)
        pb['forearm.'+s].rotation_euler.x=-.14
        pb['thigh.'+s].rotation_euler.x=.025*sin(phase+sign)

a=action('Walk',list(range(1,36,2))+[35],walking)
b=action('Idle',list(range(1,76,6))+[75],idle)
clear_pose()
for act in (a,b):
    track=rig.animation_data.nla_tracks.new()
    track.name=act.name
    track.strips.new(act.name,1,act)
scene.frame_set(1)
bpy.ops.wm.save_as_mainfile(filepath=str(root/'Saina-Rig.blend'))
bpy.ops.export_scene.gltf(filepath=str(root/'saina-3d.glb'),export_format='GLB',export_animations=True,export_animation_mode='NLA_TRACKS',export_apply=False)
print('Exported the Saina skeleton and models')

