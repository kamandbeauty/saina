"""Software preview renderer for the generated GLBs (no GPU, no Godot needed).

Usage:
  python3 preview_3d.py <glb> <out.png> [--yaw 45] [--pitch 30] [--size 900x600]
                        [--node 3] [--zoom 1.0] [--center NODE]
It is intentionally simple: z-buffer rasteriser, flat Lambert shading with a
key light, one rim light and a ground gradient. Good enough to judge shapes,
palette balance and layout before opening Godot.
"""
from __future__ import annotations

import argparse
import json
import math
import struct
import zlib


# ------------------------------------------------------------------ PNG writer
def write_png(path, width, height, rgb):
    raw = bytearray()
    for y in range(height):
        raw.append(0)
        row = rgb[y * width * 3:(y + 1) * width * 3]
        raw.extend(row)

    def chunk(tag, data):
        out = struct.pack(">I", len(data)) + tag + data
        return out + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    header = struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", header)
    png += chunk(b"IDAT", zlib.compress(bytes(raw), 6))
    png += chunk(b"IEND", b"")
    with open(path, "wb") as handle:
        handle.write(png)


# ------------------------------------------------------------------ GLB reading
def load_glb(path):
    data = open(path, "rb").read()
    magic, version, length = struct.unpack("<III", data[:12])
    assert magic == 0x46546C67, "not a GLB"
    offset = 12
    gltf = None
    binary = b""
    while offset < length:
        chunk_len, chunk_type = struct.unpack("<II", data[offset:offset + 8])
        chunk = data[offset + 8:offset + 8 + chunk_len]
        if chunk_type == 0x4E4F534A:
            gltf = json.loads(chunk.decode("utf-8"))
        elif chunk_type == 0x004E4942:
            binary = chunk
        offset += 8 + chunk_len
    return gltf, binary


COMPONENT = {5126: ("f", 4), 5125: ("I", 4), 5123: ("H", 2), 5121: ("B", 1)}
NCOMP = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}


def read_accessor(gltf, binary, index):
    accessor = gltf["accessors"][index]
    view = gltf["bufferViews"][accessor["bufferView"]]
    fmt, size = COMPONENT[accessor["componentType"]]
    n = NCOMP[accessor["type"]]
    start = view["byteOffset"] + accessor.get("byteOffset", 0)
    count = accessor["count"]
    values = struct.unpack_from("<%d%s" % (count * n, fmt), binary, start)
    return [values[i * n:(i + 1) * n] for i in range(count)]


def collect_triangles(path, node_filter=None):
    gltf, binary = load_glb(path)
    materials = []
    for mat in gltf.get("materials", []):
        pbr = mat.get("pbrMetallicRoughness", {})
        base = pbr.get("baseColorFactor", [1, 1, 1, 1])
        emissive = mat.get("emissiveFactor", [0, 0, 0])
        materials.append((base[:3], mat.get("name", ""), emissive, pbr.get("metallicFactor", 0.0)))
    tris = []
    def walk(node_index, parent_matrix, depth=0):
        node = gltf["nodes"][node_index]
        t = node.get("translation", [0, 0, 0])
        local = translate(t)
        matrix = multiply(parent_matrix, local)
        if node_filter is not None and depth == 0 and node_index != node_filter and node_index not in node_filter:
            pass
        elif node.get("mesh") is not None:
            mesh = gltf["meshes"][node["mesh"]]
            for prim in mesh["primitives"]:
                pos = read_accessor(gltf, binary, prim["attributes"]["POSITION"])
                col = read_accessor(gltf, binary, prim["attributes"]["COLOR_0"]) if "COLOR_0" in prim["attributes"] else None
                idx = [v[0] for v in read_accessor(gltf, binary, prim["indices"])]
                mat_index = prim.get("material", 0)
                base, name, emissive, metal = materials[mat_index] if mat_index < len(materials) else ((1, 1, 1), "", (0, 0, 0), 0)
                for i in range(0, len(idx) - 2, 3):
                    a, b, c = idx[i], idx[i + 1], idx[i + 2]
                    pa = apply(matrix, pos[a])
                    pb = apply(matrix, pos[b])
                    pc = apply(matrix, pos[c])
                    colour = (col[a][:3] if col else base)
                    tris.append(((pa, pb, pc), colour, name, emissive, metal))
        for child in node.get("children", []):
            walk(child, matrix, depth + 1)
    for root in gltf["scenes"][gltf.get("scene", 0)]["nodes"]:
        walk(root, identity())
    return gltf, tris


