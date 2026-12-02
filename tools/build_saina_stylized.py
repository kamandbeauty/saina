"""Build a cozy-game stylized Saina from the editable Saina-Character.blend.

Run with Blender 4.3+: blender -b source-art/Saina-Character.blend -P tools/build_saina_stylized.py -- OUT
"""
import sys, math
from pathlib import Path
from collections import defaultdict

import bpy, bmesh
from mathutils import Vector
from mathutils.bvhtree import BVHTree

OUT = Path(sys.argv[sys.argv.index("--")+1]).resolve()
OUT.mkdir(parents=True, exist_ok=True)
scene = bpy.context.scene
rig = next(o for o in scene.objects if o.type == 'ARMATURE')
rig.data.pose_position = 'REST'
bpy.context.view_layer.update()


def groups(obj):
    adj=defaultdict(list)
    for edge in obj.data.edges:
        a,b=edge.vertices
        adj[a].append(b); adj[b].append(a)
    points=[obj.matrix_world @ v.co for v in obj.data.vertices]
    seen=set()
    out=[]
    for i in range(len(points)):
        if i in seen: continue
        seen.add(i)
        stack=[i]; members=[]
        while stack:
            i=stack.pop();members.append(i)
            for n in adj[i]:
                if n not in seen: seen.add(n);stack.append(n)
        lo=tuple(min(points[i][k] for i in members) for k in range(3))
        hi=tuple(max(points[i][k] for i in members) for k in range(3))
        out.append((members,lo,hi))
    return points,out


def delete_components(obj, callback):
    _, comps=groups(obj)
    delete={i for elems,lo,hi in comps if callback(elems,lo,hi) for i in elems}
    bm=bmesh.new()
    bm.from_mesh(obj.data)
    bm.verts.ensure_lookup_table()
    if delete:
        bmesh.ops.delete(bm,geom=[bm.verts[i] for i in delete],context='VERTS')
    bm.to_mesh(obj.data);bm.free();obj.data.update()


def surface(obj, subset=None):
    xyz=[obj.matrix_world@v.co for v in obj.data.vertices]
    return BVHTree.FromPolygons(xyz,[p.vertices[:] for p in obj.data.polygons
                                   if subset is None or p.vertices[0] in subset])


def front(tree,x,z,fallback=-.09):
    p=tree.ray_cast(Vector((x,-1,z)),Vector((0,1,0)),2.0)[0]
    return p.y if p is not None else fallback


def color(h):
    def f(s):
        s=int(s,16)/255.
        return s/12.92 if s<.04045 else ((s+.055)/1.055)**2.4
    return tuple(f(h[i:i+2]) for i in (0,2,4))


def mix(a,b,t):
    t=min(1,max(0,t))
    return tuple(a[i]+(b[i]-a[i])*t for i in range(3))


def gauss(n,c,w):
    return math.exp(-((n-c)/w)**2)


def paint_material(name,rough=.52,metal=0.):
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    m.diffuse_color=(.25,.10,.07,1)
    nodes=m.node_tree.nodes
    bsdf=nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value=(1,1,1,1)
    bsdf.inputs["Roughness"].default_value=rough
    bsdf.inputs["Metallic"].default_value=metal
    c=nodes.new("ShaderNodeVertexColor");c.layer_name="SainaPigment"
    m.node_tree.links.new(c.outputs["Color"],bsdf.inputs["Base Color"])
    return m


