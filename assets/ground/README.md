# Battle ground textures

Ground textures from [Poly Haven](https://polyhaven.com),
[CC0](https://creativecommons.org/publicdomain/zero/1.0/) (the 1k sets):
Dense Sand, Gravelly Sand, Grass Ground, Rocky Terrain, Rocky Terrain 02,
Snow 02, Snow 04, Snow Field Aerial, Farm Soil, Dark Rock, Dirty Concrete,
Concrete Wall 006, Concrete Slab Wall, Hangar Concrete Floor and Asphalt 02.
Also Cliff Side, Marble Cliff 03 and Bark Brown 02 (colour and
normal map only) for the cliffs, spires and great trees round the field
(`scripts/battle/land_rock.gdshader`).

By Rob Tuytel (Snow 02, Snow 04, Snow Field Aerial, Dirty Concrete, Asphalt 02, Bark Brown 02),
Amal Kumar (Rocky Terrain, Rocky Terrain 02, Farm Soil, Dark Rock, Marble Cliff 03), Dimitrios
Savva (Dense Sand, Concrete Slab Wall, Hangar Concrete Floor), Dario Barresi (Gravelly Sand),
Charlotte Baglioni (Grass Ground), Dario Barresi and Charlotte Baglioni (Concrete Wall 006), and
James Ray Cock, Jenelle van Heerden and Dario Barresi (Cliff Side).

Also these, all CC0, evened out so they repeat without a pattern:

| Set | Photo by |
| --- | --- |
| `dirt_floor` | dirt_floor by eye-candy.xyz, Poly Haven |
| `muddy_tracks` | muddy_tracks by Amal Kumar, Poly Haven |
| `tarred_gravel` | tarred_gravel by Dimitrios Savva, Poly Haven |
| `snow013` | Snow013 by ambientCG (Lennart Demes) |
| `rock035` | Rock035 by ambientCG (Lennart Demes) |
| `forest_leaves_02` | forest_leaves_02 by Rob Tuytel, Poly Haven |
| `brown_mud_03` | brown_mud_03 by Rob Tuytel, Poly Haven |
| `ground031` | Ground031 by ambientCG (Lennart Demes) |
| `rock058` | Rock058 by ambientCG (Lennart Demes) |
| `brown_mud_02` | brown_mud_02 by Rob Tuytel, Poly Haven (Mimban) |
| `brown_mud_rocks_01` | brown_mud_rocks_01 by Rob Tuytel, Poly Haven (Mimban) |
| `rust_coarse_01` | rust_coarse_01 by Dimitrios Savva and Rico Cilliers, Poly Haven (the iron in the old mine) |
| `ice003` | Ice003 by ambientCG (Lennart Demes) |
| `mud_cracked_dry_03` | mud_cracked_dry_03 by Dario Barresi, Dimitrios Savva, Poly Haven |
| `coral_mud_01` | coral_mud_01 by Rob Tuytel, Poly Haven |
| `concrete_floor_damaged_01` | concrete_floor_damaged_01 by Rob Tuytel, Poly Haven |
| `concrete_tiles_02` | concrete_tiles_02 by Charlotte Baglioni, Poly Haven |
| `decal_crack` | cracked_concrete by Dimitrios Savva, Poly Haven |
| `decal_puddle` | Ground050 by ambientCG (Lennart Demes) |
| `decal_pitted` | Concrete044B by ambientCG (Lennart Demes) |
| `decal_stripes` | RoadLines022B by ambientCG (Lennart Demes) |

The droid compounds' walls, posts and floors, all CC0 too
(`CompoundKit.SKINS` says which world has which):

| Set | Photo by |
| --- | --- |
| `clay_block_wall` | clay_block_wall by Amal Kumar, Poly Haven |
| `old_stone_wall` | old_stone_wall by Charlotte Baglioni, Poly Haven |
| `wood_trunk_wall` | wood_trunk_wall by Amal Kumar, Poly Haven |
| `concrete_wall_004` | concrete_wall_004 by Dario Barresi, Charlotte Baglioni, Poly Haven |
| `blue_metal_plate` | blue_metal_plate by Rob Tuytel, Poly Haven |
| `metal_plates_013` | MetalPlates013 by ambientCG (Lennart Demes) |
| `metal_plates_015` | MetalPlates015A by ambientCG (Lennart Demes) |
| `decal_grime_runs` | Leaking001 by ambientCG (Lennart Demes) |

The `decal_*` pictures (a puddle, a crack, worn concrete, painted stripes) were
cut out of those sets by us; `MapLand._marks` lays them over the ground.

`scars.png` is ours: craters, burns and tread marks for `GroundScars`
(red = burnt, green = height, blue = fresh earth, alpha = how much covers).
Twelve tiles: fresh craters and burns, treads, and old ones the sand has half
filled.

Each set is three 1024 px JPEGs:

- `<name>_albedo.jpg`: the colour photo.
- `<name>_normal.jpg`: the OpenGL normal map (from the EXR, levelled so it
  doesn't tilt the light).
- `<name>_rh.jpg`: red = roughness, green (and blue) = height. The height
  decides where one layer gives way to another.

`scripts/battle/ground.gdshader` mixes up to four sets per world (a base, patches,
a rocky slope layer and the worn track across the field); `Terrain.GROUND` in `scripts/battle/terrain.gd`
says which world uses which. `scripts/battle/roots.gdshader` paints the same
ground photo onto the soil of the scanned pine-root clumps.
