"""Minimal dependency-free glTF 2.0 / GLB writer used by the Saina art pipeline.

Only what this project needs: one buffer, float positions/normals/colors,
indexed triangles, per-material primitives and a flat node hierarchy.
"""
from __future__ import annotations

import base64
import json
import math
import struct


# ---------------------------------------------------------------- math helpers
def linspace(a, b, n):
    return [a + (b - a) * i / (n - 1) for i in range(n)]


def normalize(v):
    length = math.sqrt(sum(c * c for c in v)) or 1.0
    return tuple(c / length for c in v)


def cross(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def sub(a, b):
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


class Mat4:
    """Column-major 4x4 matrix (glTF convention)."""

    def __init__(self, values=None):
        self.m = list(values) if values else [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]

    @staticmethod
    def translate(x, y, z):
        return Mat4([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, x, y, z, 1])

    @staticmethod
    def scale(x, y=None, z=None):
        y = x if y is None else y
        z = x if z is None else z
        return Mat4([x, 0, 0, 0, 0, y, 0, 0, 0, 0, z, 0, 0, 0, 0, 1])

    @staticmethod
    def rot_y(angle):
        c, s = math.cos(angle), math.sin(angle)
        return Mat4([c, 0, -s, 0, 0, 1, 0, 0, s, 0, c, 0, 0, 0, 0, 1])

    def __mul__(self, other):
        a, b = self.m, other.m
        out = [0.0] * 16
        for col in range(4):
            for row in range(4):
                out[col * 4 + row] = sum(a[k * 4 + row] * b[col * 4 + k] for k in range(4))
        return Mat4(out)

    def point(self, p):
        x, y, z = p
        m = self.m
        return (
            m[0] * x + m[4] * y + m[8] * z + m[12],
            m[1] * x + m[5] * y + m[9] * z + m[13],
            m[2] * x + m[6] * y + m[10] * z + m[14],
        )

    def direction(self, p):
        x, y, z = p
        m = self.m
        return normalize((m[0] * x + m[4] * y + m[8] * z,
                          m[1] * x + m[5] * y + m[9] * z,
                          m[2] * x + m[6] * y + m[10] * z))


# ------------------------------------------------------------------ material
class Material:
    def __init__(self, name, color, roughness=0.8, metallic=0.0, emissive=None, alpha=1.0,
                 vertex_color=True):
        self.name = name
        self.color = tuple(color) + (alpha,) if len(color) == 3 else tuple(color)
        self.roughness = roughness
        self.metallic = metallic
        self.emissive = tuple(emissive) + (1.0,) if emissive and len(emissive) == 3 else emissive
        self.alpha = alpha
        # When COLOR_0 carries the palette, baseColorFactor must stay white or the
        # tint is applied twice and everything turns muddy.
        self.vertex_color = vertex_color


# ------------------------------------------------------------------ geometry
class Primitive:
    """One triangle soup with flat-ish shading via accumulated normals."""

    def __init__(self):
        self.positions = []
        self.normals = []
        self.colors = []
        self.indices = []

    def vertex(self, position, normal, color):
        self.positions.append(tuple(position))
        self.normals.append(normal)
        self.colors.append(tuple(color))
        return len(self.positions) - 1

    def tri(self, a, b, c):
        # Skip degenerate triangles so normals stay meaningful.
        pa, pb, pc = self.positions[a], self.positions[b], self.positions[c]
        n = cross(sub(pb, pa), sub(pc, pa))
        if n[0] * n[0] + n[1] * n[1] + n[2] * n[2] < 1e-12:
            return
        self.indices.extend([a, b, c])

    def quad(self, a, b, c, d, normal, color):
        ia = self.vertex(a, normal, color)
        ib = self.vertex(b, normal, color)
        ic = self.vertex(c, normal, color)
        id_ = self.vertex(d, normal, color)
        self.tri(ia, ib, ic)
        self.tri(ia, ic, id_)

    def box(self, center, size, color, top_color=None, normal_up=True):
        """Axis aligned box. `top_color` paints the roof face a different tone."""
        cx, cy, cz = center
        sx, sy, sz = (s / 2.0 for s in size)
        x0, x1 = cx - sx, cx + sx
        y0, y1 = cy - sy, cy + sy
        z0, z1 = cz - sz, cz + sz
        top = top_color or color
        self.quad((x0, y1, z1), (x1, y1, z1), (x1, y1, z0), (x0, y1, z0), (0, 1, 0), top)
        self.quad((x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1), (0, -1, 0), self.shade(color, .72))
        self.quad((x1, y0, z0), (x1, y1, z0), (x1, y1, z1), (x1, y0, z1), (1, 0, 0), self.shade(color, .95))
        self.quad((x0, y0, z1), (x0, y1, z1), (x0, y1, z0), (x0, y0, z0), (-1, 0, 0), self.shade(color, .85))
        self.quad((x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1), (0, 0, 1), color)
        self.quad((x1, y0, z0), (x0, y0, z0), (x0, y1, z0), (x1, y1, z0), (0, 0, -1), self.shade(color, .9))

    def box_rot(self, center, size, yaw, color, top_color=None):
        """Yaw-rotated box (still axis aligned in local space)."""
        rot = Mat4.rot_y(yaw)
        cx, cy, cz = center
        sx, sy, sz = (s / 2.0 for s in size)
        corners = {}
        for ix in (0, 1):
            for iy in (0, 1):
                for iz in (0, 1):
                    local = (-sx + 2 * sx * ix, -sy + 2 * sy * iy, -sz + 2 * sz * iz)
                    p = rot.point(local)
                    corners[(ix, iy, iz)] = (p[0] + cx, p[1] + cy, p[2] + cz)
        top = top_color or color
        def n(a, b, c, d):
            pa, pb, pc = corners[a], corners[b], corners[c]
            return rot.direction(cross(sub(pb, pa), sub(pc, pa)))
        self.quad(corners[(0, 1, 1)], corners[(1, 1, 1)], corners[(1, 1, 0)], corners[(0, 1, 0)], n((0,1,1),(1,1,1),(1,1,0),(0,1,0)), top)
        self.quad(corners[(0, 0, 0)], corners[(1, 0, 0)], corners[(1, 0, 1)], corners[(0, 0, 1)], n((0,0,0),(1,0,0),(1,0,1),(0,0,1)), self.shade(color, .72))
        self.quad(corners[(1, 0, 1)], corners[(1, 1, 1)], corners[(1, 1, 0)], corners[(1, 0, 0)], n((1,0,1),(1,1,1),(1,1,0),(1,0,0)), self.shade(color, .95))
        self.quad(corners[(0, 0, 0)], corners[(0, 1, 0)], corners[(0, 1, 1)], corners[(0, 0, 1)], n((0,0,0),(0,1,0),(0,1,1),(0,0,1)), self.shade(color, .85))
        self.quad(corners[(0, 0, 1)], corners[(1, 0, 1)], corners[(1, 1, 1)], corners[(0, 1, 1)], n((0,0,1),(1,0,1),(1,1,1),(0,1,1)), color)
        self.quad(corners[(1, 0, 0)], corners[(0, 0, 0)], corners[(0, 1, 0)], corners[(1, 1, 0)], n((1,0,0),(0,0,0),(0,1,0),(1,1,0)), self.shade(color, .9))

    def cylinder(self, base, radius, height, color, segments=16, cap=True, top_radius=None, top_color=None):
        top_radius = radius if top_radius is None else top_radius
        cx, y0, cz = base
        ring_bottom, ring_top = [], []
        for i in range(segments):
            a = math.tau * i / segments
            ca, sa = math.cos(a), math.sin(a)
            ring_bottom.append((cx + ca * radius, y0, cz + sa * radius))
            ring_top.append((cx + ca * top_radius, y0 + height, cz + sa * top_radius))
        for i in range(segments):
            j = (i + 1) % segments
            pa, pb = ring_bottom[i], ring_bottom[j]
            pc, pd = ring_top[j], ring_top[i]
            mid = ((pa[0] + pb[0]) / 2 - cx, 0, (pa[2] + pb[2]) / 2 - cz)
            normal = normalize((mid[0], 0.2 * (radius - top_radius) / max(height, 1e-4), mid[2]))
            # Counter-clockwise seen from outside: bottom-left, bottom-right,
            # top-right, top-left. The previous order was clockwise, so with the
            # GLB's doubleSided=false every barrel was culled in Godot.
            self.quad(pa, pd, pc, pb, normal, color)
        if cap:
            center_top = (cx, y0 + height, cz)
            center_bottom = (cx, y0, cz)
            for i in range(segments):
                j = (i + 1) % segments
                self.tri(self.vertex(center_top, (0, 1, 0), top_color or color),
                         self.vertex(ring_top[j], (0, 1, 0), top_color or color),
                         self.vertex(ring_top[i], (0, 1, 0), top_color or color))
                self.tri(self.vertex(center_bottom, (0, -1, 0), self.shade(color, .7)),
                         self.vertex(ring_bottom[i], (0, -1, 0), self.shade(color, .7)),
                         self.vertex(ring_bottom[j], (0, -1, 0), self.shade(color, .7)))

    def cone(self, base, radius, height, color, segments=16):
        self.cylinder(base, radius, height, color, segments=segments, top_radius=0.001, cap=True)

    def sphere(self, center, radius, color, rings=8, segments=12, squash=1.0):
        cx, cy, cz = center
        grid = []
        for r in range(rings + 1):
            phi = math.pi * r / rings
            row = []
            for s in range(segments):
                theta = math.tau * s / segments
                n = (math.sin(phi) * math.cos(theta), math.cos(phi), math.sin(phi) * math.sin(theta))
                row.append((cx + n[0] * radius, cy + n[1] * radius * squash, cz + n[2] * radius, n))
            grid.append(row)
        for r in range(rings):
            for s in range(segments):
                s2 = (s + 1) % segments
                a, b = grid[r][s], grid[r][s2]
                c, d = grid[r + 1][s2], grid[r + 1][s]
                ia = self.vertex(a[:3], normalize(a[3]), color)
                ib = self.vertex(b[:3], normalize(b[3]), color)
                ic = self.vertex(c[:3], normalize(c[3]), color)
                id_ = self.vertex(d[:3], normalize(d[3]), color)
                self.tri(ia, ib, ic)
                self.tri(ia, ic, id_)

    def dome(self, center, radius, color, segments=16, rings=6):
        """Hemisphere sitting on `center` (base at y)."""
        cx, cy, cz = center
        rows = []
        for r in range(rings + 1):
            phi = (math.pi / 2) * r / rings
            row = []
            for s in range(segments):
                theta = math.tau * s / segments
                n = (math.sin(phi) * math.cos(theta), math.cos(phi), math.sin(phi) * math.sin(theta))
                row.append((cx + n[0] * radius, cy + n[1] * radius, cz + n[2] * radius, n))
            rows.append(row)
        for r in range(rings):
            for s in range(segments):
                s2 = (s + 1) % segments
                a, b = rows[r][s], rows[r][s2]
                c, d = rows[r + 1][s2], rows[r + 1][s]
                self.quad(a[:3], b[:3], c[:3], d[:3], normalize(a[3]), color)

    def plane(self, center, size, color, normal=(0, 1, 0), yaw=0.0):
        cx, cy, cz = center
        sx, sz = size[0] / 2, size[1] / 2
        rot = Mat4.rot_y(yaw)
        pts = [(-sx, 0, -sz), (sx, 0, -sz), (sx, 0, sz), (-sx, 0, sz)]
        world = []
        for p in pts:
            q = rot.point(p)
            world.append((q[0] + cx, q[1] + cy, q[2] + cz))
        # Reverse for an upward (+Y) quad: with the old order every floor tile was
        # culled from above, which is why the estate had to be rendered double sided.
        if normal == (0, 1, 0):
            self.quad(world[3], world[2], world[1], world[0], rot.direction(normal), color)
        else:
            self.quad(world[0], world[1], world[2], world[3], rot.direction(normal), color)

    def arch_window(self, center, width, height, color, recess=0.18, yaw=0.0, glow=None):
        """Rectangular opening with a semicircular head, facing +Z."""
        cx, cy, cz = center
        rot = Mat4.rot_y(yaw)
        half = width / 2
        pts = []
        # left jamb bottom -> top, arc, right jamb.
        pts.append((-half, 0))
        pts.append((-half, height - half))
        steps = 8
        for i in range(steps + 1):
            a = math.pi * i / steps
            pts.append((-math.cos(a) * half, height - half + math.sin(a) * half))
        pts.append((half, height - half))
        pts.append((half, 0))
        world = []
        for x, y in pts:
            q = rot.point((x, y, 0))
            world.append((q[0] + cx, q[1] + cy, q[2] + cz + recess))
        normal = rot.direction((0, 0, 1))
        for i in range(1, len(world) - 1):
            ia = self.vertex(world[0], normal, color)
            ib = self.vertex(world[i], normal, color)
            ic = self.vertex(world[i + 1], normal, color)
            self.tri(ia, ic, ib)
        if glow:
            inner = []
            for x, y in pts:
                q = rot.point((x * .82, (y - (height - half) * (1 - .82)) * .82, 0))
                inner.append((q[0] + cx, q[1] + cy, q[2] + cz + recess * .6))
            for i in range(1, len(inner) - 1):
                ia = self.vertex(inner[0], normal, glow)
                ib = self.vertex(inner[i], normal, glow)
                ic = self.vertex(inner[i + 1], normal, glow)
                self.tri(ia, ic, ib)

    @staticmethod
    def shade(color, factor):
        return (color[0] * factor, color[1] * factor, color[2] * factor)


# ------------------------------------------------------------------- writer
class Scene:
    def __init__(self):
        self.nodes = []           # {"name", "mesh", "translation", "children"}
        self.root_children = []
        self.materials = []       # Material
        self.material_index = {}
        self.meshes = []          # {"name", "primitives": [(Primitive, material_idx)]}
        self.extras = {}

    def material(self, name, color, roughness=0.8, metallic=0.0, emissive=None, alpha=1.0):
        if name in self.material_index:
            return self.material_index[name]
        mat = Material(name, color, roughness, metallic, emissive, alpha)
        self.material_index[name] = len(self.materials)
        self.materials.append(mat)
        return self.material_index[name]

    def node(self, name, parent=None, translation=(0, 0, 0)):
        index = len(self.nodes)
        self.nodes.append({"name": name, "translation": translation, "children": [], "mesh": None})
        if parent is None:
            self.root_children.append(index)
        else:
            self.nodes[parent]["children"].append(index)
        return index

    def add_mesh(self, name, primitives, node=None, translation=(0, 0, 0)):
        """primitives: list of (Primitive, material_name)."""
        materialized = []
        for prim, material_name in primitives:
            if not prim.indices:
                continue
            materialized.append((prim, self.material_index[material_name]))
        if not materialized:
            return None
        mesh_index = len(self.meshes)
        self.meshes.append({"name": name, "primitives": materialized})
        if node is None:
            node = self.node(name)
        self.nodes[node]["mesh"] = mesh_index
        self.nodes[node]["translation"] = translation
        return node

    # -- serialisation ---------------------------------------------------
    def _accessor(self, blob, accessor_list, view_list, target, data, kind, component, count, minmax=None):
        while len(blob) % 4:
            blob.append(0)
        offset = len(blob)
        blob.extend(data)
        view = {"buffer": 0, "byteOffset": offset, "byteLength": len(data)}
        if target:
            view["target"] = target
        view_list.append(view)
        accessor = {"bufferView": len(view_list) - 1, "componentType": component,
                    "count": count, "type": kind}
        if minmax:
            accessor["min"] = list(minmax[0])
            accessor["max"] = list(minmax[1])
        accessor_list.append(accessor)
        return len(accessor_list) - 1

    def to_glb(self):
        blob = bytearray()
        accessors, views = [], []
        gltf_meshes = []
        for mesh in self.meshes:
            primitives = []
            for prim, material_index in mesh["primitives"]:
                flat_pos = []
                for p in prim.positions:
                    flat_pos.extend(p)
                flat_norm = []
                for n in prim.normals:
                    flat_norm.extend(n)
                flat_col = []
                for c in prim.colors:
                    flat_col.extend((c[0], c[1], c[2], 1.0))
                pos_bytes = struct.pack("<%df" % len(flat_pos), *flat_pos)
                norm_bytes = struct.pack("<%df" % len(flat_norm), *flat_norm)
                col_bytes = struct.pack("<%df" % len(flat_col), *flat_col)
                idx_bytes = struct.pack("<%dI" % len(prim.indices), *prim.indices)
                xs = [p[0] for p in prim.positions]
                ys = [p[1] for p in prim.positions]
                zs = [p[2] for p in prim.positions]
                minmax = ((min(xs), min(ys), min(zs)), (max(xs), max(ys), max(zs)))
                a_pos = self._accessor(blob, accessors, views, 34962, pos_bytes, "VEC3", 5126, len(prim.positions), minmax)
                a_norm = self._accessor(blob, accessors, views, 34962, norm_bytes, "VEC3", 5126, len(prim.normals))
                a_col = self._accessor(blob, accessors, views, 34962, col_bytes, "VEC4", 5126, len(prim.colors))
                a_idx = self._accessor(blob, accessors, views, 34963, idx_bytes, "SCALAR", 5125, len(prim.indices))
                primitives.append({
                    "attributes": {"POSITION": a_pos, "NORMAL": a_norm, "COLOR_0": a_col},
                    "indices": a_idx,
                    "material": material_index,
                    "mode": 4,
                })
            gltf_meshes.append({"name": mesh["name"], "primitives": primitives})
        materials = []
        for mat in self.materials:
            entry = {
                "name": mat.name,
                "pbrMetallicRoughness": {
                    "baseColorFactor": [1.0, 1.0, 1.0, mat.alpha] if mat.vertex_color else list(mat.color),
                    "metallicFactor": mat.metallic,
                    "roughnessFactor": mat.roughness,
                },
                "doubleSided": False,
            }
            if mat.alpha < 1.0:
                entry["alphaMode"] = "BLEND"
            if mat.emissive:
                entry["emissiveFactor"] = list(mat.emissive[:3])
            materials.append(entry)
        nodes = []
        for node in self.nodes:
            entry = {"name": node["name"]}
            if node["mesh"] is not None:
                entry["mesh"] = node["mesh"]
            if any(abs(v) > 1e-6 for v in node["translation"]):
                entry["translation"] = list(node["translation"])
            if node["children"]:
                entry["children"] = node["children"]
            nodes.append(entry)
        gltf = {
            "asset": {"version": "2.0", "generator": "Saina art pipeline"},
            "scene": 0,
            "scenes": [{"nodes": self.root_children}],
            "nodes": nodes,
            "meshes": gltf_meshes,
            "materials": materials,
            "accessors": accessors,
            "bufferViews": views,
            "buffers": [{"byteLength": len(blob)}],
            "extras": self.extras,
        }
        json_chunk = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
        while len(json_chunk) % 4:
            json_chunk += b" "
        while len(blob) % 4:
            blob.append(0)
        bin_chunk = bytes(blob)
        total = 12 + 8 + len(json_chunk) + 8 + len(bin_chunk)
        out = bytearray()
        out.extend(struct.pack("<III", 0x46546C67, 2, total))
        out.extend(struct.pack("<II", len(json_chunk), 0x4E4F534A))
        out.extend(json_chunk)
        out.extend(struct.pack("<II", len(bin_chunk), 0x004E4942))
        out.extend(bin_chunk)
        return bytes(out)


def write_glb(scene: Scene, path):
    data = scene.to_glb()
    with open(path, "wb") as handle:
        handle.write(data)
    return len(data)
