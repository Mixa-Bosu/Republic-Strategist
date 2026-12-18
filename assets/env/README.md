# Battle environment models

- `rocks/` and `plants/`: photo-scanned models from [Poly Haven](https://polyhaven.com),
  [CC0](https://creativecommons.org/publicdomain/zero/1.0/). Photography and processing
  by Rob Tuytel, cleanup by Rico Cilliers.

  | File | Poly Haven asset |
  | --- | --- |
  | `rocks/boulder_a.glb` | Namaqualand Boulder 05 |
  | `rocks/boulder_b.glb` | Namaqualand Boulder 06 |
  | `rocks/rock_c.glb` | Coast Rocks 05 |
  | `rocks/outcrop_a.glb`, `outcrop_b.glb`, `outcrop_c.glb` | Coast Land Rocks 02, 03, 04 |
  | `rocks/scatter_a.glb` | Sand Rocks Small 01 |
  | `rocks/field_a.glb`, `field_b.glb` | Coast Rocks 03, 01 |
  | `plants/pine_roots.glb` | Pine Roots |
  | `plants/fir_tree.glb` | Fir Tree 01 (variants b and c) |
  | `plants/shrub.glb` | Searsia Lucida (variants d and e) |
  | `plants/succulent.glb` | Cheiridopsis Succulent (variants a to d) |

  Converted from the 1k .blend files with Blender: lower LODs, decimated to
  5-14k triangles, textures shrunk and saved as JPEG (plants keep an alpha PNG).
- `scifi_kit.glb`: 29 pieces of "Modular Sci-Fi MegaKit" by
  [Quaternius](https://quaternius.com), [CC0](https://creativecommons.org/publicdomain/zero/1.0/),
  bundled into one file with 1024 px textures.

Godot extracts the textures next to each model on import; those files are
ignored by git (see `.gitignore`).
