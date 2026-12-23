"""Read-only North Shore GLB audit. Run with Blender in background, see docs/北岸P3C模型检查.md."""

import argparse
from collections import Counter, defaultdict
import hashlib
import json
from pathlib import Path
import struct
import sys

import bpy
import numpy as np


# See district.gd make_asset and survivor.gd model. Two cast files are animals.
LEAVES = {
    "bush01_winter": "bush1_winter", "bush03_winter": "bush3_winter",
    "bush02": "bush2_fall", "tree03": "tree03_fall", "tree04_winter": "tree04_winter",
}
BASE = {"ilya", "mira"}
PEOPLE = BASE | {f"cast_{i:02}_00" for i in range(14) if i not in (6, 12)}
PEOPLE.update(f"cast_12_{i:02}" for i in range(24))
SLOTS = {"head", "pelvis", "hand_l", "hand_r"}


def require(condition, detail):
    if not condition:
        raise ValueError(detail)


def read_glb(path):
    """Check the standalone GLB layout before letting Blender resolve the scene."""
    with path.open("rb") as f:
        magic, version, length, size, tag = struct.unpack("<4sIII4s", f.read(20))
        require(magic == b"glTF" and version == 2 and length == path.stat().st_size,
                "bad GLB header or length")
        require(tag == b"JSON" and size % 4 == 0 and 20 + size <= length, "bad JSON chunk")
        gltf = json.loads(f.read(size))
        require(gltf["asset"]["version"] == "2.0", "expected glTF 2.0")
        require(gltf.get("meshes"), "empty scene")
        buffers = gltf["buffers"]
        require(len(buffers) == 1 and "uri" not in buffers[0], "expected one embedded buffer")
        size, tag = struct.unpack("<I4s", f.read(8))
        start = f.tell()
        n = buffers[0]["byteLength"]
        require(tag == b"BIN\x00" and size % 4 == 0 and n <= size < n + 4 and
                start + size == length, "bad BIN chunk")
        for v in gltf["bufferViews"]:
            offset = v.get("byteOffset", 0)
            require(v["buffer"] == 0 and offset >= 0 and 0 < v["byteLength"] <= n - offset,
                    "bufferView outside BIN")
        images = []
        for im in gltf.get("images", []):
            require("uri" not in im, "expected embedded image")
            view = gltf["bufferViews"][im["bufferView"]]
            f.seek(start + view.get("byteOffset", 0))
            digest = hashlib.sha256(f.read(view["byteLength"])).hexdigest()
            images.append((digest, view["byteLength"]))
        source = source_geometry(f, start, gltf)
    return gltf, images, source


def source_geometry(f, start, gltf):
    """Inspect source indices and flat normals before Blender cleans duplicate faces."""
    def values(index):
        a = gltf["accessors"][index]
        require("sparse" not in a, "unsupported sparse base attribute")
        v = gltf["bufferViews"][a["bufferView"]]
        dtype = np.dtype({5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}[a["componentType"]])
        dim = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
        stride = v.get("byteStride", dim * dtype.itemsize)
        f.seek(start + v.get("byteOffset", 0))
        arr = np.ndarray((a["count"], dim), dtype, buffer=f.read(v["byteLength"]),
                         offset=a.get("byteOffset", 0), strides=(stride, dtype.itemsize))
        require(np.isfinite(arr).all(), "non-finite attribute")
        return arr

    count = duplicated = flat = 0
    invalid_uv = []
    weighted = Counter()
    for node in gltf["nodes"]:
        if "mesh" not in node:
            continue
        for p in gltf["meshes"][node["mesh"]]["primitives"]:
            require(p.get("mode", 4) == 4, "non-triangle primitive")
            attrs = {k: values(i) for k, i in p["attributes"].items()}
            n = len(attrs["POSITION"])
            require(all(len(a) == n for a in attrs.values()), "attribute count differs")
            idx = values(p["indices"]) if "indices" in p else np.arange(n)
            require(idx.size and idx.size % 3 == 0 and idx.max() < n, "invalid index data")
            tri = idx.reshape(-1, 3)
            count += len(tri)
            duplicated += len(tri) - len(np.unique(np.sort(tri, axis=1), axis=0))
            normals = attrs["NORMAL"][tri]
            flat += int((np.ptp(normals, axis=1).max(axis=1) < 1.e-4).sum())
            if "skin" in node:
                bones = gltf["skins"][node["skin"]]["joints"]
                joints, weights = attrs["JOINTS_0"], attrs["WEIGHTS_0"]
                require(joints.max() < len(bones), "joint index out of range")
                require((weights >= 0).all() and np.allclose(weights.sum(axis=1), 1, atol=.001),
                        "invalid skin weights")
                for i, j in enumerate(bones):
                    name = gltf["nodes"][j].get("name")
                    if name in SLOTS:
                        weighted[name] += int(((joints == i) & (weights > .1)).any(axis=1).sum())
            if "material" in p:
                mat = gltf["materials"][p["material"]]
                tex = mat.get("pbrMetallicRoughness", {}).get("baseColorTexture")
                if tex:
                    if f"TEXCOORD_{tex.get('texCoord', 0)}" not in attrs:
                        invalid_uv.append(node.get("name", str(node["mesh"])))
                    texture = gltf["textures"][tex["index"]]
                    require(0 <= texture["source"] < len(gltf["images"]), "bad image reference")
    return dict(source_triangles=count, duplicate_faces=duplicated, flat=flat,
                invalid_uv=invalid_uv, weighted=weighted)


