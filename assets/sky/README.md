# Skies

Panoramas (2048 x 1024, equirectangular) made from cube-face skyboxes on
[OpenGameArt](https://opengameart.org). The space battles have the skies
further down; `scripts/space/space_skies.gd` keeps the galaxy for the view out of the
hangars and all three for the dev menu (`gloomy.jpg` is a spare).

| File | Skybox | Author | Licence |
| --- | --- | --- | --- |
| `galaxy.jpg` | [Galaxy Skybox](https://opengameart.org/content/galaxy-skybox) | hc ([hackcraft.de](https://hackcraft.de)) | [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/) / [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/) |
| `corona.jpg` | Corona, from [Ulukai's space skyboxes](https://opengameart.org/content/ulukais-space-skyboxes) | Ulukai | [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/) |
| `redeclipse.jpg` | Red eclipse, from the same set | Ulukai | [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/) |
| `gloomy.jpg` | [Gloomy Skybox](https://opengameart.org/content/gloomy-skybox) | Pieter "Spiney" Verhoeven ([spiney.me](http://www.spiney.me/)) | [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/) |

- Corona and Red eclipse were made with Spacescape 0.3 (Alex Peterson, MIT).
  The eclipse in Red eclipse is based on a photo by Luc Viatour
  ([lucnix.be](https://www.lucnix.be), CC BY-SA 3.0), modified by Dratz-C.
- Changes: the six faces of each skybox were stitched into one panorama.
  Gloomy's empty lower half was filled with a dusty brown fading in below
  the horizon. Our panoramas of Corona, Red eclipse and Galaxy are shared under
  CC BY-SA 3.0 too. (OpenGameArt says CC BY 3.0 for Ulukai's set, the game Red
  Eclipse says CC BY-SA 3.0; we keep to the stricter one.)

## Battlefield skies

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
| `map_mire.jpg` (Mimban) | Mud Road (Pure Sky) |

By Greg Zaal and Jarod Guest (Kloofendal 48d Partly Cloudy, Kloppenheim 02 and 07, Table Mountain 2),
Greg Zaal (Kloofendal Overcast), Sergej Majboroda and Jarod Guest (Scythian Tombs, Overcast Soil,
Evening Road 01), Sergey Rudavin and Jarod Guest (Mud Road), Dimitrios Savva and Jarod Guest (Citrus Orchard Road), and Dimitrios Savva, Greg
Zaal and Jarod Guest (Belfast Sunset).

- Changes: the upper half of the 4k HDR only, the sun turned to the middle
  column, the brightest parts rolled off so it fits in a JPEG. Each world
  colours its own in the shader.

## Space battle skies

Panoramas from [Sketchfab](https://sketchfab.com), all [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/),
used by `scripts/space/space_skies.gd` behind the space battles and the space
cutscenes (4096 x 2048):

| File | Skybox | Author | Worlds |
| --- | --- | --- | --- |
| `goldcloud.jpg` | [Alien Space Nebula 1 (Skybox)](https://sketchfab.com/3d-models/alien-space-nebula-1-skybox-4a4e7aec37c04320a09ac4c7434b8810) | [Jungle Jim](https://sketchfab.com/jungle_jim) | Naboo, Coruscant, Anaxes and the other core worlds |
| `webs.jpg` | [Alien Space Nebula 2 (Skybox)](https://sketchfab.com/3d-models/alien-space-nebula-2-skybox-a1c688c6e8164fd4ad5a7e56047e8b50) | [Jungle Jim](https://sketchfab.com/jungle_jim) | Umbara, Felucia, Kashyyyk and the other wild worlds |
| `storm.jpg` | [Nebula skybox 16k](https://sketchfab.com/3d-models/nebula-skybox-16k-0d1e380993a842e6a0111f09c5cb6bdc) | [Jungle Jim](https://sketchfab.com/jungle_jim) | Mustafar, Geonosis, Dathomir and the other Separatist strongholds |
| `spiral.jpg` | [Space nebula HDRI panorama 360 skydome](https://sketchfab.com/3d-models/space-nebula-hdri-panorama-360-skydome-99bbafab741e406593796cc77b357b2a) | [Aliaksandr.melas](https://sketchfab.com/alexandr.melas) | Kamino, Christophsis, Mygeeto, Muunilinst |
| `embers.jpg` | [Starry galaxy sky HDRi background photosphere](https://sketchfab.com/3d-models/starry-galaxy-sky-hdri-background-photosphere-e85426f6c246446a87c01e3f8357d98d) | [Aliaksandr.melas](https://sketchfab.com/alexandr.melas) | Tatooine, Ryloth, Utapau and the other desert worlds |
| `bluehaze.jpg` | [Nebula space HDRi background photosphere](https://sketchfab.com/3d-models/nebula-space-hdri-background-photosphere-38e96b59f24345d9a757030eadc92bac) | [Aliaksandr.melas](https://sketchfab.com/alexandr.melas) | Mandalore, Carida, Chandrila |

- Changes: the picture taken off the model's sphere and resized, the haze
  between the clouds darkened and the brightest parts rolled off, so ships and
  bolts stand out; colours toned down a little. The gold cloud's two ends were
  matched where they join, its clouds carried on over the join and thinned out, and
  six round black holes in it, where a star had been cut out, filled from their
  edges; the blue haze's sun, burnt out to flat white, was given a glow that builds
  to its middle. The spiral galaxies' middles were clipped the same way:
  `tools/spiral_core.py` runs their arms on inwards.
- Which world gets which sky is the `worlds` list in `space_skies.gd`; `at`
  and `to` say which spot of the picture hangs where.
