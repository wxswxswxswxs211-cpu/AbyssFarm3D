"""Offline strand guides for North Coast. Run from the Godot project directory
with Python 3 and NumPy. Inputs are the current Ilya and Mira rest meshes.
Writes paired hair fits and distance indices below NORTH_QA_PROOF only.
"""

import base64
import json
import math
import os
import random
import struct
import sys
import zlib
from math import atan2, cos, pi, sin
from pathlib import Path

import numpy as np

out = Path.cwd()
dest = Path(os.environ["NORTH_QA_PROOF"]).resolve()
assert (out / "art/visage_ilya.glb").is_file() and dest.is_dir()
assert out not in dest.parents and dest != out


def normalize(a):
    return a / np.maximum(1e-15, np.linalg.norm(a, axis=-1, keepdims=True))


def clamp(x):
    return np.maximum(0, np.minimum(x, 1))


def ease(x):
    t = clamp(x)
    return t * t * (3.0 - 2.0 * t)


def mix(x, y, k):
    return x + (y - x) * k


def row(a):
    return np.stack(np.broadcast_arrays(*a), axis=-1)


def dir3(az, polar):
    return row((np.sin(az) * np.sin(polar), np.cos(polar), np.cos(az) * np.sin(polar)))


def angle(a):
    return np.arctan2(a[..., 0], a[..., 2]), np.arccos(np.clip(a[..., 1], -1, 1))


def load_body(name):
    d = (out / "art" / ("visage_" + name + ".glb")).read_bytes()
    length = struct.unpack_from("<I", d, 12)[0]
    g = json.loads(d[20 : 20 + length])

    def get(k, dtype):
        info = g["accessors"][k]
        view = g["bufferViews"][info["bufferView"]]
        return np.frombuffer(
            d, dtype, view["byteLength"] // np.dtype(dtype).itemsize, length + 28 + view["byteOffset"]
        )

    p = g["meshes"][0]["primitives"][0]
    v = get(p["attributes"]["POSITION"], "<f4").astype(float).reshape(-1, 3) * 1000
    c = get(p["attributes"]["COLOR_0"], "<f4").reshape(-1, 4)[:, 2]
    rest = v.copy()
    for j in range(3):
        rest += get(p["targets"][j]["POSITION"], "<f4").reshape(-1, 3) * 500
    f = get(p["indices"], "<u2").reshape(-1, 3).astype(int)
    tri = rest[f[(c[f[:, 0]] == 0) & (rest[f, 1].max(axis=1) > 1546)]]
    return tri


class Skin:
    def __init__(self, name):
        # Two head frames. Keep the origin and reference axes identical
        # for both faces on each frame, including in the root delta map.
        male = name in ("ilya", "chuan")
        self.origin = np.array([0, 1669, -72.0 if male else -64.0])
        self.axis = np.array([80.0, 100.0, 107.0]) if male else np.array([75.0, 100.0, 101.0])
        file = dest / (
            name
            + "_"
            + __import__("hashlib")
            .sha256((out / "art" / ("visage_" + name + ".glb")).read_bytes())
            .hexdigest()[:16]
            + "_fit.npz"
        )
        self.p = 104
        self.r = 53
        if file.is_file():
            self.grid = np.load(file)["grid"]
            return
        tris = (load_body(name) - self.origin) / self.axis
        tris = tris[(tris[:, :, 2].mean(axis=1) < 0.21) | (tris[:, :, 1].mean(axis=1) > -0.16)]
        a, b, c = tris[:, 0], tris[:, 1], tris[:, 2]
        normal = np.cross(b - a, c - a)
        h = np.sum(a * normal, axis=-1)
        na, nb, nc = np.cross(a, b), np.cross(b, c), np.cross(c, a)
        grid = dir3(np.arange(self.p)[:, None] * (2 * pi / self.p), np.linspace(0, 2.76, self.r)[None, :])
        r = grid.reshape(-1, 3)
        lengths = []
        for chunk in np.array_split(r, 40):

            def dot(v, chunk=chunk):
                return (
                    v[:, 0] * chunk[:, 0, None] + v[:, 1] * chunk[:, 1, None] + v[:, 2] * chunk[:, 2, None]
                )

            x, y, z = dot(na), dot(nb), dot(nc)
            t = h / (dot(normal) + 1e-17)
            hits = ((x > -0.000001) & (y > -0.000001) & (z > -0.000001)) | (
                (x < 0.000001) & (y < 0.000001) & (z < 0.000001)
            )
            # Nearest outer cranium (ignore the shell of an ear, lashes and eye recesses).
            t[~hits | (t < 0.70) | (t > 1.32)] = 2.0
            lengths.append(t.min(axis=1))
        length = np.concatenate(lengths)
        length[length > 1.32] = 1.0
        length = np.minimum(length, 1.19)
        length = np.minimum(length, np.where((r[:, 1] < 0) & (abs(r[:, 0]) > 0.84), 1.0, 1.24))
        g = length.reshape(self.p, self.r)
        for _ in range(3):
            h = np.pad(g, ((0, 0), (1, 1)), mode="edge")
            g = 0.44 * g + 0.14 * (np.roll(g, -1, axis=0) + np.roll(g, 1, axis=0) + h[:, 2:] + h[:, :-2])
        self.grid = g
        np.savez(file, grid=g)

    def place(self, d, lift):
        yaw, phi = angle(d)
        x = np.mod(yaw * (self.p / (2.0 * pi)), self.p)
        y = np.minimum((self.r - 1) * phi / 2.76, self.r - 1.001)
        x0 = (x.astype(int)) % self.p
        x1 = (x0 + 1) % self.p
        y0 = y.astype(int)
        u = x - np.floor(x)
        v = y - y0
        w = mix(
            mix(self.grid[x0, y0], self.grid[x1, y0], u),
            mix(self.grid[x0, y0 + 1], self.grid[x1, y0 + 1], u),
            v,
        )
        n = normalize(d / self.axis)
        return self.origin + d * (self.axis * w[..., None]) + n * lift[..., None], n


skins = [Skin("ilya"), Skin("mira")]


def polarhair(yaw):
    # Temple peak, recessed hairline, sideburn, ear notch, then nape.
    x = abs(yaw)
    return (
        np.interp(
            x,
            [
                0,
                0.22,
                0.49,
                0.67,
                0.79,
                0.87,
                0.99,
                1.09,
                1.19,
                1.27,
                1.39,
                1.58,
                1.80,
                2.10,
                2.44,
                2.72,
                pi,
            ],
            [
                1.14,
                1.108,
                1.135,
                1.185,
                1.275,
                1.436,
                1.625,
                1.806,
                1.763,
                1.601,
                1.548,
                1.589,
                1.785,
                2.075,
                2.28,
                2.345,
                2.38,
            ],
        )
        + 0.009 * np.sin(yaw * 11.0 + 0.5)
        + 0.013 * np.sin(yaw * 4.5)
    )


def normals(points, n):
    # Blend the two normals of a ribbon with those of the underlying
    # head. This keeps a broad highlight across several overlapping locks.
    pts = points.reshape(-1, 2, 3)
    right = normalize(pts[:, 1] - pts[:, 0])
    along = normalize(np.gradient(pts.mean(axis=1), axis=0))
    face = normalize(np.cross(right, along))
    flip = (np.sum(face * n, axis=-1) < 0.0)[:, None]
    face = np.where(flip, -face, face)
    projected = normalize(n - along * np.sum(n * along, axis=-1)[:, None])
    normal = normalize(0.6 * projected + 0.4 * face)
    # Very slight rounding between the two edges, not the shiny walls
    # of a tube. Rebuild tangent frames for both bind shapes.
    bend = np.array([-0.095, 0.095])[None, :, None]
    ns = normalize(normal[:, None, :] + right[:, None, :] * bend)
    ts = normalize(np.cross(along[:, None, :], ns))
    return ns.reshape(-1, 3), ts.reshape(-1, 3)


def grid_indices(grid):
    a, b, c, d = grid[:-1, :-1], grid[1:, :-1], grid[1:, 1:], grid[:-1, 1:]
    return np.stack((a, d, c, a, c, b), axis=-1).reshape(-1)


def level_steps(n, k):
    return np.linspace(0, n - 1, k).round().astype(int)


