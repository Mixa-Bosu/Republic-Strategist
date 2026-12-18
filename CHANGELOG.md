# Changelog

Everything added to Republic Strategist so far, newest first. Each version is
one round of changes. The open items are in [TODO.md](TODO.md).

## v0.22 (Dec 18): Space overhaul, part 1: defence tiers, hardpoints, win goals
The first of six parts of Casper's space battle overhaul (Empire at War feel, our own ideas on top).
- **Loose, Medium and Heavy worlds:** every Separatist world now has a defence tier, and its guard fleet is rolled from it.
  - **Loose:** recently captured, or its fleet was drawn away to prepare an offensive. 3 in 4 have no capital ship, about 60% have one frigate, plus 2-4 small ships. A space fight there runs about 1-2 hours.
  - **Medium:** worlds far from the Separatist core, or still building up. At least one capital ship (up to three), usually frigates, plenty of small fry. About 2-3 hours.
  - **Heavy:** their core worlds and Dooku's fortresses. Four to six capital ships around a Lucrehulk (core worlds) or a Subjugator (fortresses), a planetary shield, tougher hulls and reinforcements after 90 minutes. Up to 6 hours.
  - Worlds change tier: a world the droids just took is loose for a day or two, then digs in. When they launch an offensive, the staging world's escorts go with it and it's loose for a while. Loose worlds stock back up over time.
  - **Intel finds them:** with 50% intel the planet panel shows the tier and why ("Recently captured: they haven't dug in yet."). Crossing 50% on a loose world, Cpl Tessek (or Rook, or Minks) radios it in.
- **New Separatist ships:** Recusant destroyer, Tri-fighter wings, Hyena bomber wings (their torpedoes go through shields), droid gunboats, and stand-ins for the Subjugator heavy cruiser and the planetary shield projector. Y-wing and V-wing models are in for the fighter squadrons in part 2.
- **Hardpoints:** frigates and capital ships have a shield generator, hangar bays, turbolaser batteries, engines and a bridge, each with its own health. Point at an enemy ship to see them; right-click one to aim your selected ships at it. Knock out the shield generator and her shields are gone for good, the hangar and she stops launching fighters, a battery and she loses firepower, the engines and she's dead in space, the bridge and she's **crippled**.
- **Crippled ships** drift out of the fight, listing and burning (an ADRIFT tag). Separatist frigates and capitals sometimes end up adrift instead of blowing up. Win the battle and their wrecks are salvaged for credits and supplies (boarding them comes in part 6). Right-click a wreck to finish her off.
- **Three ways to win the space stage** (any one does it, as well as destroying everything):
  - **Break their flagship:** cripple or destroy it and their fleet runs. Its escorts soak up to 60% of the hits aimed at it while they're close, so deal with them first.
  - **Hold orbit:** keep your ships alone in the orbit zone in front of the planet for 45 min (loose), 75 min (medium) or 2 h (heavy).
  - **Drop the planetary shield:** destroy its projector and the way to the surface is open.
  - When they attack your worlds, they win by holding your orbit for 40 minutes.
  - Sgt Hunker radios in each one ("Bridge hit on their flagship! The clankers are running, sir!", "We own the sky over Felucia, sir! Orbit's ours.", "Planetary shield's down over Felucia! The door's open, sir!").
- **Battle screen:**
  - **Objectives panel** under the title, with a progress bar for each goal; click one to look at it.
  - The **orbit zone** is drawn on the map with who holds it and a progress ring.
  - The **defence tier** under the title, flagships with a gold badge and how much their escorts soak.
  - **Visible damage:** fires as the hull goes and on knocked-out hardpoints, glowing hull breaches with a burst of sparks, smoke off crippled ships, engines going dark.
  - A **planetary shield** bubble around the planet that flares and fades when its projector goes down.
  - **Follow camera:** F, or the follow button on the ship card and the command wheel.
  - The ship card lists the ship's hardpoints with their health.
