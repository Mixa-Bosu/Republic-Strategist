# Battle ground textures

Ground textures from [Poly Haven](https://polyhaven.com),
[CC0](https://creativecommons.org/publicdomain/zero/1.0/): Dense Sand,
Gravelly Sand, Grass Ground, Rocky Terrain, Rocky Terrain 02, Snow 02,
Snow 04 and Snow Field Aerial (the 1k sets).

Each set is three 1024 px JPEGs:

- `<name>_albedo.jpg`: the colour photo.
- `<name>_normal.jpg`: the OpenGL normal map (from the EXR, levelled so it
  doesn't tilt the light).
- `<name>_rh.jpg`: red = roughness, green (and blue) = height. The height
  decides where one layer gives way to another.

`scripts/battle/ground.gdshader` mixes three sets per world (a base, patches
and a rocky slope layer); `Terrain.GROUND` in `scripts/battle/terrain.gd`
says which world uses which.
