"""Refine the actual rigged Saina character for a mobile-friendly Godot GLB.

Usage: blender -b -P refine_saina_character.py -- original.glb output-directory
"""
from collections import defaultdict
from pathlib import Path
import math
import sys

import bpy
from mathutils import Vector
from mathutils.noise import noise_vector
from mathutils.bvhtree import BVHTree

source, directory = (Path(p).resolve() for p in sys.argv[sys.argv.index("--") + 1:])
directory.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(source))
scene = bpy.context.scene
rig = next(o for o in scene.objects if o.type == "ARMATURE")
rig.data.pose_position = "REST"
meshes = [o for o in scene.objects if o.type == "MESH" and o.find_armature() == rig]


def smooth(a, b, x):
    x = max(0.0, min(1.0, (x-a)/(b-a)))
    return x*x*(3.0-2.0*x)


def gauss(a, center, width):
    return math.exp(-((a-center)/width)**2)


def rgb(h):
    # Hex palette is authored in sRGB; vertex color attributes are scene-linear.
    def linear(v):
        c = v / 255.0
        return c / 12.92 if c < .04045 else ((c + .055) / 1.055) ** 2.4
    return tuple(linear(int(h[i:i+2], 16)) for i in (0, 2, 4))


def mix(a, b, t):
    t = min(1.0, max(0.0, t))
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))


COLORS = {c: rgb(c) for c in ('DDA486','E2A288','D68577','81463B','A75456',
    'C9AD99','E4DCCB','F0E8DF','1E1110','673B27','38241B','9E6337',
    '201918','352521','624231','795632','AB8470','565352','536F89','29435C',
    '6E8AA1','2D5662','2E8680','BD914E','DAB47F','DDD6BF','F2EEE3','B1AA9A')}


def groups(mesh):
    adj = defaultdict(list)
    for edge in mesh.edges:
        a,b = edge.vertices
        adj[a].append(b)
        adj[b].append(a)
    seen = set()
    for i in range(len(mesh.vertices)):
        if i in seen:
            continue
        seen.add(i)
        stack, members = [i], []
        while stack:
            i = stack.pop()
            members.append(i)
            for nxt in adj[i]:
                if nxt not in seen:
                    seen.add(nxt)
                    stack.append(nxt)
        yield members


face_tree = None