def joint_order(gltf):
    return [gltf["nodes"][i]["name"] for i in gltf["skins"][0]["joints"]]


def geometry(meshes):
    """World coordinates of imported mesh data, before animation and shape keys."""
    triangles = degenerate = missing_material = 0
    points = []
    for obj in meshes:
        mesh = obj.data
        require(len(mesh.vertices) and len(mesh.polygons), "empty mesh " + obj.name)
        vertices = np.empty((len(mesh.vertices), 3), dtype=np.float32)
        mesh.vertices.foreach_get("co", vertices.ravel())
        world = np.asarray(obj.matrix_world, dtype=np.float64)
        xyz = vertices @ world[:3, :3].T + world[:3, 3]
        require(np.isfinite(xyz).all(), "non-finite point in " + obj.name)
        points.append(xyz)
        mesh.calc_loop_triangles()
        tri = np.empty((len(mesh.loop_triangles), 3), dtype=np.int32)
        mesh.loop_triangles.foreach_get("vertices", tri.ravel())
        require(tri.min() >= 0 and tri.max() < len(xyz), "invalid imported index")
        a, b, c = (xyz[col] for col in tri.T)
        degenerate += int(np.count_nonzero(~np.cross(b - a, c - a).any(axis=1)))
        triangles += len(tri)
        missing_material += sum(p.material_index >= len(mesh.materials) or
                                not mesh.materials[p.material_index] for p in mesh.polygons)
    xyz = np.concatenate(points)
    return xyz, dict(triangles=triangles, zero_area=degenerate,
                     no_material=missing_material, size_m=np.ptp(xyz, axis=0).round(6).tolist())


