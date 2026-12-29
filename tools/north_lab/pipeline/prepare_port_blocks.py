"""Prepare the user's URBAN.zip for a local TISHINA review copy.

Usage: python pipeline/prepare_port_blocks.py URBAN.zip REVIEW/art/port_urban.glb
No source file is touched. Only the eight flat exterior meshes are needed.
"""
import argparse
import json
from pathlib import Path
import struct
from zipfile import ZipFile

PREFIX = "URBAN/Buildings Prebuild/flat_"
TYPES = ("Lshape", "Lshape_brick", "Lshape_large_alt", "Lshape_vertical_stripes",
         "square_brick", "square_brick_alt", "square_concrete", "square_concrete_alt")


def chunk(data, kind):
    return struct.pack("<I4s", len(data), kind) + data


def convert(archive):
    doc = dict(asset={"version": "2.0"}, scene=0, scenes=[{"nodes": list(range(8))}],
               nodes=[], meshes=[], accessors=[], bufferViews=[])
    buf = bytearray()
    atlas = None

    def put(view, block):
        view.update(buffer=0, byteOffset=len(buf))
        doc["bufferViews"].append(view)
        buf.extend(block)
        buf.extend(bytes(-len(buf) % 4))
        return len(doc["bufferViews"]) - 1

    for index, name in enumerate(TYPES):
        blob = archive.read(PREFIX + name + ".glb")
        size, = struct.unpack_from("<I", blob, 12)
        model = json.loads(blob[20:20 + size])
        payload = blob[28 + size:]
        mesh, = model["meshes"]
        prim, = mesh["primitives"]
        prim["material"] = 0
        mesh["name"] = "port_" + name
        doc["nodes"].append({"mesh": index, "name": mesh["name"]})
        doc["meshes"].append(mesh)
        for field, key in [(prim["attributes"], k) for k in prim["attributes"]] + [(prim, "indices")]:
            accessor = model["accessors"][field[key]]
            view = model["bufferViews"][accessor["bufferView"]]
            start = view.get("byteOffset", 0)
            block = payload[start:start + view["byteLength"]]
            if key == "POSITION":
                # Erase the collection's gallery translation. Re-anchor the
                # geometry at street level about the centre of each footprint.
                if accessor["componentType"] != 5126 or len(block) != accessor["count"] * 12:
                    raise ValueError("Expected packed float positions")
                ox, oz = (10.5, 4.5) if index < 4 else (8.5, 8.5)
                points = [(round(x - ox, 4), round(y, 4), round(z - oz, 4))
                          for x, y, z in struct.iter_unpack("<fff", block)]
                accessor["min"] = [min(col) for col in zip(*points)]
                accessor["max"] = [max(col) for col in zip(*points)]
                block = b"".join(struct.pack("<fff", *v) for v in points)
            accessor["bufferView"] = put(view, block)
            field[key] = len(doc["accessors"])
            doc["accessors"].append(accessor)
        image, = model["images"]
        view = model["bufferViews"][image["bufferView"]]
        start = view.get("byteOffset", 0)
        png = payload[start:start + view["byteLength"]]
        if atlas is None:
            atlas = png
            for key in ("materials", "samplers", "textures", "images"):
                if key in model:
                    doc[key] = model[key]
            doc["images"][0]["bufferView"] = put(view, atlas)
        elif png != atlas:
            raise ValueError("The eight URBAN buildings must share their house atlas")
    doc["buffers"] = [{"byteLength": len(buf)}]
    encoded = json.dumps(doc, separators=(",", ":")).encode()
    body = chunk(encoded + b" " * (-len(encoded) % 4), b"JSON") + chunk(buf, b"BIN\0")
    return struct.pack("<4sII", b"glTF", 2, 12 + len(body)) + body


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("archive", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    if args.output.name != "port_urban.glb":
        parser.error("Choose the port_urban.glb output in the review art folder")
    with ZipFile(args.archive) as package:
        data = convert(package)
    args.output.write_bytes(data)
    print("Wrote", args.output, len(data), "bytes")