def sculpt(obj):
    """Small reversible profile corrections; no topology, rig or weights changes."""
    global face_tree
    mat = obj.data.materials[0].name
    mesh = obj.data
    orig = [obj.matrix_world @ v.co for v in mesh.vertices]
    inverse = obj.matrix_world.inverted()
    head_indices = None
    for comp in groups(mesh):
        lo = [min(orig[i][k] for i in comp) for k in range(3)]
        hi = [max(orig[i][k] for i in comp) for k in range(3)]
        cx, cy, cz = [(lo[k]+hi[k])*.5 for k in range(3)]
        cheek_sphere = mat == 'Warm skin' and .057 < abs(cx) < .09 and 1.55 < cz < 1.59 and hi[2] < 1.60 and lo[1] < -.105
        head_base = mat == 'Warm skin' and lo[2] > 1.40 and hi[2] > 1.72
        if head_base:
            head_indices = set(comp)
        mouth_pad = mat == 'Warm skin' and abs(cx)<.01 and 1.435 < lo[2] < 1.441 and 1.578 < hi[2] < 1.585
        nose = mat == 'Warm skin' and abs(cx) < .012 and 1.56 < cz < 1.61 and lo[1] < -.13 and hi[2] < 1.65
        upper_eyeline = mat == 'Dark chestnut' and 1.60 < lo[2] < 1.646 and hi[2] < 1.663 and lo[1] < -.10
        eye = (mat in ('Warm ivory sclera','Deep brown iris','Cheek warmth') or upper_eyeline or
               (mat in ('Warm leather','Eye sparkle') and cz > 1.59))
        for i in comp:
            x,y,z = orig[i]
            if cheek_sphere:
                # Tuck the detached cheek pads below the main head's surface.
                y += .060
            if mouth_pad:
                y += .066
            if head_base:
                front = smooth(.060,.107,-y)
                cheek = gauss(abs(x),.071,.052)*gauss(z,1.565,.047)*front
                jaw = gauss(x,0,.098)*gauss(z,1.505,.051)*smooth(.030,.077,-y)
                muzzle = gauss(x,0,.066)*gauss(z,1.521,.029)*front
                y -= .004 * cheek + .020 * jaw + .006 * muzzle
            if nose:
                x *= .88
                y += .005 + (.003 if cz < 1.59 else 0.0)
                if cz < 1.59:
                    z = cz + (z-cz)*.87
            if eye:
                pivot = math.copysign(.055, x)
                strength = .90 if mat in ('Deep brown iris','Warm leather','Eye sparkle') else .93
                x = pivot + (x-pivot)*strength
                z = 1.625 + (z-1.625)*.83
                y += .0012
            if mat == 'Rose lips' or (mat == 'Eye sparkle' and z < 1.58):
                y += .009
                if mat == 'Eye sparkle':
                    z = 1.525 + (z-1.525)*.75
                if face_tree is not None:
                    point = face_tree.ray_cast(Vector((x,-1,z)),Vector((0,1,0)),2)[0]
                    if point is not None:
                        y = min(y,point.y-.0012)
            mesh.vertices[i].co = inverse @ Vector((x,y,z))
    mesh.update()
    if head_indices is not None:
        face_tree = BVHTree.FromPolygons([obj.matrix_world @ v.co for v in mesh.vertices],
            [p.vertices[:] for p in mesh.polygons if p.vertices[0] in head_indices])


def painted(mat, p):
    x,y,z = p
    absx=abs(x)
    front=smooth(.055,.113,-y)
    n = noise_vector(Vector((x*25.0,y*25.0,z*25.0)))[0]
    C = COLORS
    if mat == 'Warm skin':
        face = smooth(1.405,1.490,z)
        cheek = gauss(absx,.072,.038)*gauss(z,1.568,.036)*front*face
        ear = smooth(.107,.143,absx)*gauss(z,1.590,.042)
        nose = gauss(x,0,.024)*gauss(z,1.579,.027)*front
        lid = gauss(absx,.055,.035)*gauss(z,1.646,.020)*front*.25
        basal = mix(C['DDA486'], C['E2A288'], .25 + .16*n)
        return mix(basal,C['D68577'], .38*cheek + .25*ear + .35*nose + .27*lid)
    if mat in ('Dark chestnut','Chestnut curls highlight'):
        # Vary the hue down and around each ribbon, not with a row of painted highlights.
        arc = .5+.5*math.sin(50*z+16*x+9*y)
        tips = (1.0-smooth(1.40,1.73,z))*.42
        light = .16 + tips + .18*arc + .12*n
        return mix(C['1E1110'],C['673B27'],light + (.18 if mat != 'Dark chestnut' else 0))
    if mat == 'Deep brown iris':
        dx=absx-.055
        dy=(z-1.625)/.83
        angle=math.atan2(dy,dx)
        dist=math.hypot(dx/.90,dy)
        streak=(math.cos(angle*13 + .4*math.sin(angle*7))+.5*math.sin(angle*22))*.20
        out=mix(C['38241B'],C['9E6337'], .35+streak)
        return mix(out,C['201918'],smooth(.0115,.0165,dist)*.87)
    if mat == 'Warm ivory sclera':
        end=smooth(.013,.029,abs(absx-.055))
        low=gauss(z,1.609,.011)
        return mix(C['E4DCCB'], C['C9AD99'], .38*end + .20*low)
    if mat == 'Warm leather':
        if z>1.56:
            return C['201918']
        return mix(C['795632'],C['AB8470'],.25 + .18*n + .12*gauss(z,.07,.021))
    if mat == 'Rose lips':
        return mix(C['81463B'],C['A75456'],.44 + .31*gauss(z,1.522,.010) + .06*n)
    if mat == 'Cheek warmth':
        return mix(C['A75456'],C['D68577'],.55+.21*n)
    if mat == 'Mid blue denim':
        knee=gauss(z,.57,.18)
        thigh=gauss(z,.79,.18)
        fades=front*(.31*knee+.24*thigh)
        diagonal=.08*math.sin(34*z-42*absx)*gauss(z,.48,.30)
        return mix(C['29435C'],C['6E8AA1'], .17 + fades + diagonal + .19*n)
    if mat == 'White cotton':
        centre=gauss(x,0,.026)*front
        folds=.08+.055*math.cos(40*x+10*z)*gauss(z,1.07,.20)
        return mix(C['F2EEE3'],C['B1AA9A'], .09 + .20*centre + folds + .10*n)
    if mat == 'Turquoise headband':
        stripes=.10*math.cos(85*z-14*y+9*x)
        return mix(C['2D5662'],C['2E8680'],.55 + stripes+.17*n)
    if mat == 'Gold thread':
        return mix(C['BD914E'],C['DAB47F'],.42+.26*n)
    if mat == 'Pearl buttons':
        return mix(C['DDD6BF'],C['F2EEE3'],.6+.3*n)
    if mat == 'Eye sparkle':
        return C['F0E8DF'] if z<1.59 else C['F2EEE3']
    if mat == 'Denim topstitch':
        return mix(C['536F89'],C['DAB47F'],.16+.10*n)
    raise KeyError(mat)


