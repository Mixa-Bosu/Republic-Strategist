# Battle environment models

- `clutter/` (v0.62): what lies about on the battlefields, from
  [Poly Haven](https://polyhaven.com), [CC0](https://creativecommons.org/publicdomain/zero/1.0/),
  cut down to a few hundred triangles a piece with 512 px textures:
  `fern.glb` (Fern 02), `broadleaf.glb` (Anthurium Botany 01), `bush.glb` (Wild
  Rooibos Bush), `branch.glb` (Dry Branches Medium 01), `driftwood.glb` (Dead
  Quiver Branch 01), `stones.glb` (Namaqualand Stones 01), `log.glb` (Dead Tree
  Trunk), and `grass.png`, four tufts off the sheet of Grass Medium 01. By Rob Tuytel
  and Rico Cilliers (Fern 02, Anthurium Botany 01, Grass Medium 01), James Ray Cock and
  Jenelle van Heerden (Wild Rooibos Bush), Rico Cilliers (Dry Branches Medium 01), Greg Zaal
  and Jenelle van Heerden (Dead Quiver Branch 01, Namaqualand Stones 01) and Rob Tuytel
  (Dead Tree Trunk).
- `nature/` (v0.87): cliffs, arches, trees and tall plants round the fields, see
  its own `README.md`.
- `rocks/` and `plants/`: photo-scanned models from [Poly Haven](https://polyhaven.com),
  [CC0](https://creativecommons.org/publicdomain/zero/1.0/). By Rob Tuytel (Coast Rocks
  05, Pine Roots), Rob Tuytel and Rico Cilliers (Coast Rocks 01 and 03, Coast Land Rocks 02, 03
  and 04, Sand Rocks Small 01, Fir Tree 01), Jenelle van Heerden and Dario Barresi (Namaqualand
  Boulder 05), Jenelle van Heerden and Greg Zaal (Namaqualand Boulder 06), and James Ray Cock and
  Jenelle van Heerden (Searsia Lucida, Cheiridopsis Succulent).

  | File | Poly Haven asset |
  | --- | --- |
  | `rocks/boulder_a.glb` | Namaqualand Boulder 05 |
  | `rocks/boulder_b.glb` | Namaqualand Boulder 06 |
  | `rocks/rock_c.glb` | Coast Rocks 05 |
  | `rocks/outcrop_a.glb`, `outcrop_b.glb`, `outcrop_c.glb` | Coast Land Rocks 02, 03, 04 |
  | `rocks/scatter_a.glb` | Sand Rocks Small 01 |
  | `rocks/field_a.glb`, `field_b.glb` | Coast Rocks 03, 01 |
  | `plants/pine_roots.glb`, `pine_roots_a_cut.png`, `pine_roots_b_cut.png` | Pine Roots (the pictures are the same scan, the soil cut out by us) |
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
  | `props/sunfire.glb` | ["Star Wars Outlaws Fort Sunfire (Ext) Assets"](https://skfb.ly/pKwr7) by honky | 25 buildings, walls, barricades, fences |
  | `props/pylon.glb` | our own comms mast (v0.79.5) | Tower, Pad |

  Fort Sunfire came with a black base colour only, so its pieces wear our own
  paint (grey panels, dark seams and grime worked out from the pack's own
  normal map). The lab tank's liquid is drawn solid.

- `ship_kit.glb` (v0.57): 71 more pieces of the same Quaternius kit (CC0) for the Mixoo-1's walls, decks,
  ceilings and columns, with 2048 px textures. The kit's red stripes are swapped for its plain sheets and its
  logo decals are left out. The rooms tint it (`PAINT` in `scripts/ship_kit.gd`).

- `ship_doors.glb` (v0.81): the Mixoo-1's doors, door frames, corridor arches, name boards, door
  controls and screen frames. Our own models, made by `tools/ship_doors.py` (Blender's Python module).
  Their paint is `../ship/paint_*.jpg`, mixed by `tools/ship_paint.py` from Metal 038, Metal 027 and
  Painted Metal 004 by [ambientCG](https://ambientcg.com),
  [CC0](https://creativecommons.org/publicdomain/zero/1.0/). `../ship/letters.png` is the made-up
  lettering on the ship's screens, our own (`tools/ship_letters.py`).

- `props/ship/`: the furniture and machines in the Mixoo-1's rooms (v0.57), from Sketchfab, all [CC BY 4.0](http://creativecommons.org/licenses/by/4.0/).
  Decimated in Blender, scaled to metres, standing on the floor with the front to +z, textures at 512 to 1024 px:

  | File | Sketchfab model | Pieces | Changed |
  | --- | --- | --- | --- |
  | `props/ship/locker.glb` | ["Sci-Fi Locker"](https://sketchfab.com/3d-models/sci-fi-locker-d094c872f8724aa3aba90d04b3bd73cf) by [Igor_K.](https://sketchfab.com/Igor_K.) | LockerShut, LockerOpen, LockerAjar | repainted slate blue and dark gold |
  | `props/ship/bunk.glb` | ["SCI-FI Bed"](https://sketchfab.com/3d-models/sci-fi-bed-9f94c0a097814596aa3f1f8ecae73fc7) by [Ragnarrokk](https://sketchfab.com/Ragnarrokk) | Pod | orange toned down |
  | `props/ship/med_bed.glb` | ["Hospital Bed"](https://sketchfab.com/3d-models/hospital-bed-02ab679ff3f24018a8bcaf30b3b2cd47) by [CobbleGames](https://sketchfab.com/cobblegames) | Bed | size only |
  | `props/ship/surgery.glb` | ["Sci-fi Operation table"](https://sketchfab.com/3d-models/sci-fi-operation-table-091fe81b15a9439996dee0ac9f19fed9) by [monkeypunk.studio](https://sketchfab.com/monkeypunk.studio) | Table, Drum, Screen, Rig | teal turned grey blue |
  | `props/ship/cart.glb` | ["Medical Cart"](https://sketchfab.com/3d-models/medical-cart-2a0a574f9e374702af8c415fce296f45) by [NicolasVB](https://sketchfab.com/NicolasVB) | Cart | recoloured grey |
  | `props/ship/curtain.glb` | ["Bed Curtain and Vital Signs Monitor"](https://sketchfab.com/3d-models/bed-curtain-and-vital-signs-monitor-295ed50eeaa249e8bbeed7b305d3da71) by [Ethan Cragun](https://sketchfab.com/EDIIIC) | Rail, CurtainEnd, CurtainL, CurtainR, Monitor | size only |
  | `props/ship/scan.glb` | ["VitaCore-X - medical equipment"](https://sketchfab.com/3d-models/vitacore-x-medical-equipment-137fab1732d04990b896aca769cd39fe) by [Brian Trepanier](https://sketchfab.com/CMBC) | Scan | only the screen unit |
  | `props/ship/seat.glb` | ["SF Chair"](https://sketchfab.com/3d-models/sf-chair-75900f98ba744dffb02af763189d029b) by [DonaldCareme](https://sketchfab.com/DonaldCareme) | Seat | size only |
  | `props/ship/reactor.glb` | ["Draft Sci-fi Nuclear Reactor"](https://sketchfab.com/3d-models/draft-sci-fi-nuclear-reactor-f5de4be4ca7948e998e01d9d40d6d28e) by [19vitali99](https://sketchfab.com/19vitali99) | Core | size only |
  | `props/ship/desk.glb` | ["Nuclear Reactor Control Panel"](https://sketchfab.com/3d-models/nuclear-reactor-control-panel-277cb52b569c4e3598b3a948ddd6e75c) by [Jacob Smith](https://sketchfab.com/ChampComputings) | Desk | size only |
  | `props/ship/pipes.glb` | ["Sci-Fi Machinery: Pipes Modular Asset Pack"](https://sketchfab.com/3d-models/sci-fi-machinery-pipes-modular-asset-pack-0b8188107ef040149f2f71eb08e9ce16) by [somni](https://sketchfab.com/3d.somni) | RunA to RunD, Straight, Elbow and the red ones | size only |
  | `props/ship/generator.glb` | ["Sci-fi generator"](https://sketchfab.com/3d-models/sci-fi-generator-32c5436e8e9c459eac7471dce7c3878f) by [aksinia0987](https://sketchfab.com/aksinia0987) | Generator | size only |
  | `props/ship/servers.glb` | ["Sci-Fi Servers"](https://sketchfab.com/3d-models/sci-fi-servers-37fd7c8ef38d4e5290cf6597394909c8) by [Michael V](https://sketchfab.com/bossdeff) | ServerA, ServerB | size only |
  | `props/ship/mess_table.glb` | ["Sci-fi-ish Cafeteria Table"](https://sketchfab.com/3d-models/sci-fi-ish-cafeteria-table-2b73653b6feb41f88f251251d39f8316) by [Carson](https://sketchfab.com/drone86c) | Table, Bench | size only |
  | `props/ship/vending.glb` | ["Sci-Fi Vending Machine"](https://sketchfab.com/3d-models/sci-fi-vending-machine-68037eecca30497b92cd6087ca2e3a43) by [louis-muir](https://sketchfab.com/louir-muir) | Vending | size only |
  | `props/ship/tray.glb` | ["Metal Food Tray"](https://sketchfab.com/3d-models/metal-food-tray-8981052059c1482786b34240115d5c35) by [Kami Rapacz](https://sketchfab.com/kuroderuta) | Tray | size only |
  | `props/ship/crate.glb` | ["Sci-fi cargo crate"](https://sketchfab.com/3d-models/sci-fi-cargo-crate-ac36898521304e51a8e305aa602f1f5b) by [andreas9343](https://sketchfab.com/andreas9343) | Crate | size only |
  | `props/ship/ammo.glb` | ["Sci-Fi crate / ammunition box (2)"](https://sketchfab.com/3d-models/sci-fi-crate-ammunition-box-2-342efe4d70f94d37a4edd66a15c39502) by [ul1tka](https://sketchfab.com/ul1tka) | Ammo | size only |
  | `props/ship/case.glb` | ["Star Wars Imperial Crate"](https://sketchfab.com/3d-models/star-wars-imperial-crate-c148bb00b7ba4c838fb2697aae9c009f) by [Ioana Oprisan](https://sketchfab.com/ioanaoprisan) | Case | size only |

- `field/`: props for the bigger battlefields (v0.82.1). Sources and licences are in `field/README.md`; unlike the
  other folders, its textures are in git.

Godot extracts the textures next to each model on import; those files are
ignored by git (see `.gitignore`).
