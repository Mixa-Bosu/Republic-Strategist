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

- `props/`: Casper's Sketchfab packs (v0.44), all [CC BY 4.0](http://creativecommons.org/licenses/by/4.0/),
  cut down in Blender to the pieces the battles use (textures at 1024 px, the fort's at 2048):

  | File | Sketchfab model | Pieces |
  | --- | --- | --- |
  | `props/turret_df9.glb` | ["Star Wars - DF.9 Turret Battle of Hoth"](https://skfb.ly/puAH9) by judpro | Turret (Base, Head) |
  | `props/lab.glb` | ["Sci Fi Science Lab"](https://skfb.ly/pArrF) by Desant_Art | Terminal, Door (Frame, LeafL, LeafR), Tank |
  | `props/kitchen.glb` | ["Star Wars Genesis - kitchen_assets_kit"](https://skfb.ly/pQLx7) by Léonard_Doye / Leoskateman | 13 benches, tables, stools, chair, cookers |
  | `props/pylon.glb` | ["Pylonne Star-Wars Moss"](https://skfb.ly/pIFOD) by michael50 | Tower, Pad |
  | `props/sunfire.glb` | ["Star Wars Outlaws Fort Sunfire (Ext) Assets"](https://skfb.ly/pKwr7) by honky | 25 buildings, walls, barricades, fences |

  Fort Sunfire came with a black base colour only, so its pieces wear our own
  paint (grey panels, dark seams and grime worked out from the pack's own
  normal map). The lab tank's liquid is drawn solid.

Godot extracts the textures next to each model on import; those files are
ignored by git (see `.gitignore`).