MATERIAL = {
    'Warm skin': (.53,0), 'Dark chestnut': (.39,0), 'Chestnut curls highlight': (.42,0),
    'Deep brown iris': (.24,0), 'Warm ivory sclera': (.38,0), 'Rose lips': (.47,0),
    'Cheek warmth': (.52,0), 'Warm leather': (.48,0), 'Mid blue denim': (.85,0),
    'White cotton': (.83,0), 'Turquoise headband': (.75,0), 'Gold thread': (.48,.55),
    'Pearl buttons': (.36,.05), 'Eye sparkle': (.39,0), 'Denim topstitch': (.78,0),
}


def weave_normal():
    """Tileable 96px normal texture shared by three fabrics, in-engine glTF PBR."""
    size = 96
    image = bpy.data.images.new("Saina | Cotton weave normal", width=size,height=size, alpha=False)
    image.colorspace_settings.name = 'Non-Color'
    repeat = 8 * math.tau
    pixels=[]
    for iy in range(size):
        for ix in range(size):
            x,y = (ix+.5)/size, (iy+.5)/size
            wx=math.sin(repeat*x+.27*math.sin(2*repeat*y))
            wy=math.sin(repeat*y+.31*math.sin(2*repeat*x))
            v=Vector((-.125*wx,-.140*wy,1)).normalized()
            pixels.extend((v.x*.5+.5,v.y*.5+.5,v.z*.5+.5,1.0))
    image.pixels.foreach_set(pixels)
    image.pack()
    return image


