# To do

What's still open for Republic Strategist. Ticked items move to
[CHANGELOG.md](CHANGELOG.md).

## Waiting on Casper
- [ ] **Music rework:** make `music_hub` and `music_menu` closer to the two songs Casper linked. YouTube is blocked in the build sandbox, so this needs the song names and what he likes about them (instruments, tempo, mood). The current tracks are fine as stand-ins. Since v0.29.1 Casper plays "Across the Stars" in the hub from his own `local_music` folder (copyrighted, never committed); a licence-free replacement in its spirit is still to come.
- [ ] **Subjugator heavy cruiser model:** the Separatist fortress flagship is a stand-in shape built in code. Needs a model (CC BY or free to use).
- [ ] **Planetary shield generator model:** the shield projector in heavy battles is a stand-in too.
- [ ] **Research props (optional):** Pte Vale's research screen and the Research Station are drawn with what the game already has. A lab bench, a holo-projector or a small station model would dress them up.
- [ ] **Legion / regiment models:** each regiment gets its own armour later (Casper has legion models). As of v0.24 non-story clones wear the unassigned regiment (9 kits). Another regiment only needs its textures: the kits pick textures by name prefix.
- [ ] **Ammo pouch texture:** as of v0.28.1 the pouch uses the regular clone attachments sheet (Casper's pick), and Bly's bandolier the plain kilt cloth. Casper is looking for the real `ammopouch` sheet, which would fix both.
- [ ] **327th leftovers** (v0.25): Commander Deviss has no textures of his own yet (his model is in the pack but not the game). The 327th has no engineer, heavy, paratrooper or spec ops models, so those 327th clones wear the 327th trooper.

## Planned
- [ ] **Classes and perk trees, part 2:** v0.15 has Infantry, Military Police, Medic, Spotter and Sniper. Still to come: Signaller, Recon, Pilot, Riot Control, Ordnance Specialist, ARC, ARF, BARC, Commando. Urban maps and fog of war will make Close Quarters and Home Territory do more.
- [ ] **More ship types** from the Ship Factory (only ARC-170s so far). Carriers ready V-19s, V-wings and Y-wings in battle as of v0.23; the factory's own ARC-170s still defend the world they were built on.
- [ ] **Ship Management Rework:** I want the management of your ships crew, boarding, etc to be much more user friendly and well designed.
- [ ] **Pirate ships:** all CR120 for now. More hulls later.
- [ ] **Improved Animations:** I want to improve all of the animations we currently have in the menus and hub world, fix their poses, make it look more better.
- [ ] **Rework Ground Combat:** Ground combat is missing so many things, maps, terrain, I want a rehaul of character moves/abilities, everything needs work.
- [ ] **Space overhaul (Casper, Dec 18), in six parts.** Part 1 (defence tiers, hardpoints, crippled ships, flagship / orbit / shield goals, fires, follow camera) is done in v0.22. Part 2 (fighter squadrons, named admirals, ship of the battle) is done in v0.23. Dedicated squadrons with optional tracker pilots, admirals with a grudge and the brig are done in v0.23.1; Ace callsigns, the brig as a transmission and ship repairs in v0.26. Part 3 (offence / defence / utility module slots with reactor power, fleet stores, Pte Vale's research tree and workshop, Research Stations, modules from traders, dark markets and pirates) is done in v0.29.
  - [ ] **Part 4, terrain and platforms:** asteroid fields, nebulae, ion cannons and Separatist defence platforms; modules that protect against them; Republic defence platforms built like planet structures (credits and supplies).
  - [ ] **Part 5, away events and orbital support:** Sgt Hunker radios a choice every 30-60 minutes of a battle (about 10 minutes to answer, a safe default if you don't); holding orbit gives your landing bombardment support, and enemy reinforcements can arrive in space while you fight on the ground.
  - [ ] **Part 6, boarding:** board crippled frigates and capitals with a detachment: a long ship-interior map (hallway kit), catch their commander before he reaches an escape pod. On a heavy world's flagship that commander is the admiral (for now a crippled flagship in a won battle hands the admiral over automatically).
- [ ] **Story Script Write-Out:** I want to write out the entire story, start to finish for the characters and cast.
- [ ] Relationship perks at Brother-in-arms (e.g. Hunker's ships get a speed bonus, you can assign him to a ship to "pay more attention to" or something).
- [ ] A memorial wall in the hub with the names of the fallen. (Will test out, 50/50 on this)
- [ ] A loyalty mission at the end of each story clone's storyline.
- [ ] Supply convoys between worlds that pirates can raid.
- [ ] Tessek's macrobinoculars (the ARF model has none). Story clones radio about their new kit as of v0.27.
- [ ] Actual blaster models (Casper can source these).
- [ ] **Intel overhaul (later, Casper Dec 18):** intel goes stale over time (an old report isn't worth much, so scouting stays useful), a Bothan contact in the hub who sells intel cheaper, and a full look at how scouting, buying and using intel fit together.

## Ideas (not approved yet)
- [ ] Folded side panel (v0.29.2): the arrow tab could glow when something new needs you (a ship waiting for orders, a world you just clicked), and a hotkey to fold it.
- [ ] Research, part 2: branches beyond ship modules (ground kit, buildings, intel), Vale's assistants speeding up a project, and Separatist prototypes you can only get by boarding (part 6).
- [ ] A module's history: a module that has been through battles on a decorated ship gets a small plaque ("Resolute's old batteries").
- [ ] More squadron types from the Ship Factory or research: Z-95s, ARC-170 recon flights that scout, LAAT gunship flights that help in the orbit zone.
- [ ] More help-library topics as new systems land (each with a small picture).
- [ ] Swap the remaining emoji in side panels (supply drop 📦, scouting 🔭) for drawn icons like the top bar. (The ship 🚀 and ⚙ are gone as of v0.19.)
- [ ] More work-talk lines for Rook and Hunker that change with your war progress.
- [ ] High Command directives, part 2: more directive types (hold a world for 48 h, win a ground battle without losses, escort a convoy), rewards beyond credits (a free ship, a named officer joining, a module schematic), and the officers reacting to your war progress in their small talk.
- [ ] Transmissions, part 3: Hutt loans due, supply drop ready, and lines that change with your relationship with the speaker. (Per-speaker blips, dock/building calls and click-to-fly are done in v0.20.)
- [ ] Republic core worlds matter too: if Kamino were ever threatened, dock deliveries slow down.
- [ ] A "Clear" / filter button on the intel console (only fights, only arrivals).

## Balance to check
- [ ] Modules and research (v0.29): reactor power 5 / 7 / 10 / 12 (Mixoo-1, frigate, Venator, command ship), Mk I-III draw 2-3 / 3-5 / 5-7. Research 1.5 to 12 h and 150 to 900 credits a project; a Research Station is +25% speed, one for tier II, two for tier III. Workshop builds 45 min to 3 h. Traders charge 1.5x, dark market schematics 2.2x the project's credits, couriers 40 credits. Sim on medium worlds (6 runs each with 3 / 4 / 5 Venators): no modules 0 / 4 / 5 wins, Mk II guns and plating 1 / 5 / 6, ion and shields 3 / 4 / 6, torpedoes and damage control 2 / 6 / 6.
- [ ] Squadrons (v0.23): prices 5 / 7 / 8 / 12 supplies, ready times 6 / 8 / 10 / 15 min, Auto budget 30 supplies a battle by default, half back for survivors. Sim runs: loose 1-2 h, medium 2-3.5 h, heavy 2.5-4.7 h. A lone Venator with Mixoo-1 still can't take a medium world; two Venators win about two in three.
- [ ] Admiral bounties: 350 credits dead, 600 captured. Ship of the battle: +2 reputation.
- [ ] Ship repairs (v0.26): own docks 20% hull per 10 min (free), field repairs 4%, outposts 90 to 700 credits and 15 to 60 min for a whole hull, 10% off per standing level. Field repairs stop at half a hull and rush jobs cost double for half the time (v0.26.1, Casper).
- [ ] Dedicated squadrons (v0.23.1): ranks at 0 / 6 / 15 / 30 XP, +12% a rank, pilots up to +25%. Pilots shot down: 60% of the worst sortie's losses (everyone if wiped out), then the ground rule. Ransom 800 / 450 credits.
- [ ] Space tiers (v0.22): sim runs give loose 1-1.5 h, medium 2-2.7 h, heavy 2.5-5 h depending on fleet size. Orbit holds 45 / 75 / 120 min. Flagship escorts soak 15% each (60% max). Wreck odds 40%.
- [ ] Intel price (v0.20): 150 credits for +50% (300 at fortified worlds). Cheap enough?
- [ ] Core world penalties (v0.19): droid squads +50% without Geonosis, offensives 1.5x slower without Raxus, income -25% without Muunilinst. Only 3 to win now (was 5 strongholds): is the war long enough?
- [ ] Supplies: ~48 a day per world against 3-6 upkeep per building.
- [ ] Hutt loans: 25% interest over 3 days.
- [ ] Death odds: 15% if you win, 35% if you lose, halved with a medic standing (only after a first wound). Casper OK'd these.
- [ ] Perk numbers (Steadfast +50% HP, Close Quarters +25% damage, Deadeye 25% double damage, and the rest). Casper approved the perks; tune the numbers with the dev menu's test battle.
