#!/usr/bin/env python3
"""The Venator's corridor as a kit of parts (VenatorKit). Takes ShineyFX's
"Star Wars: The Clone Wars: Venator Prefab" (CC BY 4.0), which is one built-up
corridor, and makes:
  assets/models/venator_kit.glb    one of every part, in metres, each on its own
      middle: it stands on y = 0, its face looks +z (a roof looks down), and a
      wall part is WIDE metres wide;
  assets/ship/venator/*.webp       their paint: *_col (A is left alone), and
      *_orm with R = the dark in the corners, G = rough, B = how much it shines.
Usage: venator_kit.py star_wars_the_clone_wars_venator_prefab.glb GAME_FOLDER"""
import io, json, os, struct, sys
import numpy as np
from PIL import Image

SRC, GAME = sys.argv[1], sys.argv[2]
WIDE = 0.992                     # a wall part, and a row of the roof
PITCH = 0.75615                  # the same as it comes
S = WIDE / PITCH
DECK = -1.3553                   # where its floor lies
KINDS = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
MANY = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}
SHEETS = ["lamp", "wall", "gate", "deck"]
# called: which node, and how it's turned (degrees, so that its face looks +z)
PARTS = {
    "Panel_Plain":  ("WallPanel8", 0),
    "Panel_Plates": ("WallPanel6", 0),
    "Panel_Vents":  ("WallPanel4", 0),
    "Panel_Column": ("WallPanel2", 0),
    "Panel_Slots":  ("VenatorLights1", 0),
    "Door_Frame":   ("Small_DoorFrame", 0),
    "Door_Leaf":    ("Venator_Door1", 0),
    "Roof":         ("VenatorLight3", 0),
    "Pipe":         ("VenatorPipe", 0),
    "Gate_Frame":   ("LargeDoorFrame2", 0),
    "Gate_Shut":    ("LargeDoor_End", 90),
    "Gate_Leaf_L":  ("L_Door_Part1", 0),
    "Gate_Leaf_R":  ("L_Door_Part2", 0),
}
FACE = -1.9735                   # the line of that wall's faces

raw = open(SRC, 'rb').read()
n = struct.unpack('<I', raw[12:16])[0]
J, B = json.loads(raw[20:20 + n]), raw[28 + n:]


def read(i):
    a = J['accessors'][i]; v = J['bufferViews'][a['bufferView']]
    t, c = KINDS[a['componentType']], MANY[a['type']]
    at = v.get('byteOffset', 0) + a.get('byteOffset', 0); step = v.get('byteStride', 0) or c * np.dtype(t).itemsize
    b = np.frombuffer(B, np.uint8, (a['count'] - 1) * step + c * np.dtype(t).itemsize, at)
    k = np.arange(a['count'])[:, None] * step + np.arange(c * np.dtype(t).itemsize)
    return b[k].tobytes() and np.frombuffer(b[k].tobytes(), t).reshape(-1, c)


def matrix(nd):
    if 'matrix' in nd:
        return np.array(nd['matrix'], float).reshape(4, 4).T
    m = np.eye(4); m[:3, 3] = nd.get('translation', [0, 0, 0])
    x, y, z, w = nd.get('rotation', [0, 0, 0, 1]); sx, sy, sz = nd.get('scale', [1, 1, 1])
    r = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])
    m[:3, :3] = r * [sx, sy, sz]
    return m


found = {}
def walk(i, up):
    nd = J['nodes'][i]; m = up @ matrix(nd)
    if 'mesh' in nd:
        found[nd['name'].split('_Venator')[0]] = (nd['mesh'], m)
    for k in nd.get('children', []):
        walk(k, m)
for r in J['scenes'][J.get('scene', 0)]['nodes']:
    walk(r, np.eye(4))


blob, views, accs, meshes, nodes = b'', [], [], [], []
def put(a, kind, what):
    global blob
    a = np.ascontiguousarray(a); blob += b'\0' * (-len(blob) % 4)
    views.append({'buffer': 0, 'byteOffset': len(blob), 'byteLength': a.nbytes, 'target': what}); blob += a.tobytes()
    d = {'bufferView': len(views) - 1, 'componentType': {np.dtype(np.uint16): 5123, np.dtype(np.float32): 5126}[a.dtype], 'count': len(a), 'type': kind}
    if kind == 'VEC3':
        d['min'], d['max'] = a.min(0).tolist(), a.max(0).tolist()
    accs.append(d)
    return len(accs) - 1


