# Republic Strategist

A clone army commander game made in **Godot 4**. Story scenes play like a visual novel, then you step up to the **holotable** to run a galactic campaign, and fights play out as **turn-based grid battles**.

Built to go with my [Clone Army Tracker](https://github.com/Mixa-Bosu/clone-army-tracker): load your tracker save and your own troopers, ranks and detachments show up in the game.

## Play it

1. Get **Godot 4.8** (standard version, not .NET) from [godotengine.org](https://godotengine.org/download).
2. Download this repo (green **Code** button → **Download ZIP**) and unzip it.
3. Open Godot → **Import** → pick the `project.godot` file in this folder.
4. Press **F5** (or the ▶ button). That's it!

## How to play

- **The story:** you wake up from stasis on the small ship *Mixoo-1*. You were a Republic commander, captured by the Separatists and rebuilt part-droid, and you remember almost nothing. Droids board the ship and Jedi Knight Kaela Venn asks you to take command. That's the tutorial fight. After it you're sent to **Anaxes** to take temporary command.
- **Holotable:** the whole galaxy as it was in the Clone Wars: Deep Core, Core Worlds, Colonies, Inner Rim, Expansion Region, Mid Rim, Outer Rim, Hutt Space, Bothan Space, Wild Space and more, with the big hyperspace routes (Corellian Run, Perlemian, Hydian Way...). Worlds tint their space by owner: **orange** is your command, **red** is the rest of the Republic, **blue** is Separatist space. **🌌 Galaxy** zooms out, **◎ Focus** jumps back to you.
- **Fleets take time:** click your ship, then any world. It plots the fastest route (gold dashes) and flies lane by lane, 1-3 turns per lane, quicker on the trade routes. Droids in the way stop you.
- **Worlds take time too:** hold a world alone for 2 turns (unclaimed) or 3 turns (Separatist) to take it.
- **The Separatists plan:** they don't grab everything at once. Every so often they mass droids next to a target. You get an intel report (blue ring = where they're massing, red ring = the target) and a few turns to react before the fleet launches.
- **Win** by taking the 5 Separatist strongholds: Raxus, Geonosis, Muunilinst, Serenno and Mustafar.
- **Your planets:** click **Open planet** (or double-click it). 5 build slots, 1 open at the start:
  - **Republic Dock:** troopers from your tracker ship in here, one every 30 real minutes per dock. More docks, more troopers.
  - **Infirmary:** put a wounded trooper in a bed, they're back in 20 real minutes.
- **End turn:** if your ship lands on a planet with droids, a battle starts. Fight it yourself or auto-resolve. Win to capture the planet (and its build slots). Troopers who fall are wounded, not lost.
- **Battles:** fought in 3D on terrain made for each planet (Geonosis desert and rock spires, Christophsis crystals, Felucia jungle...). Each trooper gets 2 actions. Moving costs 1, shooting ends the turn. Crates are half cover, walls are full cover. Medics heal, officers aim better, Jedi cut down droids up close.
- The game saves on its own. **Continue** on the title screen picks up where you left off.
- Controls: WASD or middle-drag to pan, right-drag or Q/E to turn, mouse wheel to zoom. In battle: Tab for the next trooper.

## Use your own army

Buy figures → add them to the tracker → they join your army in the game.

1. In the [Clone Army Tracker](https://github.com/Mixa-Bosu/clone-army-tracker) press **Export for game** and save the `.json` file somewhere.
2. In the game press **Link my tracker export** (title screen) or **Sync tracker** (holotable), or just drag the file onto the game window.
3. New troopers queue up and ship in through your Republic Docks. Export again any time you add figures; the game re-reads the linked file every launch and only queues troopers it hasn't seen.

Ranks, roles (Medic, Sniper, Recon...), units and Phase I/II carry over. `data/sample_army.json` shows the format. Your tracker is never changed.

## Swap in your own art

Drop files into these folders with the right names and the game picks them up. Anything missing gets a placeholder.

| What | Where | Format |
|---|---|---|
| Story backgrounds | `assets/vn/backgrounds/<name>.png` (e.g. `mixoo_corridor.png`) | 1920×1080 PNG or JPG |
| Character sprites | `assets/vn/characters/<character>_<expression>.png` (e.g. `kaela_neutral.png`) | Transparent PNG, ~1080 px tall, all on the same canvas size |
| Holotable model | `assets/models/holotable.glb` | glTF binary, metres, Y-up, top of the table at ~1 m |
| Trooper model | `assets/models/clone_trooper.glb` or `clone_trooper.fbx` | Any size, it's scaled to 1.8 m. Put FBX textures (`.jpg`/`.png`) in the same folder. If it faces the wrong way, change `TROOPER_TURN` in `scripts/command_room.gd` |
| Officer model (Commander Rook) | `assets/models/clone_officer.fbx` | Same rig and textures as the trooper |
| Battle and planet models | `assets/models/b1_droid.glb`, `laat.glb`, `v19_torrent.glb`, `planet_*.glb` | Any size, scaled to fit |
| Ships on the holotable | `assets/models/venator.glb`, `assets/models/mixoo.glb` | Any size, scaled to fit. Nose pointing +Z |
| Music | `assets/audio/<name>.ogg` | OGG |

Character names and colours live in `data/characters.json`.

## Animations

Troopers are animated in code (`scripts/battle/trooper_rig.gd`) by bending the model's bones, Garry's Mod style: a smooth walk cycle with knee bend and hip sway, rifle held in both hands at port arms, shouldered when aiming, recoil and falling. Units follow smooth curved paths between tiles. Around the holotable one trooper leans on the table and the 327th officer stands back with his arms crossed. It works with the 327th's Source (ValveBiped) skeleton out of the box.

Battles open with a LAAT/i dropping your squad off, and V-19 Torrents (and your ARC-170s, once you have a Ship Factory) fly over every so often. While they wait for orders, troopers look around, check their rifles and shift their weight. B1 droids march with their E-5s. A third trooper works one of the wall consoles in the command room.

## Buildings

Each world you hold has 5 build slots: **Republic Dock** (tracker figures arrive here), **Infirmary** (heals one trooper) and **Ship Factory** (builds an ARC-170 every few turns; more ship types later).

## Write story scenes

Stories are plain text files in `story/`. `intro.txt` plays when a campaign starts, `tutorial_end.txt` after the first fight, `arrival.txt` at Anaxes, `victory.txt` and `defeat.txt` at the end.

```
[bg command_deck]
[show captain neutral left]
Captain: Commander on deck!
? Your first order:
- Request more troops -> reinforce
- Gather intel -> intel
[label reinforce]
[credits 150]
[end]
```

All commands are listed at the top of `scripts/vn/story.gd`.

> When exporting the game, add `*.txt, *.json` to **Export → Resources → Filters to export non-resource files** so the story files come along.

## Project layout

```
scenes/main.tscn          starts the game
scripts/main.gd           title → story → tutorial → holotable → battles
scripts/game_state.gd     campaign rules, planets, buildings, saves, enemy AI ("Game" autoload)
scripts/command_room.gd   3D room, camera and side panel around the holotable
scripts/room_dressing.gd  the dark command room: walls, consoles, screens, window
scripts/holo_map.gd       the holographic galaxy: regions, territory, routes, fleets
scripts/galaxy.gd         the galaxy data: worlds, regions, hyperspace routes
scripts/planet_view.gd    planet screen: build slots, docks, infirmary, ships in orbit
scripts/battle/           battle rules, 3D view, terrain, trooper + droid animation
scripts/models.gd         loads and prepares your 3D models
scripts/army_import.gd    reads clone army tracker exports
scripts/vn/               visual novel player and story reader
story/                    story scripts
data/                     sample army, character list
assets/                   your art, models and music
```

## Credits

- Holotable model: ["ISD Bridge Holotable | Starwars"](https://sketchfab.com/3d-models/isd-bridge-holotable-starwars-02f07fc213d04accaafc1146af6911b3) by [eemil](https://sketchfab.com/EmilSc), licensed [CC BY 4.0](http://creativecommons.org/licenses/by/4.0/). Textures were shrunk to 2048 px to keep the download small.
- 327th clone trooper and officer models: from the 327th Star Corps Garry's Mod addon by AussiWozzi, used with their permission.
- B1 droid: ["Star Wars B-1 droid"](https://skfb.ly/pGxED) by 𝖟𝖙𝖗𝖟𝖙𝖗, licensed [CC BY 4.0](http://creativecommons.org/licenses/by/4.0/).
- LAAT/i: ["Star Wars LAAT/i Gunship"](https://skfb.ly/oZKTN) by smithson17, licensed [CC BY 4.0](http://creativecommons.org/licenses/by/4.0/).
- V-19: ["V-19 Torrent Starfighter"](https://skfb.ly/oDJsy) by A308 Digital, licensed [CC BY 4.0](http://creativecommons.org/licenses/by/4.0/).
- Planets: ["Theia Prime D - Habitable Earth-like World"](https://skfb.ly/pPMMW), ["Theia Prime A - Molten lava planet"](https://skfb.ly/pPMrp) and ["Theia Prime C: Custom Sci-Fi Planet system"](https://skfb.ly/pPADJ) by ADITYA 3D, licensed [CC BY 4.0](http://creativecommons.org/licenses/by/4.0/).
- Venator: ["Venator Class Star Destroyer"](https://skfb.ly/6VUKX) by ForkyForklift, licensed [CC BY 4.0](http://creativecommons.org/licenses/by/4.0/).
- Republic frigate (Mixoo-1): ["Star Wars Republic Frigate"](https://skfb.ly/6RNL6) by iedalton, licensed [CC BY 4.0](http://creativecommons.org/licenses/by/4.0/).
- ARC-170: ["Star wars ship"](https://skfb.ly/6yxIo) by Mark Bai, licensed [CC BY 4.0](http://creativecommons.org/licenses/by/4.0/).
- Menu font: [Oswald](https://github.com/googlefonts/OswaldFont) by the Oswald Project Authors, [SIL Open Font License 1.1](assets/fonts/Oswald-OFL.txt).
- Sound effects in `assets/audio/sfx/` were synthesised from scratch for this game.
- The droid, gunship, fighter, Venator and planet models were simplified and their textures shrunk to keep the download small.
