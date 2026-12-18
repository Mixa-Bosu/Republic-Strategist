# To do

What's still open for Republic Strategist. Ticked items move to
[CHANGELOG.md](CHANGELOG.md).

## Waiting on Casper
- [ ] **Droid textures** (v0.39): Casper's B1 and B2 models came without their materials, so every droid is flat tan (B1) or gunmetal (B2). The 12 B1 and 5 B2 variants differ only in paint. With the material files (b1_body, b1_head, B1_backpack, b2_battledroid for each variant, like the 212th's VTFEDIT folder) they drop straight in, and battles can give Geonosis droids, snow droids, pilots and ship security their own look.
- [ ] **Pike's rifle model** (Casper: "coming soon"): Pte Pike plays the rifle idle in the hub with empty hands until it arrives.
- [ ] **Music rework:** make `music_hub` and `music_menu` closer to the two songs Casper linked. YouTube is blocked in the build sandbox, so this needs the song names and what he likes about them (instruments, tempo, mood). The current tracks are fine as stand-ins. Since v0.29.1 Casper plays "Across the Stars" in the hub from his own `local_music` folder (copyrighted, never committed); a licence-free replacement in its spirit is still to come.
- [ ] **Subjugator heavy cruiser model:** the Separatist fortress flagship is a stand-in shape built in code. Needs a model (CC BY or free to use).
- [ ] **Planetary shield generator model:** the shield projector in heavy battles is a stand-in too.
- [ ] **Planetary ion cannon model** (v0.30): the cannon on the battle map is a stand-in built in code (a dish on a tower).
- [ ] **Separatist defence platform models** (v0.30): their platforms, satellites and mines use the same "Package 1" models as yours. Their own models would tell the two sides apart at a glance.
- [ ] **Research props (optional):** Pte Vale's research screen and the Research Station are drawn with what the game already has. A lab bench, a holo-projector or a small station model would dress them up.
- [ ] **Legion / regiment models:** each regiment gets its own armour later (Casper has legion models). As of v0.24 non-story clones wear the unassigned regiment (9 kits); the 327th came in v0.25, the 212th in v0.35 and the 5th Fleet (the story cast's regiment) in v0.38. Since v0.36 every regiment gets every class (Casper's rule): a missing class borrows the unassigned model with the regiment's armour and a baked helmet repaint. Another regiment only needs its textures (and any model the 327th doesn't already have): the kits pick textures by name prefix.
- [ ] **Ammo pouch texture:** as of v0.28.1 the pouch uses the regular clone attachments sheet (Casper's pick), and Bly's bandolier the plain kilt cloth. Casper is looking for the real `ammopouch` sheet, which would fix both.
- [ ] **Paint jobs on the fill-in helmets** (v0.36): the borrowed spec ops, engineer, heavy and para helmets carry each regiment's base paint. Company paints (Ghost Company, K Company, Bly...) still show their base colours on those helmets; the bake tool can make those too if Casper wants them.
- [ ] **327th leftovers** (v0.25): Commander Deviss has no textures of his own yet (his model is in the pack but not the game). The 327th has no engineer, heavy, paratrooper or spec ops models, so those 327th clones wear the 327th trooper.

- [ ] **Models for boarding** (v0.37): the Separatist **leader** on the bridge is a B1 with a gold star (a tactical droid) or a simple officer figure built in code (a captain or admiral). A tactical droid, a Neimoidian or human Separatist officer and a **commando droid** (the bridge guards are B2s as of v0.39.1; commando droids could take over, or patrol the corridors) would make the deck read at a glance. The escape pods and the security console are built in code.

## Planned
- [ ] **Classes and perk trees, part 2:** v0.15 has Infantry, Military Police, Medic, Spotter and Sniper. Still to come: Signaller, Recon, Pilot, Riot Control, Ordnance Specialist, ARC, ARF, BARC, Commando. Urban maps and fog of war will make Close Quarters and Home Territory do more.
- [ ] **More ship types** from the Ship Factory (only ARC-170s so far). Carriers ready V-19s, V-wings and Y-wings in battle as of v0.23; the factory's own ARC-170s still defend the world they were built on.
- [ ] **Ship Management Rework:** I want the management of your ships crew, boarding, etc to be much more user friendly and well designed.
- [ ] **Pirate ships:** all CR120 for now. More hulls later.
- [ ] **Improved Animations:** I want to improve all of the animations we currently have in the menus and hub world, fix their poses, make it look more better.
  - [x] Hub crew on Casper's animations, Chime's hands and feet fixed, Sully on his crate (v0.32).
  - [x] Ground battles use Casper's rifle locomotion pack: idle, walk, run, aim and six deaths (v0.32). The turn-on-the-spot clips are baked too but not used yet.
  - [x] The Armoury, title screen, Chime's office and the trooper panel use the clips too (v0.34). Rook keeps his arms crossed and Minks his hands behind his back on top of the idle clip. The small cast portraits are still posed in code.
  - [ ] Pike's rifle (Casper: coming soon), and actual blaster models.
  - [ ] The rest of the rifle pack (strafes, backpedal, crouch walks, jumps) is ready to bake for the ground combat rework (cover, crouching, flanking).
  - [x] Droid animations (v0.39): B1s and B2s play the Lite Rifle Pack (idle, aim, run, death). Its strafes, backpedal, crouch and turns are baked too but not used yet.
- [ ] **Rework Ground Combat:** Ground combat is missing so many things, maps, terrain, I want a rehaul of character moves/abilities, everything needs work.
  - [x] Maps look the part (v0.34): scanned rocks and plants per world, rocks as cover, a gritty ground, Geonosis's storm sky, sci-fi kit ship interiors and Kamino/Coruscant cover.
  - [ ] Ground textures per world (sand, mud, snow, moss) instead of one tinted grit, and the scanned cliffs further out.
- [ ] **Space overhaul (Casper, Dec 18), in six parts.** Part 1 (defence tiers, hardpoints, crippled ships, flagship / orbit / shield goals, fires, follow camera) is done in v0.22. Part 2 (fighter squadrons, named admirals, ship of the battle) is done in v0.23. Dedicated squadrons with optional tracker pilots, admirals with a grudge and the brig are done in v0.23.1; Ace callsigns, the brig as a transmission and ship repairs in v0.26. Part 3 (offence / defence / utility module slots with reactor power, fleet stores, Pte Vale's research tree and workshop, Research Stations, modules from traders, dark markets and pirates) is done in v0.29.
  - [x] **Part 4, terrain and platforms** (v0.30): asteroid fields and nebulae, three protection modules, orbital defences you build (Orbit tab), Separatist platforms and planetary ion cannons, plus the spacing and balance pass.
  - [x] **Part 5, away events and orbital support** (v0.33): ten Hunker calls with a ten-minute clock and a safe default, fire support you aim in the ground battle, enemy bombardment marked a turn ahead, planetary shields that block it, and Separatist relief fleets that fight you overhead while the ground fight carries on.
  - [x] **Part 6, boarding** (v0.37): crippled frigates and capital ships stay adrift for 4 hours; board them with a detachment on a long deck built from the hallway kit (doors, sleeping posts, security console, helm, escape pods), catch the leader (the admiral on a flagship) before the pods, or let Hunker roll it or strip her. A prize pays triple salvage, a schematic, intel and Senate support; no new ships (Casper's call).
- [ ] **Story Script Write-Out:** I want to write out the entire story, start to finish for the characters and cast.
- [ ] Relationship perks at Brother-in-arms (e.g. Hunker's ships get a speed bonus, you can assign him to a ship to "pay more attention to" or something).
- [ ] A memorial wall in the hub with the names of the fallen. (Will test out, 50/50 on this)
- [ ] A loyalty mission at the end of each story clone's storyline.
- [ ] Supply convoys between worlds that pirates can raid.
- [ ] Tessek's macrobinoculars (the ARF model has none). Story clones radio about their new kit as of v0.27.
- [ ] Actual blaster models (Casper can source these).
- [ ] **Intel overhaul (later, Casper Dec 18):** intel goes stale over time (an old report isn't worth much, so scouting stays useful), a Bothan contact in the hub who sells intel cheaper, and a full look at how scouting, buying and using intel fit together.

## Ideas (not approved yet)
- [ ] Boarding, part 2 (v0.37): **prize ships** (keep a boarded hull as a slow, weak ship of your own instead of selling it, if Casper ever wants that); blast doors the droids seal that an engineer has to cut through; a second gunship of reinforcements you can call once; droid turrets in the corridor ceiling that the security console switches off; boarding pirate and Hutt ships for their cargo; boarding Separatist gun platforms; a self-destruct the leader arms if cornered, with a countdown to reach the helm; your Jedi leading the party.
- [ ] Decks, part 2 (v0.37): a second deck level on battleships (lift between them), a reactor room you can shut down to black out the lights, hangars with parked vulture droids, and decks that match the ship (a Lucrehulk's ring corridor).
- [ ] Battlefields, part 2 (v0.34): Republic supply crates and a dropped LAAT near your deployment zone, craters and smoke where fire support landed, a night or dust-storm version of some maps, and the sci-fi kit's doors and consoles for the boarding maps of space overhaul part 6.
- [ ] Hunker's calls, part 2 (v0.33): more situations (a defecting droid captain, a civilian convoy caught in the crossfire, a pilot who has to eject over the planet), calls that depend on who is aboard (a story clone on the bridge gets his own line and a better option), and calls for the other officers (Rook on a ground siege, Vale when a prototype module acts up).
- [ ] Orbital support, part 2 (v0.33): different munitions (a smoke screen that blocks line of sight for a round, a precision shot on one tile that also breaks walls, a LAAT gunship pass along a whole row), a Republic theatre shield building that stops their bombardment over your worlds, and the Spotter's Forward Observer perk making your zone smaller and safer for your own men.
- [ ] Relief fleets, part 2 (v0.33): intercept one on its way with a second fleet, a spy network (intel 100%) that tells you which world will answer before you attack, and reliefs that bring a named admiral with a grudge.
- [ ] Rough space, part 2 (v0.30): more terrain (a debris field from an old battle that hides wrecks worth salvaging, a gravity well that slows jumps out, solar flares that knock out shields for everyone now and then), and terrain you can use on purpose (mines sown inside an asteroid field).
- [ ] Orbital defences, part 2: a shipyard platform that repairs ships during a battle, a hangar platform that launches its own squadron, naming a platform, and Separatist platforms you can capture instead of destroying (ties in with boarding, part 6).
- [ ] Odds read-outs elsewhere: the same "Hunker's read" on the holotable when you hover a hostile world with a fleet selected, and for a defence when an enemy fleet is on its way.
- [ ] Folded side panel: a hotkey to fold it. (The glowing tab is done in v0.31.)
- [ ] Chime's office, part 2 (v0.31): a **Holonet Relay** building that adds a campaign slot and makes broadcasts cheaper; world events Chime reports on (a festival, a strike, a Separatist propaganda push you have to answer); local voices with names and faces you meet in the hub; Separatist counter-propaganda on worlds next to theirs.
- [ ] Requisitions, part 2 (v0.31): more stops for Chime (Corellia's shipyards for modules, Kuat for a Venator refit), a rival requisition from another commander that pushes your order back, and High Command directives that pay out in Senate support.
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
- [ ] Boarding (v0.37): adrift for 4 h. Droids aboard about 15 / 18 / 23 (frigate / capital ship / battleship) times 0.75 to 1.0; boarding party 8 / 10 / 12. AI against AI, a full party of privates takes the ship almost every time and loses about a third of the party wounded; six men is a coin toss on a frigate and one in four on anything bigger. Leader caught by the AI about 6 in 10 on a frigate, 5 in 10 on a capital ship, 3 in 10 on a battleship (head start 3 / 4 / 6 rounds, pod lock 3 or 5). Rewards: 240 credits and 36 supplies per point of ship size (strip: 80 and 12), Senate +4 / +7 / +10, intel +25 / +35 / +50, bounty 200. PRIZES order: 90% left adrift (40% without), 30% less damage below 30% hull. Hunker's standing order needs 60%.
- [ ] Hunker's calls and orbital support (v0.33): a call every 30-60 min, 10 min to answer. Fire support 4 damage in the centre and 2 around it, 1 call per Venator or command ship, 1 per two frigates, 3 at most, one a round; three hits each in a dice battle (7 clones against 2 droid squads won 57 of 80 without it and 79 of 80 with two calls). Shield cut-through 45 / 90 min. Relief fleets: 35% / 65% / 90% by tier, 2 / 3 / 4 ships, leaving 20-50 min after the space win; a lost orbit wounds a quarter of the landing squad.
- [ ] The council (v0.32): it also meets when a Venator is down to 30% hull or less. Too early, too late?
- [ ] Senate support and Chime's office (v0.31): start 20; claim +5, take +8, core +20, building +1, lost world −8, lost Venator −5; moods every 6 h; −1 per 6 h above 60. Venator 900 credits / 60 supplies / needs 25 / uses 20 (replacement 400 / 30). Campaigns 60-90 credits for +6 to +16 over 24 h, 2 at once (3 promoted). Local voice 150. Beam the word 50 for +15 (cap 60), sympathetic at 30.
- [ ] v0.30 balance pass: vulture swarm 400 hull / 420 damage (was 640 / 540), Republic tracking against fighters 0.3 (Venator, command ship), 0.55 (frigates), 1.0 (batteries). Frontier posts last 144-216 h (Acolyte), 96-144 h (Warrior), 48-96 h (Master), 24-48 h (Lord). Auto breaks off an attack when the last big ship is under 30% hull. Sim: Venator + Mixoo-1 takes a loose world about 5 times in 6 and a frontier post nearly always; two Venators take a medium world about 2 times in 3; heavy worlds are where they were before platforms.
- [ ] Orbital defences (v0.30): prices 140 to 380 credits and 15 to 40 supplies, upkeep 1 to 3 a day, the ion cannon 600 / 60 and 6 a day; it fires every 4 minutes for a 1 minute stun. Asteroids cost a big ship 0.6% hull a minute; nebulae cut range by a third.
- [ ] Spacing (v0.30): 150 map units for every point of ship size between friends, 70% of that between enemies, squadrons 135. Too far, too near?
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
