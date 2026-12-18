# To do

What's still open for Republic Strategist. Ticked items move to
[CHANGELOG.md](CHANGELOG.md).

## Waiting on Casper
- [ ] **Music rework:** make `music_hub` and `music_menu` closer to the two songs Casper linked. YouTube is blocked in the build sandbox, so this needs the song names and what he likes about them (instruments, tempo, mood). The current tracks are fine as stand-ins.
- [ ] **Subjugator heavy cruiser model:** the Separatist fortress flagship is a stand-in shape built in code. Needs a model (CC BY or free to use).
- [ ] **Planetary shield generator model:** the shield projector in heavy battles is a stand-in too.
- [ ] **Legion / regiment models:** each regiment gets its own armour later (Casper has legion models). As of v0.24 non-story clones wear the unassigned regiment (9 kits). Another regiment only needs its textures: the kits pick textures by name prefix.
- [ ] **Regiment textures still missing:** `ammopouch` (the ARF's ammo pouch is flat white, so it starts off) and `right_eye` (eyes are a flat dark colour). Major has no marking set of his own (wears the Captain's red; the tracker's Major colour is orange).
- [ ] **Republic High Command models:** both are in the game files (v0.24). Casper picks what they're for.
- [ ] **327th texture pack** (Casper, Dec 18): base, ARC, Bly, K Company, medic/bacta and Tyto sets. Not used yet: what should they go on?

## Planned
- [ ] **Classes and perk trees, part 2:** v0.15 has Infantry, Military Police, Medic, Spotter and Sniper. Still to come: Signaller, Recon, Pilot, Riot Control, Ordnance Specialist, ARC, ARF, BARC, Commando. Urban maps and fog of war will make Close Quarters and Home Territory do more.
- [ ] **More ship types** from the Ship Factory (only ARC-170s so far). Carriers ready V-19s, V-wings and Y-wings in battle as of v0.23; the factory's own ARC-170s still defend the world they were built on.
- [ ] **Ship Management Rework:** I want the management of your ships crew, boarding, etc to be much more user friendly and well designed.
- [ ] **Pirate ships:** all CR120 for now. More hulls later.
- [ ] **Improved Animations:** I want to improve all of the animations we currently have in the menus and hub world, fix their poses, make it look more better.
- [ ] **Rework Ground Combat:** Ground combat is missing so many things, maps, terrain, I want a rehaul of character moves/abilities, everything needs work.
- [ ] **Space overhaul (Casper, Dec 18), in six parts.** Part 1 (defence tiers, hardpoints, crippled ships, flagship / orbit / shield goals, fires, follow camera) is done in v0.22. Part 2 (fighter squadrons, named admirals, ship of the battle) is done in v0.23.
  - [ ] **Part 3, modules and research:** one offence and one defence module slot per ship, a scrollable view of the modules you own in the Ships tab, a research tree run by Pte Vale in the hub, crafting from schematics (dark market, research), research stations on planets for speed and tiers. The Ordnance bay and Expanded flight deck modules from v0.23 move into the new slots here.
  - [ ] **Part 4, terrain and platforms:** asteroid fields, nebulae, ion cannons and Separatist defence platforms; modules that protect against them; Republic defence platforms built like planet structures (credits and supplies).
  - [ ] **Part 5, away events and orbital support:** Sgt Hunker radios a choice every 30-60 minutes of a battle (about 10 minutes to answer, a safe default if you don't); holding orbit gives your landing bombardment support, and enemy reinforcements can arrive in space while you fight on the ground.
  - [ ] **Part 6, boarding:** board crippled frigates and capitals with a detachment: a long ship-interior map (hallway kit), catch their commander before he reaches an escape pod. On a heavy world's flagship that commander is the admiral (for now a crippled flagship in a won battle hands the admiral over automatically).
- [ ] Scout and Phase 1.5 helmets: the regiment textures include `helmet_scout` and `p15helm`, but none of the models has those meshes. If Casper has the models, they become two more kits.
- [ ] **Story Script Write-Out:** I want to write out the entire story, start to finish for the characters and cast.
- [ ] Relationship perks at Brother-in-arms (e.g. Hunker's ships get a speed bonus, you can assign him to a ship to "pay more attention to" or something).
- [ ] A memorial wall in the hub with the names of the fallen. (Will test out, 50/50 on this)
- [ ] A loyalty mission at the end of each story clone's storyline.
- [ ] Supply convoys between worlds that pirates can raid.
- [ ] Bodygroups for story clones too (their own 327th attachment models), some story characters may even promote and put on some macrobinoculars or something, and talk about it too!
- [ ] Actual blaster models (Casper can source these).
- [ ] **Intel overhaul (later, Casper Dec 18):** intel goes stale over time (an old report isn't worth much, so scouting stays useful), a Bothan contact in the hub who sells intel cheaper, and a full look at how scouting, buying and using intel fit together.

## Ideas (not approved yet)
- [ ] Squadron veterancy: a squadron that survives battles keeps its name and gets better, and its pilots could be clones from the tracker with the Pilot role.
- [ ] Admirals that come back: one who escaped remembers how you beat them and brings a counter next time (more flak if you won with fighters, and so on).
- [ ] Captured admirals as a resource: hand them to Republic Intelligence for intel on a core world, or ransom them through the Hutts.
- [ ] More squadron types from the Ship Factory or research: Z-95s, ARC-170 recon flights that scout, LAAT gunship flights that help in the orbit zone.
- [ ] More help-library topics as new systems land (each with a small picture).
- [ ] Swap the remaining emoji in side panels (supply drop 📦, scouting 🔭) for drawn icons like the top bar. (The ship 🚀 and ⚙ are gone as of v0.19.)
- [ ] More work-talk lines for Rook and Hunker that change with your war progress.
- [ ] Transmissions, part 3: Hutt loans due, supply drop ready, and lines that change with your relationship with the speaker. (Per-speaker blips, dock/building calls and click-to-fly are done in v0.20.)
- [ ] Republic core worlds matter too: if Kamino were ever threatened, dock deliveries slow down.
- [ ] A "Clear" / filter button on the intel console (only fights, only arrivals).

## Balance to check
- [ ] Squadrons (v0.23): prices 5 / 7 / 8 / 12 supplies, ready times 6 / 8 / 10 / 15 min, Auto budget 30 supplies a battle by default, half back for survivors. Sim runs: loose 1-2 h, medium 2-3.5 h, heavy 2.5-4.7 h. A lone Venator with Mixoo-1 still can't take a medium world; two Venators win about two in three.
- [ ] Admiral bounties: 350 credits dead, 600 captured. Ship of the battle: +2 reputation.
- [ ] Space tiers (v0.22): sim runs give loose 1-1.5 h, medium 2-2.7 h, heavy 2.5-5 h depending on fleet size. Orbit holds 45 / 75 / 120 min. Flagship escorts soak 15% each (60% max). Wreck odds 40%.
- [ ] Intel price (v0.20): 150 credits for +50% (300 at fortified worlds). Cheap enough?
- [ ] Core world penalties (v0.19): droid squads +50% without Geonosis, offensives 1.5x slower without Raxus, income -25% without Muunilinst. Only 3 to win now (was 5 strongholds): is the war long enough?
- [ ] Supplies: ~48 a day per world against 3-6 upkeep per building.
- [ ] Hutt loans: 25% interest over 3 days.
- [ ] Death odds: 15% if you win, 35% if you lose, halved with a medic standing (only after a first wound). Casper OK'd these.
- [ ] Perk numbers (Steadfast +50% HP, Close Quarters +25% damage, Deadeye 25% double damage, and the rest). Casper approved the perks; tune the numbers with the dev menu's test battle.
