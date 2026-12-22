# Republic Strategist

What changed in each version: [CHANGELOG.md](CHANGELOG.md). What's still open: [TODO.md](TODO.md).

A clone army commander game made in **Godot 4**. Story scenes play like a visual novel, then you step up to the **holotable** to run a galactic campaign, and fights play out as **turn-based grid battles**. The war itself runs in **real time**, Clash of Clans style: it keeps going while the game is closed.

Built to go with my [Clone Army Tracker](https://github.com/Mixa-Bosu/clone-army-tracker): load your tracker save and your own troopers, ranks and detachments show up in the game.

## Play it

1. Get **Godot 4.8** (standard version, not .NET) from [godotengine.org](https://godotengine.org/download).
2. Download this repo (green **Code** button → **Download ZIP**) and unzip it.
3. Open Godot → **Import** → pick the `project.godot` file in this folder.
4. Press **F5** (or the ▶ button). That's it!

## How to play

- **The story:** you were an officer of Republic High Command until your second in command, Major Halden Krell, sold you to the Separatists. They laced cyberware into your head to rewrite you, and you remember almost nothing. Admiral Jorgensen's 5th Fleet pulled you out; then sabotage tore his flagship, the *Bastion*, apart. Only the small ship *Mixoo-1* got clear, carrying what is left of **Dawnbreaker Company, 5th Fleet Regiment**: nine clones under Commander Minks, who is still counting the men he lost. Low on fuel, they slip back to Separatist-held **Anaxes**, and Minks asks you to lead.
- **The opening** teaches the game a piece at a time, and the war's clock waits until it's over. First you take a droid outpost in the canyons (the ground tutorial, with Cpl Tessek, Pte Pike, Vale, Chime, Sully and Torque; you command from the Mixoo-1 and never fight yourself). Then the hub opens with a **First mission** checklist: hear what Lt. Rook found in the outpost's computer, build on the outpost's pad, and have Pte Chime call for help on its comms tower. Two days later the Venator *Steadfast* arrives with supplies and two troopers from Corellia, Vulpes and Husk. Sgt Hunker then talks you through your first space battle, tip by tip (it runs ten times faster than a real one, so about five minutes), and it ends with a crippled Separatist frigate to board. After that Anaxes is free and the war begins.
- **With or without the tracker:** the story is the same either way. Start a new campaign with no tracker export linked and the title screen tells you what changes before you go on: your clones come from **Kamino** instead of your LEGO collection (see Reinforcements below).
- **Difficulty:** pick it when you start a new campaign: **Acolyte** (easy), **Warrior** (medium), **Master** (hard) or **Lord** (extra hard). Hover a card to see exactly what it changes: starting credits, droid garrison sizes, how many worlds the Separatists start with, their income, how often they attack, enemy crew veterancy and pirate raids.
- **Around the ship:** you walk the Mixoo-1 yourself, and every menu lives in a room: the holotable, research (Vale) and the holonet (Chime) in the war room, the **Armoury** in the locker room, ships, dock arrivals, gunship teams and supplies at the **hangar's console**, crew records in the bunk room, space battles up in the cockpit. Look at someone or something and its keys float over it. **Tab** opens the **comlink**, a plan of the ship: click a room and you're standing in it. Amber means something there wants you.
- **The crew live aboard:** they walk from room to room by themselves, ride the lift, sit down, work and stand about, each with a walk of his own. Two of them near each other get talking, in a small box over their heads: go close enough to listen, or press E and walk in on it. They greet you as you pass.
- **Your clones:** the command room (hub) is home to Dawnbreaker Company: Commander Minks (company CO), Lt. Rook (ARC trooper), Sgt Hunker (pilot), Cpl Tessek (spotter, ARF armour), Pte Pike (medic), Sully, Torque, and Vale and Chime on the consoles. Hover anyone for their name tag; a message icon (with "!" when they have something new) means click to talk. Rook stands in the Armoury, Hunker in the Hangar. Wounded clones still hang around and tell you how much it hurts. **Clones can die:** a clone downed in a ground battle is usually just wounded, and the first time a clone goes down it's always just a wound. Minks, Rook, Hunker, Chime and Captain Uro can't be killed: they stay aboard and only join certain missions. After that, 15% don't make it (35% if you lose; half that with a medic still standing). The fallen leave the hub for good, the others mourn them for two days, and Minks wants a word.
- **Dialogue:** their portrait on the left, your replies underneath. ↑ ↓ (or W/S) and Enter, 1-4, or just click. What you say changes how much they like you. Each of them has their own storyline told in chapters that open as the war goes on and as they warm to you; between chapters you can ask them about the war and the galaxy. Minks checks in on you every few hours.
- **Crew records:** in the bunk room (F on Uro) or the book at the holotable: the war effort %, the story %, and every character, alive on screen, with your relationship and storyline progress. Click one and their story panel slides open beside them: chapters done, the one you're on and how to get it going, and a Talk button. On the right: what each relationship level means and how it grows.
- **Holotable:** the whole galaxy as it was in the Clone Wars: Deep Core, Core Worlds, Colonies, Inner Rim, Expansion Region, Mid Rim, Outer Rim, Hutt Space, Bothan Space, Wild Space and more, with the big hyperspace routes (Corellian Run, Perlemian, Hydian Way...). Worlds tint their space by owner (the colour key is in the **?** help, under Reading the map). A bar along the top shows how much of the galaxy each side holds. **🌌 Galaxy** zooms out, **◎ Focus** jumps back to you. Click a world for its side panel (the arrow tab on its edge folds it away for a clear view): who controls it, then its region, income, supplies, people and defences in neat rows, and the ships in orbit with a picture of each. Click a ship there for its drop-down: the ship spinning in 3D, the highest rank aboard, **Open ship**, its orders and its crew list.
- **Transmissions:** while you're zoomed in on the holotable your team radios in at the top of the screen, XCOM style: Commander Minks when a ship arrives ("Sir, Steadfast has made it to Corellia"), Lt. Rook when droids mass or attack, Sgt Hunker in space battles, Cpl Tessek when scouting, and the privates for docks, buildings and the infirmary. Zoomed out, they wait until you zoom back in. Click one to fly the camera to where it happened. Back from being away, Minks welcomes you back and the team catches you up on what you missed. Everything also goes into the **intel console** at the bottom of the side panel, with the time.
- **Ships waiting for orders** (at the edge of a hostile system) slowly flash gold and blue on the map and in the side panel. Click one and the **orders menu** opens: Pass through, Scout, Siege or Wait (Minks radios back and the ship holds quietly). Clicking a ship puts a small, thin ring around its world; clicking the world itself gives the big gold ring.
- **Intel:** you don't see what an enemy world has until you find out. Droid figures show **?** until you have 25% intel (ground forces); 50% shows warships, 75% their commander, 100% their weak spots. Scout with a small ship, or buy intel from Bothan spies in the world's side panel.
- **Real time:** the war moves one step every 10 real minutes, and your worlds pay out credits every 30 minutes. Close the game and the Separatists carry on: when you come back, fights you missed were auto-resolved and a **While you were away** report shows what happened. Your home world, Anaxes, never falls while you're offline: you always get at least an hour to save it.
- **Pause:** once a week you can freeze the war for as long as you like (1 hour up to 7 days). While paused you don't earn a new pause.
- **Fleets take time:** click your ship, then any world. It plots the fastest route (gold dashes) and flies lane by lane, 10-30 minutes per lane, quicker on the trade routes. Droids in the way stop you.
- **Worlds take time too:** hold a world alone for 20 minutes (unclaimed) or 30 minutes (Separatist) to take it. A gold ⚑ countdown over the world (and in the side panel) shows when it's yours. It can still bite back: droid holdouts may ambush you or the neighbours may counter-attack, and while there's fighting on the ground the clock waits.
- **The Separatists plan:** every 3-5 hours (sooner as the war goes on) they mass droids next to a target. You get an intel report (blue ring = where they're massing, red ring = the target) and about an hour to react before the fleet launches.
- **The Hutts** hold Hutt Space (Nal Hutta, Nar Shaddaa, Ylesia, Toydaria). They almost never expand, and their worlds are very heavily guarded.
- **Space stations** (cyan diamonds) sit between worlds. Only small ships like Mixoo-1 can dock. Each one is a shop: bacta, slicer intel, a hyperdrive tune-up, turbolaser batteries and shield generators.
- **Veterans:** clones earn XP in battle (1 for fighting, 1 for winning, 1 per kill) and get promoted, up to Captain. **Army > Promotions** lists them with a **Copy for tracker** button so you can update your real ranks. Or tick **Sync ranks & KIA to tracker?** on the difficulty screen: the game writes `clone-army-promotions.json` next to your tracker export, and the tracker's **Import from game** button (Update 2.5) applies the promotions and marks the fallen KIA.
- **High Command:** General Cross (Army, red) and Commodore Tallis (Navy, blue) call in by holo-call. Each offers one **directive** at a time over the radio: take a world on your border, free prisoners, win an orbit, bring down a flagship, get intel. Click their call, or the gold **High Command** button in the top bar, to accept or decline. Accepted ones run on a real-time clock (2 to 5 days, stopped while the war is paused) and pay credits and supplies; every third in a row is a commendation (+50%). Failing costs nothing but their patience.
- **Developer menu:** press F10 (or DEV in the top bar) to fire events on the spot: raids, space battles, escape pods, pirates, wounds, XP, time skips and more. They really happen in your campaign. Its **Test battle** drops you into a ground fight with the class mix, rank and droid count you choose, and nothing from it is kept. **Space test** does the same in space: pick a loose, medium or heavy world and a small, standard or big fleet, and use **SPEED** on the battle map (up to 300x) to watch a whole fight in a minute or two.
- **Unlocking classes:** you start with Infantry. Every other class comes from one of the crew: ask him about his trade, he lends you his handbook (Hunker's is from pilot school), you hand it in at Vale's research table (Classes tab), and once he has read it the class and its armour are yours (`scripts/handbooks.gd`). Then **train your men aboard**: pick a clone in the Armoury, Perks tab, Train him. Whoever wrote the handbook teaches him over a few turns (`scripts/training.gd`). Clones who already have a class keep it.
- **Classes and perks:** each clone's class comes from his tracker role (no role = Infantry). Every rank from Lance Corporal up unlocks one perk in his class's tree (trooper panel). Armoury > Classes shows every tree. Infantry, Military Police, Medic, Spotter and Sniper have trees so far.
- **Daily supply drop:** the first time you play each day you get free credits. Come back on days in a row for more (up to a 7-day streak).
- **Separatist generals:** General Kalvex Dorn, Tactical Droid TX-94, Admiral Rhazz Vell and Overseer Sabrax guard their worlds (Geonosis, Muunilinst, Serenno, Mustafar). After the first day they sometimes lead an attack in person. They're big, tough and accurate. Beat one for a 400 credit bounty.
- **Station bounties:** each station's board offers a job clearing droids off a nearby world. Finishing jobs raises your standing with the traders (Stranger, Known face, Trusted, Partner), which unlocks better gear: hyperdrive tune-up and turbolasers, then shields, then prototype armour (+1 health for every clone aboard).
- **Ships defend:** a ship left in orbit guards that world. Only **one detachment** fights at a time (the fittest one there); the rest wait aboard. Venators and bought defences fire on attackers before the battle starts.
- **Win** by taking the 3 Separatist **core worlds**: **Geonosis** (droid foundries), **Raxus** (the Separatist Parliament) and **Muunilinst** (the Banking Clan's vaults), the way Kamino and Coruscant keep the Republic going. Each one you take hurts them: droid squads cost half as much again without Geonosis, offensives come a third less often without Raxus, and their income drops a quarter without Muunilinst. The hexagon and number at the right of the war bar is how many they still hold: hover it for the list. Serenno and Mustafar are still heavily fortified.
- **Your planets:** click **Open planet** (or double-click it). 5 build slots, 1 open at the start:
  - **Republic Dock:** troopers from your tracker ship in here, one every 30 real minutes per dock. More docks, more troopers. Who comes next is random, but troopers in detachments are favoured, most of all ones whose detachment already has clones in the field.
  - **Infirmary:** 3 beds, each wounded trooper is back in 20 real minutes. Upgrade it (200 credits) for 5 beds.
  - **Ship Factory:** builds an ARC-170 every 2 hours, or lay down a whole new hull (see *Ships* below).
- **Your teams:** the gunship in the hangar opens the **Order of battle**: every ship and garrison, its detachments, who commands each one, and who is still on the way in through your docks.
- **Missions:** a ground fight is about something, and the landing screen says what before you go down. Attacking: blow their two cannons, break a prisoner out and get him to the gunship, hold the landing zone, take their general, or clear the field. Defending: protect a power relay, walk a scientist to the gunship, or clear the field. Fields are about two and a half times the old size, with two or three buildings, hills or raised platforms (you aim better from up there), and droids who stand guard until they see or hear you.
- **Contact:** when your troops meet the enemy, the clock holds and a battle starts. Fight it yourself or auto-resolve. Win to capture the planet (and its build slots). In a fight you play yourself, lining up a shot brings the camera down **over the trooper's shoulder** and a kill gets a slow-motion **kill shot**; a clone who drops **bleeds out** over 3 turns unless another clone reaches him and stabilises him (see the ? library, Ground battles). After a fight you auto-resolved or lost, troopers who fell are wounded, not lost.
- **Battle report:** every fight ends with one, also when you auto-resolve or a space battle finishes without you watching: how it went, who's fit, wounded or killed (or what's left of each ship), kills, promotions, and what you brought home. Commander Minks has a line on it at the bottom. Enter shuts it.
- **Look in battle:** you start with the trooper's armour, **plain** and the **77th**'s. A class unlocks its own armour, and another regiment's opens when you meet it (`scripts/regiments.gd`). His class picks the kit (Standard, ARC, ARF, BARC, Engineer, Heavy, Paratrooper, Pilot, Spec Ops) and his rank adds the officer gear (pauldron, holsters and a rangefinder, kama, then a sun visor with comms in the rangefinder's place, jump pack...). Plain armour shows rank in colour (green Sergeant, blue Lieutenant, red Captain, yellow Commander); the 77th and the 496th show jobs in paint instead (ARC, medic, Novastone Company). Change any of it in his Armoury panel. The story clones (Dawnbreaker Company) wear the 77th's armour in their own paint. A clone in a tracker unit with "77" or "496" in its name wears that regiment, and each company header in the Armoury roster has a Regiment button that goes through what you have unlocked. A clone whose regiment is still locked wears the 77th's version of the same kit until you meet it. Every regiment has every class: where it has no model of its own, the clone wears the plain model in the regiment's armour, with its helmet paint carried over. The 5th Fleet's, 327th's and 212th's armour is still in the files, locked, with nothing in the story that opens it.
- **Battles:** fought in 3D on terrain made for each planet (Geonosis desert and rock spires, Christophsis crystals, Felucia jungle...). Since v0.34 the outdoor maps are dressed with photo-scanned rocks, outcrops and plants (fir trees and shrubs on Kashyyyk, succulents on Ryloth and Utapau, red boulders under a stormy orange sky on Geonosis), and the cover you hide behind is a real boulder. Kamino, Coruscant and fights aboard ships use a sci-fi kit instead: deck plates, bulkheads with windows, cargo crates, barrels and pipe columns. Droids wear the paint of the world they fight on (rust on Geonosis, snow on Mygeeto, marine on Kamino, security and pilot paint aboard ships), and their sergeants the OOM commander's yellow. Each trooper gets 2 actions. Moving costs 1, shooting ends the turn. Crates are half cover, walls are full cover. Medics heal, officers aim better.
- The game saves on its own.

## War in space

- **Arriving at an enemy world:** your ship stops at the system edge and waits for your call (a "? orders" tag on the holotable):
  - **Pass through:** keep flying. Hostile space is slower (×1.6 travel time), and a ship with lots of upgrades can be stopped and searched by customs: you lose time and maybe a level off one of her fittings.
  - **Scout:** small ships only (Mixoo-1, shuttles, dropships). Sit quietly in orbit and gather intel. Intel climbs over time (25% = garrison size, 50% = their ships, 75% = reinforcement timing, 100% = +15% damage in the siege), but so does the chance they spot you. Each hull has its own stealth.
  - **Siege:** a 3-stage assault.
    1. **Space battle**, live and slow: about 1-2 hours against loose defences, 2-3 against medium ones, up to 6 against heavy ones (see below). Watch it in real time on a full-screen battle map (**Take command**), give orders (attack, focus fire, move, hold, collect pods, retreat) and fire ship abilities, or let your captains handle it. Lost ships eject escape pods: a recovery ship (dropship, or any ship with a recovery bay) can scoop them up, otherwise they drift to the nearest world. A Separatist world takes them prisoner until you liberate it.
    2. **Landing:** win in orbit and your troops go down one detachment at a time (you pick who lands next). These are the normal 3D ground battles.
    3. **Defence:** after you take the world, the Separatists hit back: a space fight and then a ground fight. Lose both and you're pushed back off the world.
- **The opening shots:** the first time you take command of a battle, a short cutscene plays, made from the ships really in it: the fleet that came together drops out of hyperspace over the world, every ship of it, a second ship flies close past the camera, and the last shot sits behind the engines as the fleet heads in. Your ships' running lights come on after the jump and blink while they hold station. A ship that came on her own (waiting there separately, or jumping in later) gets a short scene of her own, and so does a second fleet. A click skips whatever is playing.
- **The battle map:** select ships by clicking, dragging a box or using the fleet list down the left side. Right-click space to move (a marker shows where; groups keep their shape) or an enemy to focus fire. The picked ship has her shields and hull as two arcs round her, her parts and orders under the list, and her abilities as round buttons along the bottom (keys 1-9), with cooldown sweeps and locks. Your goals and who is winning are at the top, a round radar and the war's clock bottom right, whoever is on the comm bottom left. Tab cycles your ships.
- **Abilities:** every hull has its own set of five, and more unlock as the ship's reputation grows. Venator: scramble (finish the squadron on the flight deck at once), double front shields, then full broadside (Respected), ion volley (Feared), rally the fleet (Legendary). Command ship: coordinate fire, shields, jam their targeting, tactical scan, fleet repair teams. Frigates, shuttles and dropships get evasive manoeuvres, damage control, point defence, run silent, spotting and tractor sweeps. Lucrehulks and Providences scramble their droid fighters; Munificents fire ion volleys. Turn **Auto** off to fire everything by hand.
- **Fighter squadrons:** select a Venator (or a command ship) and the **flight deck** opens on the right. Pick a squadron, pay in supplies, and the deck crews ready it for a few minutes before it launches as one group you command: V-19 Torrents (cheap and quick), V-wings (the best dogfighters), ARC-170s (all-rounders) or Y-wing bombers (wreck big ships and hardpoints, need a Bomber bay). Every craft shot down vanishes from the group. Squadrons can escort a ship or return to the hangar to be repaired and topped up. Big guns can hardly track fighters; gunboats, flak and other fighters kill them. With Auto on, your flight officers pick squadrons inside a supply budget you set. Droid carriers do the same with Vultures, Tri-fighters and Hyenas.
- **Admirals:** heavy worlds have a named admiral on the flagship, some droids and some not, each with a habit that changes the fight (veteran crews, a screen of escorts, a tougher flagship, a hunter, a swarm of fighters, or one who runs when it gets hot). 75% intel shows who you're up against. Break the flagship and the admiral dies, escapes or is taken alive, with a bounty for the first and last.
- **Ship of the battle:** after a win with two or more ships, the one that did the most gets extra reputation and a mark on her record.
- **Dedicated squadrons:** each Venator and command ship has her own named squadron that launches free, keeps its name and earns ranks. Clones with the Pilot role in your tracker can fly with it (optional): they make it better and earn XP, and the ground rule for wounds and deaths applies to anyone shot down.
- **Grudges and the brig:** an admiral who escapes brings a counter to the way you beat them next time. A captured one waits in your brig until you hand them to Republic Intelligence (intel on Separatist core worlds) or ransom them through the Hutts (credits, and you'll meet again).
- **Orders:** the ship you picked has her orders as buttons under the fleet list: engage, fight there (pick a spot, they fight whatever they meet on the way), hold, collect pods, retreat, how she picks targets, and the formation. Squadrons have escort and hangar. Right-click does the rest: a spot to move, an enemy to attack.
- **How well a world is defended:** every Separatist world is **Loose**, **Medium** or **Heavy**. Loose worlds were just captured, or their fleet was drawn away to prepare an offensive: usually no capital ship, maybe one frigate and some small fry. Find them with intel (your scouts tell you when they spot one). Medium worlds are the usual: at least one capital ship (up to three), frigates and small fry. Heavy worlds are their core worlds and Dooku's fortresses: up to six capital ships around a big flagship, a planetary shield, and reinforcements that arrive after an hour and a half. The planet panel shows the tier and why, once you have 50% intel.
- **Rough space:** most worlds have terrain on their battle map (the planet panel's SPACE line says what). **Asteroid fields** slow big ships to half speed and scrape their hulls, but squadrons fly through untouched and the rocks soak up fire from outside. **Nebulae** cut gun range by a third, stop shields recharging and hide ships from a distance. Three specials answer them: rock deflectors, nebula sensors and ion shielding.
- **Orbital defences:** Separatist worlds have satellites, minefields and gun platforms in orbit (nothing over loose worlds, a ring of platforms and a planetary ion cannon over core worlds and fortresses). The ion cannon leaves your biggest ship dead in space for a minute, every four minutes. You can build your own: see Buildings.
- **Elbow room:** ships keep about a ship's length apart and ease away from each other when crowded, so a melee stays readable.
- **Hunker's read:** once you know a world's ships (50% intel), the Siege order card says how the fight looks: good odds, even fight, outgunned or badly outgunned.
- **Frontier posts:** the Separatist worlds nearest your space are thinly held for the first days of a campaign (no capital ship, no platforms). Take them while you can.
- **Breaking off:** on Auto, the last big ship of a losing attack pulls out at 30% hull and takes the fleet home with her. You lose the battle, not the ship.
- **Hunker's calls:** every 30 to 60 minutes of a battle Sgt Hunker radios in with a situation and two or three choices (a hull breach, a gap in their fighter screen, a hyperspace wake, an unguarded tender...). You have ten minutes; after that he takes the safe one himself. A gold banner on the battle map and a gold HUNKER button in the hub's top bar tell you one is waiting.
- **Fire support:** warships alone in orbit give the ground fight fire support calls (one per Venator or command ship, one per two frigates, three at most). Press Fire support, pick a 3x3 zone: 4 damage in the centre, 2 around it, your own men included. If their ships hold the sky instead, they shell you, with the zone marked a turn ahead.
- **Planetary shields:** a shield that survived the space fight blocks your fire support until the fleet cuts through (45 to 90 minutes). Destroying the generator in the space battle skips the wait.
- **Relief fleets:** after you win the sky over a Separatist world, a neighbour may send ships to take it back. If they arrive while you're still on the ground there is a space battle overhead while the ground fight carries on. Lose it and the landing force is lifted out under fire.
- **Win the space stage** in any of three ways (the goals at the top show how each is going; click one to look at it):
  - **Break their flagship:** cripple or destroy it and their fleet runs. Escorts near it soak up some of the hits until you deal with them.
  - **Hold orbit:** get your ships into the orbit zone (the ring in front of the planet) and keep it to yourselves for 45 minutes (loose), 75 (medium) or 2 hours (heavy). Contested time doesn't count, and they win ground back while they hold it.
  - **Drop the planetary shield:** shoot down its shield projector and the way to the surface is open.
  - Destroying every ship still works too. When they attack one of your worlds, they win by holding your orbit for 40 minutes.
- **Hardpoints:** frigates and capital ships have a shield generator, hangar bays, turbolaser batteries, engines and a bridge. Point at a ship (or zoom in on a flagship) to see them; right-click one with ships selected to aim there. Lose the shield generator and her shields are gone for good, the hangar and no more fighters launch, a battery and some firepower goes, the engines and she's dead in space, the bridge and she's **crippled**: she drifts out of the fight, burning. Separatist frigates and capitals sometimes drift instead of blowing up when their hull runs out; after a win their wrecks are salvaged for credits and supplies (and boarded, later). Right-click a wreck to finish her off instead.
- **Damage you can see:** fires break out as a ship's hull goes, one burns on every knocked-out hardpoint, glowing breaches open up with a shower of sparks, and crippled ships list over and smoke.
- **Auto or hands-on:** with **Auto** on, a commander moves your fleet (into the orbit zone, onto the flagship's escorts, then its bridge), picks hardpoints and fires abilities; any order you give by hand still stands until it's done. Turn it off and it's all yours (ships still shoot whatever is in range). Offline, the commander always takes over.
- **Fleet orders:** right-click sends the ships you picked. Shift + right-click adds stops to a route, Ctrl + right-click has them fight on the way, and it all works on the radar too. Shift+1, 2, 3 picks a group (capital ships, escorts, squadrons), Ctrl + a number makes your own, Ctrl+A picks every ship.
- **Painted skies:** every world has its own deep space behind its battles and arrival scenes, all the way round: red storm clouds over Mustafar and Geonosis, spiral galaxies over Kamino, a gold and violet cloud over Naboo and Coruscant, teal webs over Umbara and Felucia, orange and violet stars over Tatooine, a blue haze round Mandalore's sun. The dev menu's **Sky** button forces one so you can compare them.
- **Boarding:** a Separatist frigate or capital ship that is crippled in a battle you win stays adrift over the world for 4 hours with her droids aboard. Sgt Hunker calls (and a gold **Prizes** button appears in the top bar): send a detachment across to fight along her deck from the hangar to the bridge, let Hunker roll it, or strip her from outside. Doors block sight until someone stands next to them, the droids hold their posts until they notice you, and her ★ leader (the named admiral on a flagship) wipes the computers and then runs for the escape pods. Lock the pods from the security station, take the helm to shut every droid down, or fall back to the gunship. A ship you take pays three times the salvage, a schematic, intel and Senate support as she is towed home for the Republic; a captured admiral goes to your brig.
- **Prizes order:** the **Prizes** switch in a space battle tells your gunners to disable big ships instead of destroying them, so far more of them are left to board.
- **Follow camera:** press **F** (or the button beside the radar) and the camera stays on the selected ship. Pan to stop.
- **Reinforcements:** a ship that arrives at a world where a space battle is already running drops out of hyperspace and joins it.
- **Enemy veterans:** Separatist, Hutt and pirate crews that survive a battle learn from it: Green, Blooded, Veteran, Elite, Ace. Each level hits harder, has more hull and unlocks more of their abilities. Killing your capital ships teaches them fastest. Famous Republic ships draw seasoned pirate crews.
- **Doctrines:** each ship has a doctrine for picking targets on its own: engage nearest, biggest threat first, finish the wounded, capital ships first, screen fighters, or guard position.
- **Formations:** battle line, wedge, column, shield wall or defensive ring, for a whole fleet (it opens every battle in it) or for the ships you've selected mid-battle.
- **Defence plan:** on any world you hold, **Defence plan** opens the battle map in planning mode. Drag your ships where you want them, pick a formation, and set each ship's (and the orbital batteries') doctrine. When the enemy comes, the fight starts from your plan.
- **Fleets:** select a ship and press **Form fleet** to group it with every ship in orbit. A fleet moves together at the speed of its slowest ship.
- **Pirates and smugglers:** big ships can be yanked out of hyperspace mid-trip; small ships are faster but may get jumped and boarded when they drop out. Either way the pirate captain hails you on an open frequency: pay the toll, **haggle**, **bluff** or **threaten**, or fight. Boarders are fought aboard your ship as a ground battle; interdictions become a space battle.

## Ships

**The hangar's console** lists every ship you own with a picture, reputation, hull and fittings. Click one (or **Ship** on the holotable) for her own screen: the hull turns in the middle, and everything about her is on that one page. The arrows beside her name or Q / E go to the next ship.

- **Health:** one button repairs her for credits, at an outpost or over any world you hold. Your own docks do it for free.
- **Crew:** who's aboard (each hull has a number of berths). **Move men** sends squads to another ship or the garrison at the same world.
- **Fighters:** a carrier's own squadron, its pilots and what they fly.
- **Three fittings:** one **weapon**, one **defence** and one **special**. Pick by what it does and pay on the spot; what a ship has bought she keeps, so changing back is free.
  - Weapon: turbolasers (hit harder), ion cannons (break shields), torpedoes (sink big ships), flak guns (clear fighters), and for carriers a bomber bay or a bigger flight deck.
  - Defence: hull plating, shields, shield chargers, repair crews or point defence.
  - Special: med bay (heals the wounded aboard, an hour each), troop bay (8 more berths), recovery bay (escape pods), hyperdrive (25% faster), long-range sensors, rock deflectors, nebula sensors or ion shielding.
  - Most have two or three levels. Level 1 only costs credits; research opens the rest for every ship.
  - **Dark market** (Florrum Market and the Rodian Trade Post) plans: a slicer suite, an overcharger, a jammer, sensor baffles, a **ghost cloak** (once a day, completely invisible for 1 hour) and a smuggler's hold (customs never find your upgrades).
- **Her name:** click it to rename her, paint her (Republic grey, 501st blue, 212th orange, 327th gold, 41st green and more), read her record, or set how she fights when you leave it to her captain.
- **Research** (Pte Vale, in the war room): Weapons, Defence, Flight ops, Systems and Orbital. One project at a time, paid in credits and supplies. Most projects open a better fitting; the rest help every ship (faster deck crews, more firepower, cheaper fittings, plans from salvaged wrecks...).
  - **Research Stations** (a building, one per world) each make research 25% faster. One opens the level 2 projects, two open level 3.
  - Traders, dark markets and pirates also sell **plans**, no research needed.
- **Reputation:** ships earn it by winning battles: Unknown, Known, Respected, Feared, Legendary. Each level is +15% firepower. A lone enemy ship will flee from a Feared fleet, and pirates come less often (but the ones who still try are bigger).
- **New hulls** from a Ship Factory: Ministry-class shuttle (300, 2 h, fastest and stealthiest), Republic dropship (450, 3 h, troop carrier with a recovery bay), Venator (1400, 12 h) and the Inexpugnable command ship (2200, 20 h).
- **Continue** on the title screen picks up where you left off.
- Controls: WASD or middle-drag to pan, right-drag or Q/E to turn, mouse wheel to zoom. In battle: Tab for the next trooper.

## Use your own army

Buy figures → add them to the tracker → they join your army in the game.

1. In the [Clone Army Tracker](https://github.com/Mixa-Bosu/clone-army-tracker) press **Export for game** and save the `.json` file somewhere.
2. In the game press **Link my tracker export** (title screen) or **Sync tracker** (holotable), or just drag the file onto the game window.
3. New troopers queue up and ship in through your Republic Docks. Export again any time you add figures; the game re-reads the linked file every launch and only queues troopers it hasn't seen.

Ranks, roles (Medic, Sniper, Recon...), units, Phase I/II and trooper pictures (tracker Update 2.3 and later) carry over.

**JSON-led campaign:** start a new campaign while your tracker export is linked and your army is *only* your real clones. Your first soldiers are a random detachment of 4 or more from your file, who arrive aboard the *Steadfast* in the opening, and every other clone ships in through the docks. (You and the Mixoo-1 crew are still there for the story.) `data/sample_army.json` shows the format. Your tracker is never changed.

**Reinforcements without the tracker (Kamino):** there is no "Recruit a squad" any more. Once the war is on and you hold a second world (or after 12 hours), Pte Chime can rig a **long-range array** on the Mixoo-1 (150 credits, 30 supplies, 2 hours). It adds a **Kamino** page to his holonet office: order up to 6 clones at a time for 15 supplies each, ready on Kamino an hour later. Then send **any ship** to Kamino to fetch them; she takes as many as she has room for. They all arrive as **infantry** in the 77th's armour, and your crew trains them in the classes you've unlocked.

## Swap in your own art

Drop files into these folders with the right names and the game picks them up. Anything missing gets a placeholder.

| What | Where | Format |
|---|---|---|
| Story backgrounds | `assets/vn/backgrounds/<name>.png` (e.g. `mixoo_corridor.png`) | 1920×1080 PNG or JPG. A `<name>_depth.png` beside it (white = close, black = far) gives it depth |
| Character sprites | `assets/vn/characters/<character>_<expression>.png` (e.g. `kaela_neutral.png`) | Transparent PNG, ~1080 px tall, all on the same canvas size |
| Holotable model | `assets/models/holotable.glb` | glTF binary, metres, Y-up, top of the table at ~1 m |
| Trooper model | `assets/models/clone_trooper.glb` or `clone_trooper.fbx` | Any size, it's scaled to 1.8 m. Put FBX textures (`.jpg`/`.png`) in the same folder. If it faces the wrong way, change `TROOPER_TURN` in `scripts/command_room.gd` |
| Officer model (Commander Minks) | `assets/models/clone_officer.fbx` | Same rig and textures as the trooper |
| Battle and planet models | `assets/models/droid_b1.fbx`, `droid_b2.fbx` (rigged, ValveBiped; paints `droid_<paint>_<material>.jpg`), `laat.glb`, `v19_torrent.glb`, `planet_*.glb` | Any size, scaled to fit |
| Ships on the holotable | `assets/models/venator.glb`, `assets/models/mixoo.glb` | Any size, scaled to fit. Nose pointing +Z |
| Music | `assets/audio/music/<name>.ogg`; which track a ground, space or ship-deck battle plays is in `data/music.json` | OGG |
| Your own music (never uploaded) | `local_music/music_hub.mp3` (hub), `music_menu.mp3` (title), or a file named like any track in `assets/audio/music/`, or the folder **DEV > Open my music folder** opens | MP3, OGG or WAV. Plays instead of ours. The folder is in `.gitignore`, so copyrighted tracks stay on your PC |
| The clones' and droids' hums and grunts | `data/voices.json` (one line a man or a kind of droid: how deep, how gravelly, how quick), then `python3 tools/voices.py` | The WAVs in `assets/audio/voice/` are made by that tool; keep their import on PCM (uncompressed) |

Character names and colours live in `data/characters.json`.

## Animations

The hub crew and the clones in ground battles play **Casper's own animations** (`assets/anims/`), already fitted to the clones' Source (ValveBiped) skeleton:
- **In the hub:** Tessek stands idle, Pike has a rifle idle, Hunker switches between bored and idle, Rook leans on the right-hand wall, Commander Minks stands at ease, and Sully sits on a crate next to Pike and turns to chat with him now and then. Chime leans on the holotable with his palms on the rim (his arms are solved each frame so the hands land there). Vale and Torque work the wall consoles.
- **Round the ship:** sixteen walks and seven ways of standing, made by `tools/bake_walks.gd` (`godot --headless --path . res://tools/bake_walks.tscn`): the feet come from Casper's walk clip, everything above them is worked out, one line of numbers a walk. `scripts/crew/crew_body.gd` keeps their boots on the floor.
- **In ground battles:** rifle idle, walk, run and aim from an 8-way rifle locomotion pack, crossfading as orders change, and six different deaths (the rifle drops).
- `tools/bake_anims.gd` bakes the FBX files into the two libraries: `godot --headless -s res://tools/bake_anims.gd` with the FBX files in `anim_src/hub` and `anim_src/loco` (not in the repo).

Everywhere else (Armoury, title screen, offices) troopers are still animated in code (`scripts/battle/trooper_rig.gd`) by bending the model's bones, Garry's Mod style: a walk cycle with knee bend and hip sway, rifle held in both hands at port arms, shouldered when aiming, recoil and falling. Units follow smooth curved paths between tiles.

Before a ground battle, the screen fades to white cloud and a **gunship ride** plays while the field is built: the LAAT/i flies out of the cloud, your clones get ready in four close-ups (a helmet coming round, the comlink on a forearm tapped off, a rifle turned over in both hands, a hand on a strap), we look in at the detachment hanging on her straps (one sitting in the open door, one looking down and fidgeting with his boots, one with his rifle upright at his shoulder at the high ready), and the camera pulls back out of the door in one take as she dives into the cloud. The ride is about 21 seconds. Whoever you bring takes these places, the commanding officer first. Then the **landing** plays on the battle map itself: she hovers beside the field in her own dust, the clones leap or drop out of her door (one steadies himself on the door handle), land on bent knees and run to their tiles with rifles up, and she climbs away as the camera lifts to the battle view. Any key or click skips either. (The dev menu can switch back to the older, shorter ride.) V-19 Torrents (and your ARC-170s, once you have a Ship Factory) fly over every so often. While they wait for orders, troopers look around, check their rifles and shift their weight. B1 droids and B2 super battle droids move on Casper's Lite Rifle Pack: they idle, raise their E-5s to aim, run and crumple when shot. A third trooper works one of the wall consoles in the command room.

## Buildings

Each world you hold has 5 build slots: **Republic Dock** (tracker figures arrive here), **Infirmary** (3 beds, 5 when upgraded), **Ship Factory** (ARC-170s and new hulls) and **Research Station** (one per world: faster research, and the higher research tiers). With the research done, a **Planetary Ion Cannon** (one per world) leaves the biggest attacking ship dead in space every few minutes.

The planet screen's **Orbit** tab has four more slots for **orbital defences**, paid in credits and supplies with a daily upkeep: defence satellites (anti-fighter), laser minefields, ion minefields (strip shields), gun platforms (the heavy guns) and a fire-control relay (+15% damage for everything of yours there). A world with armed defences fights back even when none of your ships are in orbit. Survivors are repaired over time, and scrapping one gives half its supplies back. The Orbital branch of the research tree unlocks the bigger ones.

## Supplies, parts and debt

- **Supplies** are the second currency, next to credits. Your worlds send a few every 30 minutes (more from worlds that like you), plus some with the daily drop. **Requisition** buys more with credits.
- They pay for buildings, research, repairs and meetings with officials, and every building has a small **daily upkeep** (Dock 4, Infirmary 3, Research Station 5, Factory 6, plus 1 per world with buildings).
- **Branded parts** are bought with credits in **Logistics** (the **Logistics** button in the top bar, or click the supplies counter): Novaline reactor core (Tessaro Dynamics, for a Ship Factory) and the Celdra bacta suite (Celdra Medical, to upgrade an Infirmary). All brands are made up.
- **Unpaid upkeep:** buildings wear down day by day and finally **break** (they stop working until rebuilt for 60% of their price), and the world's people like you less.
- **Loans:** the Hutt Cartels lend you credits and supplies (25% interest, 3 days). Pay late and the interest climbs and they send collectors: mercenaries who hail one of your ships, or thugs who raid a world's depots.

## World reputation, Chime's holonet office and the Senate

Every world you hold has a reputation for you, from Rebellious to Loyal (shown on the planet panel). Winning worlds over is **Pte Chime's** job: open his **holonet office** from the planet panel (**◇ Chime: win this world over**), a world's mood in Logistics, the Senate number on the top bar or his small talk.

- **Worlds:** every world you hold with what its mood does. **Visits** (walk the markets, meet the officials, a relief convoy that keeps a world quiet for a day), day-long **holonet campaigns** (Hearts and minds, Volunteer drive, Stay vigilant; two at once, three once Chime is promoted) and a **local voice** who keeps the world at Friendly instead of Calm.
- **Unclaimed:** beam the word at a world nobody holds yet. At 30 or more it's sympathetic: claimed in half the time, and it stays friendly.
- **Senate support** (from the council on): when your first Venator is lost or badly hurt (30% hull or less), Commander Minks calls the hub together and field-promotes Chime to Lance Corporal so he can go to **Coruscant** (warships) or **Kamino** (troops, transports, bacta) and requisition more. Support comes from claiming and taking worlds, building, happy worlds and High Command; your standing (Unknown to Hero of the Republic) takes up to 25% off requisitions. After his first trip Chime also runs **holonet broadcasts** for the whole sector.
- Friendly and Loyal worlds: cheaper building, more credits and supplies, and now and then a merchant's gift.
- Uneasy and Hostile worlds: higher prices, less income, sabotage, missing convoys and protests.
- Rebellious worlds: rebels secretly hire droid mercenaries who attack your garrison.

## The Armoury

**The Armoury** opens at the lockers (go to the locker room and press E): your clones in a list on the left, sorted the way your tracker sorts them (company, platoon, detachment), the one you picked standing in the middle (drag to turn him), with his helmet, pauldron, backpack, armour and paint labelled on him: click a label to change that piece. On the right his record, perks, kit and your notes. **Classes** shows every perk tree and **Memorial** everyone killed in action. You start with plain and 77th trooper armour; class armour unlocks with the class, the other regiments' when you meet them (the 496th's after Soi's fight on Mygeeto). Lt. Rook gives you a tip along the bottom.

The **Ships** tab is Sgt Hunker's **Hangar**: every ship you have, with Hunker as the guide. Click a ship for its full sheet.

Ships in a battle (a siege, say) can be sent somewhere else: they need 15 minutes to regroup first and keep fighting until they jump. A siege clock only runs once the space battle is won.

**Right-click anything** (buttons, panels, cards, anywhere in the game) and the pilot tells you what it does.

## Write story scenes

Stories are plain text files in `story/`. The 5th Fleet campaign plays `story/fifth/intro.txt` when a campaign starts, `outpost_end.txt` after the outpost, `comms.txt` for Chime's call and the resupply, and `anaxes_free.txt` once the sky is yours; `victory.txt` and `defeat.txt` play at the end. (`intro.txt`, `tutorial_end.txt` and `arrival.txt` are the old opening, kept for old saves.)

Characters stand in the scene from the waist up: a character the game has a 3D model for shows as that model, live, and anyone else as his picture from `assets/vn/characters/`. The scene moves around them: they slide in from their side, backgrounds cross-fade and drift slowly, and whoever speaks steps forward a touch. A background can also be a **3D shot** of ships (`[cine arrival ships=venator,arc170 planet=green]`): a ship dropping out of hyperspace, a fly-by, a run in on a world, a fleet in orbit, an ambush, a ship breaking up, a descent through cloud. The shots and their options are listed in `scripts/cine/cine_shots.gd`. A script can also shake the screen, flash it, fade to black, push the camera in, wash the scene in a colour, sound an alarm, add sparks, debris, dust or blaster bolts, and play a sound. The **MOTION** button next to Skip turns the moving parts off.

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
scripts/economy.gd        supplies, upkeep, branded parts, Hutt loans, world reputation
scripts/logistics_view.gd the Logistics screen (supplies, parts market, debt, worlds)
scripts/holonet.gd        Chime's world visits, campaigns, local voices and outreach
scripts/holonet_office.gd Chime's holonet office screen (worlds, unclaimed, Senate, requisitions)
scripts/senate.gd         Senate support, standing and holonet broadcasts
scripts/envoy.gd          the council, Chime's requisition trips and orders
scripts/talk/             story clones (cast.gd), their conversations (talks.gd), dialogue box, Story menu, difficulty screen
scripts/crew/             the hub's clones walking the ship, their chats and greetings
scripts/armoury_view.gd   the Armoury (Rook) and Hangar (Hunker)
scripts/trooper_panel.gd  one clone up close (slides in from the right)
scripts/ship_card.gd      a ship card (Army screen, Hangar)
scripts/ship_thumbs.gd    ship pictures and the spinning 3D ship in the side panel
scripts/intel_console.gd  the intel console at the bottom of the side panel
scripts/core_worlds_panel.gd  the Separatist core worlds fold-out in the war bar
scripts/talk/transmissions.gd + transmission_panel.gd  XCOM-style radio messages from your team
scripts/bodygroups.gd     regiment kits, rank markings and Garry's Mod style bodygroups
scripts/handbooks.gd      which classes are unlocked, who teaches them, the crew's handbooks
scripts/training.gd       clones learning a class from the crew: who teaches, how long, what they know
scripts/regiments.gd      whose armour is unlocked in the Armoury, and what a clone in a locked one wears
scripts/directives.gd     High Command directives (Cross and Tallis in the hub)
scripts/space/            space battle map, orders, icons
scripts/space/space_hud.gd  what's on screen in a space battle (with fleet_pane.gd and ship_ring.gd)
scripts/battle/           battle rules, 3D view, terrain, trooper + droid animation
scripts/battle_report.gd  the report after every battle, ground and space
scripts/battle/battle_hud.gd  what's on screen in a ground battle (with squad_pane.gd and unit_tags.gd)
scripts/battle/aim_cam.gd   the over-the-shoulder aim view and the kill shot (and the tests that keep the camera out of walls)
scripts/models.gd         loads and prepares your 3D models
scripts/army_import.gd    reads clone army tracker exports
scripts/vn/               visual novel player and story reader
scripts/cine/             cutscenes: 3D shots, the gunship ride before ground battles, the space battle intro
story/                    story scripts
data/                     sample army, character list
assets/                   your art, models and music
```

## Credits

- **Music by Luis Humanoide** ([his channel](https://www.youtube.com/channel/UCp7r4PJY4f81hQPAu_ghbjQ)), used with credit, as he asks for games: "Star Wars: Special Operations Theme" (Dawnbreaker Company's theme, `music_dawnbreaker.ogg`, cut to start just before its main motif), "Battlefront", "Troopers March", "The Chase", "Chase Scherzo", "Escape from the Empire", "Dark Ruins Exploration", "The Ancient Sith Temple", "Pursuit and Escape", "Millenium Falcon Chase", "Space Adventures" (a battle won), "Secrets of the Jedi" and "Trust Only in the Force" (the title screen). They are in `assets/audio/music/`, converted to OGG and set to one loudness, otherwise untouched. The music is his, not ours: ask him before using it anywhere else, and before any sold version of this game.
- Top bar icons (credits, supplies, timer, pause), the perk-tree nodes and the ground-battle ability icons: drawn for this game by Claude (Anthropic's AI), picked by Casper. They are in `assets/ui/icons`; the ground-battle ones are SVGs in `assets/ui/glass/battle`, redrawn with `tools/battle_icons.py`.
- Radio key-up and static (`assets/audio/sfx/radio_b`, `radio_static`, `radio_open`): made for this game by Claude (Anthropic's AI) with a small Python synth.
- Cutscene sounds (`assets/audio/sfx/gunship_ride`, `hyper_exit`, `gear_click`, `comlink_off`, `boots_land`, `thunder`): made for this game by Claude (Anthropic's AI) with a small Python synth (`tools/cine_sfx.py`).
- Mess hall sounds (`tray`, `ladle`, `spoon`, `sip`): made for this game with a small Python synth (`tools/meal_sfx.py`).
- The clones' work about the ship (`job_broom`, `job_cloth`, `job_crate`, `job_hammer`, `job_torch`, `job_strings`): made for this game with a small Python synth (`tools/job_sfx.py`).
- Blaster bolt (`blaster_clone`) and ships' guns (`turbolaser`): ["Electrical Tape Pull - Fast"](https://freesound.org/s/361645/) and ["Electrical Tape Pull - Slow"](https://freesound.org/s/361643/) by harveyjnz, licensed [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Cut short; the fast one is soft-clipped to give it body.
- Gunship and fighter fly-bys (`laat_pass`, `v19_pass`): ["Spaceship flyby"](https://freesound.org/s/703913/) by humanoide9000, licensed [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Cut and faded.
- Lighter blaster (`blaster_light`): ["Sci Fi Gun Shot"](https://freesound.org/s/317136/) by Bird_man, CC0. A capital ship going by (`cruiser_pass`): ["This_is_explosive"](https://freesound.org/s/73538/) by Snipperbes, CC0, with its bang faded off.
- Rain (`rain_loop`, `rain_heavy`): rain recordings by Stock Media and Sound Max (YouTube). Wind (`wind_loop`): a howling wind by Krotos (YouTube). All three were sent by Casper and cut into short seamless loops.
- The clones' and droids' hums and grunts (`assets/audio/voice/`): made for this game by Claude (Anthropic's AI) with a voice model in `tools/tract.py`, a port of [Pink Trombone](https://dood.al/pinktrombone) by Neil Thapen (MIT licence, in that file). No recordings and no AI voices.
- Character animations (hub idles, leaning, sitting, the rifle locomotion pack): Mixamo clips picked and fitted to the clone skeleton by Casper, baked into `assets/anims`.
- More character animations (reloads, hits, crawling, dragging a wounded man, life aboard the ship; `rescue`, `life` in `assets/anims`): [Mesh2Motion](https://github.com/Mesh2Motion/mesh2motion-app), CC0, fitted to the clone skeleton by `tools/bake_free.gd`. Thanks Mesh2Motion!
- Real people's movements (`stride` and parts of `rescue` and `life`): the data used in this project was obtained from [mocap.cs.cmu.edu](http://mocap.cs.cmu.edu). The database was created with funding from NSF EIA-0196217. BVH conversion by Bruce Hahne.
- Rank insignia: the same designs as Casper's clone army tracker (drawn from its SVGs in `scripts/ranks.gd`).
- Muzzle flashes, smoke, fire, sparks and burn marks in ground battles (`assets/fx`): ["Particle Pack"](https://kenney.nl/assets/particle-pack) by Kenney (www.kenney.nl), CC0.
- UI pieces (bars, notched panels, pointer) and the Kenney Future Narrow font: "UI Pack: Sci-fi" by Kenney (www.kenney.nl), CC0. Thanks Kenney!
- Holotable model: ["ISD Bridge Holotable | Starwars"](https://sketchfab.com/3d-models/isd-bridge-holotable-starwars-02f07fc213d04accaafc1146af6911b3) by [eemil](https://sketchfab.com/EmilSc), licensed [CC BY 4.0](http://creativecommons.org/licenses/by/4.0/). Textures were shrunk to 2048 px to keep the download small.
- 327th clone trooper, officer, medic, pilot, ARC trooper, ARF trooper, BARC, K Company, Commander Bly, Tyto and unassigned trooper models and textures: from the 327th Star Corps Garry's Mod addon by AussiWozzi, used with their permission.
- Unassigned regiment (trooper, officer, ARC, ARF, BARC, engineer, heavy, paratrooper, pilot, spec ops) models and textures: Garry's Mod clone models sent by Casper, from the same AussiWozzi addon family as the 327th.
- Republic High Command, the 496th Special Environment Battalion and the 77th Expeditionary Fleet: our own paint on the unassigned regiment's models.
- 212th Attack Battalion textures (212th, Ghost Company, 2nd Airborne Company, medics, ARC, Boil, Waxer, Commander Cody) and the 2nd Airborne paratrooper model: Garry's Mod clone models and materials sent by Casper, from the same addon family.
- 5th Fleet Regiment models (trooper, ARF, BARC, commander) and textures (5th Fleet, commander, ARC, medic): Garry's Mod clone models and materials sent by Casper, from the same addon family.
- DC-15S blaster carbine (Pte Pike's in the hub, and every clone's in a ground battle): from the Republic weapons models and "CGI weapons" textures sent by Casper. The texture was shrunk to 1024 px.
- DC-15A rifle (with its bipod and muzzle sheets), DC-17 pistol and Z-6 rotary cannon on the war room's weapons rack: the same pack, textures shrunk to 1024 px (512 px for the bipod and muzzle).
- B1 and B2 battle droid models (rigged, with their variants and paint sheets): Garry's Mod Separatist models and materials sent by Casper. Their animations are his Lite Rifle Pack (Mixamo clips fitted to the clone skeleton), fitted onto each droid by tools/bake_anims.gd.
- The new droids (v0.85), cut down, painted and put on a skeleton by us, all licensed [CC BY 4.0](http://creativecommons.org/licenses/by/4.0/):
  - Tactical droid: ["ST Series Super Tactical Droid"](https://sketchfab.com/3d-models/st-series-super-tactical-droid-a138edbf833248ccade9f5c885b437a4) by Pedro Valim.
  - Commando droid, and the E-5 blaster every droid carries: ["Commando Droid BX Series"](https://sketchfab.com/3d-models/commando-droid-bx-series-a81e788ebf864caa87a678cb49f97744) by DimitriDev.
  - Droideka: ["Droideka"](https://sketchfab.com/3d-models/none-9a1f91e4c4934386820542a7260776d4) by Marcus Olsen.
- Older B1 droid (used only if the rigged ones are missing): ["Star Wars B-1 droid"](https://skfb.ly/pGxED) by 𝖟𝖙𝖗𝖟𝖙𝖗, licensed [CC BY 4.0](http://creativecommons.org/licenses/by/4.0/).
- LAAT/i: ["Star Wars LAAT/i Gunship"](https://skfb.ly/oZKTN) by smithson17, licensed [CC BY 4.0](http://creativecommons.org/licenses/by/4.0/).
- V-19: ["V-19 Torrent Starfighter"](https://skfb.ly/oDJsy) by A308 Digital, licensed [CC BY 4.0](http://creativecommons.org/licenses/by/4.0/).
- Planets: ["Theia Prime D - Habitable Earth-like World"](https://skfb.ly/pPMMW), ["Theia Prime A - Molten lava planet"](https://skfb.ly/pPMrp) and ["Theia Prime C: Custom Sci-Fi Planet system"](https://skfb.ly/pPADJ) by ADITYA 3D, licensed [CC BY 4.0](http://creativecommons.org/licenses/by/4.0/).
- Venator: ["Venator Class Star Destroyer"](https://skfb.ly/6VUKX) by ForkyForklift, licensed [CC BY 4.0](http://creativecommons.org/licenses/by/4.0/).
- Republic frigate (Mixoo-1): ["Star Wars Republic Frigate"](https://skfb.ly/6RNL6) by iedalton, licensed [CC BY 4.0](http://creativecommons.org/licenses/by/4.0/).
- ARC-170: ["Star wars ship"](https://skfb.ly/6yxIo) by Mark Bai, licensed [CC BY 4.0](http://creativecommons.org/licenses/by/4.0/).
- Command ship: ["Star Wars: Inexpugnable Tactical Command Ship"](https://skfb.ly/or9GH) by [Daniel](https://sketchfab.com/DanielAndersson), licensed [CC BY 4.0](http://creativecommons.org/licenses/by/4.0/).
- Dropship: ["Star Wars: Republic Dropship"](https://skfb.ly/o7WrW) by [Daniel](https://sketchfab.com/DanielAndersson), licensed [CC BY 4.0](http://creativecommons.org/licenses/by/4.0/).
- Shuttle: ["Star Wars: Ministry-class Shuttle"](https://skfb.ly/o7VNs) by [Daniel](https://sketchfab.com/DanielAndersson), licensed [CC BY 4.0](http://creativecommons.org/licenses/by/4.0/).
- Lucrehulk: ["Lucrehulk-class Battleship (Unfinished/WIP)"](https://skfb.ly/oHM8t) by [DrEgguin](https://sketchfab.com/DrEgguin), licensed [CC BY 4.0](http://creativecommons.org/licenses/by/4.0/).
- Munificent frigate: ["Munificent-Class Star Frigate"](https://skfb.ly/oFuBJ) by [A308 Digital](https://sketchfab.com/A308), licensed [CC BY 4.0](http://creativecommons.org/licenses/by/4.0/).
- Providence carrier: ["CW- Providence \"Invisible Hand\" (not available)"](https://skfb.ly/oLAZH) by [lolqeeeeeeeeee](https://sketchfab.com/lolqeeeeeeeeee), licensed [CC BY 4.0](http://creativecommons.org/licenses/by/4.0/).
- Vulture droid: ["Vulture Droid"](https://skfb.ly/oEWHB) by [A308 Digital](https://sketchfab.com/A308), licensed [CC BY 4.0](http://creativecommons.org/licenses/by/4.0/).
- Pirate ships: ["CR120 Assault Corvette"](https://skfb.ly/oytIG) by [nestor_d](https://sketchfab.com/nestor_d), licensed [CC BY 4.0](http://creativecommons.org/licenses/by/4.0/).
- Tri-fighter: ["Trade Federation Droid Tri-Fighter"](https://skfb.ly/6CtNJ) by [scarlequin](https://sketchfab.com/scarlequin), licensed [CC BY 4.0](http://creativecommons.org/licenses/by/4.0/).
- Hyena bomber: ["Hyena Bomber"](https://skfb.ly/pJOJH) by [Dakata_123](https://sketchfab.com/Dakata_123), licensed [CC BY 4.0](http://creativecommons.org/licenses/by/4.0/).
- Cartel gunship: ["Rylek's Raiders: Predator class galleon"](https://sketchfab.com/3d-models/ryleks-raiders-predator-class-galleon-82108cf3ea684fd789d4e579633103f1) by [Gwyvern](https://sketchfab.com/Gwyvern), licensed [CC BY 4.0](http://creativecommons.org/licenses/by/4.0/).
- Subjugator heavy cruiser and droid gunboat (v0.79.5), Hutt cruiser, orbital battery, planetary ion cannon and shield generator (v0.81.1), Recusant destroyer (v0.84.1): modelled and painted from scratch for this game.
- Y-wing: ["Y-Wing - by Silvia Nanni"](https://skfb.ly/QAUB) by [AIV](https://sketchfab.com/aiv), licensed [CC BY 4.0](http://creativecommons.org/licenses/by/4.0/).
- V-wing: ["Republic V-wing Starfighter"](https://skfb.ly/oIEI7) by [DrEgguin](https://sketchfab.com/DrEgguin), licensed [CC BY 4.0](http://creativecommons.org/licenses/by/4.0/).
- Planets, moons and stations in orbit (v0.78.1, `assets/space/orbit/`): Sketchfab models, all licensed [CC BY 4.0](http://creativecommons.org/licenses/by/4.0/). ["Ganymede"](https://sketchfab.com/3d-models/7021e376ecb04b89b11fcbe017e48e8c) by [SebastianSosnowski](https://sketchfab.com/SebastianSosnowski); ["Callisto"](https://sketchfab.com/3d-models/459125fd885f4539ac423b6c3795a297) by [SebastianSosnowski](https://sketchfab.com/SebastianSosnowski); ["IO Moon"](https://sketchfab.com/3d-models/94b3150692b841c8aa0ca533b403070e) by Ahadun; ["Europa"](https://sketchfab.com/3d-models/d9df3835893143818d96625efc167beb) by [Cybertron B-127](https://sketchfab.com/robo-reboot); ["Pluto"](https://sketchfab.com/3d-models/a30ff3a5f4f3477d87fc534e0d1df7e2) by [Akshat](https://sketchfab.com/shooter24994); ["Realistic Jupiter"](https://sketchfab.com/3d-models/993ba62a539e4c308e9e3137df454ed6) by [Shady Tex](https://sketchfab.com/ShadyTex4u); ["Realistic Saturn 8K"](https://sketchfab.com/3d-models/e7a4eecf7c114d06828a044c1c4f15ae) by [Shady Tex](https://sketchfab.com/ShadyTex4u); ["Gas Giant"](https://sketchfab.com/3d-models/aa328c29ddb94b6db32e44a1c2bf6993) by VM-Models; ["Mars Realistic 12K"](https://sketchfab.com/3d-models/5ff4fbee7e20495190c3c538a1922bff) by [Shady Tex](https://sketchfab.com/ShadyTex4u); ["Venus Realistic 8K"](https://sketchfab.com/3d-models/2aa7e3beae7841299376808bcf3306b8) by [Shady Tex](https://sketchfab.com/ShadyTex4u); ["Planet Beta Hydri - Free Sample"](https://sketchfab.com/3d-models/8430b71ced264065bcb3d2afb7086470) by Duael; ["Planet Afroditi"](https://sketchfab.com/3d-models/64e2d191987d44bfb4ee87b56e6e61f8) by [Digital3dWorld](https://sketchfab.com/zisisbad); ["PBR Tundra Planet 3 - 8K Textures"](https://sketchfab.com/3d-models/8e7ce124be63417aa4f62faf8538bb08) by [northlogic](https://sketchfab.com/northlogicvfx); ["Space Station"](https://sketchfab.com/3d-models/0da4a24e7edd49159737675ffcc06228) by [re1monsen](https://sketchfab.com/re1monsen); ["Space Station 3"](https://sketchfab.com/3d-models/a7a6ad10261149cab31aa394bfcf8940) by [re1monsen](https://sketchfab.com/re1monsen); ["Space Station 4"](https://sketchfab.com/3d-models/cf80075368174bf9895f4fd266cf17e3) by [re1monsen](https://sketchfab.com/re1monsen); ["1300 Followers Celebration - Space Station"](https://sketchfab.com/3d-models/d25d7b7a20b9462791fdacc4972c60a9) by [re1monsen](https://sketchfab.com/re1monsen); ["Civil Fuel and Assembly Space Station"](https://sketchfab.com/3d-models/dd9af80080064de8b16379c329d595cb) by [Inditrion Dradnon](https://sketchfab.com/dradnon); ["Star Wars: XQ6 Platform"](https://sketchfab.com/3d-models/dae270745494469c9f52eedc5f080f0d) by [Daniel](https://sketchfab.com/DanielAndersson). Made smaller and simplified; what was changed is in [assets/space/orbit/README.md](assets/space/orbit/README.md).
- Gun platform, defence satellites, laser and ion mines, fire-control relay: from ["Star Wars: Package 1"](https://skfb.ly/6wKrX) by [Daniel](https://sketchfab.com/DanielAndersson), licensed [CC BY 4.0](http://creativecommons.org/licenses/by/4.0/).
- Props on the battlefields (v0.82.1, `assets/env/field/`; every file and what it is made from is in `assets/env/field/README.md`), cut down and tinted for the game:
  - The big gun: ["Railgun Turret"](https://sketchfab.com/3d-models/railgun-turret-1b079166156d406d87ee710bbc6a0233) by Yudha Mfr, licensed [CC BY 4.0](http://creativecommons.org/licenses/by/4.0/).
  - The relay's generator: ["Sci-Fi Shield Generator"](https://sketchfab.com/3d-models/sci-fi-shield-generator-e69f4eeaf4034cd2aee03b89396d1882) by rivetech (Harri Snellman), licensed [CC BY 4.0](http://creativecommons.org/licenses/by/4.0/).
  - The prisoner's cage: ["Lazer Cage"](https://sketchfab.com/3d-models/lazer-cage-b88eed5d744f4e8a8f6a047e0a81478a) by Just Another Josh, licensed [CC BY 4.0](http://creativecommons.org/licenses/by/4.0/).
  - Landing pad and watchtower: ["Heliport Helipad air base helicopter"](https://sketchfab.com/3d-models/heliport-helipad-air-base-helicopter-5bc89e02a58b4ebca7404e5e35da2481) and ["Watchtower - 11MB"](https://sketchfab.com/3d-models/watchtower-11mb-3b32a0bd560743c38f27882fa94575c3) by Mehdi Shahsavan, licensed [CC BY 4.0](http://creativecommons.org/licenses/by/4.0/).
  - Droid tank, and a wreck made from it: ["-Star Wars- AAT"](https://sketchfab.com/3d-models/star-wars-aat-9ed126f4616a482fabee52b0e0d46e52) by ARKON MAREK, licensed [CC BY 4.0](http://creativecommons.org/licenses/by/4.0/). Repainted.
  - Republic tank, and a wreck made from it: ["TX-130 Saber-class Fighter Tank"](https://sketchfab.com/3d-models/tx-130-saber-class-fighter-tank-a4a9c952131b486797a0545740b89110) by LarsH., licensed [CC BY 4.0](http://creativecommons.org/licenses/by/4.0/).
  - Tatooine's houses, arch, stall, tower, vaporator and crates: ["Tattoine Buildings Kitbash"](https://sketchfab.com/3d-models/tattoine-buildings-kitbash-b5a2140fa2264bac8a4b6de3693272b6) by chuckcg, licensed [CC BY 4.0](http://creativecommons.org/licenses/by/4.0/).
  - Crashed vulture droid, V-19 and LAAT/i: wrecks made from the models credited above (A308 Digital, smithson17).
  - Crates, barriers, sandbags, containers, ruins, camps, pipes, lamps and tall rocks: from [Poly Haven](https://polyhaven.com) and [ambientCG](https://ambientcg.com) models and textures, [CC0](https://creativecommons.org/publicdomain/zero/1.0/).
- Battle rocks and plants: photo-scanned models from [Poly Haven](https://polyhaven.com), [CC0](https://creativecommons.org/publicdomain/zero/1.0/): Namaqualand Boulder 05 and 06, Coast Rocks 01, 03 and 05, Coast Land Rocks 02, 03 and 04, Sand Rocks Small 01, Pine Roots, Fir Tree 01, Searsia Lucida and Cheiridopsis Succulent. Photography and processing by Rob Tuytel, cleanup by Rico Cilliers. Simplified, with textures shrunk, for the game.
- Battlefield skies, grass, ferns, bushes, stones and driftwood (v0.62, `assets/sky/map_*.jpg` and `assets/env/clutter/`): sky photos and scanned models from [Poly Haven](https://polyhaven.com), [CC0](https://creativecommons.org/publicdomain/zero/1.0/). Which ones, and what was changed: `assets/sky/README.md` and `assets/env/README.md`.
- Battle ground textures (`assets/ground/`): from [Poly Haven](https://polyhaven.com), [CC0](https://creativecommons.org/publicdomain/zero/1.0/): Dense Sand, Gravelly Sand, Grass Ground, Rocky Terrain, Rocky Terrain 02, Snow 02, Snow 04, Snow Field Aerial, Farm Soil, Dark Rock, Dirty Concrete, Concrete Wall 006, Concrete Slab Wall, Hangar Concrete Floor and Asphalt 02, Cliff Side, Marble Cliff 03, Bark Brown 02.
- Ship decks for boarding (corridors, rooms, doors, the hangar and the bridge): the [spaceship modules pack](https://thisisbranden.itch.io/spaceship-modules) by ThisisBranden on itch.io, used with his permission ("You can use these for whatever you want"). Thank you, Branden.
- Sci-fi kit (ship interiors, Kamino and Coruscant cover): "Modular Sci-Fi MegaKit" by [Quaternius](https://quaternius.com), [CC0](https://creativecommons.org/publicdomain/zero/1.0/). 29 of its pieces are bundled in `assets/env/scifi_kit.glb` with 1024 px textures. Another 71 pieces are the walls, decks, ceilings and columns of the Mixoo-1 (`assets/env/ship_kit.glb`, v0.57), tinted room by room, with the kit's red stripes swapped for its plain sheets.
- Scuffed paint on the Mixoo-1's doors and fittings (v0.81, `assets/ship/`): mixed from Metal 038, Metal 027 and Painted Metal 004 by [ambientCG](https://ambientcg.com), [CC0](https://creativecommons.org/publicdomain/zero/1.0/).
- Furniture and machines in the Mixoo-1's rooms (v0.57, `assets/env/props/ship/`), all from Sketchfab, all licensed [CC BY 4.0](http://creativecommons.org/licenses/by/4.0/), all cut down to fewer triangles and smaller textures for the game:
  - Lockers: ["Sci-Fi Locker"](https://sketchfab.com/3d-models/sci-fi-locker-d094c872f8724aa3aba90d04b3bd73cf) by [Igor_K.](https://sketchfab.com/Igor_K.) (repainted slate blue and dark gold).
  - Bunks: ["SCI-FI Bed"](https://sketchfab.com/3d-models/sci-fi-bed-9f94c0a097814596aa3f1f8ecae73fc7) by [Ragnarrokk](https://sketchfab.com/Ragnarrokk) (orange toned down).
  - Medbay bed: ["Hospital Bed"](https://sketchfab.com/3d-models/hospital-bed-02ab679ff3f24018a8bcaf30b3b2cd47) by [CobbleGames](https://sketchfab.com/cobblegames).
  - Operating table and its robot arms: ["Sci-fi Operation table"](https://sketchfab.com/3d-models/sci-fi-operation-table-091fe81b15a9439996dee0ac9f19fed9) by [monkeypunk.studio](https://sketchfab.com/monkeypunk.studio) (teal turned grey blue).
  - Medical cart: ["Medical Cart"](https://sketchfab.com/3d-models/medical-cart-2a0a574f9e374702af8c415fce296f45) by [NicolasVB](https://sketchfab.com/NicolasVB) (recoloured grey).
  - Curtain rail and vital signs monitor: ["Bed Curtain and Vital Signs Monitor"](https://sketchfab.com/3d-models/bed-curtain-and-vital-signs-monitor-295ed50eeaa249e8bbeed7b305d3da71) by [Ethan Cragun](https://sketchfab.com/EDIIIC).
  - Medbay scan screen: ["VitaCore-X - medical equipment"](https://sketchfab.com/3d-models/vitacore-x-medical-equipment-137fab1732d04990b896aca769cd39fe) by [Brian Trepanier](https://sketchfab.com/CMBC) (only the screen unit).
  - Pilot seats: ["SF Chair"](https://sketchfab.com/3d-models/sf-chair-75900f98ba744dffb02af763189d029b) by [DonaldCareme](https://sketchfab.com/DonaldCareme).
  - Reactor core: ["Draft Sci-fi Nuclear Reactor"](https://sketchfab.com/3d-models/draft-sci-fi-nuclear-reactor-f5de4be4ca7948e998e01d9d40d6d28e) by [19vitali99](https://sketchfab.com/19vitali99).
  - Reactor control desk: ["Nuclear Reactor Control Panel"](https://sketchfab.com/3d-models/nuclear-reactor-control-panel-277cb52b569c4e3598b3a948ddd6e75c) by [Jacob Smith](https://sketchfab.com/ChampComputings).
  - Pipes: ["Sci-Fi Machinery: Pipes Modular Asset Pack"](https://sketchfab.com/3d-models/sci-fi-machinery-pipes-modular-asset-pack-0b8188107ef040149f2f71eb08e9ce16) by [somni](https://sketchfab.com/3d.somni).
  - Generators: ["Sci-fi generator"](https://sketchfab.com/3d-models/sci-fi-generator-32c5436e8e9c459eac7471dce7c3878f) by [aksinia0987](https://sketchfab.com/aksinia0987).
  - Server cabinets: ["Sci-Fi Servers"](https://sketchfab.com/3d-models/sci-fi-servers-37fd7c8ef38d4e5290cf6597394909c8) by [Michael V](https://sketchfab.com/bossdeff).
  - Mess hall tables and benches: ["Sci-fi-ish Cafeteria Table"](https://sketchfab.com/3d-models/sci-fi-ish-cafeteria-table-2b73653b6feb41f88f251251d39f8316) by [Carson](https://sketchfab.com/drone86c).
  - Drinks machine: ["Sci-Fi Vending Machine"](https://sketchfab.com/3d-models/sci-fi-vending-machine-68037eecca30497b92cd6087ca2e3a43) by [louis-muir](https://sketchfab.com/louir-muir).
  - Food trays: ["Metal Food Tray"](https://sketchfab.com/3d-models/metal-food-tray-8981052059c1482786b34240115d5c35) by [Kami Rapacz](https://sketchfab.com/kuroderuta).
  - Cargo crates: ["Sci-fi cargo crate"](https://sketchfab.com/3d-models/sci-fi-cargo-crate-ac36898521304e51a8e305aa602f1f5b) by [andreas9343](https://sketchfab.com/andreas9343).
  - Ammunition boxes: ["Sci-Fi crate / ammunition box (2)"](https://sketchfab.com/3d-models/sci-fi-crate-ammunition-box-2-342efe4d70f94d37a4edd66a15c39502) by [ul1tka](https://sketchfab.com/ul1tka).
  - Equipment cases: ["Star Wars Imperial Crate"](https://sketchfab.com/3d-models/star-wars-imperial-crate-c148bb00b7ba4c838fb2697aae9c009f) by [Ioana Oprisan](https://sketchfab.com/ioanaoprisan).
- Space battle skies (v0.71, `assets/sky/`), from [Sketchfab](https://sketchfab.com), all licensed [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/); resized, darkened and toned down (details in `assets/sky/README.md`):
  - Gold and violet cloud: ["Alien Space Nebula 1 (Skybox)"](https://sketchfab.com/3d-models/alien-space-nebula-1-skybox-4a4e7aec37c04320a09ac4c7434b8810) by [Jungle Jim](https://sketchfab.com/jungle_jim).
  - Teal and violet webs: ["Alien Space Nebula 2 (Skybox)"](https://sketchfab.com/3d-models/alien-space-nebula-2-skybox-a1c688c6e8164fd4ad5a7e56047e8b50) by [Jungle Jim](https://sketchfab.com/jungle_jim).
  - Red storm clouds: ["Nebula skybox 16k"](https://sketchfab.com/3d-models/nebula-skybox-16k-0d1e380993a842e6a0111f09c5cb6bdc) by [Jungle Jim](https://sketchfab.com/jungle_jim).
  - Violet spiral galaxies: ["Space nebula HDRI panorama 360 skydome"](https://sketchfab.com/3d-models/space-nebula-hdri-panorama-360-skydome-99bbafab741e406593796cc77b357b2a) by [Aliaksandr.melas](https://sketchfab.com/alexandr.melas).
  - Orange and violet stars: ["Starry galaxy sky HDRi background photosphere"](https://sketchfab.com/3d-models/starry-galaxy-sky-hdri-background-photosphere-e85426f6c246446a87c01e3f8357d98d) by [Aliaksandr.melas](https://sketchfab.com/alexandr.melas).
  - Blue haze: ["Nebula space HDRi background photosphere"](https://sketchfab.com/3d-models/nebula-space-hdri-background-photosphere-38e96b59f24345d9a757030eadc92bac) by [Aliaksandr.melas](https://sketchfab.com/alexandr.melas).
- Older space skies (`assets/sky/`, the story's shots and the dev menu), from [OpenGameArt](https://opengameart.org), turned from cube faces into panoramas for Godot:
  - Galaxy: by hc ([hackcraft.de](https://hackcraft.de)), [CC BY](https://creativecommons.org/licenses/by/3.0/) / [CC BY-SA](https://creativecommons.org/licenses/by-sa/3.0/).
  - Corona and Red eclipse: by Ulukai, [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/), made with Spacescape (Alex Peterson). The eclipse in Red eclipse is based on a photo by Luc Viatour ([lucnix.be](https://www.lucnix.be), CC BY-SA 3.0), modified by Dratz-C.
  - Gloomy (the storm sky over Geonosis battles): by Pieter "Spiney" Verhoeven ([spiney.me](http://www.spiney.me/)), [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/). Its empty lower half is filled with a dusty brown.
  - Our panoramas of the CC BY-SA skies are shared under the same licence (CC BY-SA 3.0).
- Snowy cliffs (Mygeeto battles): ["Rock terrain with melting snow"](https://skfb.ly/oEBFn) by Lassi Kaukonen, licensed [CC BY 4.0](http://creativecommons.org/licenses/by/4.0/).
- Compound terminals and doors, and Kamino's cloning tanks and lab consoles: ["Sci Fi Science Lab"](https://skfb.ly/pArrF) by Desant_Art, licensed [CC BY 4.0](http://creativecommons.org/licenses/by/4.0/). We cut the terminal, the door and the specimen tank out of the room and made the tank's liquid solid.
- Cafe benches, tables and cookers (cover in the city worlds): ["Star Wars Genesis - kitchen_assets_kit"](https://skfb.ly/pQLx7) by Léonard_Doye / Leoskateman, licensed [CC BY 4.0](http://creativecommons.org/licenses/by/4.0/).
- Comms masts and their landing pads (on droid compounds and the skyline, v0.79.5): modelled and painted from scratch for this game.
- Buildings, walls, barricades and fences around the battlefields, and the panels on the compound walls: ["Star Wars Outlaws Fort Sunfire (Ext) Assets"](https://skfb.ly/pKwr7) by honky, licensed [CC BY 4.0](http://creativecommons.org/licenses/by/4.0/). We used 25 of its pieces and cut them down; the pack had no colours, so they wear our own paint made from its panel normal map.
- Droid gun turret: ["Star Wars - DF.9 Turret Battle of Hoth"](https://skfb.ly/puAH9) by judpro, licensed [CC BY 4.0](http://creativecommons.org/licenses/by/4.0/). Split into a base and a head that kicks back when it fires.
- Console font: [Share Tech Mono](https://fonts.google.com/specimen/Share+Tech+Mono) by Carrois Type Design, [SIL Open Font License 1.1](assets/fonts/ShareTechMono-OFL.txt).
- Interface font: [Saira Condensed](https://fonts.google.com/specimen/Saira+Condensed) by the Saira Project Authors (Omnibus-Type), [SIL Open Font License 1.1](assets/fonts/SairaCondensed-OFL.txt).
- Menu font: [Oswald](https://github.com/googlefonts/OswaldFont) by the Oswald Project Authors, [SIL Open Font License 1.1](assets/fonts/Oswald-OFL.txt).
- Sound effects in `assets/audio/sfx/` and the `music_hub`, `music_menu`, `music_command` and `music_battle` tracks in `assets/audio/music/` were synthesised from scratch for this game (the hub ambience and the lo-fi menu track too). The other tracks there are Luis Humanoide's (see above).
- The droid, gunship, fighter, Venator, command ship, dropship, shuttle, Lucrehulk, Munificent, Tri-fighter, Hyena, Y-wing, V-wing, pirate corvette, cartel gunship, rock, planet, lab, kitchen, fort and turret models were simplified and their textures shrunk to keep the download small.
