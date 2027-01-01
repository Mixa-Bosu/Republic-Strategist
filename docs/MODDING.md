# Using your own figures, art and stories

Back to the [front page](../README.md). How to play: [GUIDE.md](GUIDE.md).

- [Your own figures](#your-own-figures)
- [Your own art and sound](#your-own-art-and-sound)
- [Animations](#animations)
- [Writing story scenes](#writing-story-scenes)
- [Where everything is](#where-everything-is)

## Your own figures

Buy a figure, add it to the tracker, and he joins your army in the game.

1. In the [Clone Army Tracker](https://github.com/Mixa-Bosu/clone-army-tracker) press **Export for game** and save the `.json` file somewhere.
2. In the game press **Link tracker** on the title screen, or **Sync tracker** in the Esc menu, or drag the file onto the game window.
3. New troopers ship in through your Republic Docks. Export again whenever you add figures: the game reads the linked file at every launch and only queues the men it hasn't seen.

Ranks, roles (Medic, Sniper, Recon...), units, Phase I or II and trooper pictures (tracker Update 2.3 and later) carry over. A role sets a man's class, and a unit with "77th", "38th" or "496" in its name sets his armour. The game has no armour for the 327th, 212th and 5th Fleet, so those men wear the 77th's.

Start a new campaign with an export linked and your army is only your real clones. The first few arrive aboard the *Steadfast* in the opening and the rest through the docks. The Mixoo-1's crew are still there for the story. Attachments are free, and there are no rank or class limits.

**Back to the tracker:** tick **Sync ranks & KIA to tracker?** on the difficulty screen and the game writes `clone-army-promotions.json` next to your export. The tracker's **Import from game** button (Update 2.5) reads the promotions and marks the fallen. Without that, the game never touches your tracker.

`data/sample_army.json` shows the format.

## Your own art and sound

Drop files into these folders with the right names and the game picks them up. Anything missing gets a placeholder.

| What | Where | Format |
|---|---|---|
| Story backgrounds | `assets/vn/backgrounds/<name>.png` (e.g. `mixoo_corridor.png`) | 1920×1080 PNG or JPG. A `<name>_depth.png` beside it (white = close, black = far) gives it depth |
| Character sprites | `assets/vn/characters/<character>_<expression>.png` (e.g. `kaela_neutral.png`) | Transparent PNG, ~1080 px tall, all on the same canvas size |
| Holotable model | `assets/models/holotable.glb` | glTF binary, metres, Y-up, top of the table at ~1 m |
| Trooper models | `assets/models/clone_unassigned_*.fbx` | The unassigned regiment, one file per kit. Every regiment is its own sheets on these (`77_armor.jpg`, `77_helmet.jpg` ...) |
| Pieces any clone can wear | `assets/models/bandolier.scn`, `cross_strap.scn` (the strap across the chest), the same two lying over what's under them (`bandolier_pauldron.scn`, `bandolier_cross.scn`, `bandolier_both.scn`, `cross_strap_pauldron.scn`, `cross_strap_comm.scn`, `cross_strap_comm_pauldron.scn`), `comm_box.scn`, `shoulder_clip.scn`, `one_aerial.scn`, `rps6_back.scn` | Made by `tools/bake_pieces.gd` and `tools/bake_rps6.gd`; painted per regiment (`77_bandolier.jpg` ...) |
| Battle and planet models | `assets/models/droid_b1.fbx`, `droid_b2.fbx` (rigged, ValveBiped; paints `droid_<paint>_<material>.jpg`), `laat.glb` (the 83rd's own: `laat_miasma_hull.jpg`, `laat_miasma_parts.jpg` and what they built onto her, `laat_miasma_rig.glb`), `v19_torrent.glb`, `planet_*.glb` | Any size, scaled to fit |
| Ships on the holotable | `assets/models/venator.glb`, `assets/models/mixoo.glb` | Any size, scaled to fit. Nose pointing +Z |
| Music | `assets/audio/music/<name>.ogg`; which song plays where (battles, the ship, story scenes, a world of its own) is in `data/music.json` | OGG |
| Your own music (never uploaded) | `local_music/music_hub.mp3` (hub), `music_menu.mp3` (title), or a file named like any track in `assets/audio/music/`, or the folder **DEV > Open my music folder** opens | MP3, OGG or WAV. Plays instead of ours (`music_hub` takes its turn with the hub's songs). The folder is in `.gitignore`, so copyrighted tracks stay on your PC |
| The clones' and droids' hums and grunts | `data/voices.json` (one line a man or a kind of droid: how deep, how gravelly, how quick), then `python3 tools/voices.py` | The WAVs in `assets/audio/voice/` are made by that tool; keep their import on PCM (uncompressed) |

Character colours live in `data/characters.json`; the clones' names in `scripts/talk/cast.gd` (their short ranks are spelled in one place, `scripts/ranks.gd`).

## Animations

The clones move on Mixamo and motion-capture clips from `assets/anims/`, fitted to their Source (ValveBiped) skeleton.

- `tools/bake_anims.gd` bakes FBX files into the clip libraries: `godot --headless -s res://tools/bake_anims.gd`, with the files in `anim_src/hub` and `anim_src/loco` (not in the repo).
- `tools/bake_walks.gd` makes the sixteen walks and the ways of standing you see aboard: `godot --headless --path . res://tools/bake_walks.tscn`. One line of numbers a walk. `scripts/crew/crew_body.gd` keeps the boots on the floor.
- Where there's no clip for something, `scripts/battle/trooper_rig.gd` bends the bones in code.

## Writing story scenes

Stories are plain text files in `story/`: `chip/` is the main story, `pods/` the men who went in the escape pods, `veteran/` the customs officer on Christophsis, `cold/` General Renn and his prison on Umbara, `side/` the regiments' calls and Sergeant Hunker's own story (the gun deck, and the Venator *Emberwake*), `soi/` Corporal Soi's story (2 Platoon, Mygeeto, Umbara), `ridge/` Lieutenant Rook's (the ridge on Mimban; the parts you play are in `scripts/ridge/`); `victory.txt` and `defeat.txt` play at the end. (`intro.txt`, `tutorial_end.txt` and `arrival.txt` are the old opening, kept for old saves.)

A scene plays in **real time in a place**: `[place ship command]` builds the Mixoo-1 round you, and people walk, run, turn, sit down, work and talk in it with their words over their heads. A camera in the corner of the room watches and cuts to the next one as you walk from room to room; the **V** key changes to first person, where you can walk about yourself. Somebody far away talks over his helmet's comms, two fingers to it, and works them with the buttons on his wrist.

```
[place ship command]
[put minks table_3]
[put you lift]
[walk you table_1]
[cam table]
[face minks you]
Minks: Here's the plan, General.
[clip minks gest/hard_nod]
[wait_for you]
? What do you say?
- "Go on." -> go
```

The commands are listed at the top of `scripts/live/live_stage.gd`, and each place says at the top of its own file in `scripts/live/places/` what's in it: where people can stand, its cameras, and what it can do (`[do lights red]`, `[do ramp open]`). [place off] goes back to the drawn way:

Characters stand in the scene from the waist up: a character the game has a 3D model for shows as that model, live, and anyone else as his picture from `assets/vn/characters/`. The scene moves around them: they slide in from their side, backgrounds cross-fade and drift slowly, and whoever speaks steps forward a touch. A background can also be a **3D shot** of ships (`[cine arrival ships=venator,arc170 planet=green]`): a ship dropping out of hyperspace, a fly-by, a run in on a world, a fleet in orbit, an ambush, one of your own ships opening fire on you, a ship breaking up, a descent through cloud. The shots and their options are listed in `scripts/cine/cine_shots.gd`. A script can also shake the screen, flash it, fade to black, push the camera in, wash the scene in a colour, sound an alarm, add sparks, debris, dust or blaster bolts, and play a sound. The **MOTION** button next to Skip turns the moving parts off.

```
[bg command_deck]
[fx sparks]
[show captain neutral left]
[shake 14 0.5]
Captain: Commander on deck!
? Your first order:
- Request more troops -> reinforce
- Gather intel -> intel
[label reinforce]
[credits 150]
[end]
```

All commands are listed at the top of `scripts/vn/story.gd`.

## Exporting the game

The settings are in the project (`export_presets.cfg`): **Project → Export → Windows Desktop → Export Project**. You get an `.exe` and a `.pck`, and they have to stay together.

- A preset of your own needs `*.txt, *.json, CHANGELOG.md` in **Resources → Filters to export non-resource files/folders**. Without it the story is missing, and so is the version on the title screen.
- `local_music/` is left out, so your own tracks don't end up in a game you pass on. In an exported game, put them in `%APPDATA%\Godot\app_userdata\Republic Strategist\music`.

## Where everything is

```
scenes/main.tscn          starts the game
scripts/main.gd           title → story → tutorial → holotable → battles
scripts/game_state.gd     campaign rules, planets, buildings, saves, enemy AI ("Game" autoload)
scripts/command_room.gd   3D room, camera and side panel around the holotable
scripts/room_dressing.gd  the dark command room: walls, consoles, screens, window
scripts/holo_map.gd       the holographic galaxy: regions, territory, routes, fleets
scripts/galaxy.gd         the galaxy data: worlds, regions, hyperspace routes
scripts/planet_view.gd    planet screen: build pads, orbit, patrol, ships (planet_stage.gd is its 3D world)
scripts/economy.gd        supplies, upkeep, branded parts, Hutt loans, world reputation
scripts/logistics_view.gd the Logistics screen (supplies, parts market, debt, worlds)
scripts/holonet.gd        Chime's world visits, campaigns, local voices and outreach
scripts/holonet_office.gd Chime's holonet office screen (worlds, unclaimed, Senate, requisitions)
scripts/senate.gd         Senate support, standing and holonet broadcasts
scripts/envoy.gd          the council, Chime's requisition trips and orders
scripts/talk/             story clones (cast.gd), their conversations (talks.gd), dialogue box, Story menu, difficulty screen
scripts/cards/            the card table in the mess: the rules and the men's heads (card_hand.gd), cards and washers, your seat, buttons, their lines (their hands are crew/crew_cards.gd)
scripts/range/            the firing range: the room, its trolleys and droids, bolts and marks, your hands and blasters, your round, the men's scores and lines (how they shoot is crew/crew_shoot.gd)
scripts/crew/             the hub's clones walking the ship (the crew, and every man of yours who is aboard), their chats and greetings
scripts/ship_lesson.gd    Sgt. Hunker talks you through a ship's own screen, once
scripts/armoury_view.gd   the Armoury (Rook) and Hangar (Hunker)
scripts/trooper_panel.gd  one clone up close (slides in from the right)
scripts/perks.gd          every class's perks, one of two at each rank (with perk_hex.gd and perk_card.gd)
scripts/class_page.gd     the Armoury's Classes tab, one class at a time
scripts/class_tab.gd      a clone's own class and perks (his Class tab in the lockers)
scripts/ship_card.gd      a ship card (Hangar)
scripts/army_screen.gd    the detachment terminal: build detachments, pick their leaders (the men stand on team_stage.gd)
scripts/ship_thumbs.gd    ship pictures and the spinning 3D ship in the side panel
scripts/intel_console.gd  the intel console at the bottom of the side panel
scripts/core_worlds_panel.gd  the Separatist core worlds fold-out in the war bar
scripts/talk/transmissions.gd + transmission_panel.gd  XCOM-style radio messages from your team
scripts/bodygroups.gd     regiment kits, rank markings and Garry's Mod style bodygroups
scripts/battle/poncho_cloth.gd  the 83rd's poncho: cloth that moves
scripts/cine/laat_skins.gd  a gunship in a regiment's own paint (the 83rd's)
scripts/gear_shop.gd      attachments cost credits, per trooper: prices, what's his, what's free (with gear_card.gd)
scripts/handbooks.gd      which classes are unlocked, who teaches them, the crew's handbooks
scripts/memories.gd       what the chip lets you remember: the two Coruscant Guard scenes and their classes
scripts/training.gd       clones learning a class from the crew: who teaches, how long, what they know
scripts/beside.gd         the fights beside other regiments: who calls, where, what it is about
scripts/finds.gd          secrets hidden round the ship and the skins they open
scripts/contacts.gd       the other regiments' commanders: relations, offers, support, joint operations
scripts/contact_jobs.gd   the missions each of them wants you to command
scripts/expeditions.gd    small jobs for a few of your men: the boards, the odds, who comes home and with what
scripts/expedition_jobs.gd the jobs of each regiment, and what their commanders say about them
scripts/expedition_board.gd the list of jobs on the regiment terminal
scripts/ambush.gd         an expedition that is ambushed: how often, the turns you have, who goes, what becomes of the men
scripts/rescue_pick.gd    the pick of two men at the gunship
scripts/battle/search_rescue.gd the rescue itself: three places to search, the way back
scripts/skills.gd         the six skills: what a man comes with (START, LEANS, CREW), what he learns, and what a bar does in a battle
scripts/skill_block.gd    those six as a block for any screen that shows a trooper
scripts/contact_lines.gd  what they and Chime say on the channels
scripts/regiment_office.gd the regiment channels screen
scripts/high_command_view.gd the line to High Command: both officers and their orders
scripts/regiments.gd      whose armour is unlocked in the Armoury, and what a clone in a locked one wears
scripts/directives.gd     High Command directives (Cross and Tallis in the hub)
scripts/space/            space battle map, orders, icons
scripts/space/space_hud.gd  what's on screen in a space battle (with fleet_pane.gd and ship_ring.gd)
scripts/battle/           battle rules, 3D view, terrain, trooper + droid animation
scripts/battle_report.gd  the report after every battle, ground and space
scripts/battle/field_air.gd  night and storms in a ground fight: who sees how far, lamps, hand flares (looks in field_lights.gd)
scripts/battle/guns.gd    every blaster: who may carry it, what it does, how it is held (gun_hold.gd puts it in his hands)
scripts/battle/perk_rules.gd  what each perk and class button does (numbers in abilities.gd, looks in perk_fx.gd)
scripts/battle/battle_hud.gd  what's on screen in a ground battle (with squad_pane.gd and unit_tags.gd)
scripts/battle/aim_cam.gd   the over-the-shoulder aim view, the kill shot and the rocket man's close-up (and the tests that keep the camera out of walls)
scripts/models.gd         loads and prepares your 3D models
scripts/army_import.gd    reads clone army tracker exports
scripts/vn/               story reader and player
scripts/ridge/            Lieutenant Rook's story on Mimban: the soup, the set, the trench, the wire, and the night with Talk or Listen
scripts/live/             the story's real-time scenes: the stage, the men, and places/ to play them in
scripts/cine/             cutscenes: 3D shots, the loading scene in the hangar, the gunship ride before ground battles (one gunship a detachment), lines said in a shot (cine_say.gd), men who go where a recording went with their boots held to the deck (cine_steps.gd), the flight to a prize (cine_breach.gd), the helmet going on through his own eyes (cine_helmet.gd), the space battle intro
scripts/hangar_bay.gd     the hangar's shell: walls, roof, mouth, floor markings, beacons, stores and workshop corner (what stands on the pad is ship_decks.gd)
scripts/craft_swap.gd     the craft terminal's swap: one craft fades out as a hologram and the other fades in
scripts/muster.gd         what waits at the gunship in the hangar (the first mission, a landing, a boarding party, another regiment's fight), who can go and who leads them aboard (the pick, a row per detachment, is muster_panel.gd)
scripts/battle_loads.gd   reads a ground battle's files during the gunship ride, and learns which they are
story/                    story scripts
data/                     sample army, character list, the files each world's battle reads (battle_loads.json)
assets/                   your art, models and music
```

Two checks to run before a push: `python3 tools/check_credits.py` (everybody whose work is in the game is credited) and `python3 tools/check_comments.py` (comments talk about the code and nothing else).