def retain_bends(poses, count, rows):
    """Spend the available samples on curvature, including the change of
    direction where a crown turns into a nearly straight hanging lock.
    Keep both sides of a strip and both fitted heads in the objective.
    """
    if rows >= count:
        return np.arange(count)
    # Shared chord error in XYZ across both fits. Always keep both tips.
    a = np.stack(poses).reshape(2, count, 2, 3).transpose(1, 0, 2, 3).reshape(count, 12)
    anchors = [0, count - 1]
    error = np.zeros(count)
    sections = [(0, count - 1)]
    while len(anchors) < rows:
        for left, right in sections:
            n = right - left
            if n <= 1:
                continue
            t = np.arange(1, n)[:, None] / n
            linear = a[left] * (1.0 - t) + a[right] * t
            delta = a[left + 1 : right] - linear
            # Keep some control of the width and the longitudinal UV
            # where the locks feather. Near-collinear spans still split.
            error[left + 1 : right] = (
                np.sum(delta**2, axis=1) + (t[:, 0] * (1 - t[:, 0]) * n * 0.00053) ** 2
            )
        best = int(error.argmax())
        where = int(np.searchsorted(anchors, best))
        sections = [(anchors[where - 1], best), (best, anchors[where])]
        anchors.insert(where, best)
        error[best] = 0.0
    return np.array(anchors)


class Sheets:
    def __init__(self):
        self.count = 0
        self.layers = [[], [], []]
        self.fields = []
        self.atlas = []

    def add(self, shapes, surface, norms, uv, filament, colors, skip, extent):
        k = len(uv)
        stack = np.arange(self.count, self.count + k).reshape(surface)
        self.count += k
        self.layers[0].append(grid_indices(stack))
        records = [stack, None, None]
        for j in (1, 2):
            if skip[j - 1]:
                continue
            rows, cols = extent[j - 1]
            if stack.shape[1] == 2:
                records[j] = stack[retain_bends(shapes, len(stack), rows)]
            else:
                records[j] = stack[level_steps(len(stack), rows)][:, level_steps(stack.shape[1], cols)]
            self.layers[j].append(grid_indices(records[j]))
        self.atlas.append((stack, records))
        self.fields.append([*shapes, *norms[0], *norms[1], uv, filament, colors])

    def hold_outline(self):
        # Preserve projecting locks when decimating. Use an even set of
        # view directions so the braid and the bun keep their length as
        # the actor turns. Take the union of anchors from both fits.
        import itertools

        axis = np.array(list(itertools.product([-1, 0, 1], repeat=3)), float)
        t = np.arange(233) + 0.5
        sample = dir3(t * 2.3999632297, np.arccos(1.0 - t / 116.5))
        rays = np.concatenate((normalize(axis), sample)).T
        for level, tolerance in ((1, 0.00122), (2, 0.0039)):
            used = np.unique(np.concatenate(self.layers[level]))
            preserve = []
            for pose in range(2):
                positions = np.concatenate([plane[pose] for plane in self.fields])
                points = positions @ rays
                high = points.max(axis=0)
                loss = high - points[used].max(axis=0)
                preserve.extend(np.argmax(points[:, loss > tolerance], axis=0).tolist())
            pins = np.unique(preserve).astype(int)
            # Rebuild only affected strips. Never stretch a triangle from
            # the last point of one strip to the first of its neighbour.
            if not len(pins):
                continue
            result = []
            for stack, records in self.atlas:
                part = pins[(pins >= stack[0, 0]) & (pins <= stack[-1, -1])]
                grid = records[level]
                if len(part) > 0 and stack.shape[1] == 2:
                    if grid is None:
                        grid = stack[level_steps(len(stack), 3)]
                    required = (part - stack[0, 0]) // 2
                    rows = (grid[:, 0] - stack[0, 0]) // 2
                    grid = stack[np.union1d(rows, required)]
                if grid is not None:
                    result.append(grid_indices(grid))
            self.layers[level] = result


def export(name, plates):
    data = bytearray()
    info = {"targetNames": ["Mira"]}
    mesh = {"name": name, "primitives": [], "weights": [0.0], "extras": info}
    meta = {
        "asset": {"version": "2.0", "generator": "North Coast / strand guide bake"},
        "nodes": [{"mesh": 0, "name": name}],
        "scenes": [{"nodes": [0]}],
        "scene": 0,
        "accessors": [],
        "bufferViews": [],
        "buffers": [],
        "meshes": [mesh],
    }

    def attr(buffer, code="VEC3", fmt=5126):
        assert np.isfinite(buffer).all()
        typ = {5126: "<f4", 5123: "<u2", 5121: "u1"}[fmt]
        payload = buffer.astype(typ).tobytes()
        while len(data) % 4:
            data.extend(b"\x00")
        view = {"buffer": 0, "byteOffset": len(data), "byteLength": len(payload)}
        entry = {
            "bufferView": len(meta["bufferViews"]),
            "count": len(buffer),
            "componentType": fmt,
            "type": code,
        }
        if code == "VEC3":
            entry.update(min=buffer.min(axis=0).tolist(), max=buffer.max(axis=0).tolist())
        if fmt == 5121:
            entry["normalized"] = True
        data.extend(payload)
        meta["accessors"].append(entry)
        meta["bufferViews"].append(view)
        return len(meta["accessors"]) - 1

    totals = np.zeros(3, dtype=int)
    for group, batch in enumerate(plates):
        batch.hold_outline()
        assert 0 < batch.count < 65535
        base, woman, n, t, nn, tn, uv, hair, colors = [np.concatenate(xs) for xs in zip(*batch.fields)]
        frame = np.concatenate((t, np.ones((len(t), 1))), axis=1)
        channels = {
            "POSITION": attr(base),
            "NORMAL": attr(n),
            "TANGENT": attr(frame, "VEC4"),
            "TEXCOORD_0": attr(uv, "VEC2"),
            "TEXCOORD_1": attr(hair, "VEC2"),
            "COLOR_0": attr(np.rint(colors * 255.0), "VEC4", 5121),
        }
        target = {"POSITION": attr(woman - base), "NORMAL": attr(nn - n), "TANGENT": attr(tn - t)}
        streams = [np.concatenate(arr).astype(int).reshape(-1, 3) for arr in batch.layers]
        for lod, inds in enumerate(streams):
            assert inds.max() < len(base) and inds.min() >= 0
            totals[lod] += len(inds)
            if lod == 0:
                continue
            # Godot uses the opposite winding convention to glTF.
            values = inds[:, [0, 2, 1]].astype("<i4").tobytes()
            coded = base64.b64encode(zlib.compress(values, 9)).decode("ascii")
            info[f"strand{group}{lod}"] = [len(values), coded]
        info[f"points{group}"] = int(batch.count)
        mesh["primitives"].append(
            {
                "attributes": channels,
                "targets": [target],
                "indices": attr(streams[0].reshape(-1), "SCALAR", 5123),
            }
        )
    while len(data) % 4:
        data.extend(b"\x00")
    meta["buffers"] = [{"byteLength": len(data)}]
    header = json.dumps(meta, separators=(",", ":")).encode()
    header += b" " * (-len(header) % 4)
    result = (
        struct.pack("<4sIII4s", b"glTF", 2, 28 + len(header) + len(data), len(header), b"JSON")
        + header
        + struct.pack("<I4s", len(data), b"BIN\0")
        + data
    )
    (dest / (name + ".glb")).write_bytes(result)
    print(
        name, "points", *[k.count for k in plates], "triangles", *totals, "bytes", len(result), flush=True
    )


