# Republic Strategist

A clone army commander game made in **Godot 4**. Story scenes play like a visual novel, then you step up to the **holotable** to run a galactic campaign, and fights play out as **turn-based grid battles**.

Built to go with my [Clone Army Tracker](https://github.com/Mixa-Bosu/clone-army-tracker): load your tracker save and your own troopers, ranks and detachments show up in the game.

## Play it

1. Get **Godot 4.8** (standard version, not .NET) from [godotengine.org](https://godotengine.org/download).
2. Download this repo (green **Code** button → **Download ZIP**) and unzip it.
3. Open Godot → **Import** → pick the `project.godot` file in this folder.
4. Press **F5** (or the ▶ button). That's it!

## How to play

- **Holotable:** you walk up to the table and the map flickers on. Each army is a little holo-trooper standing on its planet. Click a planet to see who's there. Pick one of your armies, then click a planet linked by a gold line to jump there. Each army moves once per turn.
- **Red** is the Republic, **blue** is the Separatists, **grey** is up for grabs. Planets give credits every turn, spend them on new squads.
- **End turn:** if your army lands on the same planet as droids, a battle starts. Fight it yourself or auto-resolve.
- **Battles:** fought in 3D on terrain made for each planet (Geonosis desert and rock spires, Christophsis crystals, Felucia jungle...). Your troopers run, aim and shoot. Each trooper gets 2 actions. Moving costs 1, shooting ends the turn. Crates are half cover, walls are full cover and block shots. Medics can heal. Officers aim better.
- Capture every Separatist world to win.
- Controls: right-drag or Q/E to turn around the table, mouse wheel to zoom. In battle: WASD to pan, Q/E or middle-drag to turn, wheel to zoom, Tab for the next trooper.

## Use your own army

On the title screen pick **Load my army**, or drag your tracker's `.json` file onto the game window. Every unit that has troopers becomes a squad, and squads are grouped under their top unit. Ranks, roles (Medic, Sniper, Recon...) and Phase I/II carry over. `data/sample_army.json` shows the format.

Troopers lost in battle are only gone from that campaign, your tracker is never changed.

## Swap in your own art

Drop files into these folders with the right names and the game picks them up. Anything missing gets a placeholder.

| What | Where | Format |
|---|---|---|
| Story backgrounds | `assets/vn/backgrounds/<name>.png` (e.g. `command_deck.png`) | 1920×1080 PNG or JPG |
| Character sprites | `assets/vn/characters/<character>_<expression>.png` (e.g. `captain_neutral.png`) | Transparent PNG, ~1080 px tall, all on the same canvas size |
| Holotable model | `assets/models/holotable.glb` | glTF binary, metres, Y-up, top of the table at ~1 m |
| Trooper model | `assets/models/clone_trooper.glb` or `clone_trooper.fbx` | Any size, it's scaled to 1.8 m. Put FBX textures (`.jpg`/`.png`) in the same folder. If it faces the wrong way, change `TROOPER_TURN` in `scripts/command_room.gd` |
| Music | `assets/audio/<name>.ogg` | OGG |

Character names and colours live in `data/characters.json`.

## Animations

Troopers are animated in code (`scripts/battle/trooper_rig.gd`) by bending the model's bones: idle, run, aim, recoil and falling. It works with the 327th's Source (ValveBiped) skeleton out of the box. Proper animation clips (e.g. from Mixamo) can be added later with Godot's animation retargeting.

## Write story scenes

Stories are plain text files in `story/`. `intro.txt` plays when a campaign starts, `victory.txt` and `defeat.txt` at the end.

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
scripts/main.gd           title → story → holotable → battles
scripts/game_state.gd     campaign rules, planets, turns, enemy AI ("Game" autoload)
scripts/command_room.gd   3D room, holotable map and side panel
scripts/battle/           battle rules, 3D view, terrain, trooper + droid animation
scripts/models.gd         loads and prepares your 3D models
scripts/army_import.gd    reads clone army tracker saves
scripts/vn/               visual novel player and story reader
story/                    story scripts
data/                     sample army, character list
assets/                   your art, models and music
```

## Credits

- Holotable model: ["ISD Bridge Holotable | Starwars"](https://sketchfab.com/3d-models/isd-bridge-holotable-starwars-02f07fc213d04accaafc1146af6911b3) by [eemil](https://sketchfab.com/EmilSc), licensed [CC BY 4.0](http://creativecommons.org/licenses/by/4.0/). Textures were shrunk to 2048 px to keep the download small.
- 327th clone trooper model: from the 327th Star Corps Garry's Mod addon by AussiWozzi, used with their permission.
