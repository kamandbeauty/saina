"""Validate every generated GLB: winding, normals, materials and bounds.

The estate meshes are single sided on purpose (the glTF materials declare
`doubleSided: false`), so a triangle wound the wrong way is invisible in Godot
instead of merely looking odd. A single reversed quad in the writer is enough to
punch a hole in every wall of the estate, which is not something the eye catches
when only one or two props are open. This script is the guard:

    python3 tools/validate_glb.py            # all of assets/3d
    python3 tools/validate_glb.py path.glb

Checks per file:
  * every triangle's winding agrees with its stored normals
  * no NaN/Inf positions or normals
  * no degenerate (zero-area) triangles
  * every primitive points at a real material
  * reported bounds so placement code can be sanity checked
Exit code is 1 when anything fails, so it can gate a build.
"""
import json
import math
import struct
import sys
from pathlib import Path

GENERATED = ["estate-ground.glb", "estate-districts.glb", "estate-props.glb"]


def read_glb(path):
    data = Path(path).read_bytes()
    magic, version, total = struct.unpack_from("<III", data, 0)
    if magic != 0x46546C67:
        raise ValueError("not a GLB: %s" % path)
    offset = 12
    gltf = None
    binary = b""
    while offset < total:
        length, kind = struct.unpack_from("<II", data, offset)
        chunk = data[offset + 8:offset + 8 + length]
        if kind == 0x4E4F534A:
            gltf = json.loads(chunk.decode("utf-8"))
        elif kind == 0x004E4942:
            binary = chunk
        offset += 8 + length + (-length % 4)
    if gltf is None:
        raise ValueError("missing JSON chunk: %s" % path)
    return gltf, binary


def read_accessor(gltf, binary, index):
    accessor = gltf["accessors"][index]
    view = gltf["bufferViews"][accessor["bufferView"]]
    base = view.get("byteOffset", 0) + accessor.get("byteOffset", 0)
    count = accessor["count"]
    kind = accessor["type"]
    component = accessor["componentType"]
    components = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[kind]
    formats = {5120: "b", 5121: "B", 5122: "h", 5123: "H", 5125: "I", 5126: "f"}
    sizes = {5120: 1, 5121: 1, 5122: 2, 5123: 2, 5125: 4, 5126: 4}
    stride = view.get("byteStride") or components * sizes[component]
    fmt = "<" + formats[component] * components
    out = []
    for i in range(count):
        values = struct.unpack_from(fmt, binary, base + i * stride)
        out.append(values[0] if components == 1 else values)
    return out


def sub(a, b):
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def cross(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def dot(a, b):
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def finite(values):
    return all(math.isfinite(v) for v in values)


def validate(path):
    gltf, binary = read_glb(path)
    problems = []
    materials = len(gltf.get("materials", []))
    total_tris = 0
    bad_winding = 0
    degenerate = 0
    non_finite = 0
    bounds = [[math.inf, math.inf, math.inf], [-math.inf, -math.inf, -math.inf]]
    for node in gltf.get("nodes", []):
        if node.get("mesh") is None:
            continue
        for prim in gltf["meshes"][node["mesh"]]["primitives"]:
            material = prim.get("material")
            if material is None or material >= materials:
                problems.append("%s: primitive has no valid material" % node.get("name"))
                continue
            positions = read_accessor(gltf, binary, prim["attributes"]["POSITION"])
            normals = read_accessor(gltf, binary, prim["attributes"]["NORMAL"])
            indices = read_accessor(gltf, binary, prim["indices"])
            for p in positions:
                if not finite(p):
                    non_finite += 1
                else:
                    for axis in range(3):
                        bounds[0][axis] = min(bounds[0][axis], p[axis])
                        bounds[1][axis] = max(bounds[1][axis], p[axis])
            for n in normals:
                if not finite(n):
                    non_finite += 1
            for i in range(0, len(indices) - 2, 3):
                a, b, c = indices[i], indices[i + 1], indices[i + 2]
                pa, pb, pc = positions[a], positions[b], positions[c]
                face = cross(sub(pb, pa), sub(pc, pa))
                length = math.sqrt(dot(face, face))
                total_tris += 1
                if length < 1e-9:
                    degenerate += 1
                    continue
                if dot(face, normals[a]) < 0:
                    bad_winding += 1
    if bad_winding:
        problems.append("%d of %d triangles are wound against their normals"
                        % (bad_winding, total_tris))
    if degenerate:
        problems.append("%d degenerate triangles" % degenerate)
    if non_finite:
        problems.append("%d non-finite vertices/normals" % non_finite)

    name = Path(path).name
    size_kb = Path(path).stat().st_size / 1024
    if problems:
        print("FAIL %-24s %7.1f KB" % (name, size_kb))
        for problem in problems:
            print("     - %s" % problem)
        return False
    print("ok   %-24s %7.1f KB  %6d tris  %3d materials  bounds x[%.1f..%.1f] y[%.1f..%.1f] z[%.1f..%.1f]"
          % (name, size_kb, total_tris, materials,
             bounds[0][0], bounds[1][0], bounds[0][1], bounds[1][1], bounds[0][2], bounds[1][2]))
    return True


def main(argv):
    root = Path(__file__).resolve().parents[1]
    targets = argv[1:] or [str(root / "assets" / "3d" / name) for name in GENERATED]
    ok = True
    for target in targets:
        try:
            ok = validate(target) and ok
        except Exception as error:  # noqa: BLE001 - the report is the point
            print("FAIL %-24s %s" % (Path(target).name, error))
            ok = False
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