for name, (node, turn) in PARTS.items():
    mesh, m = found[node]
    p = J['meshes'][mesh]['primitives'][0]
    v = read(p['attributes']['POSITION']).astype(float); nn = read(p['attributes']['NORMAL']).astype(float); uv = read(p['attributes']['TEXCOORD_0'])
    ix = read(p['indices']).reshape(-1).astype(np.uint32)
    v = v @ m[:3, :3].T + m[:3, 3]; nn = nn @ np.linalg.inv(m[:3, :3]); nn /= np.linalg.norm(nn, axis=1)[:, None]
    lo, hi = v.min(0), v.max(0)
    c = (lo + hi) / 2
    if name.startswith("Panel") or name.startswith("Door"):
        c[2] = FACE
    elif name.startswith("Gate_Leaf"):
        lo, hi = -11.1136, -6.8512      # (the frame's)
        c[0], c[2] = (lo + hi) / 2, -2.2305
    c[1] = DECK
    if name in ("Roof", "Pipe"):
        c[2] = 0.1183 if name == "Roof" else c[2]
    v = (v - c) * S
    if name == "Gate_Frame":        # (its sill is a hand high: flush with the deck, or everybody's boots go through it)
        low = (v[:, 1] < 0.19) & (np.abs(v[:, 0]) < 2.3)
        v[low, 1] = np.maximum(v[low, 1], 0.0) * 0.07 + 0.002
        nn[low] = [0, 1, 0]
    if name == "Door_Frame":        # (and so is a door's)
        low = v[:, 1] < 0.4
        v[low, 1] = np.maximum(0.003, (v[low, 1] - 0.085) * 0.4 / 0.315)
    if turn:
        a = np.radians(turn); r = np.array([[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]])
        v, nn = v @ r.T, nn @ r.T
    print(f"{name:13} {len(ix) // 3:5} triangles  {np.round(v.min(0), 3)} {np.round(v.max(0), 3)}")
    a = {'POSITION': put(v.astype(np.float32), 'VEC3', 34962), 'NORMAL': put(nn.astype(np.float32), 'VEC3', 34962), 'TEXCOORD_0': put(uv.astype(np.float32), 'VEC2', 34962)}
    meshes.append({'name': name, 'primitives': [{'attributes': a, 'indices': put(ix.astype(np.uint16), 'SCALAR', 34963), 'material': p['material']}]})
    nodes.append({'name': name, 'mesh': len(meshes) - 1})

blob += b'\0' * (-len(blob) % 4)
out = {'asset': {'version': '2.0', 'generator': 'venator_kit.py'}, 'scene': 0, 'scenes': [{'nodes': list(range(len(nodes)))}], 'nodes': nodes, 'meshes': meshes,
       'materials': [{'name': s} for s in SHEETS], 'accessors': accs, 'bufferViews': views, 'buffers': [{'byteLength': len(blob)}]}
js = json.dumps(out, separators=(',', ':')).encode(); js += b' ' * (-len(js) % 4)
open(GAME + '/assets/models/venator_kit.glb', 'wb').write(struct.pack('<4sII', b'glTF', 2, 28 + len(js) + len(blob)) + struct.pack('<I4s', len(js), b'JSON') + js + struct.pack('<I4s', len(blob), b'BIN\0') + blob)

# ---------------------------------------------------------------- the paint
os.makedirs(GAME + '/assets/ship/venator', exist_ok=True)
def sheet(i):
    im = J['images'][J['textures'][i]['source']]; v = J['bufferViews'][im['bufferView']]
    return Image.open(io.BytesIO(B[v.get('byteOffset', 0):v.get('byteOffset', 0) + v['byteLength']])).convert('RGB')
for s, m in zip(SHEETS, J['materials']):
    b = m['pbrMetallicRoughness']
    col, orm = sheet(b['baseColorTexture']['index']), np.array(sheet(b['metallicRoughnessTexture']['index']))
    orm[..., 2] = np.array(sheet(m['emissiveTexture']['index'])).max(2) if 'emissiveTexture' in m else 0
    size = 1024 if s == "deck" else 2048
    col.resize((size, size), Image.LANCZOS).save(f'{GAME}/assets/ship/venator/{s}_col.webp', quality=92, method=6)
    Image.fromarray(orm).resize((size, size), Image.LANCZOS).save(f'{GAME}/assets/ship/venator/{s}_orm.webp', quality=88, method=6)
