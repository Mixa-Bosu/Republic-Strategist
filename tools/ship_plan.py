"""A ship from above in fine lines, off her own model -> ship_plan.png

    python3 -I tools/ship_plan.py assets/models/republic_frigate.glb assets/ship/ship_plan.png

For the wall readouts (RoomScreens.PANEL_SHADER). Her bow is up. Red: her outline
and every edge that stands out seen from above; green: how high she is there (0
outside her).
"""
import json, struct, sys
import numpy as np
from PIL import Image, ImageFilter
TYPES = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
WIDE = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}


def triangles(path):
    raw = open(path, 'rb').read(); n = struct.unpack('<I', raw[12:16])[0]
    j = json.loads(raw[20:20 + n]); data = raw[28 + n:]

    def read(i):
        a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; t = np.dtype(TYPES[a['componentType']]); w = WIDE[a['type']]
        at = v.get('byteOffset', 0) + a.get('byteOffset', 0); step = v.get('byteStride', 0) or t.itemsize * w
        rows = np.frombuffer(data, np.uint8, step * (a['count'] - 1) + t.itemsize * w, at)
        rows = rows[np.arange(a['count'])[:, None] * step + np.arange(t.itemsize * w)]
        return rows.reshape(-1).view(t).reshape(a['count'], w)

    def place(node):
        if 'matrix' in node:
            return np.array(node['matrix'], float).reshape(4, 4).T
        m = np.eye(4); x, y, z, w = node.get('rotation', (0, 0, 0, 1))
        m[:3, :3] = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
            [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]) * np.array(node.get('scale', (1, 1, 1)))
        m[:3, 3] = node.get('translation', (0, 0, 0))
        return m
    out = []

    def walk(i, up):
        node = j['nodes'][i]; m = up @ place(node)
        for p in j['meshes'][node['mesh']]['primitives'] if 'mesh' in node else []:
            v = read(p['attributes']['POSITION']).astype(float); v = v @ m[:3, :3].T + m[:3, 3]
            k = read(p['indices']).astype(int).reshape(-1, 3) if 'indices' in p else np.arange(len(v)).reshape(-1, 3)
            out.append(v[k])
        for c in node.get('children', []):
            walk(c, m)
    for r in j['scenes'][j.get('scene', 0)]['nodes']:
        walk(r, np.eye(4))
    return np.concatenate(out)


def heights(tri, w, h, pad):                    # how high the highest thing over each pixel is, and which way it faces
    lo, hi = tri.reshape(-1, 3).min(0), tri.reshape(-1, 3).max(0); k = min((h - 2 * pad) / (hi[2] - lo[2]), (w - 2 * pad) / (hi[0] - lo[0])); mid = (lo + hi) / 2
    x = w / 2 - (tri[..., 0] - mid[0]) * k; y = h / 2 - (tri[..., 2] - mid[2]) * k; z = (tri[..., 1] - lo[1]) * k
    face = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0]); face /= np.linalg.norm(face, axis=1, keepdims=True) + 1e-12; face *= np.where(face[:, 1:2] < 0, -1, 1)
    deep = np.full((h, w), -1.0); way = np.zeros((h, w, 3))
    for i in range(len(tri)):
        a, b, c = zip(x[i], y[i]); x0, x1 = int(max(0, min(a[0], b[0], c[0]))), int(min(w - 1, max(a[0], b[0], c[0]))) + 1; y0, y1 = int(max(0, min(a[1], b[1], c[1]))), int(min(h - 1, max(a[1], b[1], c[1]))) + 1
        area = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
        if abs(area) < 1e-9 or x1 <= x0 or y1 <= y0:
            continue
        gx, gy = np.meshgrid(np.arange(x0, x1) + 0.5, np.arange(y0, y1) + 0.5)
        u = ((gx - a[0]) * (c[1] - a[1]) - (gy - a[1]) * (c[0] - a[0])) / area; v = ((b[0] - a[0]) * (gy - a[1]) - (b[1] - a[1]) * (gx - a[0])) / area
        d = z[i, 0] + u * (z[i, 1] - z[i, 0]) + v * (z[i, 2] - z[i, 0]); part = deep[y0:y1, x0:x1]
        on = (u >= -1e-6) & (v >= -1e-6) & (u + v <= 1 + 1e-6) & (d > part); part[on] = d[on]; way[y0:y1, x0:x1][on] = face[i]
    return deep, way


if __name__ == '__main__':
    W, H = 1024, 1536
    deep, way = heights(triangles(sys.argv[1]), W, H, 40)
    solid = deep >= 0
    edge = np.zeros((H, W))
    for ax in (0, 1):
        near = np.roll(deep, 1, ax); turn = 1 - (way * np.roll(way, 1, ax)).sum(-1)
        edge = np.maximum(edge, np.clip((np.abs(deep - near) - 5) / 14, 0, 1) * 0.55 * (solid & np.roll(solid, 1, ax)))
        edge = np.maximum(edge, np.clip((turn - 0.12) / 0.3, 0, 1) * 0.38 * (solid & np.roll(solid, 1, ax)))
        edge = np.maximum(edge, (solid != np.roll(solid, 1, ax)) * 1.0)
    rim = Image.fromarray(((edge > 0.95) * 255).astype('uint8')).filter(ImageFilter.MaxFilter(5))
    line = Image.fromarray((edge * 255).astype('uint8')).filter(ImageFilter.MaxFilter(3))
    red = np.maximum(np.asarray(rim), np.asarray(line)); high = np.where(solid, 0.25 + 0.75 * deep / deep.max(), 0) * 255
    out = np.stack([red, high, np.zeros_like(red)], -1).astype('uint8')
    Image.fromarray(out).resize((W // 2, H // 2), Image.LANCZOS).save(sys.argv[2], optimize=True)
