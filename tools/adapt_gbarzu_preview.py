"""Original Saina-inspired preview adapted from gbarzu CC-BY-4.0 asset.
blender -b -P adapt-gbarzu.py -- gbarzu-original.glb output-directory
Only originally authored Idle and Walk keyframes are exported.
"""
from pathlib import Path
from math import *
from array import array
import sys
import bpy
from mathutils import Vector, Quaternion, Matrix, kdtree
from mathutils.bvhtree import BVHTree

source, out=(Path(x).resolve() for x in sys.argv[sys.argv.index('--')+1:])
out.mkdir(exist_ok=True,parents=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(source))
s=bpy.context.scene
s.render.fps=30
rig=next(o for o in s.objects if o.type=='ARMATURE')
rig.animation_data_clear()
for a in list(bpy.data.actions): bpy.data.actions.remove(a)
for p in rig.pose.bones: p.matrix_basis=Matrix.Identity(4)
rig.data.pose_position='REST'
bpy.context.view_layer.update()
for o in list(s.objects):
    if o.type=='MESH' and (not o.data.materials or o.data.materials[0].name=='GadgetsnMetal'):
        bpy.data.objects.remove(o,do_unlink=True)

def srgb(h):
    def f(t):
        t=int(t,16)/255
        return t/12.92 if t<.04045 else ((t+.055)/1.055)**2.4
    return tuple(f(h[i:i+2]) for i in (0,2,4))
def shade(a,b,t): return tuple(a[i]+(b[i]-a[i])*min(1,max(0,t)) for i in range(3))
def g(x,c,w): return exp(-((x-c)/w)**2)

def principled(m): return next(n for n in m.node_tree.nodes if n.type=='BSDF_PRINCIPLED')
def no_input(m,name,value):
    q=principled(m).inputs[name]
    for e in list(q.links):m.node_tree.links.remove(e)
    q.default_value=value
def pigment(m,rough):
    m.use_nodes=True
    p=principled(m)
    for k,v in [('Base Color',(1,1,1,1)),('Roughness',rough),('Metallic',0.)]:
        no_input(m,k,v)
    node=m.node_tree.nodes.new('ShaderNodeVertexColor');node.layer_name='SainaPigment'
    m.node_tree.links.new(node.outputs['Color'],p.inputs['Base Color'])
    return m

body=bpy.data.objects['Object_15']
boot=bpy.data.objects['Object_7']
body.name='Saina neutral outfit'
boot.name='Saina warm leather shoes'
pigment(body.data.materials[0],.84)
pigment(boot.data.materials[0],.71)
no_input(body.data.materials[0],'Normal',(0,0,0))
for obj in (body,boot):
    col=obj.data.color_attributes.new(name='SainaPigment',type='BYTE_COLOR',domain='POINT')
    for v in obj.data.vertices:
        x,y,z=obj.matrix_world@v.co
        grain=.04*sin(39*x+33*z)*cos(34*y-43*z)
        if obj==boot:
            c=shade(srgb('48362F'),srgb('966A4C'),.38+.16*g(z,-.85,.14)+grain)
        elif abs(x)>.64:
            c=shade(srgb('A76956'),srgb('DAA88D'),.67+grain)
        elif z>.06 or abs(x)>.21 and z>-.06:
            c=shade(srgb('C9B89D'),srgb('F2E9D7'),.73+.10*g(z,.22,.21)+grain)
        else:
            c=shade(srgb('273853'),srgb('58728A'),.40+.20*g(z,-.34,.22)+grain)
        col.data[v.index].color=(*c,1)

# Existing face textures stay; drop the very large suit textures which are no longer used.
for mat in [o.data.materials[0] for o in s.objects if o.type=='MESH' and o.data.materials]:
    for q in list(mat.node_tree.nodes):
        if q.type=='TEX_IMAGE' and not any(o.is_linked for o in q.outputs):
            mat.node_tree.nodes.remove(q)