weave=weave_normal()
for obj in sorted(meshes,key=lambda item:item.name != 'Warm skin'):
    sculpt(obj)
    mesh=obj.data
    mat=mesh.materials[0]
    mat.use_nodes=True
    pr=next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    node=mat.node_tree.nodes.new("ShaderNodeVertexColor")
    node.layer_name="SainaPigment"
    node.label="Blender-authored localized surface pigments"
    pr.inputs["Base Color"].default_value=(1,1,1,1)
    mat.node_tree.links.new(node.outputs["Color"],pr.inputs["Base Color"])
    roughness,metallic=MATERIAL[mat.name]
    pr.inputs["Roughness"].default_value=roughness
    pr.inputs["Metallic"].default_value=metallic
    color=mesh.color_attributes.new(name=node.layer_name,type="BYTE_COLOR",domain="POINT")
    for v in mesh.vertices:
        p=obj.matrix_world @ v.co
        color.data[v.index].color=(*painted(mat.name,p),1.0)

    if mat.name in ('White cotton','Mid blue denim','Turquoise headband'):
        uv=mesh.uv_layers.new(name="SainaWeave")
        for lp in mesh.loops:
            p=obj.matrix_world @ mesh.vertices[lp.vertex_index].co
            uv.data[lp.index].uv=(10*p.x+5*p.y,10*p.z)
        uv_node=mat.node_tree.nodes.new("ShaderNodeUVMap")
        uv_node.uv_map=uv.name
        tex=mat.node_tree.nodes.new("ShaderNodeTexImage")
        tex.image=weave
        normal=mat.node_tree.nodes.new("ShaderNodeNormalMap")
        normal.uv_map=uv.name
        normal.inputs["Strength"].default_value=.39 if mat.name=='White cotton' else .6
        mat.node_tree.links.new(uv_node.outputs["UV"],tex.inputs["Vector"])
        mat.node_tree.links.new(tex.outputs["Color"],normal.inputs["Color"])
        mat.node_tree.links.new(normal.outputs["Normal"],pr.inputs["Normal"])


# Keep game rig and original NLA track names; only selected authored meshes/rig export.
rig.data.pose_position="POSE"
bpy.ops.object.select_all(action='DESELECT')
for obj in [rig,*meshes]:
    obj.select_set(True)
bpy.context.view_layer.objects.active=rig
bpy.ops.export_scene.gltf(filepath=str(directory/"saina-3d.glb"),
    export_format="GLB", use_selection=True, export_animation_mode="NLA_TRACKS",
    export_animations=True, export_force_sampling=True, export_rest_position_armature=True,
    export_vertex_color="MATERIAL", export_tangents=True, export_cameras=False, export_lights=False)

# Editable artist scene and an apples-to-apples studio close-up.
rig.data.pose_position="REST"


def look(o,v):
    o.rotation_euler=(Vector(v)-o.location).to_track_quat('-Z','Y').to_euler()


def light(name,xyz,power,size,color):
    bpy.ops.object.light_add(type='AREA',location=xyz)
    obj=bpy.context.object
    obj.name=name
    obj.data.energy=power
    obj.data.shape='DISK'
    obj.data.size=size
    obj.data.color=color
    look(obj,(0,0,1.4))


light('Key', (1.5,-2.7,3.8), 220, 2.7, (1,.82,.64))
light('Fill', (-2,-1.8,2.1), 125, 2.9, (.67,.81,1))
light('Rim', (-.1,1.3,2.8), 160, 2.0, (1,.78,.58))
bpy.ops.object.camera_add(location=(.20,-2.7,1.72))
cam=bpy.context.object
cam.name="Review camera (close-up)"
look(cam,(0,0,1.52))
cam.data.type='ORTHO'
cam.data.ortho_scale=.79
scene.camera=cam
scene.world=bpy.data.worlds.new('Studio World')
scene.world.use_nodes=True
scene.world.node_tree.nodes.get('Background').inputs[0].default_value=(.13,.16,.19,1)
scene.world.node_tree.nodes.get('Background').inputs[1].default_value=.42
scene.render.engine='CYCLES'
scene.cycles.samples=48
scene.cycles.use_denoising=False
scene.render.resolution_x=640
scene.render.resolution_y=640
scene.render.resolution_percentage=100
scene.view_settings.view_transform='AgX'
scene.render.filepath=str(directory/'refined-face.png')
bpy.ops.wm.save_as_mainfile(filepath=str(directory/'Saina-Character.blend'),compress=True)
bpy.ops.render.render(write_still=True)