class Art:
    def __init__(self):
        self.vertices=[];self.faces=[];self.colors=[]
    def point(self,p,c):
        self.vertices.append(tuple(p));self.colors.append(c);return len(self.vertices)-1
    def quad(self,a,b,c,d):
        self.faces.append((a,b,c,d))
    def finish(self,name,m,weight):
        mesh=bpy.data.meshes.new(name);mesh.from_pydata(self.vertices,[],self.faces);mesh.update()
        obj=bpy.data.objects.new(name,mesh);scene.collection.objects.link(obj)
        mat=mesh.materials;mat.append(m)
        pigments=mesh.color_attributes.new(name="SainaPigment",type='BYTE_COLOR',domain='POINT')
        for i,c in enumerate(self.colors): pigments.data[i].color=(*c,1)
        for poly in mesh.polygons:poly.use_smooth=True
        if isinstance(weight,str):
            g=obj.vertex_groups.new(name=weight);g.add(list(range(len(mesh.vertices))),1,'REPLACE')
        else:
            gs={}
            for v in mesh.vertices:
                for k,w in weight(v.co).items():
                    if w<=1e-5:continue
                    if k not in gs:gs[k]=obj.vertex_groups.new(name=k)
                    gs[k].add([v.index],w,'REPLACE')
        obj.parent=rig
        mod=obj.modifiers.new("Original Saina Rig",type='ARMATURE');mod.object=rig
        m.diffuse_color=(*self.colors[len(self.colors)//2],1)
        return obj


def path_at(points,t):
    s=t*(len(points)-1)
    i=min(len(points)-2,int(s));u=s-i
    a,b,c,d=(Vector(points[j]) for j in (max(0,i-1),i,i+1,min(len(points)-1,i+2)))
    return .5*(2*b+(-a+c)*u+(2*a-5*b+4*c-d)*u*u+(-a+3*b-3*c+d)*u*u*u)


def strand(art,points,width,depth,c0,c1,*,length=30,sides=12,texture=0.,taper_start=.64):
    rings=[]
    for i in range(length+1):
        t=i/length;p=path_at(points,t)
        delta=path_at(points,min(1,t+.004))-path_at(points,max(0,t-.004))
        tangent=delta.normalized()
        width_axis=tangent.cross(Vector((0,1,0))).normalized()
        depth_axis=tangent.cross(width_axis).normalized()
        swell=(taper_start+(1-taper_start)*math.sin(math.pi*t)**.45) * max(.08,(1-t)**.27)
        ring=[]
        for j in range(sides):
            a=math.tau*j/sides
            ribs=1+texture*math.sin(7*a+10*t)
            co=p+width_axis*(math.cos(a)*width*swell*ribs)+depth_axis*(math.sin(a)*depth*swell*ribs)
            pigment=mix(c0,c1,.23+.35*t+.23*math.sin(a+4*t)+texture*math.sin(3*a+22*t))
            ring.append(art.point(co,pigment))
        if rings:
            previous=rings[-1]
            for j in range(sides):
                k=(j+1)%sides
                art.quad(previous[j],previous[k],ring[k],ring[j])
        rings.append(ring)
    for row, reverse in ((rings[0],True),(rings[-1],False)):
        centre=art.point(tuple(sum(art.vertices[i][k] for i in row)/len(row) for k in range(3)),c0)
        for j in range(len(row)):
            q=(centre,row[j],row[(j+1)%len(row)])
            art.faces.append(q[::-1] if reverse else q)


# Remove disjoint cartoon face surfaces and stacked helix hair, retain sculpted head,
# headband, outfit and original facial/hair palette identity.
for name in ("Warm ivory sclera","Deep brown iris","Cheek warmth","Eye sparkle","Rose lips","Chestnut curls highlight"):
    bpy.data.objects.remove(bpy.data.objects[name],do_unlink=True)
hair_base=bpy.data.objects["Dark chestnut"]
delete_components(hair_base,lambda g,lo,hi:not (hi[2]>1.78 and hi[0]-lo[0]>.25))
leather=bpy.data.objects["Warm leather"]
delete_components(leather,lambda g,lo,hi: lo[2]>1.54)
# Feather the disconnected old waistband inside the legs; remove the dark overlap patch.
denim=bpy.data.objects["Mid blue denim"]
dworld,dcomps=groups(denim)
dinv=denim.matrix_world.inverted()
for part,lo,hi in dcomps:
    if .885 < lo[2] < .895 and hi[2] > 1.035:
        for i in part:
            x,y,z=dworld[i]
            tuck=max(0,1-(z-.89)/.085)
            denim.data.vertices[i].co=dinv@Vector((x,y*(1-.29*tuck),z))
denim.data.update()

skin=bpy.data.objects["Warm skin"]
delete_components(skin,lambda g,lo,hi: lo[2]>1.552 and hi[2]<1.66 and abs((lo[0]+hi[0])*.5)<.016 and lo[1]<-.12)
xyz, comps=groups(skin)
head=max((g for g,lo,hi in comps if hi[2]>1.70),key=len)
headset=set(head)
inv=skin.matrix_world.inverted()
for i in head:
    x,y,z=xyz[i]
    frontal=max(0,min(1,(-y-.047)/.064))
    # The nose bridge and soft tip are now continuous with the painted face.
    tip=.022*gauss(x,0,.028)*gauss(z,1.580,.022)
    bridge=.010*gauss(x,0,.020)*gauss(z,1.610,.049)
    nostrils=.005*gauss(abs(x),.018,.014)*gauss(z,1.572,.011)
    y-=(tip+bridge+nostrils)*frontal
    z+=.006*gauss(x,0,.068)*gauss(z,1.443,.025)*frontal
    skin.data.vertices[i].co=inv@Vector((x,y,z))
    pig=skin.data.color_attributes['SainaPigment'].data[i]
    blush=.19*gauss(abs(x),.068,.034)*gauss(z,1.571,.027)*frontal
    lid=.17*gauss(abs(x),.055,.037)*gauss(z,1.649,.011)*frontal
    shaded=mix(pig.color[:3],color('D28278'),blush)
    shaded=mix(shaded,color('9C655C'),lid)
    pig.color=(*shaded,1)
skin.data.update()
face=surface(skin,headset)


# Layered tapered waves with shallow painted strand ribbons, rather than repeated rings.
hair=Art()
dark=color('251814')
warm=color('814B2E')
for side,off in [(-1,-.010),(1,.012)]:
    # Rounded back masses and loosely defined side silhouette.
    for i in range(5):
        f=i/4
        x=lambda a:side*a
        d=.039+f*.024
        y0=.017+f*.084
        p=[(x(.031+f*.023),.018+f*.036,1.728),
           (x(.078+f*.019),y0*.92,1.720+.009*f),
           (x(.129+f*.017),y0+d,1.666),
           (x(.144+f*.019),y0+d*.80,1.555+off),
           (x(.132+f*.038),y0+d*.72,1.444+off),
           (x(.168-f*.041),y0+d*.68,1.328+off+f*.018),
           (x(.139-f*.048),y0+d*.63,1.261+off+f*.033)]
        strand(hair,p,.034-.006*f,.028-.003*f,dark,warm,texture=.11,sides=14,taper_start=.10)
    # Overlapping face-side waves, purposely not mirror-identical.
    for i in range(5):
        f=i/4; x=lambda a:side*a
        y0=-.099+f*.046
        phase=off+(.018 if side>0 and i%2 else -.016 if i%2 else 0.)
        p=[(x(.046+f*.016),-.017+f*.011,1.721),
           (x(.083+f*.023),y0+.019,1.728+.003*f),
           (x(.131+f*.023),y0-.005,1.666+phase),
           (x(.123+f*.021),y0-.019,1.570+phase),
           (x(.158+f*.019),y0-.023,1.494+phase),
           (x(.143+f*.027),y0-.046,1.397+phase),
           (x(.165+f*.008),y0-.025,1.324+phase),
           (x(.119+f*.033),y0-.035,1.293+phase)]
        strand(hair,p,.020+.004*f,.015+.004*f,dark,warm,texture=.12,sides=16,taper_start=.10)
    # Thin cheek-safe foreground locks accent the silhouette.
    for i in range(2):
        x=lambda a:side*a
        p=[(x(.091+i*.011),-.046,1.704),
           (x(.116+i*.011),-.109,1.686),
           (x(.132+i*.010),-.124,1.651+off),
           (x(.125+i*.012),-.136,1.592+off),
           (x(.144+i*.012),-.132,1.545+off),
           (x(.140+i*.012),-.133,1.505+off)]
        strand(hair,p,.010,.009,dark,warm,texture=.11,sides=10,taper_start=.18)
hair.finish("Layered chestnut wave locks",paint_material("Saina | chestnut satin hair",.46),'head')


# Almond eyes anchored to the original face. Shape/material/eyeline are real 3D.
white,iris,lashes,lip = Art(),Art(),Art(),Art()
ivory=color('F2E2CF');ivory_rim=color('C99F88')
chestnut=color('563326');coffee=color('2D1614');bronze=color('B67A44')
center_z=1.6265
for sign in (-1,1):
    def contour(t,top):
        x=sign*(.019+.067*t)
        edge=.0035*t + .0008*(sign>0)
        arch=math.sin(math.pi*t)**.74
        return x,center_z+edge+( .014*arch if top else -.010*arch)
    def eye_surface(x,z):
        t=max(0,min(1,(abs(x)-.019)/.067))
        thickness=math.sin(math.pi*t)*max(0,1-abs(z-(center_z+.0035*t))/.018)
        return front(face,x,z)-.0024-.0105*thickness
    rows=[]
    for j in range(21):
        t=(j+.09)/20.18
        x,low=contour(t,False);_,high=contour(t,True)
        row=[]
        for i in range(9):
            u=i/8;z=low+(high-low)*u
            a=.53*abs(2*u-1)**1.5+.20*abs(2*t-1)
            row.append(white.point((x,eye_surface(x,z),z),mix(ivory,ivory_rim,a)))
        if rows:
            for k in range(8):
                v=(rows[-1][k],row[k],row[k+1],rows[-1][k+1])
                white.quad(*(v if sign>0 else v[::-1]))
        rows.append(row)
    x0=sign*.0487; z0=center_z+.0028
    rings=[]
    for j in range(8):
        r=.043+j*.137
        row=[]
        for k in range(48):
            a=k*math.tau/48
            x=x0+.0131*r*math.cos(a);z=z0+.0102*r*math.sin(a)
            pigment=mix(chestnut,bronze,.40+.34*math.cos(13*a+.5*math.sin(4*a))*math.sin(math.pi*r))
            if r<.49:pigment=mix(coffee,color('21171B'),.26)
            if r>.82:pigment=mix(pigment,coffee,(r-.82)/.22)
            row.append(iris.point((x,eye_surface(x,z)-.0018-.003*(1-r*r),z),pigment))
        if rings:
            for k in range(48):
                n=(k+1)%48
                iris.quad(rings[-1][k],row[k],row[n],rings[-1][n])
        else:
            c=iris.point((x0,eye_surface(x0,z0)-.0049,z0),coffee)
            for k in range(48):
                iris.faces.append((c,row[k],row[(k+1)%48]))
        rings.append(row)
    line=[]
    for k in range(9):
        t=k/8
        x,z=contour(t,True)
        line.append((x,eye_surface(x,z)-.001,z+.0009))
    strand(lashes,line,.00215,.0017,coffee,chestnut,length=34,sides=8,taper_start=.3)
    # A tapered expressive brow with hand-painted edges.
    brow=[]
    for k in range(8):
        t=k/7;x=sign*(.021+.069*t)
        z=1.656+(.011 if sign>0 else .009)*math.sin(math.pi*t*.91)-.004*t
        brow.append((x,front(face,x,z)-.003,z))
    strand(lashes,brow,.0042,.0020,coffee,chestnut,length=28,sides=9,taper_start=.55)
white.finish("Almond eye whites",paint_material("Saina | warm wet sclera",.35),'head')
iris.finish("Painted brown irises and pupils",paint_material("Saina | chestnut eyes",.22),'head')
lashes.finish("Upper lashes and hand-shaped brows",paint_material("Saina | brow and lash",.64),'head')

corners=color('834C46');rose=color('B8796B');lower=color('D6968A')
prev=None
for j in range(31):
    t=(j-15)/15
    x=.031*t;z0=1.523+.007*abs(t)**1.63
    w=max(.045,(1-t*t)**.70)
    row=[]
    for f in (-1.,-.52,-.16,0,.18,.49,1.):
        bow=(.0045+.0018*gauss(abs(t),.30,.22)) if f>0 else .0069
        z=z0+f*w*bow
        p=mix(corners,rose,.36+.41*abs(f))
        if f<-.1:p=mix(p,lower,.35*(1-abs(t)))
        if abs(f)<.05:p=mix(p,corners,.55)
        depth=.0015+.0041*w*(1-.62*abs(f))
        row.append(lip.point((x,front(face,x,z)-depth,z),p))
    if prev:
        for i in range(6):lip.quad(prev[i],row[i],row[i+1],prev[i+1])
    prev=row
lip.finish("Soft sculpted lip shape",paint_material("Saina | warm rose lips",.53),'head')


# Fitted evening teal waistcoat, a readable silhouette accent at isometric zoom.
shirt_obj=bpy.data.objects["White cotton"]
sworld,scomps=groups(shirt_obj)
torso=max(scomps,key=lambda c:len(c[0]))[0]
shirt=surface(shirt_obj,set(torso))
cloth=Art()
thread=Art()
teal_dark=color('1D484B');teal_light=color('57978A');gold=color('D8A76A')
gold_shadow=color('9C6941');cream=color('DEBD88')
def front_vest(x,z):
    return min(front(shirt,x,z,-.109)-.010, -.131+.018*(abs(x)/.155)**2)
def boundaries(t):
    return (.018+.044*t**1.4,.115+.054*math.sin(t*math.pi*.65)**.67-.028*t**2)
def vest_weights(co):
    return {"spine":1.}
for sign in (-1,1):
    rows=[]
    z0,z1=1.032,1.344
    for k in range(17):
        t=k/16;z=z0+(z1-z0)*t
        x0,x1=boundaries(t)
        row=[]
        for j in range(13):
            u=j/12;x=sign*(x0+(x1-x0)*u)
            zx=z+.011*(1-t)**2*(2*u-1)
            col=mix(teal_dark,teal_light,.33+.26*math.sin(math.pi*u)+.08*math.sin(9*t+15*u))
            row.append(cloth.point((x,front_vest(x,zx),zx),col))
        if rows:
            for j in range(12):
                q=(rows[-1][j],rows[-1][j+1],row[j+1],row[j])
                cloth.quad(*(q if sign>0 else q[::-1]))
        rows.append(row)
    for u in (.025,.965):
        p=[]
        for k in range(13):
            t=k/12;z=z0+(z1-z0)*t
            x0,x1=boundaries(t);x=sign*(x0+(x1-x0)*u)
            z+=.011*(1-t)**2*(2*u-1)
            p.append((x,front_vest(x,z)-.0023,z))
        strand(thread,p,.0023,.0024,gold_shadow,gold,length=24,sides=7)
    for row in range(3):
        midz=1.084+.072*row
        m=(midz-z0)/(z1-z0); x0,x1=boundaries(m)
        x_center=sign*(x0+(x1-x0)*.53)
        # Open boteh-inspired curved teardrop motif.
        path=[]
        for k in range(13):
            a=(k/12)*math.tau*.94
            z=midz+.017*math.sin(a)+.009*math.cos(a)
            x=x_center+sign*(.014*math.cos(a)+.005*math.sin(2*a))
            path.append((x,front_vest(x,z)-.0028,z))
        strand(thread,path,.00145,.0021,cream,gold,length=19,sides=6)
# A fitted back panel echoes the front so the garment reads from the estate's walk camera.
back_rows=[]
for k in range(17):
    t=k/16
    z=1.032+(1.351-1.032)*t
    cap=.124+.048*math.sin(t*math.pi*.76)-.024*t**2
    row=[]
    for j in range(21):
        u=(j-10)/10;x=u*cap
        q=shirt.ray_cast(Vector((x,1,z)),Vector((0,-1,0)),2)[0]
        y=(q.y if q is not None else .070)+.011
        col=mix(teal_dark,teal_light,.31+.24*(1-u*u)+.08*math.sin(5*t))
        row.append(cloth.point((x,y,z),col))
    if back_rows:
        for j in range(20): cloth.quad(back_rows[-1][j+1],back_rows[-1][j],row[j],row[j+1])
    back_rows.append(row)
cloth.finish("Fitted teal waistcoat",paint_material("Saina | woven Persian teal",.83),vest_weights)
thread.finish("Gold turned seams and boteh embroidery",paint_material("Saina | matte gold embroidery",.65,.12),vest_weights)


# Actual runtime export, retaining existing walk/idle and bone bindings.
rig.data.pose_position="POSE"
bpy.ops.object.select_all(action='DESELECT')
for o in scene.objects:
    if o==rig or (o.type=='MESH' and o.find_armature()==rig):
        o.select_set(True)
bpy.context.view_layer.objects.active=rig
bpy.ops.export_scene.gltf(filepath=str(OUT/'saina-3d.glb'),export_format="GLB",use_selection=True,
    export_animation_mode="NLA_TRACKS",export_animations=True,export_force_sampling=True,
    export_rest_position_armature=True,export_vertex_color="MATERIAL",
    export_tangents=True,export_cameras=False,export_lights=False)


# Studio proof and a game-scale visual check under the same authored palette.
def look(o,p):
    o.rotation_euler=(Vector(p)-o.location).to_track_quat('-Z','Y').to_euler()
rig.data.pose_position="REST"
cam=scene.camera
cam.location=(.55,-3.35,1.86);look(cam,(0,-.04,1.49));cam.data.ortho_scale=.78
scene.view_settings.view_transform='AgX'
scene.render.engine='CYCLES';scene.cycles.samples=90;scene.cycles.use_denoising=False
scene.render.resolution_x=800;scene.render.resolution_y=800;scene.render.resolution_percentage=100
scene.render.filepath=str(OUT/'saina-character-closeup.png')
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'Saina-Stylized-Character.blend'),compress=True)
bpy.ops.render.render(write_still=True)
cam.location=(2.7,-3.2,3.05);look(cam,(0,0,.87));cam.data.ortho_scale=2.05
scene.render.resolution_x=400;scene.render.resolution_y=400
scene.render.filepath=str(OUT/'saina-character-isometric.png')
bpy.ops.render.render(write_still=True)

cam.location=(.72,-3.15,1.77);look(cam,(0,-.035,1.279));cam.data.ortho_scale=1.11
scene.render.resolution_x=650;scene.render.resolution_y=880
scene.render.film_transparent=True;scene.render.image_settings.color_mode='RGBA'
scene.render.filepath=str(OUT/'saina-portrait.png')
bpy.ops.render.render(write_still=True)

