"""Shift Blender FBX action frame ranges to a per-clip zero for Godot."""
from pathlib import Path
import json
import struct
import sys


def local_time(raw):
    size, = struct.unpack_from("<I", raw, 12)
    doc = json.loads(raw[20:20 + size])
    payload = bytearray(raw[28 + size:])
    shifted = set()
    for animation in doc["animations"]:
        for sampler in animation["samplers"]:
            index = sampler["input"]
            if index in shifted:
                continue
            shifted.add(index)
            time = doc["accessors"][index]
            if time["type"] != "SCALAR" or time["componentType"] != 5126:
                raise ValueError("Expected scalar time in seconds")
            view = doc["bufferViews"][time["bufferView"]]
            offset = view.get("byteOffset", 0) + time.get("byteOffset", 0)
            start = time["min"][0]
            for frame in range(time["count"]):
                pos = offset + frame * view.get("byteStride", 4)
                value, = struct.unpack_from("<f", payload, pos)
                struct.pack_into("<f", payload, pos, value - start)
            time["max"][0] -= start
            time["min"][0] = 0
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    return (raw[:8] + struct.pack("<II", 28 + len(text) + len(payload), len(text))
            + raw[16:20] + text + raw[20 + size:28 + size] + payload)


if __name__ == "__main__":
    source, target = map(Path, sys.argv[1:])
    result = local_time(source.read_bytes())
    target.write_bytes(result)