- **Auto or hands-on:** Auto now runs the whole fleet (a commander moves ships into the orbit zone, goes for the flagship's escorts and then its bridge, aims at hardpoints and fires abilities). Orders you give by hand stand until they're done. With Auto off it's all yours; ships still shoot what's in range. Veteran droid crews aim for your guns and engines.
- **Developer menu:** a Space Test section: a throwaway battle against a loose, medium or heavy world with a small, standard or big fleet. The battle map gets a **SPEED** button (1x, 10x, 60x, 300x) in test battles. Nothing is kept and test battles are never saved.

## v0.21 (Dec 18): Quieter radio, rank insignia, 3D ships in space battles
- **Radio** is much quieter: the key-up click is about 12 dB down (it was blaring) and the static under transmissions about 11 dB down.
- **Armoury guide stays put:** the dialogue box under Rook (and Hunker) now has a fixed size, so a long line no longer squashes the 3D view and makes him jump when you click a class or a clone.
- **Rank insignia from the tracker:** the same badges as the clone army tracker (chevrons, bars, squares, diamond, star, sabers; Privates have none) now sit beside the RANK and NEXT RANK names in a clone's panel, on the corner of each Armoury card, and next to the highest rank aboard in a ship's drop-down. Long rank names shrink to fit, or go onto two lines (Warrant Officer).
- **Space battles:** the ship pictures in the fleet strip at the bottom are now small 3D models of each ship. The selected (or hovered) one turns slowly; the rest hold still so big fleets stay smooth.

## v0.20.1 (Dec 18): Radio sound
- Casper picked **radio B** (walkie-talkie). It's now slower and longer (about a second: a soft hiss, the key-up click, a squelch that swells in and settles), and faint **open-channel static** plays under every transmission, fading in and out with it. The other three options are gone.
- Developer menu: "Radio sound" plays it.
- To do: an **intel overhaul** later (intel going stale, a Bothan contact in the hub).

## v0.20 (Dec 18): Orders menu, hidden intel, catch-up radio
- **Ship rows fit their text:** the side-panel rows now grow with what's in them, so the yellow status line ("Orbiting Corellia", "? AWAITING ORDERS") no longer runs out of the frame. Long names get "…".
- **Orders menu:** click a ship that's flashing at the edge of a hostile world and a big menu opens in the middle of the screen: **Pass through**, **Scout**, **Siege** or **Wait**, each with its own drawn icon (ship slipping past, macrobinoculars, landing arrows on a planet, hourglass), what it does and why it's greyed out if you can't pick it. The ship doesn't move on until you choose. Keys 1 to 4 pick, Esc is Wait. The old buttons in the side panel are gone; a **Give orders** button reopens the menu.
- **Wait:** lets go of the ship and Commander Minks radios back ("Roger, Commander. Mixoo-1 will wait for further instructions." and others). The ship stops flashing, shows "◷ waiting" on the map, and can still be found by the enemy.
- **Hidden intel:** enemy worlds no longer show their numbers. Droid figures on the map show **?** and the side panel says Ground forces / Warships / Commander: unknown until you know. 25% intel shows ground forces, 50% warships, 75% their commander, 100% their weak spots. An intel bar shows how far you are.
- **Buy intel:** Bothan spies sell +50% intel on any enemy world from its side panel (150 credits, 300 for the fortified worlds). Or scout it with a small ship as before. Your own worlds, worlds where your troops stand and worlds where your ships sit are always known.
- **Click a transmission** to fly the camera to where it happened (a ▸ VIEW tag shows when it's about a world).
- **More radio calls:** Pte Vale (or Chime) for new clones at a dock, Pte Torque for finished buildings and ones that broke down, Pte Pike for men out of the infirmary or med bay, Sgt Hunker for couriers with ship parts and new ARC-170 squadrons, Vale for bought intel. Each speaker's typing blips have their own pitch.
- **Catch-up after being away:** what happens while the game is closed is saved up. When you come back, Commander Minks welcomes you back and the team runs through the big things over the radio (losses and captures first, repeats grouped: "3 new clones came in through the docks while you were away"). These wait until the welcome-back panel is closed.
- **Radio sound:** 4 made-up radio clicks to choose from (two-tone squelch, walkie-talkie click and hiss, holo-comm warble, digital data chirp). Switch between them in the developer menu.
- **Help library:** "Sieges" became **Hostile worlds** (pass through, scout, siege and wait explained), plus a new **Scouting and intel** topic. Reading the map and Transmissions were updated.
- **Developer menu:** an Orders & Radio section: put a ship at the edge of a Separatist world, fake a catch-up, switch the radio sound, dock and building calls.

## v0.19 (Dec 18): Transmissions, core worlds, tidier side panel
- **Transmissions** (XCOM 2 style): while you're zoomed in on the holotable, your team radios in at the top of the screen with their portrait and name plate. The lines change each time:
  - Commander Minks: ships arriving ("Sir, we've arrived at Corellia", "Sir, Steadfast has made it to Corellia" and more), ships holding at a hostile system, worlds taken, lost or freed.
  - Lt. Rook: droids massing, fleets launching, counter-attacks, ambushes, generals down.
  - Sgt Hunker: space battles starting, joined, won or lost, new ships, ship reputation.
  - Cpl Tessek: scouting finished or spotted.
  - If a speaker has fallen, the next of the team takes over. Zoomed out or in another screen, messages wait (up to 2 minutes) and you get the short note at the bottom instead.
- **Ships waiting for orders** slowly flash gold and blue on the map (with "? orders") and in the side panel.
- **Selection rings:** clicking a ship highlights it and puts a small, thin, steady ring around its world. Clicking the world gives the big gold ring as before.
- **Intel console:** the intel list is now a small terminal at the bottom of the side panel (mono font, timestamps, new lines type themselves out, blinking cursor). Ship arrivals and every radio message are logged there too.
- **Map colour key** moved out of the side panel into the help library (new topics: Reading the map, Core worlds, Transmissions and intel).
- **Separatist core worlds** replace the 5 "strongholds": **Geonosis** (droid foundries), **Raxus** (Separatist Parliament), **Muunilinst** (Banking Clan vaults). Take all three to win. Each one taken weakens them: droid squads cost 50% more without Geonosis, offensives come a third less often without Raxus, their income drops 25% without Muunilinst. Kamino (clone production) and Coruscant (the Senate) are marked as the Republic's core worlds. Serenno and Mustafar stay heavily fortified.
- **Core worlds counter:** a hexagon and a number at the right of the war bar. Hover it for the list (held or taken, what each does); click one to find it on the map. Core worlds also have a small tag under their name on the holotable.
- **Planet side panel:** "REPUBLIC CONTROLLED" (or Separatist, Hutt, Unclaimed; "· YOUR COMMAND" on yours) at the top, then Region, Income ("+40 credits every 30 min"), Supplies, People, Defences and Core world in neat rows. Forces are grouped: In orbit, On the ground, Enemy forces.
- **Ship rows:** each ship shows a picture of its model, its class and how many are aboard. Click it for the drop-down: the ship spinning in 3D, the highest rank aboard, an **Open ship** button (a drawn ship icon instead of the old cog), its orders and a folding crew list. With nothing selected, the side panel lists all your ships; click one to fly the camera to it.
- **Developer menu:** a Comms section to fire test transmissions (arrival, droids massing, space battle, scout report).

## v0.18 (Dec 18): UI polish pass
- **Title:** a random story clone each time you start the game (no more rotation).
- **Story menu:** the story panel now really slides out beside the clone instead of popping in.
- **Armoury and Hangar:** the camera is in close on Rook and Hunker (head and chest), on a black background with LED strips. Talking to them in there gives their own Armoury and Hangar dialogue.
- **Tabs** no longer squash their text to a few letters on hover (Armoury, Army, ship sheet).
- **War progress bar:** its own slim strip under the top bar. Hover a colour to see whose it is.
- **? Help library** at the top left: topics on the left, how it works on the right. The controls hint at the bottom of the map moved in here.
- **Resources in mm:ss** replaces "+39 in 15:51". Hover it and a panel folds out with everything coming in and going out over the next 24 hours, each with a timer.
- **New icons**, picked by Casper: credits (the Republic credit sign in a hexagon), supplies (stacked crates), timer (hourglass), pause (bars in a hexagon), and centred I/II/III perk nodes.
- **Top bar:** the Armoury button is now **Logistics** (the Armoury is still under Army). The war-clock speed button moved into the developer menu.

## v0.17 (Dec 17): Test battles
- **Test battle** in the developer menu: choose how many Infantry, Military Police, Medics, Spotters and Snipers (up to 8), their rank (which sets their perks), 1 to 4 droid squads, and defence or siege. Then fight it yourself or auto-resolve it.
- Test battles use throwaway clones: no XP, wounds, deaths or service records reach your campaign.
- Casper approved the perks as they are (v0.15).

## v0.16 (Dec 17): Developer menu
- **Developer menu** (F10, or **DEV** in the command room's top bar). Its buttons fire events right away so you can test them:
  - Time: speed 1x/2x/5x/10x, skip 1 hour, 6 hours or a day.
  - Separatists: droid raid on a garrisoned world, their next offensive now, rebel trouble, a broken building.
  - Space: a space battle where your first ship is, escape pods from a ship lost in a live battle, pods landing on a friendly world or captured on a droid world.
  - Pirates and Hutts: pirate hail, boarding party, debt collectors, stopped and searched.
  - Troops: +5 XP to everyone, wound one, KIA one, heal everyone, finish the docks and infirmaries.
  - Credits and story: +1000 credits, +100 supplies, the supply drop again, Minks's check-in.

## v0.15 (Dec 17): Classes and perk trees, KIA sync
- **Classes:** every clone has a class from his tracker role (no role = Infantry). Clones the tracker doesn't know can pick one in their panel.
- **Perk trees:** three perks per class, one per rank (Lance Corporal, Corporal, Sergeant), unlocked in order from the trooper panel. Cards show a gold ★ PERK tag when one is waiting.
  - Infantry: Drilled, Shoulder to Shoulder, Hold the Line.
  - Military Police: Steadfast, Close Quarters, Home Territory.
  - Medic: Field Stim, Not on My Watch, Pre-Battle Check-Up.
  - Spotter: Target Marked, Range Finder, Forward Observer.
  - Sniper: Steady Aim, Deadeye, Ghost.
- **Armoury > Classes:** all 14 classes with their perk-tree diagrams and the clones in each. Nine are marked "soon".
- **KIA sync:** with tracker sync on, the fallen go into the same file as promotions. The tracker (Update 2.5) marks them KIA with a red card. KIA clones don't rejoin from the tracker.
- Tracker Update 2.5: the button is now **Import from game**, KIA can be cleared in the edit form, and Military Police is a role.

## v0.14 (Dec 17): Title cast and tracker sync
- **Main menu:** an XCOM-style character shot on the right. The story clones take turns, one every 8 seconds, half in shadow under a warm side light with a cold rim. Fallen clones drop out of the rotation.
- **Sync promotions to tracker?** A tick box on the difficulty screen (needs a linked tracker). With it on, every promotion of a tracker clone is written to `clone-army-promotions.json` next to your tracker export. Army > Promotions shows where the file is.
- **Clone army tracker Update 2.4:** Barracks > Backup and restore > **Import promotions** reads that file and updates the ranks. Promotions it already has are skipped, so you can import as often as you like.

## v0.13 (Dec 17): One-model bodygroups
- Unassigned clones now use a single model with every attachment as its own part (Casper's AllAttachments FBX). Parts are shown and hidden in code instead of switching between combo models.
- The trooper panel's bodygroups: Helmet, Binoculars (none/down/up), Backpack, plus **Hair** (16 cuts) and **Facial hair** (7 styles) when the helmet is off.
- New files: CHANGELOG.md and TODO.md.

## v0.12 (Dec 17): Bodygroups
- Garry's Mod-style bodygroups for unassigned clones in the Armoury trooper panel. Each clone's choice is saved, and he wears the same kit in battle.

## v0.11 (Dec 17): Unassigned troopers, the Memorial, music
- Every clone outside the story cast wears the plain **unassigned trooper** model. Story clones keep the 327th armour.
- **Wounded first:** the first time a clone goes down he's always only wounded. Only a clone who has been wounded before can die.
- **Memorial** tab in the Armoury. Fallen clones get a red KIA highlight in the roster.
- Pte Winks is renamed **Pte Chime** (old saves carry over).
- New music: hub ambience (`music_hub`) and a lo-fi title track (`music_menu`), both synthesised for the game.
- The guide camera in the Armoury and Hangar is closer (upper body).
- Fixed the editor warnings. One of them hid a bug in the war effort %.

## v0.10 (Dec 17): Armoury, Hangar, deaths
- **Armoury rework:** Lt. Rook is the only guide, and the cards are 3D headshots. Clicking a clone slides in his panel: 3D model with his LEGO photo, rank and next rank, role, service record as a backstory, and your own notes.
- **Hangar:** the Ships tab, with Sgt Hunker as the guide.
- **Clones can die** in ground battles. Dead story clones leave the hub, the others mourn for 2 days, and Minks has a memorial talk. Wounded clones tell you how it hurts.
- **Story tab:** live idle-animated models. A story panel slides open beside the clone you click, with chapters, a tip for the next one and a Talk button. A relationship guide on the right.
- **Ship recall:** ships in a battle can be sent away after a 15-minute regroup. Siege clocks wait until the space battle is won.
- Kaela removed. The cast is now **Dawnbreaker Company**, a company of the 327th, with its own lore.
- The 327th ARF trooper model (Tessek and ARF-role clones). Tessek, Sully and Torque are in the hub.
- When someone chimes in during a dialogue, their name and face appear on the plate. The module list scrolls.

## v0.9 (Dec 17): Story clones
- Cast: Commander Minks, Lt. Rook (ARC), Sgt Hunker (pilot), Cpl Tessek, Pte Vale, Pte Winks, Pike (medic), Sully, Torque.
- Hover them in the hub for a name tag, click to talk. The chunky dialogue box shows a live 3D portrait and replies with arrows/Enter/click.
- Storyline chapters, lore questions, small talk, relationships, and Minks checking in every 6 hours.
- **Story menu:** war effort %, story %, and relationship and plot progress per clone.
- **Difficulty:** Acolyte, Warrior, Master, Lord.
- Kenney UI pieces (bars, panels, cursor, font).

## v0.8 (Dec 17): Command wheel and economy
- Zero Company-style **command wheel** in space battles.
- **Reinforcements** join running battles. Enemy crews gain veterancy.
- Armoury as its own screen, with the pilot and ARC helpers, sorted by company/platoon/detachment.
- **Supplies** as a second currency: building upkeep, broken buildings, branded parts, Hutt loans and debt collectors.
- **World reputation**, with talks to win worlds over.
- Chunky blue Empire-at-War style UI. Fixed the DEV speed crash and the empty ship-order boxes.

## v0.7 (Dec 17): Ship manager
- Ship screen: paint, crew, hardpoints, modules, med bay and service record.
- RTS-style space battle HUD, defence plans, and unique ship abilities.

## v0.6 (Dec 17): Space war
- Live real-time space battles. **3-stage sieges:** space battle, landings, then the counter-attack.
- Fleets, escape pods, pirates hailing and interdicting, and new ship models.

## v0.5 (Dec 16): Veterans and real time
- Trooper XP and promotions, daily supply drops, Separatist generals, station bounties, and Jedi on loan.
- Real-time war: credits every 30 minutes, offline catch-up, and a weekly pause.
- Hutts, space stations and shops, the Army screen, and a faction progress bar.
- Live capture countdowns, droid holdouts and counter-attacks. Docks pick arrivals at random.

## v0.4 (Dec 16): Battlefront-style menus
- Battlefront II-style menus and title tiles, synthesised sounds, and music.
- The Venator and new ships, and the Ship Factory.
- Fixed the editor crash on first import (textures compressed on the CPU).

## v0.3 (Dec 16): The galaxy
- A big Clone Wars galaxy on the holotable, with slower planned Separatist offensives.
- A detailed command room and smoother animations.

## v0.2 (Dec 16): 3D and the campaign story
- Holotable model, 327th trooper models and textures, holo-trooper map markers.
- 3D top-down battles with planet terrain and code-animated troopers and droids.
- Story: the Mixoo-1 rescue, the tutorial fight, Anaxes as home world, autosave.

## v0.1 (Dec 16): Starter project
- Visual novel scenes, the holotable campaign, grid battles, and the clone army tracker import.