for name in ['Eyebrows','TeethnTognue','Eyes','HeadHair']:
    mat=bpy.data.materials.get(name)
    if mat:
        no_input(mat,'Metallic',0.)
        no_input(mat,'Roughness',.53 if name!='Eyes' else .31)
        for q in mat.node_tree.nodes:
            if q.type=='TEX_IMAGE' and q.image and q.image.size[0]>768:
                q.image.scale(768,round(q.image.size[1]*.75));q.image.pack()

def bone(n): return next(b for b in rig.pose.bones if ':'+n+'_' in b.name)
head=bone('Head').name

class Paint:
    def __init__(self): self.ps=[];self.cs=[];self.fs=[]
    def add(self,p,c): self.ps.append(tuple(p));self.cs.append(c);return len(self.ps)-1
    def faces(self,q): self.fs.append(q)
    def finish(self,name,rough,weight):
        m=bpy.data.meshes.new(name);m.from_pydata(self.ps,[],self.fs);m.update()
        obj=bpy.data.objects.new(name,m);s.collection.objects.link(obj)
        obj.parent=rig;obj.matrix_parent_inverse=rig.matrix_world.inverted()
        m.materials.append(pigment(bpy.data.materials.new(name),rough))
        cols=m.color_attributes.new(name='SainaPigment',type='BYTE_COLOR',domain='POINT')
        cols.data.foreach_set('color',[q for c in self.cs for q in (*c,1)])
        groups={}
        for i,coords in enumerate(self.ps):
            for k,w in ([(weight,1.)] if isinstance(weight,str) else weight(Vector(coords))):
                if w<.0005:continue
                if k not in groups: groups[k]=obj.vertex_groups.new(name=k)
                groups[k].add([i],w,'REPLACE')
        for f in m.polygons:f.use_smooth=True
        mod=obj.modifiers.new('Original character weights','ARMATURE');mod.object=rig
        return obj

def spline(points,t):
    v=t*(len(points)-1);i=min(len(points)-2,int(v));u=v-i
    a,b,c,d=(Vector(points[j]) for j in (max(0,i-1),i,i+1,min(len(points)-1,i+2)))
    return .5*(2*b+(-a+c)*u+(2*a-5*b+4*c-d)*u*u+(-a+3*b-3*c+d)*u*u*u)
def strand(a,points,w,d,c0,c1,seg=26,n=10,taper=True):
    rows=[]
    for i in range(seg+1):
        t=i/seg
        p=spline(points,t)
        direction=(spline(points,min(1,t+.005))-spline(points,max(0,t-.005))).normalized()
        one=direction.cross(Vector((0,1,0))).normalized()
        two=direction.cross(one)
        envelope=(.20+.80*sin(pi*t)**.5) if taper else 1
        row=[]
        for j in range(n):
            angle=tau*j/n
            rib=1+.075*cos(angle*5.0+tau*t)
            q=p+envelope*rib*(one*(w*cos(angle))+two*(d*sin(angle)))
            tone=shade(c0,c1,.21+.37*t+.21*cos(angle+4*t)+.06*cos(5*angle+12*t))
            row.append(a.add(q,tone))
        if rows:
            for j in range(n):
                k=(j+1)%n
                a.faces((rows[-1][j],rows[-1][k],row[k],row[j]))
        rows.append(row)
    for i,row in enumerate((rows[0],rows[-1])):
        for j in range(1,len(row)-1):
            face=(row[0],row[j],row[j+1]);a.faces(face[::-1] if i==0 else face)

