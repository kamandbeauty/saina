"""Compose the estate exactly like saina-estate-3d.gd places it, then render.

This is the art-direction gate: if the composition does not read as one estate
here, it will not read in Godot either. Run from tools/:
    python3 compose_estate.py [out.png]
"""
import math
import sys

import preview_3d
from preview_3d import load_glb, read_accessor, write_png

CELLS = [(2,4),(2,2),(1,1),(3,1),(0,1),(4,3),(3,2),(1,2),(0,0),(4,4),(1,0),(3,0),(4,0),
         (0,3),(4,1),(0,2),(0,4),(1,3),(2,0),(3,4),(2,5),(4,5),(2,3)]
CELL = 4.6


def origin(index):
    col, row = CELLS[index]
    return ((col - 2) * CELL, 0.0, (row - 2.5) * CELL)


def collect(path):
    gltf, binary = load_glb(path)
    materials = []
    for mat in gltf.get("materials", []):
        pbr = mat.get("pbrMetallicRoughness", {})
        materials.append((pbr.get("baseColorFactor", [1, 1, 1, 1])[:3],
                          mat.get("emissiveFactor", [0, 0, 0])))
    nodes = {}
    for node in gltf["nodes"]:
        if node.get("mesh") is None:
            continue
        tris = []
        for prim in gltf["meshes"][node["mesh"]]["primitives"]:
            pos = read_accessor(gltf, binary, prim["attributes"]["POSITION"])
            col = read_accessor(gltf, binary, prim["attributes"]["COLOR_0"])
            idx = [v[0] for v in read_accessor(gltf, binary, prim["indices"])]
            _, emissive = materials[prim.get("material", 0)]
            for i in range(0, len(idx) - 2, 3):
                colour = col[idx[i]][:3]
                tris.append(((pos[idx[i]], pos[idx[i + 1]], pos[idx[i + 2]]), colour, emissive))
        nodes[node.get("name", "")] = tris
    return nodes


def spot(room, slot):
    layout = [(35,45),(120,45),(205,45),(40,155),(200,155)]
    sx, sz = layout[slot % len(layout)]
    return (sx / 220.0 * 4.0 - 2.0, 0.0, sz / 220.0 * 4.0 - 2.0)


def compose():
    ground = collect("assets/3d/estate-ground.glb")
    districts = collect("assets/3d/estate-districts.glb")
    props = collect("assets/3d/estate-props.glb")
    out = []
    for tris in ground.values():
        out.extend(tris)
    for room in range(len(CELLS)):
        key = next((k for k in districts if k.startswith("district_%02d" % room)), None)
        if key is None:
            continue
        ox, _, oz = origin(room)
        out.extend((((a[0] + ox, a[1], a[2] + oz), (b[0] + ox, b[1], b[2] + oz),
                     (c[0] + ox, c[1], c[2] + oz)), col, em)
                   for (a, b, c), col, em in districts[key])
    # one or two props per room, filling the authored slots
    order = [0, 4, 6, 15, 18, 19, 24, 43, 41, 50, 55, 59, 60, 63, 69, 72, 79, 83, 88, 96, 99, 104, 109]
    for room, prop_index in enumerate(order):
        key = next((k for k in props if k.startswith("prop_%03d" % prop_index)), None)
        if key is None:
            continue
        ox, _, oz = origin(room)
        for slot in (1, 4):
            sx, _, sz = spot(room, slot)
            out.extend((((a[0] + ox + sx, a[1], a[2] + oz + sz), (b[0] + ox + sx, b[1], b[2] + oz + sz),
                         (c[0] + ox + sx, c[1], c[2] + oz + sz)), col, em)
                       for (a, b, c), col, em in props[key])
    return out


def render(tris, path, width=1500, height=950, yaw=38.0, pitch=34.0):
    xs = [p[0] for t in tris for p in t[0]]
    ys = [p[1] for t in tris for p in t[0]]
    zs = [p[2] for t in tris for p in t[0]]
    center = ((min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2, (min(zs) + max(zs)) / 2)
    span = max(max(xs) - min(xs), max(zs) - min(zs))
    cy, sy = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
    cp, sp = math.cos(math.radians(pitch)), math.sin(math.radians(pitch))
    scale = min(width, height) * 0.95 / span

    def project(p):
        x, y, z = p[0] - center[0], p[1] - center[1], p[2] - center[2]
        rx, rz = x * cy - z * sy, x * sy + z * cy
        ry, depth = y * cp - rz * sp, y * sp + rz * cp
        return (width / 2 + rx * scale, height / 2 - ry * scale, depth)

    pixels = bytearray(width * height * 3)
    for y in range(height):
        t = y / (height - 1)
        row = bytes((int(58 * (1 - t) + 20 * t), int(84 * (1 - t) + 28 * t), int(98 * (1 - t) + 36 * t))) * width
        pixels[y * width * 3:(y + 1) * width * 3] = row
    depth_buffer = [-1e9] * (width * height)
    light = preview_3d.normalize((0.45, 0.82, 0.36))
    for (pa, pb, pc), colour, emissive in tris:
        sa, sb, sc = project(pa), project(pb), project(pc)
        ux, uy, uz = pb[0] - pa[0], pb[1] - pa[1], pb[2] - pa[2]
        vx, vy, vz = pc[0] - pa[0], pc[1] - pa[1], pc[2] - pa[2]
        nx, ny, nz = uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx
        nl = math.sqrt(nx * nx + ny * ny + nz * nz) or 1e-9
        nx, ny, nz = nx / nl, ny / nl, nz / nl
        lambert = max(0.0, nx * light[0] + ny * light[1] + nz * light[2])
        shade = 0.44 + 0.16 * ny + 0.76 * lambert
        r = min(255, int(colour[0] * shade * 255 + emissive[0] * 110))
        g = min(255, int(colour[1] * shade * 255 + emissive[1] * 110))
        b = min(255, int(colour[2] * shade * 255 + emissive[2] * 110))
        min_x = max(0, int(min(sa[0], sb[0], sc[0])))
        max_x = min(width - 1, int(math.ceil(max(sa[0], sb[0], sc[0]))))
        min_y = max(0, int(min(sa[1], sb[1], sc[1])))
        max_y = min(height - 1, int(math.ceil(max(sa[1], sb[1], sc[1]))))
        if max_x < min_x or max_y < min_y:
            continue
        denom = (sb[1] - sc[1]) * (sa[0] - sc[0]) + (sc[0] - sb[0]) * (sa[1] - sc[1])
        if abs(denom) < 1e-9:
            continue
        for py in range(min_y, max_y + 1):
            for px in range(min_x, max_x + 1):
                w0 = ((sb[1] - sc[1]) * (px - sc[0]) + (sc[0] - sb[0]) * (py - sc[1])) / denom
                w1 = ((sc[1] - sa[1]) * (px - sc[0]) + (sa[0] - sc[0]) * (py - sc[1])) / denom
                w2 = 1 - w0 - w1
                if w0 < -1e-6 or w1 < -1e-6 or w2 < -1e-6:
                    continue
                depth = w0 * sa[2] + w1 * sb[2] + w2 * sc[2]
                di = py * width + px
                if depth > depth_buffer[di]:
                    depth_buffer[di] = depth
                    pixels[di * 3] = r
                    pixels[di * 3 + 1] = g
                    pixels[di * 3 + 2] = b
    write_png(path, width, height, pixels)


if __name__ == "__main__":
    target = sys.argv[1] if len(sys.argv) > 1 else "/tmp/preview/estate_full.png"
    triangles = compose()
    render(triangles, target)
    print("wrote", target, "tris:", len(triangles))