def identity():
    return [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]


def translate(t):
    return [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, t[0], t[1], t[2], 1]


def multiply(a, b):
    out = [0.0] * 16
    for col in range(4):
        for row in range(4):
            out[col * 4 + row] = sum(a[k * 4 + row] * b[col * 4 + k] for k in range(4))
    return out


def apply(m, p):
    x, y, z = p
    return (m[0] * x + m[4] * y + m[8] * z + m[12],
            m[1] * x + m[5] * y + m[9] * z + m[13],
            m[2] * x + m[6] * y + m[10] * z + m[14])


# ------------------------------------------------------------------ renderer
def load_nodes_grouped(path):
    """Return [(node_name, [triangles])] with each node's triangles in local space."""
    gltf, binary = load_glb(path)
    materials = []
    for mat in gltf.get("materials", []):
        pbr = mat.get("pbrMetallicRoughness", {})
        materials.append((pbr.get("baseColorFactor", [1, 1, 1, 1])[:3], mat.get("name", ""),
                          mat.get("emissiveFactor", [0, 0, 0]), pbr.get("metallicFactor", 0.0)))
    groups = []
    for node in gltf["nodes"]:
        if node.get("mesh") is None:
            continue
        mesh = gltf["meshes"][node["mesh"]]
        tris = []
        for prim in mesh["primitives"]:
            pos = read_accessor(gltf, binary, prim["attributes"]["POSITION"])
            col = read_accessor(gltf, binary, prim["attributes"]["COLOR_0"]) if "COLOR_0" in prim["attributes"] else None
            idx = [v[0] for v in read_accessor(gltf, binary, prim["indices"])]
            mat_index = prim.get("material", 0)
            base, name, emissive, metal = materials[mat_index] if mat_index < len(materials) else ((1, 1, 1), "", (0, 0, 0), 0)
            for i in range(0, len(idx) - 2, 3):
                a, b, c = idx[i], idx[i + 1], idx[i + 2]
                colour = (col[a][:3] if col else base)
                tris.append(((pos[a], pos[b], pos[c]), colour, name, emissive, metal))
        groups.append((node.get("name", "node"), tris))
    return gltf, groups