# Teal headband and independent tapered chestnut locks, original face unobstructed.
hair,band=Paint(),Paint()
dark,light=srgb('2B1911'),srgb('8F5735')
for side in [-1,1]:
    def x(v): return side*v
    for i in range(6):
        f=i/5
        yy=.060-.093*f
        path=[(x(.027+.024*f),.042, .742),
          (x(.082+.021*f),yy,.716+.008*f),
          (x(.105+.025*f),yy-.01,.651),
          (x(.095+.043*f),yy+.017,.555-.011*f),
          (x(.138+.026*f),yy+(.037-.053*f),.450+.013*(side+1)),
          (x(.113+.017*f),yy+.016,.375+.037*(side+1)+.042*f)]
        strand(hair,path,.026-.005*f,.021-.004*f,dark,light,n=12)
    for i in range(2):
        f=i-.5
        path=[(x(.064),-.027,.725),
          (x(.092-.012*f),-.084,.674),
          (x(.103-.010*f),-.080,.614),
          (x(.098+.019*f),-.060,.567),
          (x(.121+.016*f),-.056,.497+.029*i)]
        strand(hair,path,.014,.010,dark,light,n=9)
hair.finish('Saina layered chestnut locks',.50,head)
teal,sea,gold=srgb('19646B'),srgb('489A8E'),srgb('D7AA6B')
arc=[]
for i in range(11):
    t=(i/10-.5)*pi*.94
    arc.append((.094*sin(t),-.121-.007*cos(t),.653+.076*cos(t)))
strand(band,arc,.012,.006,teal,sea,n=10,taper=False)
for delta in (-.009,.009):
    strand(band,[(x,y-.004,z+delta) for x,y,z in arc],.0020,.0020,gold,srgb('E9BE82'),n=6,taper=False)
band.finish('Saina teal gold hairband',.58,head)

# Weight transfer: nearby original cloth vertices supply the skinned vest weights.
coords=[body.matrix_world@v.co for v in body.data.vertices]
faces=[p.vertices[:] for p in body.data.polygons]
tree=BVHTree.FromPolygons(coords,faces)
nearest=kdtree.KDTree(len(coords))
for i,p in enumerate(coords): nearest.insert(p,i)
nearest.balance()
def weights(p):
    totals={}
    for _,i,d in nearest.find_n(p,4):
        for g in body.data.vertices[i].groups:
            n=body.vertex_groups[g.group].name
            totals[n]=totals.get(n,0.)+(1/max(.005,d)**2)*g.weight
    vals=sorted(totals.items(),key=lambda x:-x[1])[:4]
    sm=sum(t for _,t in vals)
    return [(n,t/sm) for n,t in vals] if sm>0 else [(bone('Spine1').name,1.)]
def hit(x,z,sign):
    p=tree.ray_cast(Vector((x,sign*.69,z)),Vector((0,-sign,0)),1.5)[0]
    return (p.y if p else sign*.067)+sign*.0155
def wid(v):
    return (.016+.039*v**1.5,.118+.052*sin(v*pi*.66))
cloth,trim=Paint(),Paint()
for sign in (-1,1):
    rows=[]
    for j in range(24):
        t=j/23;z=.079+.359*t;lo,hi=wid(t);row=[]
        for i in range(15):
            u=i/14;x=sign*(lo+(hi-lo)*u);q=z+.013*(1-t)*(u-1)
            row.append(cloth.add((x,hit(x,q,-1),q),shade(teal,sea,.22+.43*sin(pi*u)+.054*cos(23*t+6*u))))
        if rows:
            for i in range(14):
                face=(rows[-1][i],rows[-1][i+1],row[i+1],row[i])
                cloth.faces(face if sign==1 else face[::-1])
        rows.append(row)
    for u in (.025,.966):
        path=[]
        for j in range(16):
            t=j/15;z=.079+.359*t+.013*(1-t)*(u-1);lo,hi=wid(t);x=sign*(lo+(hi-lo)*u)
            path.append((x,hit(x,z,-1)-.0028,z))
        strand(trim,path,.0026,.0019,gold,srgb('E7C58D'),seg=34,n=6,taper=False)
    for i in range(3):
        z=.132+.082*i;x=sign*.088
        path=[]
        for j in range(13):
            a=tau*.93*j/12
            sx=x+sign*(.014*cos(a)+.006*sin(2*a));sz=z+.020*sin(a)+.005*cos(a)
            path.append((sx,hit(sx,sz,-1)-.003,sz))
        strand(trim,path,.0017,.0014,gold,srgb('E7C58D'),seg=14,n=6,taper=False)
