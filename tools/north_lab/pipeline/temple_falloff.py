"""Bake bound hair occlusion for North Coast from the project's rest shapes.

Run 'python pipeline/temple_falloff.py' with NORTH_QA_PROOF set to a scratch
directory outside the project. Output is scalar geometry data, never a face
texture. Source mesh units convert to mm before projection.
"""
import base64
import hashlib
import json
import struct
import zlib

import numpy as np

from groom import Skin, angle, dest, normalize, out, skins

# Angular interval in portrait.gdshader. The samples stay in the unposed head
# frame, so a damaged hat, an eye blink or a change of view cannot slide them.
WIDTH, HEIGHT = 160, 80
FIELDS = ("ilya", "mira", "chuan", "lan")
ARC = 2.08
START, BAND = 0.468, 1.70


def smooth(t):
    u = np.clip(t, 0.0, 1.0)
    return u*u*(3.0-2.0*u)


def load_guide(k):
    data = (out / "art" / f"visage_cut{k}.glb").read_bytes()
    length, = struct.unpack_from("<I", data, 12)
    glb = json.loads(data[20:20+length])
    start = 28 + length

    def take(index):
        row = glb["accessors"][index]
        view = glb["bufferViews"][row["bufferView"]]
        width = {"VEC3": 3, "VEC4": 4, "SCALAR": 1}[row["type"]]
        fmt = {5126: "<f4", 5121: "u1", 5123: "<u2", 5125: "<u4"}[row["componentType"]]
        assert not view.get("byteStride")
        at = start + view.get("byteOffset", 0) + row.get("byteOffset", 0)
        return np.frombuffer(data, fmt, row["count"]*width, at).reshape(-1, width)

    plates = []
    for i, mesh in enumerate(glb["meshes"][0]["primitives"]):
        attrs = mesh["attributes"]
        base = take(attrs["POSITION"]).astype(float) * 1000
        shift = take(mesh["targets"][0]["POSITION"]).astype(float) * 1000
        colour = take(attrs["COLOR_0"]).astype(float) / 255.0
        index = take(mesh["indices"]).reshape(-1, 3)
        plates.append((base, shift, colour, index, 0.24 if i else 1.0))
    return plates, hashlib.sha256(data).hexdigest()[:16]


def bell(field, width):
    taps = np.arange(-5, 6)
    weights = np.exp(-0.5*(taps/width)**2)
    for axis in (0, 1):
        ext = np.pad(field, ((5, 5), (0, 0)) if axis == 0 else ((0, 0), (5, 5)), mode="edge")
        field = sum(w * ext[i:i+HEIGHT, :] if axis == 0 else w * ext[:, i:i+WIDTH]
                    for i, w in enumerate(weights/weights.sum()))
    return field


def integrate(output, p, density, skull):
    rays = normalize((p-skull.origin) / skull.axis)
    az, phi = angle(rays)
    x = (0.5+az/(ARC*2))*WIDTH - 0.5
    y = ((phi-START)/BAND)*HEIGHT - 0.5
    skin, _ = skull.place(rays, np.zeros(len(x)))
    gap = np.linalg.norm(p-skin, axis=1)
    # A close parting casts a narrower shade than a lifted curtain.
    near = np.exp(-gap/15.0)
    attenuation = (0.24+0.76*near)*smooth((45.-gap)/17.)
    a, b = np.floor(x).astype(int), np.floor(y).astype(int)
    for j in (0, 1):
        for i in (0, 1):
            dx, dy = i+a, j+b
            splat = density*attenuation*(1.0-np.abs(dx-x))*(1.0-np.abs(dy-y))
            keep = (dx>=0) & (dy>=0) & (dx<WIDTH) & (dy<HEIGHT)
            row = dy[keep]*WIDTH+dx[keep]
            for lane, w in enumerate((near, 1.-near)):
                output[lane] += np.bincount(row, (splat*w)[keep], minlength=WIDTH*HEIGHT)


def sample(plates, models, person, aged, deltas):
    base = models[person % 2]
    skull = models[person]
    total = np.zeros((2, HEIGHT*WIDTH))
    # Stratified quadrature. Give broad opaque surfaces their actual area,
    # discount flyaways and the thin, irregular end of a strand.
    order = 4
    weights = np.array([[i+1/3, j+1/3, order-i-j-2/3]
                        for i in range(order) for j in range(order-i)]) / order
    for roots, shift, pigment, triangles, coverage in plates:
        p = roots + (person%2)*shift
        t = pigment[:, 1]
        if person>=2:
            rays = normalize((p-base.origin)/base.axis)
            # Use the actual signed half-float offsets in the shader's root
            # atlas, including the ear exclusion and the skull distance cap.
            yaw, phi = angle(rays)
            field = deltas[person-2]
            x = (yaw*(104./(2*np.pi))) % 104.
            y = np.clip(phi*(52./2.76), 0., 52.)
            a, b = np.floor(x).astype(int), np.floor(y).astype(int)
            u, v = x-a, y-b
            d = np.zeros(len(p))
            for j in (0, 1):
                for i in (0, 1):
                    amount = field[np.minimum(b+j,52), (a+i)%104]
                    d += amount*(u if i else 1.-u)*(v if j else 1.-v)
            p += rays * base.axis * (d*(1.-smooth((t-.074)/.57)))[:, None]
        p[:, 1] -= 10*aged*t*t
        tri = p[triangles]
        active = (tri[:, :, 2].max(axis=1)>-129.) & (tri[:, :, 1].min(axis=1)<1774.)
        tri, along = tri[active], t[triangles[active]]
        area = np.linalg.norm(np.cross(tri[:, 1]-tri[:, 0], tri[:, 2]-tri[:, 0]), axis=1)*.5
        dims = smooth((.99-np.mean(along, axis=1))/.39)
        for start in range(0, len(tri), 540):
            s = slice(start, start+540)
            sites = np.einsum("ki,mij->mkj", weights, tri[s]).reshape(-1, 3)
            power = coverage * np.repeat(area[s]*dims[s]/len(weights), len(weights))
            integrate(total, sites, power, skull)
    inner, outer = total.reshape(2, HEIGHT, WIDTH)
    opacity = .138*bell(inner, .84)+.102*bell(outer, 1.87)
    return np.round(255.0*(1.-np.exp(-opacity))).astype("u1")


def main():
    models = [*skins, Skin("chuan"), Skin("lan")]
    contact = (out / "hair_contact.json").read_bytes()
    record = json.loads(contact)
    assert record["width"] == 104 and record["height"] == 53 and record["phi"] == 2.76
    deltas = [np.frombuffer(base64.b64decode(row),"<f2").reshape(53,104) for row in record["targets"]]
    packet = {"width": WIDTH, "height": HEIGHT, "sources": [], "fields": [],
              "contact": hashlib.sha256(contact.replace(b"\r\n",b"\n")).hexdigest()[:16]}
    for k in range(10):
        plates, source = load_guide(k)
        packet["sources"].append(source)
        measures = []
        for i, name in enumerate(FIELDS):
            channels = [sample(plates, models, i, n, deltas) for n in (0, 1)]
            values = np.stack(channels, axis=-1)
            raw = zlib.compress(values.tobytes(), 9)
            packet["fields"].append(base64.b64encode(raw).decode("ascii"))
            assert values.max() > 100 and values.min() == 0
            measures.append(int(values.mean()))
        print(k, measures, flush=True)
    with (dest/"hair_penumbra.json").open("w", encoding="utf8", newline="") as fp:
        fp.write(json.dumps(packet, separators=(",", ":"))+"\n")


if __name__ == "__main__":
    main()