def audit(path, gltf, source, expected_joints):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    # Disable the Blender-only Icosphere otherwise generated for every skeleton.
    result = bpy.ops.import_scene.gltf(filepath=str(path), disable_bone_shape=True)
    require("FINISHED" in result, "Blender import cancelled")
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    require(meshes, "no imported meshes")
    xyz, row = geometry(meshes)
    row.update(source)
    delta = row["source_triangles"] - row["triangles"]
    require(0 <= delta <= row["duplicate_faces"], f"unexpected triangle loss: {delta}")
    require(max(row["size_m"]) > 0, "collapsed model")
    key = path.stem
    if key in LEAVES:
        leaf = path.with_name(LEAVES[key] + ".png")
        bpy.data.images.load(str(leaf))
        row["external"] = leaf.name
    images = [im for im in bpy.data.images if im.type == "IMAGE"]
    require(all(min(im.size) > 0 for im in images), "undecodable image")
    row["max_texture"] = max((max(im.size) for im in images), default=0)
    row["materials"] = len(bpy.data.materials)
    row["animations"] = len(gltf.get("animations", []))
    row["skinned"] = bool(gltf.get("skins"))
    warnings = []
    # A viewport color alone may export as the default pale gray on every part.
    if row["materials"] > 1 and not images and not any(o.data.color_attributes for o in meshes):
        colors = {tuple(m.get("pbrMetallicRoughness", {}).get("baseColorFactor", [1] * 4))
                  for m in gltf["materials"]}
        if len(colors) == 1:
            warnings.append("uniform_base_color")
    if row["duplicate_faces"]:
        warnings.append("duplicate_faces")
    if row["no_material"] and key not in LEAVES:
        warnings.append("unassigned_material")
    if row["zero_area"]:
        warnings.append("zero_area")
    if row["max_texture"] > 1024:
        warnings.append("texture_over_1024")
    if row["triangles"] > 5000:
        warnings.append("over_5000_triangles")
    if max(row["size_m"]) > 20 or max(row["size_m"]) < .02:
        warnings.append("check_source_scale")
    if key in PEOPLE:
        joints = joint_order(gltf)
        require(joints == expected_joints and SLOTS <= set(joints), "incompatible joint order")
        require(all(o.find_armature() for o in meshes), "unbound survivor mesh")
        arm = meshes[0].find_armature()
        head = arm.matrix_world @ arm.data.bones["head"].head_local
        row["top_above_head_m"] = round(float(xyz[:, 2].max() - head.z), 5)
        # Crown at 12 cm below the highest vertex. Includes hair and helmets.
        crown = xyz[xyz[:, 2] >= xyz[:, 2].max() - .12]
        center = (crown.max(axis=0) + crown.min(axis=0)) * .5
        row["crown_xz_m"] = [round(float(center[0] - head.x), 4),
                            round(float(head.y - center[1]), 4)]  # Blender -Y is glTF +Z
        if min(row["weighted"][s] for s in ("hand_l", "hand_r")) < 4:
            warnings.append("weak_hand_binding")
        if row["flat"] < row["source_triangles"] * .1:
            warnings.append("few_flat_triangles")
        if key in BASE:
            require({"Gloves", "Forearm"} <= {m.name for m in bpy.data.materials},
                    "missing first-person material")
    row["warnings"] = warnings
    return row


def emit(tag, payload):
    print(tag, json.dumps(payload, sort_keys=True), flush=True)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("art", type=Path)
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
    root = args.art.resolve()
    paths = sorted(p for p in root.rglob("*") if p.is_file() and p.suffix.lower() == ".glb")
    require(paths, "no GLB files")
    required = PEOPLE | {"watchcap", "ref_m4", "ref_romero"}
    missing = sorted(required - {p.stem for p in paths})
    try:
        expected = joint_order(read_glb(root / "ilya.glb")[0])
    except Exception:
        expected = []  # Report the reference error in its own row and continue the audit.
    counts = Counter(errors=0, imported=0, survivors=0)
    textures = defaultdict(set)
    for path in paths:
        name = path.relative_to(root).as_posix()
        row = {"file": name}
        try:
            gltf, images, source = read_glb(path)
            row.update(audit(path, gltf, source, expected))
            for digest, size in images:
                textures[digest, size].add(name)
            counts["imported"] += 1
            counts["survivors"] += int(path.stem in PEOPLE)
            counts["source_triangles"] += row["source_triangles"]
            counts["imported_triangles"] += row["triangles"]
            counts["zero_area_triangles"] += row["zero_area"]
            counts["external_textures"] += int("external" in row)
            counts.update(row["warnings"])
            if row["invalid_uv"]:
                row["error"] = "invalid base color UV reference"
        except Exception as exc:
            row["error"] = f"{type(exc).__name__}: {exc}"
        if "error" in row:
            counts["errors"] += 1
        emit("NORTH_GLB", row)
    for (digest, size), names in textures.items():
        if len(names) > 1 and size >= 1_000_000:
            emit("NORTH_SHARED", dict(bytes=size, sha256=digest, files=sorted(names)))
    emit("NORTH_RESULT", dict(blender=bpy.app.version_string, files=len(paths),
                              missing=missing, **counts))
    if missing or counts["errors"]:
        sys.exit(1)


if __name__ == "__main__":
    main()