rows=[]
for j in range(24):
    t=j/23;z=.079+.359*t;row=[]
    for i in range(25):
        u=(i-12)/12;x=u*wid(t)[1]
        row.append(cloth.add((x,hit(x,z,1),z),shade(teal,sea,.20+.33*(1-u*u))))
    if rows:
        for i in range(24):cloth.faces((rows[-1][i+1],rows[-1][i],row[i],row[i+1]))
    rows.append(row)
cloth.finish('Saina teal fitted vest',.78,weights)
trim.finish('Saina gold boteh embroidery',.72,weights)

# Remove empty accessory nodes left by removed Mesh objects, keeping the two eyes'
# bone-parent chains and imported rig structure intact.
for obj in list(s.objects):
    if obj.type=='EMPTY' and obj.parent_type=='BONE' and not obj.children:bpy.data.objects.remove(obj,do_unlink=True)
bpy.context.view_layer.update()
rig.data.pose_position='POSE'
RigRoot=next(o for o in s.objects if o.type=='EMPTY' and o.parent is None)
def qaxis(axis,v):return Quaternion(Vector(axis),radians(v))
def turn(n,rotation):
    b=bone(n);q=b.bone.matrix_local.to_quaternion()
    b.rotation_mode='QUATERNION'
    b.rotation_quaternion=q.inverted() @ rotation @ q

def pose(kind,t):
    for p in rig.pose.bones:p.matrix_basis=Matrix.Identity(4)
    swing=sin(tau*t)
    swing90=cos(tau*t)
    torso=4.2*swing if kind=='Walk' else 1.9*sin(tau*t)
    turn('Spine1',qaxis((0,0,1),torso*.58)@qaxis((0,1,0),torso*.23))
    turn('Spine2',qaxis((0,0,1),torso*.29))
    turn('Neck',qaxis((0,1,0),-torso*.27))
    turn('Head',qaxis((0,0,1),-torso*.40) @ qaxis((1,0,0),1.2+1.15*swing90))
    p=bone('Hips')
    p.location=p.bone.matrix_local.to_3x3().inverted() @ Vector((.64*swing if kind=='Walk' else .35*swing,0,1.30*(abs(swing90) if kind=='Walk' else (1+swing)*.23)))
    for side,sign in [('Left',1),('Right',-1)]:
        wave=sign*swing
        turn(side+'Arm',qaxis((1,0,0),-wave*(17 if kind=='Walk' else 1.4)) @ qaxis((0,1,0),sign*78))
        turn(side+'ForeArm',qaxis((1,0,0),-6-max(0,-wave)*(16 if kind=='Walk' else 2)))
        turn(side+'Hand',qaxis((0,0,1),sign*4))
        turn(side+'UpLeg',qaxis((1,0,0),wave*(21 if kind=='Walk' else 1.4)-2))
        knee=max(0,sign*swing90)
        turn(side+'Leg',qaxis((1,0,0),4+knee*knee*(36 if kind=='Walk' else 2)))
        turn(side+'Foot',qaxis((1,0,0),-5-knee*(11 if kind=='Walk' else 1)))

animated=['Spine1','Spine2','Neck','Head','Hips']+[s+n for s in ('Left','Right') for n in ('Arm','ForeArm','Hand','UpLeg','Leg','Foot')]
acts=[]
for label,length in [('Idle',72),('Walk',32)]:
    act=bpy.data.actions.new(label)
    rig.animation_data_create().action=act
    for i in range(0,length+1,2):
        pose(label,i/length)
        for n in animated:
            b=bone(n)
            if n=='Hips':b.keyframe_insert('location',frame=1+i,group=n)
            else:b.keyframe_insert('rotation_quaternion',frame=1+i,group=n)
    acts.append(act)
rig.animation_data.action=None
for act in acts:
    track=rig.animation_data.nla_tracks.new()
    track.name=act.name
    strip=track.strips.new(act.name,1,act)
    strip.name=act.name