def grid_layout(groups, columns=6, gap=0.35):
    """Place each group side by side on a grid; returns combined triangle list."""
    out = []
    cell_w = cell_d = 0.0
    for _, tris in groups:
        if not tris:
            continue
        xs = [p[0] for tri in tris for p in tri[0]]
        zs = [p[2] for tri in tris for p in tri[0]]
        cell_w = max(cell_w, max(xs) - min(xs))
        cell_d = max(cell_d, max(zs) - min(zs))
    cell_w += gap
    cell_d += gap
    for i, (name, tris) in enumerate(groups):
        if not tris:
            continue
        xs = [p[0] for tri in tris for p in tri[0]]
        zs = [p[2] for tri in tris for p in tri[0]]
        cx = (min(xs) + max(xs)) / 2
        cz = (min(zs) + max(zs)) / 2
        col = i % columns
        row = i // columns
        ox = (col - (columns - 1) / 2) * cell_w
        oz = (row - (len(groups) // columns) / 2) * cell_d
        for (pa, pb, pc), colour, mat_name, emissive, metal in tris:
            out.append((((pa[0] - cx + ox, pa[1], pa[2] - cz + oz),
                         (pb[0] - cx + ox, pb[1], pb[2] - cz + oz),
                         (pc[0] - cx + ox, pc[1], pc[2] - cz + oz)),
                        colour, mat_name, emissive, metal))
    return out


def render(path, out, yaw=42.0, pitch=32.0, width=900, height=600, node=None,
           zoom=1.0, center=None, bg_top=(20, 34, 40), bg_bottom=(10, 14, 18), grid=0):
    if grid:
        gltf, groups = load_nodes_grouped(path)
        tris = grid_layout(groups, columns=grid)
    else:
        gltf, tris = collect_triangles(path, node)
    if not tris:
        raise SystemExit("no triangles")
    ys = [p[1] for tri in tris for p in tri[0]]
    xs = [p[0] for tri in tris for p in tri[0]]
    zs = [p[2] for tri in tris for p in tri[0]]
    if center is None:
        center = ((min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2, (min(zs) + max(zs)) / 2)
    span = max(max(xs) - min(xs), max(zs) - min(zs), 1e-3)
    yaw_r = math.radians(yaw)
    pitch_r = math.radians(pitch)
    cos_y, sin_y = math.cos(yaw_r), math.sin(yaw_r)
    cos_p, sin_p = math.cos(pitch_r), math.sin(pitch_r)
    scale = (min(width, height) * 0.92 / span) * zoom

    def project(p):
        x, y, z = p[0] - center[0], p[1] - center[1], p[2] - center[2]
        # yaw around Y
        rx = x * cos_y - z * sin_y
        rz = x * sin_y + z * cos_y
        # pitch
        ry = y * cos_p - rz * sin_p
        depth = y * sin_p + rz * cos_p
        return (width / 2 + rx * scale, height / 2 - ry * scale, depth)

    # gradient background
    pixels = bytearray(width * height * 3)
    for y in range(height):
        t = y / (height - 1)
        r = int(bg_top[0] * (1 - t) + bg_bottom[0] * t)
        g = int(bg_top[1] * (1 - t) + bg_bottom[1] * t)
        b = int(bg_top[2] * (1 - t) + bg_bottom[2] * t)
        row = bytes((r, g, b)) * width
        pixels[y * width * 3:(y + 1) * width * 3] = row
    depth_buffer = [-1e9] * (width * height)
    light = normalize((0.45, 0.82, 0.36))
    rim = normalize((-0.6, 0.3, -0.7))
    for (pa, pb, pc), colour, mat_name, emissive, metal in tris:
        sa = project(pa)
        sb = project(pb)
        sc = project(pc)
        # normal in view space (approx: use world normal + light in world)
        ux, uy, uz = pb[0] - pa[0], pb[1] - pa[1], pb[2] - pa[2]
        vx, vy, vz = pc[0] - pa[0], pc[1] - pa[1], pc[2] - pa[2]
        nx, ny, nz = uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx
        nl = math.sqrt(nx * nx + ny * ny + nz * nz) or 1e-9
        nx, ny, nz = nx / nl, ny / nl, nz / nl
        lambert = max(0.0, nx * light[0] + ny * light[1] + nz * light[2])
        rimp = max(0.0, nx * rim[0] + ny * rim[1] + nz * rim[2]) * 0.35
        ambient = 0.42 + 0.16 * ny
        shade = ambient + 0.78 * lambert + rimp
        if metal > 0.4:
            shade += 0.18
        r = min(255, int(colour[0] * shade * 255 + emissive[0] * 120))
        g = min(255, int(colour[1] * shade * 255 + emissive[1] * 120))
        b = min(255, int(colour[2] * shade * 255 + emissive[2] * 120))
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
    write_png(out, width, height, pixels)


def normalize(v):
    l = math.sqrt(sum(c * c for c in v)) or 1.0
    return tuple(c / l for c in v)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("glb")
    parser.add_argument("out")
    parser.add_argument("--yaw", type=float, default=42.0)
    parser.add_argument("--pitch", type=float, default=32.0)
    parser.add_argument("--size", default="900x600")
    parser.add_argument("--zoom", type=float, default=1.0)
    parser.add_argument("--node", type=int, default=None)
    parser.add_argument("--camera-z", type=float, default=0.0)
    parser.add_argument("--grid", type=int, default=0)
    args = parser.parse_args()
    w, h = (int(v) for v in args.size.split("x"))
    render(args.glb, args.out, args.yaw, args.pitch, w, h, args.node, args.zoom, grid=args.grid)
    print("wrote", args.out)
