#!/usr/bin/env python3
"""The tools lying about in the old mine (assets/env/mine/*.glb, all but the
rock): fetched from Poly Haven (CC0), stood on the origin, their pictures made
smaller and put into the file. Godot takes them out again on import.

Needs numpy and Pillow.
    python3 tools/mine_props.py [name ...]
"""
import io
import json
import os
import struct
import sys
import urllib.request

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TO = os.path.join(HERE, "assets", "env", "mine")
## our name -> [theirs, how wide its pictures are]
THINGS = {
    "spade": ["rusted_spade_01", 1024],
    "pick": ["picke_dirty_01", 1024],
    "can": ["can_rusted", 512],
    "hammer": ["sledgehammer_01", 512],
    "crowbar": ["crowbar_01", 512],
    "bucket": ["wooden_bucket_02", 512],
}


def get(url):
    return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "asset-fetch/1.0"}), timeout=120).read()


def fetch(theirs, wide):
    files = json.loads(get("https://api.polyhaven.com/files/" + theirs))["gltf"]["1k"]["gltf"]
    g = json.loads(get(files["url"]))
    beside = {k: get(v["url"]) for k, v in files["include"].items()}
    data = bytearray(beside[g["buffers"][0]["uri"]])
    for im in g.get("images", []):
        p = Image.open(io.BytesIO(beside[im.pop("uri")])).convert("RGB")
        if p.width > wide:
            p = p.resize((wide, wide), Image.LANCZOS)
        out = io.BytesIO()
        p.save(out, "JPEG", quality=88)
        data += b"\0" * (-len(data) % 4)
        g["bufferViews"].append({"buffer": 0, "byteOffset": len(data), "byteLength": len(out.getvalue())})
        im["bufferView"] = len(g["bufferViews"]) - 1
        im["mimeType"] = "image/jpeg"
        data += out.getvalue()
    data += b"\0" * (-len(data) % 4)
    g["buffers"] = [{"byteLength": len(data)}]
    return g, bytes(data)


def write(name, g, data):
    j = json.dumps(g, separators=(",", ":")).encode()
    j += b" " * (-len(j) % 4)
    with open(os.path.join(TO, name + ".glb"), "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(j) + len(data)))
        f.write(struct.pack("<I4s", len(j), b"JSON") + j)
        f.write(struct.pack("<I4s", len(data), b"BIN\0") + data)


def main():
    for name in sys.argv[1:] or THINGS:
        theirs, wide = THINGS[name]
        g, data = fetch(theirs, wide)
        write(name, g, data)
        box = [g["accessors"][p["attributes"]["POSITION"]] for m in g["meshes"] for p in m["primitives"]]
        print(name, len(data) // 1024, "KB", [(b["min"], b["max"]) for b in box][:3], [n.get("name") for n in g["nodes"]])


main()