def bounds():
    deps=bpy.context.evaluated_depsgraph_get()
    xyz=[]
    for obj in s.objects:
        if obj.type!='MESH':continue
        ev=obj.evaluated_get(deps)
        xyz.extend(ev.matrix_world @ q.co for q in ev.data.vertices)
    return [min(p[i] for p in xyz) for i in range(3)],[max(p[i] for p in xyz) for i in range(3)]
# At frame one the original hips-centered bind stands upright at measured height.
for track in rig.animation_data.nla_tracks:track.mute=track.name!='Idle'
s.frame_set(1)
bpy.context.view_layer.update()
lo,hi=bounds()
scale=1.61/(hi[2]-lo[2])
compat=Matrix.Translation(Vector((0,0,-lo[2]*scale))) @ Matrix.Scale(scale,4)
RigRoot.matrix_world=compat @ RigRoot.matrix_world
bpy.context.view_layer.update()
print('NORMALIZED BOUNDS',bounds(), 'rig bones',len(rig.data.bones))
for track in rig.animation_data.nla_tracks:track.mute=False
for obj in s.objects:obj.select_set(True)
bpy.context.view_layer.objects.active=rig
bpy.ops.export_scene.gltf(filepath=str(out/'saina-gbarzu-preview.glb'),export_format='GLB',use_selection=True,
    export_animation_mode='NLA_TRACKS',export_animations=True,export_force_sampling=True,
    export_rest_position_armature=True,export_vertex_color='MATERIAL',
    export_cameras=False,export_lights=False,export_image_format='AUTO')
for t in rig.animation_data.nla_tracks:t.mute=t.name!='Idle'
s.frame_set(1)
bpy.context.view_layer.update()
def look(o,p):o.rotation_euler=(Vector(p)-o.location).to_track_quat('-Z','Y').to_euler()
for xyz,power,c in [((1,-3,3),220,(1,.86,.72)),((-2,-2,1.8),125,(.66,.84,1)),((0,2,2.4),165,(1,.70,.38))]:
    bpy.ops.object.light_add(type='AREA',location=xyz);o=bpy.context.object;o.data.energy=power;o.data.size=2.7;o.data.color=c;look(o,(0,0,.95))
bpy.ops.object.camera_add(location=(1.03,-4.,1.61))
cam=bpy.context.object;cam.data.type='ORTHO';cam.data.ortho_scale=1.88;look(cam,(0,0,.81));s.camera=cam
s.world=bpy.data.worlds.new('Studio');s.world.use_nodes=True;s.world.node_tree.nodes['Background'].inputs[0].default_value=(.17,.23,.27,1);s.world.node_tree.nodes['Background'].inputs[1].default_value=.5
s.render.engine='CYCLES';s.cycles.samples=28;s.cycles.use_denoising=False;s.render.resolution_x=550;s.render.resolution_y=740;s.render.resolution_percentage=100
s.render.filepath=str(out/'gbarzu-saina-full.png')
bpy.ops.wm.save_as_mainfile(filepath=str(out/'gbarzu-Saina-Preview.blend'),compress=True)
bpy.ops.render.render(write_still=True)
cam.location=(.40,-3.15,1.55);look(cam,(0,-.015,1.34));cam.data.ortho_scale=.63
s.render.resolution_x=600;s.render.resolution_y=690
s.render.filepath=str(out/'gbarzu-saina-close.png')
bpy.ops.render.render(write_still=True)


# Capture a moving leg/foot pose from the original keyframe loop for validation.
for t in rig.animation_data.nla_tracks:t.mute=t.name!='Walk'
s.frame_set(9)
cam.location=(2.8,-2.62,1.51);look(cam,(0,0,.81));cam.data.ortho_scale=1.88
s.render.resolution_x=550;s.render.resolution_y=740
s.render.filepath=str(out/'gbarzu-saina-walk.png')
bpy.ops.render.render(write_still=True)