# For each cut construct paired guide strips on the two fitted skulls; one
# mesh and index stream, with a morph for the female head. Geometry in mm.
class Groom:
    def __init__(self, cut):
        self.cut = cut
        self.gen = random.Random(7113 + cut * 175)
        self.r = self.gen.uniform
        self.base = [[], []]
        self.tc = []
        self.c = []
        self.ribbons = []
        self.frayed = set()
        self.combed = set()
        self.foundation = set()

    def guide(self, points, normals, w, shade, delta=0.0, feather=0.0):
        self.ribbons.append((w, delta, normals))
        count = points[0].shape[0]
        t = np.linspace(0.0, 1.0, count)
        # A card has a real strand pattern along V. Vary texture span for the width.
        seed = self.r(0.0, 1.0)
        roll = self.r(-0.33, 0.33)
        ulen = np.clip(w * 0.0086, 0.046, 0.351)
        start = self.r(0.013, 0.976 - ulen)
        left = np.array([-1.0, 1.0])[None, :, None]
        shape = 1.0 - (0.32 + feather * 0.289) * t**3 - 0.228 * (1 - t) ** 4
        if len(self.ribbons) - 1 in self.frayed:
            # A rounded root as each strand leaves the forehead.
            shape *= 0.28 + 0.72 * ease(t * 3.6)
        if len(self.ribbons) - 1 in self.combed:
            # Root widths of 13-20 mm made a dark sawtooth at the temple.
            # Each guide now emerges as a point and reaches full width only
            # after it has swept back into the denser mass of hair.
            shape *= .072 + .928 * ease(t * 5.14)
        if len(self.ribbons) - 1 in self.foundation:
            shape *= (1.0 - .931 * ease((t - .658) / .342))
        if self.cut in (1, 2, 5, 9) and count > 8:
            shape = shape * (1.0 - (0.344 if w > 23 else 0.524) * t**5)
        for j, (sp, n) in enumerate(zip(points, normals)):
            axis = normalize(np.gradient(sp, axis=0))
            horizontal = normalize(np.cross(axis, n))
            for i in range(1, count):
                if np.dot(horizontal[i], horizontal[i - 1]) < 0:
                    horizontal[i] *= -1
            across = np.cross(horizontal, axis)
            turn = roll * 0.44 + delta + 0.27 * np.sin(t * 3.1 + seed * 5.8)
            strands = horizontal * np.cos(turn[:, None]) + across * np.sin(turn[:, None])
            side = strands * (shape * w * 0.5)[:, None]
            a = sp[:, None, :] + left * side[:, None, :]
            self.base[j].append(a.reshape(-1, 3) * 0.001)
        c = np.zeros((2 * count, 4))
        c[:, 0] = np.tile([0, 1], count)
        c[:, 1] = np.repeat(t, 2)
        c[:, 2] = np.clip(shade, 0, 1)
        c[:, 3] = seed * 0.78 + 0.11
        self.c.append(c)
        self.tc.append(np.stack([start + ulen * c[:, 0], 0.022 + 0.97 * c[:, 1]], axis=1))

    def follow(self, d, lift, width, shade, roll=0, feather=0.0):
        curves = []
        norms = []
        for skin in skins:
            p, n = skin.place(d, lift)
            curves.append(p)
            norms.append(n)
        self.guide(curves, norms, width, shade, roll, feather)

    def inner(self):
        # Narrow undercoat finishes at the actual peak in front of the ear.
        # Mapped over the skin once. Long styles cover it without stacked shells.
        self.ribbons.append(None)
        N = 86
        M = 20
        phi = np.linspace(0.001, 1.0, M)
        az = np.linspace(-pi, pi, N + 1)
        base = az[:, None] + 0.129 * (1.0 - phi)[None, :] * np.sin(az[:, None] * 2.1)
        polar = polarhair(az)[:, None] * phi[None, :]
        polar -= phi[None, :] ** 3 * (0.027 + 0.012 * np.cos(base * 8.1))
        xyz = dir3(base, polar)
        height = (
            2.94
            + 3.22 * (1.0 - ease((phi[None, :] - 0.61) * 3.5))
            - 0.26 * np.cos(base * 11.0)
            + 2.27 * ease((abs(base) - 0.5) * 2.0) * ease((1.77 - abs(base)) * 3.2) * phi[None, :] ** 1.36
        )
        height += 0.5 * np.sin(0.47 + polar * 6.0 + base * 3.5)
        for j, skin in enumerate(skins):
            a, _n = skin.place(xyz, height)
            self.base[j].append(a.reshape(-1, 3) * 0.001)
        uv = np.zeros((N + 1, M, 2))
        uv[:, :, 0] = np.linspace(0.01, 0.99, N + 1)[:, None]
        uv[:, :, 1] = 0.12 + phi * 0.818
        self.tc.append(uv.reshape(-1, 2))
        c = np.zeros((N + 1, M, 4))
        c[:, :, 0] = 0.5
        c[:, :, 1] = phi
        c[:, :, 2] = 0.33
        c[:, :, 3] = 0.41
        self.c.append(c.reshape(-1, 4))
        # Thin growth at the three vulnerable transitions.
        for w in range(68):
            az = (w / 68 * 2.0 - 1) * pi + self.r(-0.043, 0.043)
            t = np.linspace(0, 1, 5)
            aa = az + math.copysign(1, az) * self.r(-0.09, 0.22) * t
            end = polarhair(aa[-1]) + self.r(-0.008, 0.037) + 0.047 * ease((abs(az) - 1.13) * 2.0)
            p = mix(end - self.r(0.18, 0.34), end, t)
            self.follow(
                dir3(aa, p),
                self.r(1.6, 2.9) + np.sin(t * pi) * 0.9,
                self.r(3.0, 11.1),
                self.r(0.26, 0.48),
                0.03,
                1.0,
            )

    def sweep(self):
        cut = self.cut
        # Crown => nape and temples, with offset layering rather than a ring of equal locks.
        vol = [3, 7, 8, 5, 6, 7, 8, 10, 6, 9][cut]
        for layer in range(3 if cut != 0 else 2):
            N = [65, 56, 41][layer]
            for i in range(N):
                air = (i + self.r(-0.47, 0.47)) / N * 2 * pi - pi
                if cut in [1, 4, 5] and abs(air) < 0.776:
                    continue
                if cut in [2, 6, 8, 9] and abs(air) < 1.12:
                    continue
                t = np.linspace(0.0, 1.0, (10, 8, 6)[layer])
                reach = polarhair(air) + self.r(-0.092, 0.023)
                if 1.2 < abs(air) < 2.55:
                    reach -= 0.039 * ease((2.55 - abs(air)) * 2.3)
                    if layer and (layer == 2 or i % 3):
                        self.frayed.add(len(self.ribbons))
                if abs(air) < 0.7:
                    reach -= 0.093 if cut == 0 else 0.033
                root = self.r(0.12, 0.46) if layer == 0 else self.r(0.43, 0.79) * reach
                side = np.sign(air)
                turn = self.r(0.16, 0.35) * side
                if cut == 3:
                    turn = side * self.r(0.42, 0.60)
                if cut in (1, 4, 5) and abs(air) < 1.35 and root > 0.7:
                    turn *= 0.33
                yaw = air - turn * (1.0 - t) + self.r(-0.075, 0.075) * np.sin(t * pi)
                th = mix(root, reach, t)
                h = (
                    vol
                    * self.r(0.74, 1.04)
                    * (0.66 + 0.31 * layer)
                    * (0.16 + 0.84 * np.sin(t * 2.72) ** 0.71)
                )
                h += self.r(1.0, 2.0) + 0.86 * layer * t
                if cut == 0:
                    h *= 0.78
                if cut in (3, 7, 8):
                    # Recess the mass that runs from the crown toward the
                    # face behind the strands pulled in the other direction.
                    h *= .676 - .354 * ease(t)
                    th -= (.052 + .061 * (abs(air)<1.46)) * ease(t)
                    # Anchor each sample to its own azimuth, including both
                    # edges of the lock. A chord from the recessed forehead
                    # to the lower temple previously strayed onto bare skin.
                    half = .123 * (1.0 - layer * .22)
                    border = np.minimum.reduce([polarhair(yaw + k * half) for k in (-1., 0., 1.)]) - .074
                    over = th - border
                    th -= .5 * (over + np.hypot(over, .034))
                    self.foundation.add(len(self.ribbons))
                self.follow(
                    dir3(yaw, th),
                    h,
                    self.r(13.0, 23.0) * (1.0 - layer * 0.22),
                    self.r(0.29, 0.66) + 0.057 * layer,
                    self.r(-0.3, 0.3),
                    layer / 2.0,
                )

    def crop(self):
        cut = self.cut
        t = np.linspace(0, 1, 10)
        if cut == 1:
            # Lift all clumps off the hairline into swept overlapping fans.
            # Follow the head in sagittal sections so the crown never pinches.
            for layer, count in enumerate([52, 42, 39, 28]):
                for i in range(count):
                    x = mix(-0.818, 0.82, (i + self.r(0.02, 0.97)) / count)
                    side = -1 if x < -0.57 else 1
                    p = polarhair(x) + self.r(-0.091, -0.012)
                    if layer > 0:
                        p -= self.r(0.06, 0.43)
                    pitch0 = atan2(cos(x) * sin(p), cos(p))
                    az0 = np.arcsin(sin(x) * sin(p))
                    length = self.r(1.16, 1.9) * (1.0 - 0.194 * abs(x))
                    az = (
                        az0
                        + 0.255 * np.sin(pi * t * 0.82) * (1.0 - abs(x) ** 2)
                        + side * (0.23 + 0.044 * layer) * ease(t)
                    )
                    az -= 0.174 * ease(t * 1.62) ** 3
                    pitch = pitch0 - t * length - 0.057 * np.sin(t * 4.39)
                    h = self.r(14.0, 22.0) * (0.79 + 0.137 * layer) * (1.0 - 0.715 * abs(x) ** 1.83)
                    h = (
                        1.43
                        + layer * 1.147
                        + h * (0.088 + 0.912 * np.sin(t * pi) ** 0.59) * (1.0 + 0.28 * np.cos(t * pi))
                    )
                    h += self.r(-1.0, 2.0) * np.sin(t * pi) * np.sin(t * 5.18 + x * 11.44)
                    d = row((np.sin(az), np.cos(az) * np.cos(pitch), np.cos(az) * np.sin(pitch)))
                    self.follow(
                        d,
                        h,
                        self.r(10.0, 19.0) * (1 - 0.103 * layer),
                        self.r(0.37, 0.74),
                        self.r(-0.38, 0.25),
                        0.85,
                    )
            return
        for layer in range(3):
            for i in range(34):
                a = self.r(-0.88, 0.88)
                b = a + self.r(-0.21, 0.08) - (0.35 if cut == 1 else 0.22)
                start = self.r(0.99, 1.16) if layer == 0 else self.r(0.49, 1.09)
                end = self.r(-0.01, 0.62)
                pitch = mix(start, -end, t)
                x = mix(a, b, ease(t)) + 0.092 * np.sin(t * 3.2)
                if cut == 4:
                    x += 0.31 * np.sin(t * 2.72)
                h = self.r(14.0, 24.0) * (0.74 + 0.16 * layer) * (0.32 + 0.68 * np.sin(t * 3.09) ** 0.62)
                h *= 1.0 - 0.58 * x**2
                h -= 6.0 * (1.0 - t) ** 6
                if cut == 4:
                    h *= 1.19
                self.follow(
                    row((np.sin(x), np.cos(x) * np.cos(pitch), np.cos(x) * np.sin(pitch))),
                    h,
                    self.r(7.0, 16.0) * (1.0 - layer * 0.19),
                    self.r(0.44, 0.8),
                    self.r(-0.27, 0.27),
                )
        # layered fringe -- short tousled, off-centre part or curtains
        for layer in range(3):
            for i in range(37):
                u = (i + self.r(-0.55, 0.55)) / 37.0
                a = 1.62 * (u - 0.5) - 0.115
                side = -1.0 if a < (-0.36 if cut == 4 else 0.06) else 1.0
                start = a - 0.31 if cut == 1 else a * 0.69 + (-0.16 if cut == 4 else 0.018)
                if cut == 4:
                    a += side * 0.155
                if cut == 5:
                    a += side * 0.24
                end = polarhair(a) + self.r(0.035, 0.235)
                end += 0.057 * cos(8.0 * a + 1.0) + layer * 0.034
                if cut == 4:
                    end -= 0.13
                if cut == 5:
                    end += 0.10
                end = min(end, 1.527 if abs(a) < 0.8 else 1.66)
                p = mix(self.r(0.18, 0.82), end, t)
                yaw = mix(start, a, t**1.6) + self.r(-0.086, 0.063) * np.sin(t * 4.0)
                flare = self.r(0.026, 0.112) * t**4
                if cut == 1:
                    yaw += 0.03 * np.sin(t * 2.4) + 0.29 * t**2.7 + 0.19 * t**3 * np.cos(a * 3.0)
                yaw += side * flare
                h = (
                    self.r(13.0, 22.0)
                    * (0.83 + 0.24 * layer)
                    * (0.2 + 0.8 * np.sin(0.09 + t * 2.76) ** 0.8)
                )
                h *= 1.0 - 0.52 * (abs(a) ** 2)
                h += self.r(-2.0, 3.0) * t**2
                if cut == 1:
                    h *= 0.76 + 0.13 * np.cos(pi * t)
                if cut == 4:
                    h += 7.0 * np.sin(t * 2.97)
                self.follow(
                    dir3(yaw, p),
                    h,
                    self.r(7.0, 18.0) * (1.0 - layer * 0.27),
                    self.r(0.40, 0.76),
                    self.r(-0.64, 0.64),
                    1.0,
                )

    def lengths(self):
        cut = self.cut
        shift = [0.0, 0.0, 0.282, 0.0, 0.0, 0.0, 0.14, 0.0, -0.25, -0.237][cut]
        for layer, N in enumerate([67, 59, 42]):
            for i in range(N):
                side = -1.0 if i % 2 == 0 else 1.0
                u = (i // 2 + 0.35 + self.r(-0.48, 0.48)) / float(N // 2)
                s = clamp(u)
                back = ease((s - 0.42) * 2)
                # Part starts front and runs over crown. Blow-dried roots turn toward each ear.
                angle0 = mix(0.951, -1.57, s**1.148) + self.r(-0.055, 0.06)
                angle0 = min(angle0, 1.084)
                x = shift * (1.0 - back) + self.r(-0.165, 0.11)
                p0 = np.array([sin(x), cos(x) * cos(angle0), cos(x) * sin(angle0)])
                az = side * (0.834 + s * 2.491 + self.r(-0.048, 0.039))
                n0 = dir3(az, 1.26 + self.r(0.03, 0.26))
                t = np.linspace(0.0, 1.0, 11)
                d = normalize(mix(p0, n0, t[:, None]))
                d[:, 2] += max(0, 0.4 - s) * 0.18 * np.sin(t * pi)
                d[:, 1] += max(0, 0.4 - s) * 0.29 * np.sin(t * pi)
                d = normalize(d)
                phase = self.r(0, 6.28)
                root = self.r(10.0, 17.0) + layer * 4.0
                h = 1.0 + root * (0.2 + 0.62 * ease(t * 2.5))
                h += np.sin(t * 5.0 + phase) * 1.3
                w = self.r(14.0, 23.0) * (1.0 - 0.22 * layer)
                if cut in (2, 9):
                    w *= 1.29 - 0.084 * layer
                end = (
                    self.r(173, 220)
                    if cut == 2
                    else self.r(91, 122)
                    if cut == 6
                    else self.r(238, 286)
                    if cut == 9
                    else self.r(52, 84)
                )
                if layer == 2:
                    end *= self.r(0.65, 1.11)
                if cut == 2:
                    end += 25 * back + 11 - 29 * ease((0.23 - s) * 4.0)
                if cut == 9:
                    end += 14.0 + 18.0 * sin(3.1 * s) - 25.0 * ease((0.16 - s) * 6.0) - 18.0 * layer
                if s < 0.084 or (s < 0.211 and layer > 0):
                    self.frayed.add(len(self.ribbons))
                    w *= 0.683
                if cut == 6:
                    end += 22 * (1 - back)
                f = np.linspace(0.10, 1.0, 9)
                shapes = []
                norms = []
                wave = self.r(-4.0, 5.0) + (7.0 if cut == 9 else 1.4 if cut == 2 else 0.0)
                for skin in skins:
                    p, n = skin.place(d, h)
                    start = p[-1]
                    radial = np.array([sin(az), 0.0, cos(az)])
                    toward = np.cross([0.0, 1.0, 0.0], radial) * side
                    sag = np.sin(f * pi) * self.r(0.92, 1.02)
                    width = (
                        1.0
                        + wave * np.sin(5.6 * f + phase)
                        + sag * 4.0
                        - (16.0 if cut == 6 else 9.0) * (f**3)
                    )
                    turn = (15.0 + 13.0 * (1.0 - back)) * ease(f * 1.48) - 9.0 * f**4
                    if cut == 9:
                        turn += np.sin(f * 8.25 - 1.3 * s) * 13.6 * f - 12.0 * ease((f - 0.62) * 3.5) * (
                            1.0 - back
                        )
                    if cut == 2 and side > 0:
                        turn += 13.0 * np.sin(f * 2.46) * (1.0 - back)
                    if cut == 2:
                        turn += 9.0 * np.sin(f * 5.59 + 0.21) - 1.2 * f * f
                    q = start + (radial * width[:, None]) + (toward * turn[:, None])
                    q[:, 0] += side * np.sin(5.8 * f + phase) * 3.6 * f
                    q[:, 2] -= np.sin(5.8 * f + phase) * 6.2 * f
                    q[:, 1] -= f * end
                    q[:, 2] -= max(0, end - 95.0) * f**3 * (0.094 if cut == 2 else 0.2)
                    if cut in (2, 9):
                        q[:, 2] += 15.0 * (1.0 - back) * f**1.5
                    if cut == 9:
                        # Let gravity take the long layer behind the shoulders.
                        low = ease((1550.0 - q[:, 1]) * 0.0092)
                        q[:, 2] -= (24.0 + 39.0 * ease((0.72 - s) * 4.0)) * low
                        q[:, 0] += side * (8.0 + 6.0 * sin(5.0 * s)) * low
                    full = np.vstack([p, q])
                    if cut in (2, 9):
                        for j in range(4):
                            full[7:16] = (full[6:15] + full[7:16] * 2 + full[8:17]) * 0.25
                    shapes.append(full)
                    norms.append(np.vstack([n, np.tile(radial, (len(q), 1))]))
                self.guide(shapes, norms, w, self.r(0.36, 0.8), self.r(-0.32, 0.32), layer / 2.0)

    def wisps(self):
        cut = self.cut
        # Independent short strands soften the temporal triangles and fringe.
        for i in range(104 if cut else 64):
            a = self.r(-1.29, 1.29)
            if abs(a) < 0.90 and cut in [1, 4, 5]:
                continue
            side = 1.0 if a > 0 else -1.0
            p = polarhair(a)
            t = np.linspace(0.0, 1.0, 6)
            bend = self.r(0.025, 0.121) * side
            start = p + self.r(0.006, 0.048)
            th = mix(start, p - self.r(0.14, 0.35), t)
            y = a + bend * t + side * 0.02 * np.sin(pi * t)
            h = 0.45 + self.r(0.3, 2.0) * t + (1.0 + 4.0 * (cut != 0)) * np.sin(t * 2.6)
            self.follow(dir3(y, th), h, self.r(1.1, 4.3), self.r(0.28, 0.74), self.r(-0.38, 0.38), 1.0)
        if cut == 4:
            for j in range(62):
                t = np.linspace(0.0, 1.0, 8)
                a = self.r(-0.85, 0.85)
                length = self.r(0.08, 0.21)
                az = a + t**1.35 * (np.sign(a + 0.28) * self.r(0.08, 0.3))
                p = mix(self.r(0.32, 0.7), min(1.56, polarhair(a) + length), t)
                lift = self.r(12.0, 19.0) * (0.3 + 0.7 * np.sin(pi * t * 0.916) ** 0.8)
                self.follow(
                    dir3(az, p), lift, self.r(0.68, 3.8), self.r(0.40, 0.87), self.r(-0.7, 0.7), 1.0
                )
        if cut == 0:
            return
        N = 73 if cut in [2, 6, 9] else 28
        for i in range(N):
            side = 1.0 if i % 2 else -1.0
            a = side * self.r(0.59, 1.05)
            t = np.linspace(0.0, 1.0, 12)
            shift = self.r(0.03, 0.23) * side
            y = mix(a - shift, a, t)
            p = mix(self.r(0.84, 1.05), self.r(1.32, 1.47), t)
            h = self.r(3.6, 12.6) * (1.0 + 0.3 * np.sin(t * 5.2))
            if cut in [1, 4, 5]:
                h *= 0.5
            f = np.linspace(0.1, 1.0, 9)
            length = (
                self.r(58.0, 168.0)
                if cut in [2, 6, 8, 9]
                else self.r(29.0, 86.0)
                if cut in [3, 7]
                else self.r(14.0, 35.0)
            )
            points = []
            ns = []
            wave = self.r(4.0, 10.0)
            turn = self.r(0.31, 0.84)
            w = self.r(0.95, 4.07)
            for skin in skins:
                u, n = skin.place(dir3(y, p), h)
                q = u[-1] + row(
                    (
                        side * (turn * f * 22.0 + wave * np.sin(5.4 * f)),
                        -length * f,
                        -f * length * 0.29 + wave * np.sin(f * 6.0),
                    )
                )
                v = np.vstack((u, q))
                points.append(v)
                ns.append(np.vstack((n, np.tile(n[-1], (len(f), 1)))))
            self.guide(points, ns, w, self.r(0.49, 0.85), self.r(-0.39, 0.39), 1.0)

    def gather(self):
        cut = self.cut
        anchor = {3: 1.80, 7: 0.559, 8: 1.97}[cut]
        stop = dir3(pi, anchor)
        for i in range(166):
            layer = i % 3
            s = i / 166 * math.tau - pi
            t = np.linspace(0.0, 1.0, 13)
            origin = dir3(s, polarhair(s) + self.r(-0.092, -0.026))
            self.combed.add(len(self.ribbons))
            side = 1.0 if s >= 0 else -1.0
            ctrl = normalize(
                dir3(side * (0.49 + abs(s) * 0.832), (0.27 + abs(s) * 0.336) if cut != 7 else 0.77)
            )
            goal = normalize(
                stop + np.array([self.r(-0.103, 0.103), self.r(-0.073, 0.073), self.r(-0.096, 0.096)])
            )
            p = normalize(
                (1.0 - t[:, None]) ** 2 * origin
                + 2.0 * ((1.0 - t) * t)[:, None] * ctrl
                + t[:, None] ** 2 * goal
            )
            # Follow the bend of the actual skull. Fill the near-vertical
            # sections of the gathering curve at roughly even arc lengths.
            chords = np.concatenate(([0.],np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1))))
            p = normalize(np.stack([np.interp(t*chords[-1],chords,u) for u in p.T],axis=-1))
            h = .36 + self.r(5.4, 11.5) * (1.0 - (1.0 - t) ** 2.62) + .91 * layer * np.sin(3.0 * t)
            self.follow(
                p,
                h,
                self.r(11.0, 21.0) * (1.0 - 0.19 * layer),
                self.r(0.29, 0.66) + layer * 0.057,
                self.r(-0.38, 0.38),
            )
        for j in range(86 if cut != 8 else 58):
            a = self.r(0.0, 2.0 * pi)
            rad = self.r(0.51, 1.0)
            w = self.r(4.5, 15.0)
            ns = []
            pts = []
            rng = self.r(0.82, 1.08)
            lock = j % 3
            for skin in skins:
                start = skin.place(stop, np.array(7.0))[0]
                t = np.linspace(0.0, 1.0, 18 if cut != 8 else 27)
                if cut == 7:
                    axis = stop
                    across = normalize(np.cross(axis, np.array([1.0, 0, 0])))
                    v = t * 3.2
                    r = (6.0 + np.sin(t * pi) * 31.0) * rad
                    q = row((np.sin(a + 0.91 * t) * r, np.zeros_like(t), np.zeros_like(t))) + np.outer(
                        np.cos(a + 0.91 * t) * r, across
                    )
                    path = start + q + np.outer(9.0 - 23.0 * np.cos(v), axis)
                    n = normalize(q - np.outer(16.0 * np.cos(v), axis))
                elif cut == 3:
                    drift = a + 0.57 * t
                    radius = (9.0 + 17.0 * np.sin(t * pi) + 2.0 * t) * rad
                    travel = row(
                        (
                            np.sin(drift) * radius,
                            radius * np.cos(drift) * (1.0 - t),
                            -radius * np.cos(drift) * t,
                        )
                    )
                    path = (
                        start
                        + travel
                        + row(
                            (
                                9.0 * np.sin(t * 6.0),
                                -148.0 * t**1.42 * rng,
                                -69.0 * (1.0 - (1.0 - t) ** 3) - 4.0 * np.sin(t * 7.3),
                            )
                        )
                    )
                    n = normalize(travel)
                else:
                    twist = lock * math.tau / 3.0 + 18.1 * t
                    radius = (9.0 - 4.0 * t) * rad
                    n = row((np.sin(a + twist), 0.11, np.cos(a + twist)))
                    core = row((10.0 * np.sin(twist) * (1.0 - 0.16 * t), 0.0, 4.7 * np.cos(2.0 * twist)))
                    path = (
                        start
                        + row(
                            (-26.0 * np.sin(t * 1.8) * t, -177.0 * t, -52.0 * np.sin(t * 1.89) - 32.0 * t)
                        )
                        + core
                        + n * radius[:, None]
                    )
                pts.append(path)
                ns.append(n)
            self.guide(pts, ns, w, self.r(0.33, 0.82), self.r(-0.39, 0.39), 0.63)

    def falling(self):
        # A real part between the crown and the hairline, then separate
        # layers falling around the two brows. Endpoints avoid the pupils.
        edition = self.cut
        split = {1: -0.264, 2: 0.37, 5: 0.028, 9: -0.329}[edition]
        fringe = edition in [1, 5]
        for sign in [-1, 1]:
            t = np.linspace(0.0, 1.0, 16)
            n = (23 if split * sign < 0 else 17) if fringe else 14
            for k in range(n):
                u = (k + self.r(0.12, 0.88)) / n
                # broad overlap behind the temple, with one or two narrow locks
                # as the direction changes at the central part
                if edition == 1:
                    reach = 1.578 + 0.237 * u + 0.063 * np.sin(33.0 * u)
                    stop = sign * (0.08 + u * 0.981) + split * 0.43
                    if sign < 0:
                        stop -= 0.166
                        reach -= 0.108
                    if sign > 0 and k in (1, 3, 6):
                        reach += 0.167
                    if 0.209 < abs(stop) < 0.453:
                        reach = min(reach, 1.664)
                    side = 0.314
                    body = 19.0
                elif edition == 5:
                    reach = 1.553 + 0.22 * u + 0.067 * np.cos(29.0 * u)
                    stop = sign * (0.161 + u * 0.902)
                    if k in (1, 3):
                        stop = sign * 0.099
                        reach = 1.741 if sign > 0 else 1.692
                    side = 0.239
                    body = 17.0
                else:
                    reach = 1.67 + 0.208 * u + 0.093 * np.sin(18.0 * u)
                    stop = sign * (0.64 + 0.48 * u)
                    if edition == 9:
                        stop -= 0.063
                        reach += 0.082
                    if split * sign < 0:
                        side = 0.021
                    else:
                        side = 0.264
                    body = 14.0 if edition == 2 else 22.0
                root = 0.95 - 0.77 * u + self.r(-0.06, 0.04)
                az0 = split / (0.6 + 0.46 * root) + sign * self.r(0.014, 0.13)
                if not fringe:
                    root += 0.104
                gap = self.r(2.0, 6.0)
                weight = self.r(0.84, 1.06)
                for j in range(3 if fringe else 2):
                    # Inner, light-catching, then broken edge hairs.
                    start = root + self.r(-0.064, 0.061)
                    end = reach + self.r(-0.064, 0.034) + (0.052 if j == 2 else 0.0)
                    phase = self.r(0.35, 2.496)
                    a = az0 + self.r(-0.07, 0.07)
                    contact = stop + self.r(-0.052, 0.047)
                    yaw = mix(a, contact, t) + sign * (side + self.r(-0.059, 0.052)) * np.sin(pi * t)
                    yaw += sign * 0.044 * np.sin(6.37 * t + phase) * np.sin(pi * t)
                    tp = mix(start, end, 0.5 * t + 0.5 * t**1.53)
                    tp += self.r(-0.044, 0.027) * np.sin(t * 4.68)
                    if not fringe:
                        tp -= 0.085 * np.sin(t * pi)
                        if k < 6:
                            self.frayed.add(len(self.ribbons))
                    d = dir3(yaw, tp)
                    crown = body * weight * (0.774 + 0.125 * j)
                    height = 2.16 + gap * t + crown * np.sin(t * pi * 0.916) ** 0.7
                    height += self.r(0.1, 3.2) * np.sin(t * 5.8 + phase) * t + 1.26 * j
                    if j == 2:
                        height += 1.5
                    width = (
                        self.r(9.7, 15.3) if j == 0 else self.r(4.5, 9.4) if j == 1 else self.r(1.24, 4.6)
                    )
                    tint = self.r(0.332, 0.594) + 0.083 * j
                    self.follow(d, height, width, tint, self.r(-0.34, 0.34), j * 0.55)

    def roll(self):
        # Tapered layering from the crown to the temples and the nape.
        for side in [-1.0, 1.0]:
            for j in range(37):
                u = (j + self.r(0.08, 0.97)) / 37.0
                root = 1.023 - 2.37 * u
                split = -0.176 if self.cut == 1 else 0.037
                x = split + self.r(-0.07, 0.12) + side * 0.057
                p0 = np.array([sin(x), cos(x) * cos(root), cos(x) * sin(root)])
                a = side * (1.204 + u * 1.768 + self.r(-0.05, 0.08))
                k = polarhair(a) + self.r(-0.065, 0.063) - 0.108 * ease((1.5 - abs(a)) * 3.0)
                b = dir3(a, k)
                t = np.linspace(0.0, 1.0, 13)
                d = normalize(mix(p0, b, t[:, None]))
                phase = self.r(-0.43, 2.44)
                d[:, 2] += 0.071 * np.sin(t * pi) * np.cos(t * 4.38 + phase)
                d = normalize(d)
                h = self.r(12.1, 22.3) * np.sin(t * pi * 0.971) ** 0.68 + 1.3 + self.r(1.75, 6.6) * t
                self.follow(d, h, self.r(10.3, 18.9), self.r(0.377, 0.655), self.r(-0.15, 0.15), 0.65)

    def curls(self):
        # Trace locks from the crown. Looser secondary ends overlap the narrower
        # tips. Both paths share the same trajectory at the root and temple.
        cut = self.cut
        for s in [-1.0, 1.0]:
            for i in range(21):
                zeta = i / 20.0
                part = (0.334 if cut == 2 else -0.266) + self.r(-0.066, 0.066)
                p0 = dir3(part, 1.09 - 0.736 * zeta)
                if i < 6:
                    self.frayed.add(len(self.ribbons))
                t = np.linspace(0.0, 1.0, 11)
                az = s * (0.718 + 0.635 * zeta + self.r(-0.081, 0.081))
                d = normalize(mix(p0, dir3(az, 1.474), t[:, None]))
                d[:, 1] += np.sin(t * pi) * (0.137 + 0.138 * (s * part < 0.0))
                d = normalize(d)
                w = self.r(7.4, 14.4) if i % 3 == 0 else self.r(1.5, 6.5)
                f = np.linspace(0.092, 1.0, 12)
                phase = self.r(-0.31, 0.22)
                h = 1.56 + np.sin(t * 1.943) * self.r(8.0, 19.0)
                length = self.r(103.0, 177.0) if i % 2 else self.r(73.0, 148.0)
                profiles = []
                normals = []
                for skin in skins:
                    p, n = skin.place(d, h)
                    radial = np.array([sin(az), 0.0, cos(az)])
                    toward = np.cross([0.0, 1.0, 0.0], radial) * s
                    walk = 12.0 * np.sin((f + phase) * 4.3) * f + 24.0 * f**0.978
                    if cut == 2 and s < 0:
                        walk *= 0.45
                    width = 4.0 * np.sin(f * 4.5) + 5 * f - 16 * f * f
                    q = p[-1] + width[:, None] * radial + walk[:, None] * toward
                    q[:, 1] -= length * f
                    if cut == 9:
                        q[:, 0] += 10.0 * np.sin(8.0 * f + phase) * s * f
                    # Fair the change in tangent through the bend rather than flattening it.
                    strand = np.vstack([p, q])
                    for j in range(2):
                        strand[8:16] = (strand[7:15] + 2 * strand[8:16] + strand[9:17]) * 0.25
                    profiles.append(strand)
                    normals.append(np.vstack([n, np.tile(radial, (len(q), 1))]))
                self.guide(profiles, normals, w, self.r(0.422, 0.84), self.r(-0.34, 0.34), 0.78)

    def cascade(self):
        # Interior masses. Roots and tips have independent sweep, but adjacent
        # tufts share the curve across a cheek. Keep one temple open.
        cut = self.cut
        for sign in [-1, 1]:
            for i in range(32):
                r = (i + self.r(0.0, 0.52)) / 32.0
                a = 0.785 + r * 2.414
                opening = max(0.0, 1.0 - 1.9 * r)
                start = dir3(sign * a, 1.406)
                bend = dir3(sign * (a + 0.117), 1.81)
                length = (
                    (186.0 if cut == 2 else 252.0)
                    + self.r(-12.0, 13.0)
                    - opening * (28.0 if cut == 2 else 16.0)
                )
                if sign > 0 and cut == 2:
                    length -= 25.0 * opening
                w = self.r(24.0, 34.0)
                phase = self.r(0.8, 1.34) + r * 2.4
                profiles = []
                normals = []
                t = np.linspace(0.0, 1.0, 14)
                for skin in skins:
                    p, _n = skin.place(np.stack([start, bend]), np.array([6.0, 8.0]))
                    radial = np.array([sin(a) * sign, 0.0, cos(a)])
                    back = np.array([cos(a) * sign, 0.0, -sin(a)])
                    h = t * length
                    swell = 10.0 * np.sin(t * 3.26) - 19.0 * t**2
                    # Wavy volume at the lower half, following the neck down to the collar.
                    if cut == 9:
                        swell += 9.0 * np.sin(t * 8.31 + phase) * t
                    pull = (17.0 if cut == 2 and sign > 0 else 9.0) * opening
                    k = (pull + 5.0) * np.sin(t * 3.0 + 0.14) + 6.0 * t * t
                    q = p[0] + swell[:, None] * radial + k[:, None] * back
                    q[:, 1] -= h
                    q[:, 2] += t**2 * (21.0 * opening - 10.0)
                    q[:, 0] -= sign * 7.0 * t**2
                    if cut == 9:
                        q[:, 2] -= (26.0 + 51.0 * ease((0.71 - r) * 4.0)) * ease(
                            (1550.0 - q[:, 1]) * 0.0092
                        )
                        q[:, 0] += sign * 14.0 * t**3
                    profiles.append(q)
                    normals.append(np.tile(radial, (len(q), 1)))
                self.guide(profiles, normals, w, self.r(0.26, 0.43), self.r(-0.244, 0.244), 0.075)

    def parting(self):
        # Forehead veil: comb away from the hairline before falling.
        # Each side has its own crest and swept ends. The lowest loose
        # fibres grow from the fringe instead of sharing the centre part.
        cut = self.cut
        for side in [-1.0, 1.0]:
            split = {2: 0.27, 6: 0.132, 9: -0.224}[cut]
            heavy = side * split < 0
            for k in range(38):
                t = np.linspace(0.0, 1.0, 12)
                u = ((k + self.r(0.08, 0.94)) / 38.0) ** 1.412
                ap = split + side * self.r(-0.062, 0.128)
                start = mix(1.076, 0.491, u) + self.r(-0.037, 0.013)
                az = side * (0.77 + 0.357 * u + self.r(-0.092, 0.064))
                drop = 1.629 + 0.253 * u + self.r(-0.096, 0.11)
                # Form a soft arc. Projecting the tips from the part
                # straight toward the temple used to cut a V in the forehead.
                yaw = mix(ap, az, t**0.886) + side * self.r(0.032, 0.203) * np.sin(t * pi)
                polar = mix(start, drop, t ** (1.42 + 0.112 * heavy))
                polar -= np.sin(t * pi) * self.r(0.073, 0.224)
                polar += np.sin(t * 2.0 * pi) * self.r(-0.079, 0.058)
                height = (
                    0.61
                    + 12.0 * ease(1.2 * t)
                    + self.r(7.0, 18.0) * (0.939 + 0.251 * heavy) * np.sin(t * pi) ** 0.877
                )
                height += self.r(-1.8, 2.72) * np.sin(t * pi * 3.0) * t
                w = self.r(4.19, 5.94) if k % 4 == 0 else self.r(1.06, 3.98)
                self.follow(dir3(yaw, polar), height, w, self.r(0.352, 0.69), self.r(-0.19, 0.19), 0.93)
            for k in range(35):
                t = np.linspace(0.0, 1.0, 8)
                u = ((k + self.r(0.0, 0.92)) / 35.0) ** 1.25
                a = mix(split, side * 0.784, u) + self.r(-0.039, 0.039)
                yaw = a + side * (t * self.r(0.104, 0.526) + self.r(0.007, 0.097) * np.sin(2.86 * t))
                start = polarhair(a) + self.r(-0.047, 0.081)
                polar = mix(start, start - self.r(0.057, 0.249), t) + self.r(-0.058, 0.069) * np.sin(t * pi)
                rise = self.r(3.0, 9.8)
                height = 0.2 + rise * ease(t * 2.2) + self.r(1.4, 7.3) * np.sin(t * pi)
                self.follow(
                    dir3(yaw, polar),
                    height,
                    self.r(1.12, 4.29),
                    self.r(0.368, 0.635),
                    self.r(-0.23, 0.2),
                    1.0,
                )

    def part_breaks(self):
        # Loose secondary fibres follow the forward locks. Their ends make
        # a softer contour over the eyebrows, with different left and right arcs.
        cut = self.cut
        split = -0.214 if cut == 1 else 0.046
        for sign in [-1.0, 1.0]:
            for k in range(46):
                t = np.linspace(0.0, 1.0, 11)
                u = (k + self.r(0.06, 0.89)) / 46.0
                phase = self.r(1.31, 5.7)
                a = split + sign * self.r(-0.063, 0.089)
                turn = sign * (self.r(0.074, 0.244) + 0.113 * (cut == 1))
                b = sign * (0.104 + 0.932 * u) + split * 0.348
                az = mix(a, b, t) + turn * np.sin(t * pi) + 0.047 * np.sin(4.11 * t + phase) * t
                reach = self.r(1.461, 1.631) + 0.179 * u
                if sign < 0 and cut == 1:
                    reach -= 0.087
                if abs(b) < 0.206:
                    reach += 0.083
                if 0.225 < abs(b) < 0.498:
                    reach = min(reach, 1.647)
                p = mix(1.09 - 0.744 * u, reach, t**1.29)
                p += 0.037 * np.sin(4.6 * t + phase) * np.sin(t * pi)
                d = dir3(az, p)
                h = 1.7 + self.r(12.8, 24.3) * np.sin(pi * t * 0.909) ** 0.824 + self.r(3.2, 9.7) * t
                self.follow(d, h, self.r(1.13, 5.23), self.r(0.397, 0.789), self.r(-0.21, 0.36), 1.0)

    def pinned(self):
        # Fine staggered arcs are carried by the actual head morphs. Keep the
        # direction at the two sides of the part and at the ear notch. A few
        # tiny strands sit on skin, then slip under the adjacent broad locks.
        for side in (-1., 1.):
            for j in range(92):
                q = (j + self.r(.03,.97))/92.
                if j % 3 == 0:
                    a = side * (1.34 * q)
                else:
                    a = side * (.70 + .842 * q)
                anchor = polarhair(a)
                t = np.linspace(0., 1., 8)
                length = self.r(.19, .68)
                lean = self.r(.076, .387) * side
                if self.cut != 7:
                    lean *= 1.42
                n = ease((abs(a)-1.152) * 4.14)
                yaw = a + lean*(t*.863+.137*t**2) + self.r(-.037, .059)*side*np.sin(t*pi)
                theta = anchor + self.r(-.054,.051) - t*length*(1.-n*.29)
                theta -= (.031+n*.067) * np.sin(t*pi)
                if abs(a)<.81:
                    theta -= .245 * t
                # Eliminate the small detached wedges over the outer brow.
                theta = np.minimum(theta,np.array([polarhair(x) for x in yaw])+.071)
                lift = .31 + self.r(2.53,6.72)*t + self.r(.71,2.87)*np.sin(t*pi)
                w = self.r(.47,1.701) if j%4 else self.r(1.9,3.93)
                self.combed.add(len(self.ribbons))
                self.follow(dir3(yaw,theta),lift,w,self.r(.294,.662),self.r(-.19,.21),1.)

    def breaks(self):
        # Taper out of the scalp at the temples, sideburns and nape instead
        # of ending the whole circumference in one dark cut.
        for q in range(170):
            a = pi * ((q + self.r(0.16, 0.85)) / 85.0 - 1.0)
            t = np.linspace(0.0, 1.0, 6)
            sign = math.copysign(1.0, a)
            where = abs(a)
            nape = ease((where - 1.68) * 1.84)
            lean = self.r(0.014, 0.104) * sign
            if where < 1.14:
                offset = self.r(0.012, 0.076)
                side = self.r(0.027, 0.146) * sign
                yaw = a + side * t + 0.012 * np.sin(t * pi)
                p = mix(polarhair(a) + offset, polarhair(yaw[-1]) - self.r(0.157, 0.329), t)
                h = 0.375 + t * self.r(1.98, 5.76) + np.sin(t * pi) * self.r(1.04, 2.76)
            else:
                yaw = a + t * lean + self.r(-0.032, 0.028) * np.sin(pi * t)
                p = mix(
                    polarhair(a) - self.r(0.098, 0.263),
                    polarhair(yaw[-1]) + nape * self.r(-0.004, 0.136) + self.r(-0.034, 0.041),
                    t,
                )
                h = self.r(1.25, 3.01) + np.sin(t * 2.56) * self.r(0.57, 2.71)
            width = self.r(1.7, 4.31) if q % 4 else self.r(0.61, 1.89)
            self.follow(dir3(yaw, p), h, width, self.r(0.27, 0.55), self.r(-0.31, 0.31), 1.0)

    def sweep_over(self):
        # Fine separated roots at the part and longer breakaway hair at
        # the cheekbones. Long styles turn back before touching an eye.
        cut = self.cut
        if cut == 0:
            return
        split = [0.0, -0.258, 0.369, 0.06, -0.21, 0.03, 0.09, 0.13, -0.271, -0.325][cut]
        loose = cut in (2, 6, 9)
        long = cut in (2, 3, 6, 7, 8, 9)
        count = 93 if loose else 65
        for q in range(count):
            t = np.linspace(0.0, 1.0, 9)
            side = 1 if q % 2 == 0 else -1
            u = (q + self.r(0.07, 0.9)) / count
            angle = split + side * (0.016 + u * (0.881 - side * split * 0.77))
            roll = (self.r(0.15, 0.52) if loose else self.r(0.12, 0.37)) * side
            start = polarhair(angle) + self.r(-0.014, 0.036)
            yaw = angle + roll * np.sin(t * 2.2) + side * t**2 * self.r(0.03, 0.37)
            p = mix(start, start - self.r(0.23, 0.57), t)
            rise = 1.0 if long else 0.74
            h = 0.92 + self.r(4.0, 8.0) * t + rise * self.r(4.3, 13.5) * np.sin(t * pi * 0.79)
            self.follow(dir3(yaw, p), h, self.r(1.74, 5.9), self.r(0.24, 0.64), self.r(-0.39, 0.39), 0.55)
        if not loose:
            return
        for q in range(17):
            side = 1.0 if q % 2 else -1.0
            t = np.linspace(0.0, 1.0, 15)
            start = split + self.r(0.0, 0.1) * side
            end = side * self.r(0.73, 1.03)
            yaw = mix(start, end, t) + side * self.r(-0.063, 0.116) * np.sin(t * pi)
            p = mix(self.r(0.77, 1.1), self.r(1.43, 1.83), t)
            h = self.r(3.0, 7.0) + self.r(6.0, 16.0) * np.sin(t * 2.7)
            self.follow(dir3(yaw, p), h, self.r(0.94, 3.35), self.r(0.37, 0.74), self.r(-0.36, 0.19), 1.0)

    def pack(self, key):
        # Opaque load-bearing locks, then the sparse light-catching outer
        # group. The second surface is kept separate at all three distances.
        volume = Sheets()
        silk = Sheets()
        order = random.Random(7043 + self.cut * 17789)
        variation = order.uniform
        for j, (poses, uv, colors, note) in enumerate(zip(zip(*self.base), self.tc, self.c, self.ribbons)):
            if note is None:
                normals0 = []
                for v, skin in zip(poses, skins):
                    n = normalize((v * 1000.0 - skin.origin) / skin.axis**2)
                    tangent = normalize(np.cross(np.tile([0, 1.0, 0], (len(n), 1)), n))
                    normals0.append((n, tangent))
                volume.add(poses, (87, 20), normals0, uv, uv, colors, [False, False], [(61, 13), (39, 9)])
                continue
            w, _angle, local = note
            length = len(uv) // 2
            weight = variation(0.0, 1.0)
            fine = self.cut < 0 or w < 6.31 or j in self.frayed
            # Break up outer cards at the forehead without cutting the support layer.
            head = poses[0] * 1000.0
            at = head[:, 1].min()
            fore = head[:, 2].max() > 8.0 and at > 1599.0
            if fore and (w < 11.12 or (w < 16.3 and weight < 0.365)):
                fine = True
            lane = 6 if w < 1.89 else 4 if w < 4.792 else 2 if fine and w < 9.5 else 0
            lane += order.randrange(2)
            across = colors[:, 0]
            if order.random() < 0.5:
                across = 1.0 - across
            filament = np.stack(
                ((lane + 0.012 + 0.976 * across) / 8.0, colors[:, 1] * 0.987 + 0.006), axis=-1
            )
            ns = [normals(v, n) for v, n in zip(poses, local)]
            if fine:
                skip = [weight < (0.38 if w < 2.8 else 0.14), weight < (0.855 if w < 2.45 else 0.611)]
                if j == 1 or silk.count == 0:
                    skip = [False, False]
            else:
                skip = [False, weight < (0.47 if w < 11.8 else 0.19)]
                if volume.count == 0:
                    skip = [False, False]
            far = max(3, int(0.301 * length))
            if self.cut in (2, 9):
                # The outer curtains and hairline remain visible over
                # both ears. The short wisps underneath need fewer knots.
                if length == 20:
                    skip[1] = weight < (0.08 if not fine else 0.19)
                    if head[22, 2] > -62.0 and not skip[1]:
                        far = 7
                elif length == 23:
                    skip[1] = weight < (0.02 if not fine else 0.72)
                elif length == 21:
                    skip[1] = weight < 0.821
                    far = 4
                elif length == 14:
                    skip[1] = weight < 0.30
                elif length == 16:
                    skip[1] = weight < (0.07 if not fine else 0.55)
                    far = 5
                elif length in (6, 8, 9, 10) and head[:, 2].max() < -26.0:
                    skip[1] = weight < 0.57 and j > 0
            if self.cut not in (-1, 0, 2, 9):
                if not fine:
                    far = max(far, min(6, int(length * 0.55)))
                    skip[1] = weight < (0.21 if w < 11.8 else 0.07) and j > 0
                    if self.cut in (3, 7, 8):
                        # Concentrate knots in the bundle, not on the plain
                        # arcs between the temples and the gathering point.
                        if length == 13:
                            far = 4 if (self.cut != 8 or weight < 0.52) else 5
                        if length == 18:
                            far = 6
                        if length == 27:
                            far = 11
                elif w >= 3.5 and length > 8:
                    far = max(4, far)
            template = [(max(3, int(0.541 * length)), 2), (far, 2)]
            (silk if fine else volume).add(poses, (length, 2), ns, uv, filament, colors, skip, template)
        export(key, [volume, silk])

    def save(self):
        if self.cut == -1:
            self.inner()
            self.breaks()
        else:
            self.sweep()
            if self.cut in [3, 7, 8]:
                self.gather()
            self.wisps()
            if self.cut == 4:
                self.crop()
            if self.cut in (1, 5):
                self.roll()
            if self.cut in (1, 2, 5, 9):
                self.falling()
            if self.cut in (2, 6, 9):
                self.lengths()
            if self.cut in (2, 9):
                self.curls()
                self.cascade()
            self.sweep_over()
            if self.cut in (1, 5):
                self.part_breaks()
            if self.cut in (2, 6, 9):
                self.parting()
            if self.cut in (3,7,8):
                self.pinned()
        key = "visage_cut" + str(self.cut) if self.cut >= 0 else "visage_under"
        self.pack(key)


if __name__ == "__main__":
    for n in list(map(int, sys.argv[1:])) or range(-1, 10):
        if not -1 <= n <= 9:
            raise ValueError(n)
        Groom(n).save()
