# Player's guide

Back to the [front page](../README.md). Using your own figures, art or music: [MODDING.md](MODDING.md).

You don't need any of this to start: the opening teaches the game bit by bit, and pressing **?** in the game opens a help library with every number in it. Right-clicking any button or label tells you what it does. This page is for looking something up without starting the game.

- [Getting started](#getting-started)
- [Around the ship](#around-the-ship)
- [The war and its clock](#the-war-and-its-clock)
- [Worlds and buildings](#worlds-and-buildings)
- [Your clones](#your-clones)
- [Ground battles](#ground-battles)
- [Taking an enemy world](#taking-an-enemy-world)
- [Space battles](#space-battles)
- [Ships](#ships)
- [The other regiments](#the-other-regiments)
- [High Command, the Senate and the Hutts](#high-command-the-senate-and-the-hutts)
- [Things to do aboard](#things-to-do-aboard)
- [Developer menu](#developer-menu)

## Getting started

**The story.** You're an officer of Republic High Command. The Separatists got hold of you, couldn't break you, and put a chip in your head instead. The 77th Expeditionary Fleet came to get you, and now you're on the small ship *Mixoo-1* with what's left of Dawnbreaker Company, short on fuel, on the wrong side of the front.

**Difficulty.** Acolyte, Warrior, Master or Lord, picked when you start a campaign. Hover a card to see what it changes: starting credits, droid garrisons, how many worlds the Separatists start with, how often they attack.

**With or without the tracker.** The story is the same either way. Without one, your clones come from Kamino. With a [Clone Army Tracker](https://github.com/Mixa-Bosu/clone-army-tracker) export linked, they're the figures on your shelf. See [Your own figures](MODDING.md#your-own-figures).

**The opening** covers a ground battle, building on a world, calling for help, a space battle and a boarding, one at a time. The war's clock stands still until it's done, and you can't lose a ship in that first space battle. The next step is always in the bottom left corner.

## Around the ship

You walk the Mixoo-1 yourself, and every menu lives in a room.

| Key | |
|---|---|
| WASD, mouse | Walk, look |
| E | Use, talk |
| F | The job menu of the clone in front of you |
| Tab | Comlink: the ship as a hologram |
| Right-click | Free the mouse |
| V | In a story scene: first person or the camera in the corner |
| Esc | Menu, save, load |

- **War room:** the holotable, research (Vale), the holonet office (Chime) and the regiment channels.
- **Lockers:** the Armoury. **Bunks:** beds, and the crew records on the wall outside.
- **Hangar:** the gunship, the craft terminal, your ships, squad management and supplies. The **brig** is behind the door on your right as you step out of the lift, the **memorial hall** behind the one on your left.
- **Medbay:** Cider and the wounded. **Mess:** dinner and the card table. **Reactor room:** ships, with the firing range behind it. **Cockpit:** Hunker and the space battles.

Four rooms have to be put right first. The **mess** gets wrecked when the Bastion goes down, and the **firing range**, the **brig** and the **memorial hall** aren't built at all. Press E at the wreck or the shut door, pick up to four troopers, and they do the work: you see them at it, and they stay off missions until it's done. More men are quicker. The mess is the first job, 60 credits, 20 supplies and two turns with two men. The brig costs 300 credits and 40 supplies, and nobody can be taken alive before it stands. The range costs 200 credits and 30 supplies, and it needs something to shoot at: the wrecks from two ground missions you've won. The memorial hall costs 150 credits and 30 supplies. A campaign from before v0.263 has the first three, and the memorial hall is still to be built there.

The **comlink** shows where everybody is standing right now. Click a face and you're in front of him, click a room and you're in it. A gold face has a story waiting, a star is a new personal story. Beside it is a list of what's waiting for you, the main story first, and under that the next three stories and how far off they are.

<img src="img/screens/comlink.jpg" alt="The comlink: the ship's decks as a blue hologram, with everybody's face where he stands" width="800">

The crew live here too. They walk about, work, eat, sleep and talk to each other. Get close enough and you can listen, or press E and join in. **Crew records** keep track of everybody who has a story: what's done, what's next and how to get it going. Their first card, **Stories**, is the story log: every open story on one page with its next step, such as "In 5 turns", "Friendship: 12/20" or "Reach Mygeeto". A personal story takes a friendship of 20, Soi's mission 30. Friendship goes up with kind answers, dinner in the mess and cards, by 1 for a casual chat (once every three turns with each man), and by 1 with everybody aboard when you win a battle (once a turn).

<img src="img/screens/story_log.jpg" alt="The story log: the main story on top, Minks ready to talk, then who comes next and how far off they are" width="800">

## The war and its clock

- **The war only moves while you play.** One turn is 10 minutes of war. Space pauses, + and - change the speed (four of them), N runs to the next turn and stops there. The clock also waits during story scenes, ground battles, conversations and full-screen menus, and it pauses by itself when something needs you.
- **Saving:** save whenever you like from the Esc menu. F5 quicksaves, F9 loads it. The game also saves every 6 turns and after story events, and keeps the last three.
- **To win,** take the three Separatist core worlds. Each one hurts them on the way: without **Geonosis** droid squads cost half as much again, without **Raxus** they attack a third less often, without **Muunilinst** their income drops by a quarter.
- **Moving a ship:** click her, then any world. She plots the quickest route and takes a few turns a lane. Bright lanes are the big hyperspace routes and go faster.
- **Taking an empty world** takes a few turns alone in orbit. A gold countdown shows when it's yours.
- **The Separatists plan ahead.** They gather droids next to a target first: a blue ring is where, a red ring is what they're after.
- **Intel:** you don't know what an enemy world holds until you find out. 25% shows the ground forces, 50% the warships, 75% the commander, 100% the weak spots. Send a small ship to scout, or buy it from the Bothans.

Colours on the map: orange is yours, red the rest of the Republic, blue the Separatists, purple the Hutts, grey nobody's. A diamond is a space station, which is a shop for small ships.

## Worlds and buildings

Click a world and then **Open planet**. Every world you hold has five building pads and four slots in orbit.

- **Republic Dock:** your tracker figures arrive here, one every 3 turns per dock. Also repairs ships for free.
- **Infirmary:** 3 beds, 5 once it's upgraded. Bring the wounded man's ship to that world, open the world, click the infirmary and admit him: 2 turns and he's fit again. Cider shows you the first time. A ship with a med bay heals one man at a time by herself, in 6 turns.
- **Ship Factory:** new hulls, and ARC-170s once you have the plans.
- **Research Station:** one per world. Makes research faster and opens the higher levels.
- **In orbit:** defence satellites, minefields, gun platforms and a fire-control relay. They fight back even when none of your ships are there.

**Supplies** are the second currency, next to credits. Both come in every 3 turns. Buildings need supplies every day, and one you can't pay for wears down and breaks. Short on either? The Hutts lend, at 25%, and they do come to collect.

**Reputation:** worlds that like you give more and build cheaper. Worlds that don't bring sabotage and protests, and in the end rebels who hire droids. Winning them over is Pte. Chime's job, from his holonet office: visits, campaigns, a local voice, and broadcasts to worlds nobody holds yet. A patrol helps as well, Military Police most of all.

## Your clones

- **Detachments** hold 4 soldiers. Two of Vale's projects make that 6 and then 8, and the battles grow with them. You put them together at the squad management terminal in the hangar.
- **Clones can die.** The first time a man goes down he bleeds, and somebody has 5 turns to reach him and stabilise him. He goes home wounded, with a mark on his record. The next time he goes down, in that battle or any later one, he is killed on the spot, unless there is a medic on the team: with one along he always gets his 5 turns. So train a medic early (Cider has the handbook). A dead man's bunk stays empty, his mates talk about him, and his name goes on the memorial. Seven men can't be killed: Minks, Uro, Rook, Hunker, Vale, Chime and Cider. Everybody else can, from the first boarding on, also a man whose best scenes are still to come. The story goes on without him, somebody else says what has to be said, and his handbook is in his locker.
- **Ranks:** 1 XP for a battle, 1 for winning it, 1 per kill. There are only so many seats: 14 corporals, 5 sergeants, 3 warrant officers. Every 32 soldiers let you pick an officer. A campaign with your own figures has no limits.
- **Classes:** Infantry, Medic, Sniper, ARF, BARC, Pilot, Signaller, Ordnance, Heavy, Military Police, ARC and Commando. You start with Infantry. For most of the others you ask the crew about their trade, take the man's handbook to Vale, give him 12 to 48 turns to read it, and then have its owner train your clones. Anybody in a regiment can be trained, only the unassigned men fresh from Kamino can't yet, and ARC and Commando take a Sergeant. There are only so many places: 8 Military Police and 8 pilots, 6 each of medics, snipers, signallers, ordnance and ARF, 4 each of heavies, ARC, BARC and commandos, and as much infantry as you like. A campaign with your own figures has no such limits. The Commando isn't open yet.
- **Perks:** every promotion offers two, you take one. A sergeant's is a new button in battle, a warrant officer picks one of his class's two masteries, and officers have three steps of their own.
- **From Kamino:** once Chime's long-range array is up you can order up to 3 clones in 6 turns, 120 credits and 30 supplies each, and fetch them with any ship. That's nearly the price of an infirmary for one man, so look after the ones you have. They arrive with a number and plain armour. After two or three battles a man joins the 77th: you give him his name and his armour, and from then on he can learn a class.
- **Armour:** plain and the 77th's from the start. A class brings its own, and the other regiments' opens when you've earned it. Visors, pauldrons, antennas, backpacks and the rest are bought per man, once.
- **Blasters:** the DC-15S for everybody, two DC-17s for an ARC. The DC-15A rifle, the RPS-6 launcher and the Z-6 rotary cannon are research projects.

## Ground battles

Turn-based, on a grid. Every clone has 2 actions.

- **Moving:** blue tiles cost one action, yellow tiles both.
- **Shooting** ends his turn. Half cover takes 20 off the hit chance and full cover 40. Get beside a droid's cover and crits come a lot easier. High ground helps.
- **Overwatch** covers a cone and fires at the first droid that moves in it. A Sniper or an ARF also fires at one that shoots in the cone, before its shot goes off. A droid on overwatch loses it when it's hit, so hit it before you cross its red cone.
- **1** shoot, **2** overwatch, **3** interact (doors, charges, terminals, prisoners, a man who's down), **4** and up for class buttons, perks and orders. Tab goes to the next clone, or the next target while he's aiming. Right-click cancels.
- **You only see what your men see.** Droids stand guard or walk patrols until they notice you. A red hologram is where one was last seen.
- **Droids that have just met your men** only move that turn. After that they shoot, take cover, hunker down, go round your side or throw smoke. After an alarm some groups stay hidden where they are.
- **Leaders:** the highest rank leads, unless you pick somebody else. He steadies the men near him, and from sergeant up he has an order to give.

**What the fight is about** is on the landing screen before anybody goes down. Attacking, you blow their cannons, get a prisoner out, hold a landing zone, take their general or clear the field. Defending, you protect a relay, walk a scientist to the gunship or clear the field.

**Watch out for**
- the sharpshooter droid's red light: it covers a long narrow lane
- the rocket B2's red zone: the rocket lands when your turn ends, unless you destroy, stun or shove it first
- the droid with a radio: two turns of talking and more of them walk in
- droidekas (get close or throw something) and vibrosword commandos (keep your distance)

**Night, storms and fog.** From your fourth battle on it can be dark or storming. Lamps and flares show you to everybody, so shoot the lamps out or switch them off. On **Mimban** there's always fog, the mud slows everyone down, and there are trenches: good cover from outside, none from a droid in the same stretch.

**The four big jobs.** Some droid worlds are three battles in a row, for one to three detachments, and how one goes changes the next. Send three and Commander Minks briefs them in the hangar first (one click skips it):
- **Walled base:** slice the gate, take the buildings, stop the commander at the docks.
- **Prison:** cut the power, get three clones out of their cells, hold until the gunship comes.
- **Siege gun:** walk through the shield and shoot the projector, plant three charges on the gun, hold the hole against the counterattack.
- **Occupied city:** save the bridge, clear two tanks out of the streets, take the square. If the 38th know you and the bridge stands, they send a tank.

Most battles can be auto-resolved. It's quicker, and riskier for the men.

## Taking an enemy world

A ship that reaches a hostile system stops at the edge and flashes until you give her orders:

- **Pass through:** slow, and a ship with a lot of fittings may get searched.
- **Return to Anaxes:** the same button once she's at the end of her route.
- **Scout:** small ships only. Intel climbs every turn, and so does the chance they spot you.
- **Siege:** win in orbit, land your men from the hangar, then hold the world when they hit back. If you lose both the space and the ground fight of that counterattack, you're off it again.
- **Wait:** she holds there and stays selected. Click a world to send her on.

With 50% intel the Siege card says what Hunker thinks of your odds. Worlds are defended loosely, medium or heavily, and the ones nearest your space are thin for the first few days. Go for those.

Warships of yours in orbit can fire on the ground: pick a 3x3 zone, your own men included. If the sky is theirs, they do the same to you.

## Space battles

You command ships in 3D, live, for 15 minutes at the very most. Leave whenever you like with Esc: your captains carry on while you walk about, and call you back when it's over.

- **Orders:** right-click to move or attack. Shift adds stops to a route, Ctrl fights on the way, Alt gets behind the target. It works on the radar too.
- **Camera:** right-drag to turn, wheel to zoom, double-click a ship to circle her, C for a film camera, H hides the interface.
- **Three ways to win an attack:** break the flagship, hold the orbit, or shoot down the planetary shield. Destroying everything works as well.
- **Aim at a part:** shield generator, hangar, batteries, engines, bridge. A ship without her bridge is out of the fight.
- **Flanks matter:** 25% more damage from the side, 50% from behind.
- **Fighters** launch from Venators and the command ship, paid in supplies: V-19s, V-wings, ARC-170s and Y-wings, each unlocked at Vale's desk.
- **Auto** flies everything for you. Orders you give by hand still count.
- **Asteroids** slow big ships down and scrape them, **nebulae** hide them and stop their shields.
- **Hunker's calls:** now and then he radios in with a problem and two or three ways out.
- **Admirals** run the heavy worlds. One who gets away comes back with an answer to what you did last time. One you catch sits in your brig, and for that the brig has to be built and needs a guard: one detachment with at least two Military Police in it. They stay aboard as long as they have the watch. The highest-ranking of them shows you round, and after that you can fit the place out at your console by the platform. It has seven cells. Eight more can go in upstairs once Vale has drawn them up (research, Systems).

**Boarding.** A frigate or capital ship you disable drifts over the world for 24 turns. Board her with a detachment and fight from her hangar to her bridge, let Hunker's team roll for it, or strip her for parts. Switch **Prizes** on in the battle and your gunners try to leave more of them in one piece.

**Pirates** pull ships out of hyperspace. Pay, talk your way out, or fight.

## Ships

Open a ship from the hangar console, the reactor room or the holotable. Everything about her is on one page.

- **Three fittings:** one weapon (turbolasers, ion cannons, torpedoes, flak, or a bomber bay on a carrier), one defence (hull, shields, chargers, repair crews, point defence) and one special (med bay, more berths, recovery bay, hyperdrive, sensors and so on). What a ship has bought she keeps, so changing back is free.
- **Research** opens better levels of them for every ship. Plans can also be bought from traders, pirates and the dark markets.
- **Repairs** are free at your docks. Elsewhere they cost credits.
- **Reputation:** ships that win become Known, Respected, Feared and Legendary. Each step is 15% more firepower and opens another ability. Pirates come less often after that, but bigger.
- **Fleets:** ships at the same world can be grouped, and travel at the speed of the slowest.
- **Defence plan:** on a world you hold, place your ships before the enemy comes and the fight starts that way.
- Click her name to rename her, paint her or read her record.

## The other regiments

Help a regiment once and its commander takes your calls, at the terminal behind Chime in the war room.

- **Bulwark, 38th Armoured Division:** anything with armour.
- **Greystar, 496th Special Environment Battalion:** the worlds with the worst weather.
- **Talon, 91st Headhunters Company:** scouting, ambushes and droid commanders. The droids don't know you're coming.
- **Myre, 50th Saberjowl Regiment:** jungles, swamps and long jobs on foot.
- **83rd Chemical Warfare Regiment:** the fifth channel. It stays locked until their own story is in the game.

They ask for a mission now and then that you command yourself, with two of their men along. Relations go from Known (better pay) to Trusted (their armour, and a corporal who may want to join you), Allied (support in a fight of yours) and Brothers (one big job together). Say no and it costs a little, don't turn up and it costs more.

**Expeditions** are their small jobs, in a list of their own on the same terminal. Pick one and the best men for it are ticked for you: one to four of them, away for three to eight turns. They go with the other regiment, come home on their own and bring credits or supplies, sometimes intel, an attachment or droid scrap. Leave a job up and nobody minds.

- **Success:** every job shows its odds. Men of the right class, men who are good at what the job trains, and a sergeant make them better. Wounded men make them worse. Some jobs need a medic, a sniper or another class. If it goes wrong there is no pay, the men learn half as much, and the risk is double.
- **Skills:** Aim, Awareness, Reflexes, Endurance, Stealth and Salvage, five bars each. A new trooper comes with three bars, spread his own way, and an officer with six. Expeditions are how they learn more. Every bar counts in a ground battle, and half a bar counts half. They're on every trooper's record in the lockers.
- **Ambushed:** about one failed job in three. Your men are pinned down and you have three turns. Pick two men at the gunship in the hangar; their regiment adds one. It can't land next to them, so you search a tank wreck, a crashed fighter and a ruin on foot. Blaster fire tells you you're close. Then bring everybody back to the gunship, dragging whoever can't walk, or destroy every droid. Men nobody comes for are captured and held on that world until you break them out or take it.
- **Who comes home:** a man can be wounded out there. One with a plaster on his record is killed instead, as in any fight, unless a medic is in the team. Wounded men can go too, and it can kill them the same way.

The 100th Clone Company has no channel. Their armour is yours once you've helped them on Umbara.

## High Command, the Senate and the Hutts

- **General Cross** (army) and **Commodore Tallis** (navy) each offer one directive at a time: take a world, free prisoners, win an orbit. Turning one down costs nothing. Three in a row pay half as much again.
- **Senate support** starts once your first Venator is lost or badly hurt. Chime then travels to Coruscant for ships, or Kamino for troops. The more they like you, the cheaper it gets.
- **The Hutts** hold their own space, guard it well and mostly leave you alone, as long as you pay them back.

## Things to do aboard

The campaign never waits for any of these.

<img src="img/screens/range.jpg" alt="The firing range aboard, with three lanes and a scoreboard" width="800">

- **Your own fighter:** a V-19, once you've taken a world past Anaxes. Mouse to steer, W and S for speed, Shift to boost, Q and E to roll, left click for guns, hold right click to lock a torpedo. When there are too many of them your wing pilot may call for help: F picks the droid on that tail, and if nobody shoots it off, you finish alone. Getting shot down costs two turns of repairs.
- **The card table** in the mess, once that's repaired: All Clear, a bluffing game for washers. Every man has a habit that gives him away, most of the time.
- **The firing range** behind the reactor room, once it's built: rounds of 20 droids, with everybody's best on the board.
- **The memorial hall** off the hangar, once it's built: a niche for every trooper you've lost, with his helmet, his number and his last battle. E at the rifle before the window begins the roll call.
- A few armour skins are hidden around the ship.

## Developer menu

F10, or DEV in the top bar. It starts raids, battles, story chapters and much more on the spot. Most of it really happens in your campaign, so save first. **Test battle** and **Space test** keep nothing.

**Skip to free roam** starts a test campaign with the whole story behind it: everything unlocked, two Venators with five detachments, and a button for each of the 13 missions. It has save slots of its own, so your campaign stays as it is. **Back to my campaign** loads yours.
