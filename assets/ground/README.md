# Battle ground textures

Ground textures from [Poly Haven](https://polyhaven.com),
[CC0](https://creativecommons.org/publicdomain/zero/1.0/) (the 1k sets):
Dense Sand, Gravelly Sand, Grass Ground, Rocky Terrain, Rocky Terrain 02,
Snow 02, Snow 04, Snow Field Aerial, Farm Soil, Dark Rock, Dirty Concrete,
Concrete Wall 006, Concrete Slab Wall, Hangar Concrete Floor and Asphalt 02.
Since v0.62 also Cliff Side, Marble Cliff 03 and Bark Brown 02 (colour and
normal map only) for the cliffs, spires and great trees round the field
(`scripts/battle/land_rock.gdshader`).

`scars.png` is ours: craters, burns and tread marks for `GroundScars`
(red = burnt, green = height, blue = fresh earth, alpha = how much covers).

Each set is three 1024 px JPEGs:

- `<name>_albedo.jpg`: the colour photo.
- `<name>_normal.jpg`: the OpenGL normal map (from the EXR, levelled so it
  doesn't tilt the light).
- `<name>_rh.jpg`: red = roughness, green (and blue) = height. The height
  decides where one layer gives way to another.

`scripts/battle/ground.gdshader` mixes three sets per world (a base, patches
and a rocky slope layer); `Terrain.GROUND` in `scripts/battle/terrain.gd`
says which world uses which. `scripts/battle/roots.gdshader` paints the same
ground photo onto the soil of the scanned pine-root clumps.
