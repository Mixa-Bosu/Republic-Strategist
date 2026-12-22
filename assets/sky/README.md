# Skies

Panoramas (2048 x 1024, equirectangular) made from cube-face skyboxes on
[OpenGameArt](https://opengameart.org). Used by `scripts/space/space_skies.gd`
(space battles; `gloomy.jpg` was Geonosis's sky until v0.62 and is spare now).

| File | Skybox | Author | Licence |
| --- | --- | --- | --- |
| `galaxy.jpg` | Galaxy | hc ([hackcraft.de](https://hackcraft.de)) | CC BY / CC BY-SA |
| `corona.jpg` | Corona | Ulukai | [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/) |
| `redeclipse.jpg` | Red eclipse | Ulukai | [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/) |
| `gloomy.jpg` | Gloomy | Pieter "Spiney" Verhoeven ([spiney.me](http://www.spiney.me/)) | [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/) |

- Corona and Red eclipse were made with Spacescape 0.3 (Alex Peterson, MIT).
  The eclipse in Red eclipse is based on a photo by Luc Viatour
  ([lucnix.be](https://www.lucnix.be), CC BY-SA 3.0), modified by Dratz-C.
- Changes: the six faces of each skybox were stitched into one panorama.
  Gloomy's empty lower half was filled with a dusty brown fading in below
  the horizon. These panoramas of the CC BY-SA skies are shared under
  CC BY-SA 3.0, like the originals.

## Battlefield skies (v0.62)

Sky photos from [Poly Haven](https://polyhaven.com),
[CC0](https://creativecommons.org/publicdomain/zero/1.0/), used by
`scripts/battle/map_look.gd` over the ground battles (4096 x 1024):

| File | Poly Haven asset |
| --- | --- |
| `map_cumulus.jpg` | Kloofendal 48d Partly Cloudy (Pure Sky) |
| `map_streaks.jpg` | Scythian Tombs (Pure Sky) |
| `map_storm.jpg` | Overcast Soil (Pure Sky) |
| `map_snowcloud.jpg` | Kloofendal Overcast (Pure Sky) |
| `map_sunset.jpg` | Belfast Sunset (Pure Sky) |
| `map_pinkclouds.jpg` | Citrus Orchard Road (Pure Sky) |
| `map_stars.jpg` | Kloppenheim 02 (Pure Sky) |
| `map_broken.jpg` | Kloppenheim 07 (Pure Sky) |
| `map_towering.jpg` | Table Mountain 2 (Pure Sky) |
| `map_evening.jpg` | Evening Road 01 (Pure Sky) |

- Changes: the upper half of the 4k HDR only, the sun turned to the middle
  column, the brightest parts rolled off so it fits in a JPEG. Each world
  colours its own in the shader.
