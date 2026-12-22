class_name HelpLibrary
extends Control
## The ? help library (Casper, round 18): pick a topic on the left, read how
## it works on the right. Opened from the ? button at the holotable
## or Help in the Esc menu.

const TOPICS := [
	["The first mission", "The Bastion, the outpost, the call for help, your first space battle", [
		"Every campaign opens with your story: a High Command officer, a Separatist cell, the chip they put in your head, and the 77th Expeditionary Fleet's rescue. High Command calls you on the Mixoo-1's holotable, and then you're aboard the Venator Bastion: walk around, talk to the crew, and tell Commander Minks when you're ready to begin. The war's clock doesn't start until the opening is over: no credit drops, no Separatist moves, and your ships stay where they are.",
		"[b]The Bastion is lost[/b] to sabotage, and the Mixoo-1 comes down on Anaxes with what is left of Dawnbreaker Company and no fuel.",
		"[b]The outpost[/b] is the ground tutorial. After it the hub shows your next step in the bottom left corner, and the holotable shows the same line with a button: hear what Lt. Rook found, build on the outpost's pad (Open planet), then have Pte. Chime call the Republic on the outpost's comms tower. It's one call: the droids trace it and the tower burns.",
		"[b]Help arrives[/b] three turns later: a supply shuttle slips through the blockade with fuel, supplies and two of the 77th's troopers, Pte. Halves and Pte. Dumpling (in a tracker campaign, a detachment of your own clones), then leaves. The Venator Steadfast waits at the edge of the system. The ship waits for you, not the other way round: press [b]N[/b] (Next turn) and the turns go by.",
		"[b]Taking back the sky[/b]: talk to Sgt Hunker and the Mixoo-1 goes up to meet the Steadfast. He talks you through your first space battle, one tip at a time. Do what a tip says or press Got it for the next one. It runs ten times faster than a real space battle, so it is over in about five minutes, and your ships can't be lost in it.",
		"[b]Your first boarding[/b]: the fight always leaves their frigate crippled. Board her from Hunker's call on the comlink with a detachment, let Hunker roll it, or strip her.",
		"[b]Holding Anaxes[/b]: then the Separatists notice. A fleet gathers at their nearest world and comes back for Anaxes in four turns. Build something in Anaxes' orbit slots (satellites, a minefield) and look over its defence plan, then hold the orbit with Hunker's tips on screen. Once they're beaten, Anaxes is free and the war begins.",
		"[b]Lt. Looker's team[/b] reports for duty then: Looker, Starrs, Finch, Plasma and Crowe, aboard the Mixoo-1. They go on missions like Cpl Soi's team does.",
	]],
	["The chip and the hunt", "Cider's full scan, patrols, the lead", [
		"Once the war begins, the line in the bottom left corner follows the chip story. First [b]Cider's full scan[/b]: talk to him and the Mixoo-1's med bay takes every watt she has for two turns. She can't leave her world and her med bay heals nobody else until it's done.",
		"Then Commander Minks wants [b]patrols[/b] asking about the logo, and he asks for a patrol on Anaxes, a visit or campaign from Chime's office, a building, two more worlds and twelve turns of patrolling. When it's all done, a lead comes in. The story stops there for now.",
		"[b]Patrols[/b]: open a world you hold and pick the Patrol tab. One detachment at that world walks its streets, and only one per world. On an unhappy world it stops some of the sabotage, theft and protests before they start, and nobody hires droid mercenaries under its nose. The people warm to it, up to Friendly. If droids land there, the patrol is first on the field (you can still send someone else).",
		"[b]Military Police[/b] are best at it: each fit MP catches more trouble and wins the people over faster, and their perks make them tougher when defending. Stand a patrol down from the same tab: it stays in the world's garrison, or goes back aboard a ship there.",
	]],
	["Side stories", "Hunker's Emberwake, calls for help", [
		"Once the hunt for the logo is under way, your crew bring you stories of their own. Your next step in the bottom left corner names them too.",
		"[b]Hunker's Emberwake[/b]: when Chime's long-range array is online, it picks up news of a stolen Venator flying for the Separatists in Republic colours. Bring a fleet to the world she guards, behind their lines, and win the fight in orbit. She never runs, and she's always left adrift. Then board her from Hunker's call and try to catch her captain. Capt Uro goes aboard with the team, unless he's on your roster by then: bring him yourself. Nobody strips her. Taken, she joins the 77th, badly hurt.",
		"[b]Soi's 496th[/b]: his old brothers are pinned down on Mygeeto. Fly a ship with a detachment there. In its orders, Relieve sends that detachment down beside three of the 496th, with Capt Uro and no space battle. Win, and the 496th send you intel on a Separatist world every few turns, and your clones can wear their armour. Lose, and the men who went down are wounded; you can try again.",
		"[b]Other calls for help[/b] start with Capt Uro. He knows the other regiments and they don't know you, so hear him out and let him put in a word. After that they come one regiment after another: somebody aboard wants a word, you hear their call, and Relieve lands a detachment beside them. Win and their armour is yours for good. The [b]38th Armoured Division[/b] is first: a tank crew stuck on Christophsis. Hold the ground by their tank for seven rounds, until a recovery ship is down. Then the [b]91st Headhunters[/b] on Saleucami (put a charge on both guns), the [b]100th Clone Company[/b] on Umbara (open the cell and walk Ante back to the gunship; Lt. Rook goes along) and the [b]50th Saberjowl[/b] on Utapau (bring down one tactical droid and the rest stop). If you take the whole world instead, that gets them out too. The 91st also lend you their riding manual, which teaches ARF and BARC. Once you've met every regiment, Capt Uro's part is done and he joins your roster.",
	]],
	["Around the ship", "Rooms, the comlink, who does what", [
		"You walk the Mixoo-1 on foot: [b]WASD[/b] to walk, the mouse to look, [b]E[/b] to use or talk, [b]F[/b] for the job of the man in front of you, [b]Esc[/b] for the menu. Tags show who and what is in front of you. An [b]amber[/b] tag needs you.",
		"[b]Every menu lives in a room.[/b] War room: the holotable (map, orders, High Command), Pte. Vale's research and Pte. Chime's holonet office. Lockers: the Armoury. Hangar: your ships, the dock, the gunship's teams, supplies and the brig, all at the deck console. Reactor room: your ships. Bunks: crew records with Capt Uro. Cockpit: Sgt Hunker and the space battles. Medbay: Cider and the wounded.",
		"[b]Tab opens your comlink[/b]: a plan of the ship. A number on a room means something waits there. Click a room and you're there, no walking needed. Calls that can't wait (Hunker's, a crippled ship, High Command) can be answered from the comlink itself.",
		"A right click frees the mouse while you walk, another takes it back.",
	]],
	["The holotable", "Moving the camera and your ships", [
		"[b]Camera[/b]: WASD or middle-drag to pan. Right-drag or Q/E to turn. Mouse wheel to zoom. Galaxy zooms out to everything, Focus brings you home.",
		"[b]Moving a ship[/b]: click your ship, then click any world to set a course. The ETA shows on the toast. Click empty space or right-click to let go.",
		"Ships fly a few turns per hyperlane, on the war's clock. Hostile space is slower, and a ship with several fittings may get stopped and searched on the way.",
		"[b]Side panel[/b]: the little arrow tab on its left edge folds the whole panel away for a clear view of the map, and brings it back. The game remembers which way you left it.",
	]],
	["Reading the map", "Colours, rings and symbols", [
		"[color=#f08a24]Orange[/color] is your command, [color=#d64545]red[/color] the rest of the Republic, [color=#3d82dc]blue[/color] the Separatists, [color=#a36cd6]purple[/color] the Hutts. Grey worlds are unclaimed. Diamonds are space stations.",
		"[b]Rings[/b]: a big gold ring marks the world you clicked. A small, thin ring means you clicked one of your ships (or troops) there instead. A pulsing blue ring is where droids are massing, a red one is the world they're after.",
		"[b]Dashed lines[/b]: gold for your ships' routes, red for Separatist fleets. Brighter lanes are the big hyperspace routes, which are faster.",
		"[b]A ship flashing gold and blue[/b] is waiting for your orders at the edge of a hostile system: click it and the orders menu opens (see Hostile worlds). A ship marked [b]◷ waiting[/b] was told to wait and stays quiet until you click it.",
		"[b]A droid figure with a ?[/b] means you don't know what's there yet. Scout the world or buy intel to see their numbers.",
	]],
	["Core worlds", "What wins the war", [
		"Every side has worlds its war depends on. For the Republic that's [b]Kamino[/b] (clone production) and [b]Coruscant[/b] (the Senate).",
		"The Separatists have three: [b]Geonosis[/b] (droid foundries), [b]Raxus[/b] (their Parliament) and [b]Muunilinst[/b] (the Banking Clan's vaults). Take all three to win the war.",
		"Each one you take hurts them: without Geonosis droid squads cost them half as much again, without Raxus their offensives come a third less often, and without Muunilinst their income drops by a quarter.",
		"The hexagon and number in the strip over the map is how many they still hold. Hover it for the list, and click a world there to find it on the map.",
	]],
	["Transmissions and intel", "Your team on the radio", [
		"While you're zoomed in on the holotable, your team radios in at the top of the screen: Commander Minks when a ship arrives, Lt. Rook when droids move, Sgt Hunker when there's a space battle, Cpl Tessek when scouting.",
		"Zoomed out (or in another screen), the messages wait a little and play when you zoom back in. You still get a short note at the bottom of the screen. Answers to your own orders (like Wait) play straight away.",
		"[b]Click a transmission[/b] to fly the camera to where it happened. Click it while it's still typing to see the whole line first.",
		"They also call in the small stuff: new clones at a dock, finished buildings, men back from the infirmary, buildings breaking down.",
		"[b]Back from being away?[/b] Commander Minks welcomes you back and the team catches you up on the big things that happened, a few lines at a time.",
		"Everything also lands in the [b]comms log[/b] (the book button at the holotable), with the time it happened.",
	]],
	["Help everywhere", "Right-click anything", [
		"Right-click any button, label or picture and it tells you what it does. Most panels also explain themselves when you hover them.",
	]],
	["Time and resources", "Resources, the clock and pausing", [
		"The war has its own clock, and it only moves while you play. Nothing happens while the game is closed, and it waits while a story, a ground battle, a conversation or a full-screen panel is up.",
		"[b]Turns[/b]: one turn is 10 minutes of war. Every turn ships move along their lanes, sieges tick and the Separatists plan. The clock in the strip over the map shows the turn, the day and how far into the turn you are.",
		"[b]Pause any time[/b]: the pause button or [b]Space[/b]. Four speeds (the arrows, or the [b]+[/b] and [b]-[/b] keys). [b]Next turn[/b] (the [b]N[/b] key at the holotable) runs fast to the next turn and pauses there. When the story waits on something that only takes time, the button is ringed in amber and N works anywhere aboard.",
		"The war pauses itself when something needs you: a ship waiting for orders, a space battle starting, a hail, a call from Hunker.",
		"Your worlds pay credits and supplies every 3 turns: that's the [b]Resources in mm:ss[/b] timer. Hover it for everything coming in and going out over the next day: income, High Command's daily supply drop, upkeep, loans and arrivals.",
		"[b]Saving[/b]: the Esc menu saves, loads or leaves. Autosaves every 6 turns and at every story beat (the last three are kept). [b]F5[/b] quicksaves, [b]F9[/b] quickloads. Continue on the title screen picks up the newest save.",
	]],
	["Credits and supplies", "Your two currencies", [
		"[b]Credits[/b] pay for buildings, ships and their fittings.",
		"[b]Supplies[/b] keep buildings running. Every building eats a few supplies a day. If you can't pay, buildings wear down and finally break.",
		"Supplies (Bell in the hangar, or the deck console) shows upkeep, branded parts, Hutt loans and how each world feels about you (click a world's mood to open Chime's office).",
	]],
	["Worlds", "Buildings, reputation and rebels", [
		"Click one of your worlds and Open planet. The world turns in front of you with your ships and defences round it. The tabs on the left (Surface, Orbit, Patrol, Ships) say what you look at, the pane on the right what you can do with it. You can also click a pad on the ground, a free spot in orbit or a ship.",
		"Worlds like or dislike you. Liked worlds pay more and send gifts. Hated ones protest, sabotage, and may hire droids. Winning them over is Chime's job: see Chime's holonet office.",
	]],
	["Chime's holonet office", "Reputation, propaganda and outreach", [
		"Pte. Chime runs the company's holonet desk. Open his office from the planet panel ([b]◇ Chime: win this world over[/b]), by clicking a world's mood in Supplies, the Senate number over the map, or with [b]F[/b] when you stand by him in the war room.",
		"[b]Worlds[/b]: every world you hold, unhappiest first, with what its mood does: income, prices, supplies, what it tells the Senate and how much trouble to expect.",
		"[b]Visits[/b]: walk the markets yourself (free, needs a ship in orbit, can go well or badly), meet the officials (supplies) or send a relief convoy (keeps the world quiet for a day). Each has its own wait.",
		"[b]Holonet campaigns[/b] run for a day on one world: Hearts and minds (+16 reputation), Volunteer drive (+1 supplies every 3 turns) or Stay vigilant (no sabotage, protests or rebels). Chime runs two at once, three once he's a Lance Corporal.",
		"[b]Local voice[/b]: hire someone from the world to speak for you, once. Its mood then settles at Friendly instead of Calm.",
		"[b]Unclaimed[/b]: worlds nobody holds yet. Beam the word at one before you go. At 30 or more it's sympathetic: claiming it takes half the time, and it keeps the goodwill once it's yours.",
	]],
	["Senate support", "Requisitions, standing and broadcasts", [
		"After your first Venator is lost (or comes back with 30% of her hull or less), Commander Minks calls the hub together and field-promotes Chime to Lance Corporal so he can go to Coruscant or Kamino and ask for more. From then on Senate support shows in the strip over the map (the dome).",
		"You earn it by claiming and taking worlds, building, freeing prisoners, beating generals and admirals, finishing High Command's directives and keeping your worlds happy. Losing worlds and ships costs it, and above 60 it slowly cools off.",
		"[b]Standing[/b]: Unknown, Noticed, Trusted (requisitions 10% cheaper), Favoured (15%, and the command ship), Hero of the Republic (25%).",
		"[b]Requisitions[/b]: send Chime on Mixoo-1 (quick, but she leaves the front) or a supply freighter (slower). While he's there, the office sells ships at Coruscant and troops, transports and bacta at Kamino. Each needs a level of support and some use a little up. The first Venator after the one you lost is a cheap replacement.",
		"[b]Holonet broadcasts[/b] (after Chime's first trip): Heroes of the Republic, Liberation reels and Call to the Outer Rim, which makes every unclaimed world sympathetic for a day.",
	]],
	["Your army", "Tracker sync, docks and the Armoury", [
		"In a tracker campaign your army is your real LEGO clones. Export from the clone army tracker, then press Sync tracker in the Esc menu. New clones ship in through your Docks (about 3 turns each).",
		"Without a tracker your clones come from Kamino: see Clones from Kamino. Nobody is recruited on the spot any more.",
		"[b]Detachments[/b]: the Squad management terminal on the hangar's back wall (the gunship and the deck console open it too). Start a new one, then click men on the right to put them in it. Men of another ship at the same world can come across if there's a berth. Click a man on the projector to put him in command or send him to the reserves, and click the name to change it. Up to 8 go down to a ground fight: the commander first, then by rank. A detachment has room for two corporals. Who can hold which rank is under Ranks and leaders.",
		"The deck console in the hangar shows your teams, ships and who is on the way in. The lockers open the Armoury: every clone with his kit, perks, service record and your notes.",
	]],
	["Ranks and leaders", "Seats, officers and who leads", [
		"[b]Seats.[/b] There is room for 14 corporals, 5 sergeants and 3 warrant officers. Privates and lance corporals have no limit. A clone who has earned a rank with no seat left waits until one opens, because somebody moved up or fell. He keeps earning XP, and whoever has the most is next. Everybody who holds a rank, and who waits for one, is on the [b]Ranks[/b] page of the Squad management terminal.",
		"[b]Officers[/b] are recruited. Every 32 soldiers you have, on all your ships and worlds, open a post. High Command then offers you three second lieutenants on the Ranks page, for 200 credits. They climb to lieutenant and captain, and they can go down to the ground like anyone else.",
		"[b]An officer's style[/b] helps everyone aboard his ship, even when he stays up there. Bold: +5 aim when they attack. Careful: a turn longer before they bleed out. Thrifty: clones from Kamino cost 3 supplies less. Teacher: +1 XP a fight. A captain gives double. Two of the same style don't add up.",
		"[b]In a fight[/b] whoever leads the detachment wears a star. A corporal or higher steadies the men within 4 tiles of him: +5 aim. A sergeant can give one man an extra action, once a battle. A warrant officer can get everyone who's down back on his feet, once a battle. An officer shouts the order of his style, twice from lieutenant up. An order costs him nothing, as long as he has an action left.",
		"[b]If the leader goes down[/b] the next man in rank takes over on the spot, with whatever his own rank can do. If he then brings everyone home he has earned his next rank and goes to the front of the line.",
		"The clones of a LEGO tracker have no limits: they climb from cadet to captain, as many as you like.",
	]],
	["Clones from Kamino", "Chime's long-range array, orders and pick-up", [
		"Campaigns without a tracker get their reinforcements from Kamino. There is no Recruit button: every new trooper is ordered, paid for and fetched.",
		"[b]The array.[/b] Once the war is on and you hold a second world (or after 12 hours), Pte. Chime has the salvage for a long-range array on the Mixoo-1: a \"!\" over him in the hub. It costs 150 credits and 30 supplies and takes him 2 hours.",
		"[b]Ordering.[/b] The array adds a [b]Kamino[/b] page to Chime's holonet office. Each trooper costs 15 supplies, up to 6 an order, and they are ready on Kamino an hour later. They all arrive as [b]infantry[/b]; the crew trains them in other classes aboard (see Classes and handbooks).",
		"[b]Fetching them.[/b] Send any ship to Kamino. Whatever is waiting comes aboard, as many as she has room for; the rest wait for the next ship. Kamino is a long way from the front, so plan the trip.",
		"[b]What they wear.[/b] The 77th's trooper armour, and the armour of their class once they've learned one. You can change their kit in the Armoury.",
	]],
	["Armour and kits", "What your clones wear", [
		"You start with the trooper's armour, [b]plain[/b] and the [b]77th[/b]'s, which is what your own regiment wears. The Armoury only shows armour you have. [b]Unlock a class[/b] and you get its armour too (see Classes and handbooks). [b]Meet another regiment[/b] and theirs opens for good: win Soi's fight on Mygeeto and you can wear the [b]496th[/b]'s, cover a tank crew on Christophsis for the [b]38th[/b]'s (see Side stories).",
		"A clone's class picks his kit: ARC, ARF (also Recon), BARC, Pilot, Engineer (Ordnance Specialist), Heavy (Riot Control), Spec Ops (Commando), or the Standard kit for everyone else. The Paratrooper kit comes with Commando and is there to pick by hand. Every regiment has every class.",
		"[b]Rank shows on plain armour[/b]: [color=#43b05c]green[/color] markings for Sergeants, [color=#3d82dc]blue[/color] for Lieutenants, [color=#d64545]red[/color] for Captains and Majors, [color=#e9b824]yellow[/color] for Commanders. Officers of every regiment also get a pauldron, then holsters and a rangefinder, a kama from Captain, and a sun visor with comms in the rangefinder's place from Major. Comms only ever go on with the sun visor: switch comms on and the visor comes with it. Likewise the ammo pouch hangs off the pauldron: no pauldron, no pouch.",
		"In the lockers, pick a clone. The callouts round him change his helmet, armour, paint, pauldron and backpack. The [b]Kit[/b] tab has every other part, Garry's Mod style. Only what you change is saved; the rest keeps following his rank, so a promotion shows straight away. [b]Reset to his rank's kit[/b] undoes your changes.",
		"Each company in the lockers' list has a [b]Regiment[/b] button that goes through the armour you have. On Auto a clone wears the regiment named in his tracker unit (\"77th\", \"496\", \"38th\", \"91st\", \"100th\", \"50th\"), or plain armour. If that regiment is one you haven't met, he wears the 77th's version of the same kit until you do; nothing you picked for him is lost.",
		"The story clones of Dawnbreaker Company wear the 77th's armour in their own paint, whatever you have unlocked. When a promotion adds something to a clone's armour, Lt. Rook tells you over the radio (story clones tell you themselves).",
		"[b]Who can die.[/b] Most of your clones can. Commander Minks, Lt. Rook, Sgt Hunker and Pte. Chime never can: they stay on the ship and only join certain missions. Nor can anyone who still has something to [b]teach you[/b] or a story to [b]bring you[/b], like Cider before he has lent you his handbook or Capt Uro before you've met every regiment. They fight as usual, but the worst they get is wounded. When their part is done they can die like anyone else, and then they're gone from the ship.",
	]],
	["High Command", "Directives from Cross and Tallis", [
		"Two Republic High Command liaisons call in by holo-call: [color=#d64545]General Cross[/color] for the Army (ground goals) and [color=#4f9ae8]Commodore Tallis[/color] for the Navy (space goals). They aren't part of Dawnbreaker Company, so they never stand in the hub.",
		"Each offers one [b]directive[/b] at a time: take a world on your border, push the line, free prisoners, win an orbit, bring down a flagship, get intel. They radio you when one is ready and a [b]High Command[/b] button lights up amber at the holotable (and on your comlink). Click it (or their call) to hear the directive, ask what it pays, accept or decline. The button stays while a directive is running, so you can check the clock.",
		"Accepted directives run on the war's clock (2 to 5 days) that stops while the game is paused. Finish in time for credits and supplies; every third success in a row with the same officer is a [b]commendation[/b] (+50%).",
		"Run out of time and there's no penalty beyond a frosty call and a longer wait for the next one. Declining is free: they come back with something else a few hours later.",
	]],
	["Classes and handbooks", "How to unlock a class", [
		"You start with one class, [b]Infantry[/b]. The others are learned from your crew. Clones who already have a class keep it, whether you've unlocked it or not.",
		"[b]Ask.[/b] Talk to the crew about what they do. Sgt Hunker has a handbook from pilot school, Cider has a medic's notes, and so on: whoever knows a trade lends you his book the first time you ask. Lt. Rook wants to know you better first. [b]ARF and BARC[/b] are in the 91st Headhunters' manual, so meet them first (see Side stories).",
		"[b]Remember.[/b] Nobody aboard can teach [b]Military Police[/b] or [b]Riot Control[/b], but you knew both once. The chip in your head sits on what you remember, and Cider's tests jog it loose: the first memory comes with his full scan, the second when he asks for a word later on. A class you remember needs no handbook. The first memory also brings the [b]Military Police paint[/b] for the 77th: the Guard's pattern in its red and your own blue-grey, with an MP badge on the right shoulder. Your MPs change into it by themselves.",
		"[b]Spotter[/b] and [b]Commando[/b] have nobody to teach them yet.",
		"[b]Hand it in.[/b] Press F at Pte. Vale and open the [b]Classes[/b] tab. He reads one book at a time, in 2 to 6 hours (faster with Research Stations). It costs nothing and doesn't hold up the ship projects.",
		"[b]Train your men.[/b] In the lockers, pick a clone, open his [b]Perks[/b] tab and press [b]Train him[/b]. Whoever wrote the handbook teaches him: 4 turns for most classes, 6 for Recon, ARF and BARC, 12 for ARC, which is for Sergeants and up. He can still fight as what he was in the meantime. If his teacher is dead or wounded he learns from the book alone, which takes half as long again. Whatever he has learned he knows for good: he can switch back and forth. Clones with a role in your tracker keep that class.",
		"[b]Its armour[/b] is in the lockers as soon as the class is unlocked, for every regiment you've met.",
	]],
	["Classes and perks", "One of two at each promotion", [
		"A clone's class comes from his tracker role (no role means Infantry). Each class has its own perk tree.",
		"[b]Each promotion offers him two perks, and he takes one.[/b] Lance Corporal and Corporal pick something he's always good at. Sergeant picks a new button for the action bar. Warrant Officer gets the mastery of his class. An officer has the first two from the start, and gets the others at Lieutenant and Captain.",
		"You choose right after the battle he was promoted in, or later on his Perks tab in the lockers. An amber \"Ready for a perk\" under his name means one is waiting. The perk he passed over stays shut.",
		"[b]Changed your mind?[/b] Click the perk he passed over on his Perks tab. A swap costs 50 to 200 credits, and he goes down a rank: he loses what came with it and picks again once he has earned it back. His seat is kept for him.",
		"Armoury > Classes shows every tree.",
	]],
	["Ground battles", "Turn-based fights on the surface", [
		"[b]The mission[/b] is on the landing screen and in the box at the top left. Attacking a world: blow their two cannons, rescue a prisoner, hold the landing zone, take their general, or clear them out. Defending one: protect a relay, escort a scientist, or clear them out. Lose what the mission is about and the fight is lost, but your men still get out.",
		"One detachment lands at a time (up to 8 clones). Each clone has [b]two actions[/b]. Blue tiles are a move (one action); yellow tiles are a [b]dash[/b] that uses both. Shooting ends his turn (a sniper's sidearm doesn't).",
		"[b]The bar along the bottom[/b]: 1 Shoot, 2 Overwatch, 3 Interact, 4 his class utility, 5 and 6 what his perks added (point at an icon to see what it does). The corner of a button says how many he has left, or how many turns until it's ready again. Picking one opens a box on the bar: HIT, DAMAGE and CRIT, with every modifier in its side panels. Clicking a droid lines up the shot without firing. Click it again or FIRE to shoot; Tab or another click swaps targets. Right-click or Esc cancels.",
		"[b]Lining up a shot[/b] brings the camera down over the trooper's shoulder as he aims. Tab swings it round to the next droid. A shot that kills cuts to the droid in slow motion; a click or any key skips it. The camera never sits inside a wall, a crate or another trooper: where there's no room behind him it goes higher, and if there's none at all it stays where it was.",
		"[b]The odds[/b]: clones aim 70, B1s 45, B2s 50. Close in and it gets easier (rifles +30 next to him, about +12 at five tiles, nothing at nine). Cover only counts on the side you shoot from: half cover -20, full -40, and only half that when you're right on top of him. A droid with no cover toward you is [b]flanked[/b]: +40 crit. A crit does +2 damage.",
		"[b]Cover shields[/b] show on the tile you point at: a solid shield is full cover (walls, outpost blocks), a half shield is half cover (crates, rocks).",
		"[b]High ground[/b]: hills and raised platforms. A man up there gets +15 aim at anyone below, and he can see over what's on the ground. Hills can be climbed from any side, platforms only by their ramps.",
		"[b]Out of sight[/b]: on a planet you only see the droids your men can see. A clone sees 10 tiles, the scouts and snipers 13, and two more from high ground. Walls and hills are in the way. Shaded ground is out of sight. A red hologram marks where a droid was last seen, and rings marked Movement are droids your men can hear. A flare, a scouting dart or a terminal's cameras show you more.",
		"[b]Contact[/b]: a man on the move who spots a droid stops, and keeps the steps he had left. Walking on with them is free.",
		"[b]Droids on guard[/b]: on some missions the droids don't know you're there. Some stand at their posts, others walk a patrol. Point at a tile and a dashed red line shows who would notice your man there. A droid that hasn't seen you is easier to hit (+15). They wake when one of them sees you, hears a shot close by or gets hit, and then his whole group comes. Setting a charge or blowing a door wakes everyone. They only know where your men are from what they see and hear, and the last two come looking for you.",
		"[b]They know you're coming[/b]: on other missions they do. Always when it's their attack, when you hold the landing zone, when their ships are overhead, or when they beat you there before. Now and then word gets out before you strike at their cannons, their general or a garrison. The landing screen says so. Nobody is caught off guard then, and all but the ones guarding the target come straight for you.",
		"[b]Night[/b]: from your fourth fight on it can be dark when you land, and the landing screen says so. Everyone sees about a third less far, both sides alike, except into the light: whoever stands by a lamp or a flare is seen from as far as by day and is easier to hit (+10). A shot at somebody the shooter can't see himself gets -15. Interact switches off a lamp next to him, or shoots out the nearest one up to 9 tiles away (droids close by hear that). A terminal can cut all of them at once, and a blast takes out the one it hits. Every man carries one hand flare at night: it lights up a 5x5 for two turns.",
		"[b]Storms[/b]: sand, snow, ash, thunder or fog, by the world. Everyone sees and hears a good deal less, and high ground doesn't help you see. In sand, snow and ash the wind takes 15 aim off every shot past 5 tiles. In a thunderstorm lightning shows the whole field on every third round, to both sides. If you don't like the weather, wait a turn or two before you land.",
		"[b]Calls for help[/b]: on some Clear them out and Take the general missions one B1 carries a long-range radio. The landing screen says so. Once the droids know where you are it kneels down and calls, which takes two of your turns, and its signal shows you where it is. Shoot it down and nobody can call any more. Any hit, a stun round or a Blackout breaks the call off, and it has to start again. A terminal can jam their radio for good. If the call gets through, two or three droids walk in a turn later, from the side with the red arrows. It only happens once in a fight.",
		"[b]Overwatch[/b] ends his turn and sets a cone: the first droid that moves inside it draws a shot at -15, no crits. Most clones and droids watch a narrow lane (40 degrees, three quarters of their range; a sniper 24 degrees at full range). The scouts (Recon, Spotter, ARF, BARC) keep the wide 80 degrees at full range, and so do gun turrets. Droid officers, B2s and turrets go on overwatch too: their cones are red. Walk around them, or through them on purpose to spring the trap.",
		"[b]Interact[/b] lights up when he's next to something: force an automatic door open (it stays open), let it close again, slice a locked door ([b]Signallers only[/b], takes his turn), plant a charge on a cannon, blow a cell door, stabilise a man who is down or drag him to cover, open a supply locker, cut a captured clone loose, or use a terminal.",
		"[b]Terminals[/b] give a choice: download intel (+25% on the nearest Separatist world), hold every door open, lock every door, look through their cameras (every droid shows until the end of your next turn), jam their radio if one of them carries it, cut the lights at night, shut their turret down, or (Signallers only) turn the turret on the droids.",
		"[b]Compounds[/b]: most fields have two or three droid buildings. Some have a locked vault with loot or a captured clone. A freed clone fights with you; in a tracker campaign he's flown home to Kamino for a 120 credit bounty, otherwise he joins the squad (wounded). Half of them have a gun turret: it never moves and doesn't count toward winning.",
		"[b]Utilities[/b]: infantry carry a thermal detonator (3x3 blast, wrecks crates), ordnance two bigger charges, medics a medkit (3 uses), spotters mark a droid (+15 aim and crit for everyone), snipers a sidearm, Signallers rally a clone (one more action), MPs a stun shot, riot troopers a shield, recon and ARF troopers a free sprint, pilots call in a LAAT strafing run.",
		"[b]Bleeding out[/b]: a clone who drops lies where he fell, bleeding, with 3 turns on the tag over him. Get another clone next to him and Interact (3) to [b]stabilise[/b] him: he's out of the fight but goes home wounded. If droids can see the two of them, Interact also offers to [b]drag[/b] him to cover, up to two tiles. If the timer runs out he dies, unless a medic is still standing and he has never been wounded before. When the fight ends, won or lost, whoever is still bleeding is saved.",
		"Auto-resolve fights it for you. Battles give XP: 1 for fighting, 1 for a win, 1 per kill. Enough XP and a clone is promoted, if there's a seat for him (see Ranks and leaders).",
	]],
	["Base raids", "Three jobs, one to three detachments", [
		"[b]Location[/b]: droid worlds marked \"Walled base\" on the planet panel (25% intel)\n[b]Detachments[/b]: 1 to 3, aboard any ships over that world\n[b]Mission Commander[/b]: any leader for 1 detachment, Sergeant for 2, Warrant Officer or higher for 3\n[b]Unlocks[/b]: after 3 ground battles",
		"[b]1. Gate breach[/b]\nObjective: slice gate lock\nLock: 4 points, +1 per action, +2 for a Signaller\nAlarm: 3 rounds in enemy sight\nLockdown: 5 rounds after the alarm\nOrbital strikes: none",
		"[b]2. Base assault[/b]\nObjective: capture 3 buildings\nCapture: 1 soldier inside, 0 droids inside, end of round\nSuccess: wins the world",
		"[b]3. Dock capture[/b]\nObjective: eliminate commander\nLift-off: 2 rounds on the pad\nBlock lift-off: 1 soldier on the pad\nReward: 150 credits, 400 for a Separatist general",
		"[b]Effects on the next job[/b]\nGate breached unseen: base unaware\nAlarm raised: base alerted\nGate breach failed: base alerted, 2 reinforcements in round 1\nBase captured within 8 rounds: commander arrives round 4 with 2 guards\nBase captured later: round 3 with 3 guards\nBase assault failed: round 2 with 4 guards, 2 reinforcements",
		"[b]Unassigned jobs[/b]\nDone by: a detachment from an earlier job, flown in by LAAT\nWho goes: the detachment with the longest rest\nBleeding out in the last job: sent to the medbay, misses the next one\nEveryone else: full health, utilities refilled",
		"[b]Escaped commander[/b]\nReturns: 30 to 60 turns later, on another droid base\nHealth: +2 per escape",
	]],
	["Wounds and the fallen", "Infirmaries, med bays, KIA", [
		"In a ground battle you fight yourself, a clone who drops [b]bleeds out[/b] over 3 turns (see Ground battles): stabilised or still bleeding when it ends, he's wounded; bled out, he's gone. The rules below are for a fight you auto-resolved.",
		"The first time a clone goes down, he's only wounded. Send him to an Infirmary (or a ship's med bay) to recover.",
		"A clone who's been wounded before can die when he goes down again: 15% after a win, 35% after a loss, halved if a medic is still standing.",
		"The fallen go to the Memorial. Story clones mourn them for two days.",
	]],
	["Hostile worlds", "Pass through, scout, siege or wait", [
		"A ship that reaches the edge of an enemy system stops and waits for you. It flashes gold and blue on the map. Click it and the [b]orders menu[/b] opens: the ship won't move on until you pick one. Keys 1 to 4 pick, Esc is Wait.",
		"[b]Pass through[/b]: keep going to where you were headed. Hostile space is slow, and ships carrying upgrades or cargo may be stopped and searched. Only works when the route goes past this world.",
		"[b]Scout[/b]: one small ship (Mixoo, frigate, shuttle or dropship) flies low and watches. Intel builds up the longer it stays, and so does the chance it gets spotted. See Scouting and intel.",
		"[b]Siege[/b]: take the world. Stage 1 is a space battle against their warships, a few minutes long. Stage 2: land your detachments by LAAT, one at a time, for the ground battle. Stage 3: they counter-attack, space first then ground. Lose both and you're pushed back.",
		"[b]Wait[/b]: the ship holds quietly at the system edge and Commander Minks confirms over the radio. It stops flashing and asking; click it any time and press Give orders. A waiting ship can still be found by the enemy, so don't leave it there forever.",
	]],
	["Scouting and intel", "Finding out what's there", [
		"You can't see an enemy world's forces until you find out. Their droid figures on the map show [b]?[/b] and the side panel says unknown.",
		"[b]Intel[/b] goes from 0 to 100% per world. [b]25%[/b] shows their ground forces, [b]50%[/b] their warships, [b]75%[/b] who commands them, [b]100%[/b] their weak spots: +15% damage in space battles there.",
		"[b]Scouting[/b]: send a small ship and choose Scout. Intel grows over time, but the more it finds out, the likelier they spot it. If they do, it's chased off, or dragged into a fight if they have warships. Sensor baffles help, and the Ghost cloak from the dark markets hides you completely for an hour.",
		"[b]Buying intel[/b]: Bothan spies sell +50% on any enemy world from its side panel (150 credits, double for strongholds). Pricey, but nobody gets shot at.",
		"You always know what's on your own worlds, wherever your troops have landed, and the warships of any world where one of your ships is sitting or fighting.",
	]],
	["Space battles", "Ships, orders, escape pods", [
		"Space battles run on the war's clock. They carry on while you watch the map, walk about the ship or talk to the crew: leave one with Esc, your captains take over, and Sgt Hunker calls you back to the holotable when it's done.",
		"A battle is over in [b]15 minutes at the very most[/b], pauses aside. One that runs long speeds up by itself, and then the side that is losing breaks off.",
		"Click a ship (or her row in the fleet list, left) to pick her: her orders sit under the list and her abilities along the bottom, keys 1 to 9.",
		"[b]Camera[/b]: hold the right mouse button and drag to look all the way round, over or under the fight. The wheel zooms, WASD or the middle button slides along, Q and E turn. Home goes back to the start.",
		"[b]Up close[/b]: double-click any ship to circle her (F or WASD lets go). C starts a film camera that cuts between the best of the fight on its own; any click ends it. H hides everything but the battle.",
		"[b]Orders[/b]: a short right-click sends the selected ships there, or at the enemy you click. It works on the radar too.",
		"[b]Routes[/b]: hold Shift while you right-click to add more stops, up to eight. Lead your ships round an asteroid field, or line up one enemy after another. A plain right-click starts over.",
		"[b]Fight on the way[/b]: Ctrl and right-click, or press Fight there and click a spot. They head there, but stop for every warship that comes into reach.",
		"[b]Flanking[/b]: frigates and capital ships are toughest from the front. Hits in the side do 25% more damage, hits in the stern 50% more. A ship keeps her bow on whoever she's shooting at and turns slowly, so let one ship hold her attention and send another round.",
		"[b]Get behind[/b]: the order that does it, or Alt and right-click an enemy. The quicker your ship, the better she is at it. Your own ships show red where they're being flanked: shoot at the one doing it and they turn to face it. Fighters fly all round a ship, so their hits don't count.",
		"[b]Groups[/b]: Shift+1 picks your capital ships, Shift+2 their escorts, Shift+3 the squadrons. Press it again and the camera goes there. Ctrl and a number makes the selected ships that group instead. Ctrl+A picks every ship.",
		"A destroyed ship's crew bails out in escape pods. A recovery bay (or a dropship) can pick them up; otherwise they land on the nearest world, and droid worlds capture them.",
		"A ship can be recalled from a battle: it regroups for 15 minutes, then jumps out.",
	]],
	["Fighter squadrons", "Flight decks, supplies, bombers", [
		"Venators (and command ships) carry fighters, but their hangars start [b]empty[/b]. Unlock each type with Pte. Vale, under Flight ops: V-19 Torrents and ARC-170s first, then V-wings and Y-wings.",
		"Select the carrier in a space battle and the [b]flight deck[/b] opens on the right. Pick a squadron: it costs [b]supplies[/b], the deck crews ready it for a few minutes, then it launches as one group you command like any ship.",
		"[b]V-19 Torrents[/b] are cheap and quick to ready. [b]V-wings[/b] are the best dogfighters. [b]ARC-170s[/b] do a bit of everything. [b]Y-wing bombers[/b] wreck big ships and hardpoints, but need a Bomber bay and an escort.",
		"Every craft shot down disappears from the group and from its row of pips. Big guns can hardly track fighters: gunboats, flak and other fighters are what kill them.",
		"[b]Return to hangar[/b] brings a squadron home to be repaired and topped up. Replacement craft cost supplies. Right-click one of your ships with a squadron selected to [b]escort[/b] it.",
		"A squadron that never launched is refunded in full. Squadrons that survive a won battle give half their supplies back. If the carrier's hangar hardpoint is destroyed, nothing more launches from her.",
		"With Auto on (or while you're not watching) your flight officers choose squadrons themselves, inside the supply budget you set on the flight deck: 0, 30, 60 or 120 a battle.",
		"[b]Dedicated squadron[/b]: once you have a fighter unlocked, every Venator and command ship has her own named squadron. It launches free at the start of each battle, keeps its name, and earns ranks (Green, Blooded, Veteran, Ace) that make it hit harder and last longer. Choose what it flies on the ship's own page, under Fighters.",
		"[b]Your own pilots[/b] (optional): clones with the Pilot role in your tracker can be assigned to the dedicated squadron of the ship they're aboard. A full roster adds up to +25%, and they earn XP for flying. The ground rule applies: a pilot who is shot down is wounded the first time, and can be killed after that (15% in a win, 35% in a loss, halved with a med bay aboard).",
	]],
	["Enemy admirals", "Named flagships and what they do", [
		"Heavily defended worlds have a named admiral on the flagship. Some are droids, some aren't. At 75% intel their name and habit show on the world's panel before you attack.",
		"Each one fights differently: one makes every ship a veteran, one shields the flagship behind escorts, one runs when the hull gets low, one has a tougher flagship, one comes out to hunt, one floods the sky with fighters.",
		"Break the flagship and the admiral may go down with it, get away in a pod, or be taken alive if the flagship is only crippled when you win. There's a bounty either way.",
		"[b]An admiral who gets away remembers how you won.[/b] Next time they bring a counter: extra flak and gunboats if your fighters did the work, a closer escort if you rushed the flagship, a longer orbit hold, a tougher shield projector, or stronger shields all round. The world's panel warns you at 75% intel.",
		"[b]Droid admirals call before the fight,[/b] on a channel your whole fleet can hear. What you say to them, or hanging up, can change how the fight goes. Esc skips the call.",
		"[b]The brig[/b]: a captured admiral waits for your decision (the deck console in the hangar). Hand them to Republic Intelligence for full intel on a Separatist core world and a good deal on two more, or ransom them through the Hutts for credits. A ransomed admiral goes back to the war holding a grudge.",
		"After a win with two or more of your ships, the one that did the most gets [b]ship of the battle[/b]: extra reputation and a mark on her record.",
	]],
	["Ships", "One screen each: repairs, crew, fittings", [
		"Open a ship at the hangar's console or in the reactor room. Everything about her is on one screen. The arrows beside her name (or [b]Q[/b] and [b]E[/b]) go to the next ship.",
		"[b]Health[/b]: one button repairs her. It costs credits at an outpost or over any world you hold. At your own docks it's free and starts by itself.",
		"[b]Crew[/b]: who's aboard. [b]Move men[/b] sends a squad to another ship or the garrison at the same world.",
		"[b]Her name[/b]: click it to rename her, paint her, see her record, or set how she fights when you leave it to her captain.",
		"Group ships at the same world into a fleet so they move and fight together. Ships earn reputation by winning. Famous ships scare off small pirates, but the ones that still come are nastier.",
	]],
	["Ship fittings", "One weapon, one defence, one special", [
		"Every ship has three fittings: a [b]weapon[/b], a [b]defence[/b] and a [b]special[/b]. Click one on her screen, pick what you want her to be good at, pay the credits, and it's on her.",
		"[b]Weapon[/b]: turbolasers hit harder, ion cannons break shields, torpedoes sink big ships, flak guns clear fighters. Carriers can take a bomber bay (Y-wings) or a bigger flight deck instead.",
		"[b]Defence[/b]: tougher hull, stronger shields, shields that come back faster, repair crews that mend her in battle, or guns that stop bombers.",
		"[b]Special[/b]: a med bay, more berths, a recovery bay for escape pods, a faster hyperdrive, better sensors, or gear for asteroid fields, nebulae and ion fire.",
		"[b]Levels[/b]: the first level needs nothing but credits. Pte. Vale's research opens levels 2 and 3 for every ship. What a ship has bought she keeps, so changing back later is free.",
		"[b]Plans[/b]: traders, the dark markets at Florrum and the Rodian Trade Post, and pirates sell plans for better fittings without the research. The dark ones also have gear nobody else does.",
	]],
	["Research", "Pte. Vale's desk", [
		"Press [b]F[/b] beside Pte. Vale in the war room.",
		"Five branches (weapons, defence, flight ops, systems, orbital), one project at a time. It costs credits and supplies up front and takes hours on the war's clock. Most projects open a better ship fitting; some help every ship (faster deck crews, more firepower, cheaper fittings).",
		"[b]Research Stations[/b] are buildings (one per world). Each working station makes research 25% faster, up to four. One station opens the level 2 projects, two open level 3.",
		"[b]Shortcuts[/b]: buy the plans from a trader or a dark market. With Salvage analysis researched, wrecks you strip after a won battle sometimes give some up.",
	]],
	["Rough space", "Asteroid fields, nebulae and ion cannons", [
		"The space around a world is always the same: its charts show on the holotable's planet pane (Space) and on the world's Orbit tab. About one world in six is open space; the rest have one to three zones. Geonosis sits in its asteroid ring.",
		"[b]Asteroid fields[/b]: frigates and capital ships crawl through at half speed and the rocks chew their hulls (about 0.6% a minute, never below 15%). Anything inside takes 30% less from guns outside. Small ships and fighters fly through freely. Big ships steer around a field on their own unless you order them in.",
		"[b]Nebulae[/b]: guns inside reach two thirds as far, shields don't recharge, and a ship inside can't be picked out from far away. Hide a hurt ship in one, or spring an ambush from it.",
		"[b]Planetary ion cannons[/b] guard the Separatists' heaviest worlds. Every four minutes one bolt hits your biggest ship in reach: her shields drop and she is dead in space for a minute. Destroy the cannon, or keep your flagship back until you have.",
		"[b]Three specials answer these[/b] (on a ship's screen): Rock deflectors (no rock damage, 85% speed), Nebula sensors (full range and half shield recharge in a nebula) and Ion shielding (ion mines and ion cannons do half as much; needs research).",
		"On the battle map each zone has a dashed outline and a name, and a small rock or cloud mark under a ship's bars shows she is inside one.",
	]],
	["Orbital defences", "Guns you build over your worlds", [
		"Open one of your worlds and switch to the [b]Orbit[/b] tab. Every world has four orbit slots, next to its building slots. What you build there costs credits and supplies, takes a while to assemble, and then costs a little upkeep every day.",
		"[b]Defence satellites[/b] hunt fighters and gunboats. [b]Laser mines[/b] sit out in front and chew up whatever closes with them. [b]Ion mines[/b] strip shields. [b]Gun platforms[/b] are the heavy guns that hold the orbit. A [b]Fire-control relay[/b] gives everything of yours over that world 15% more damage. Satellites and laser mines are open from the start; the rest come from the Orbital research branch.",
		"[b]They fight on their own[/b]: when raiders arrive at a world with satellites, mines, a platform or surface batteries in service, there is a space battle even if no ship of yours is there. If the defences win, the droids' transports go down with their escorts.",
		"[b]After a battle[/b]: what was destroyed is gone and its slot is free again. What was damaged is repaired over a few hours. You can take one down yourself for half its supplies.",
		"[b]Planetary Ion Cannon[/b]: a surface building (Surface tab, needs research). It stuns the biggest attacking ship every four minutes. It does no damage itself, so pair it with guns.",
		"[b]Theirs[/b]: Separatist worlds have the same things, by how well they're defended. With enough intel the planet panel lists them. What you destroy stays destroyed until they rebuild.",
	]],
	["Picking your fights", "Frontier posts, the odds, and getting out alive", [
		"[b]Start with the frontier.[/b] For the first days of a campaign, the Separatist worlds within two jumps of your space are frontier posts: a frigate at most, some droid fighters, no capital ship and nothing in orbit. Your first Venator can take those. Everything deeper in needs a bigger fleet.",
		"[b]Know before you go.[/b] Scout a world or buy intel to 50% and you see its ships. The Siege order card then carries Sgt Hunker's read: good odds, even fight, outgunned or badly outgunned. Believe him on the last one.",
		"[b]Droid fighters[/b] die to anything that can track them: your own squadrons, frigates, defence satellites and orbital batteries. Capital ships are slower at it, so give a Venator an escort or keep a squadron flying cover.",
		"[b]Breaking off.[/b] On Auto, and while the game is closed, the last big ship of an attack pulls out at 30% hull and the fleet jumps with her. The battle is lost, the ships are not. Your own docks repair them for free. If you command by hand, the Retreat order does the same whenever you choose.",
		"A ship whose engines are shot out can't run. Pull her back before that, or cover her with another ship.",
	]],
	["Hunker's calls", "Decisions in the middle of a space battle", [
		"Every 30 to 60 minutes of a space battle, Sgt Hunker radios in with something only you can decide: a hull breach, a gap in their fighter screen, a hyperspace wake, a droid tender with no escort, an engineer who wants to push the reactor, and more.",
		"[b]How it reaches you[/b]: on the battle map a gold banner appears under the strength bars and the transmission opens. At the holotable his call shows amber with a countdown, and so does your comlink.",
		"[b]Two or three choices[/b], each in its own box with what it costs and what it does. Some need supplies, a squadron in the air or a ship in shape to do it; those are greyed out with the reason.",
		"[b]Ten minutes.[/b] If you don't answer, Hunker takes the one marked as his pick. It is always the safe one and never the best one. That is also what happens while the game is closed.",
		"Nothing here is a trick: every choice says what it does. The bolder ones pay off more and can cost you more.",
	]],
	["Orbital support", "Who holds the sky decides who gets shelled", [
		"[b]Hold the orbit, get fire support.[/b] When your warships are alone over a world, the ground fight there gets fire support calls: one for each Venator or command ship, one for every two frigates (Mixoo-1 counts as a frigate), three at most.",
		"[b]Using it[/b]: press Fire support in the ground battle, then click the centre of a 3x3 zone. The centre takes 4 damage and the edges 2: enough to kill a battle droid in the middle and leave the ones around it one shot from scrap. It hits your own men too and it flattens crates, so it also takes cover away. One call a round.",
		"[b]It goes both ways.[/b] If their ships hold the sky, they shell you. The zone is marked in red on your turn and lands when your turn ends, so you have one turn to move your men out of it.",
		"[b]Planetary shields.[/b] If you won the space fight without destroying the shield generator, the shield is still up and the fleet can't fire through it. It takes the fleet about 45 minutes to cut through (90 over a heavy world). Destroy the generator in the space battle and you have fire support from the first landing.",
		"[b]Relief fleets.[/b] After you win the sky over a Separatist world, a nearby one may send ships to take it back. You get a warning with the world it left and its ETA. If it arrives while you are still on the ground, there is a space battle overhead: the ground fight carries on, and nobody gets fire support until it is settled.",
		"[b]If you lose that battle[/b], your fleet falls back and the landing force is lifted out under fire. Some of them come back wounded, and what you had secured is lost. Win it and the sky stays yours.",
		"Frontier posts in a campaign's first days never get a relief fleet. Loose worlds get one about a third of the time, medium worlds about two thirds, heavy worlds nearly always.",
		"In a fight you leave to the dice (Auto-resolve, or while the game is closed), each fire support call is worth three hits on the other side.",
	]],
	["Boarding", "Crippled ships, prize crews and the leader on the bridge", [
		"[b]Which ships.[/b] A Separatist frigate or capital ship that is crippled (not blown apart) in a space battle you win stays adrift over that world for 24 turns, droids still aboard. Fighters, gunboats and stations are stripped by salvage crews on the spot, as before. The gold [b]Prizes[/b] button in the top bar shows how many are adrift and when the first one drifts off.",
		"[b]Getting more of them.[/b] In a space battle, the [b]Prizes[/b] switch (top right) orders your gunners to disable instead of destroy: big ships that drop under 30% hull take 30% less damage from you, and nearly always end up crippled instead of destroyed. Your fleet fights a little longer for it.",
		"[b]Three things you can do with a ship adrift[/b], each on its own card under her hologram (click it, or press 1, 2 or 3). [b]Board her[/b]: a detachment in orbit goes across in a gunship and you fight it on her deck. The arrows bottom right change who goes. [b]Send Hunker's team[/b]: the same thing by the dice, with the odds on the card. [b]Strip her[/b]: the old salvage, safe and small, and whoever was aboard gets away. If nobody goes in time, Hunker strips her so she is not wasted.",
		"[b]The deck.[/b] A long map from her hangar to her bridge, built from her corridors and rooms: 8 of your men go in on a frigate, 10 on a capital ship, 12 on a battleship. Doors block sight and open for whoever stands next to them, so you never see far ahead. The droids stand at their posts and only wake when they see or hear you, room by room. Your first ships are easier: fewer droids, one B2 on the bridge, and none of the ones below.",
		"[b]The droideka in the doorway.[/b] Later ships may have one in the last door before the bridge. It never leaves it, and its shield is thicker there (6). Get past the shield with a detonator, a shot from the next tile, or the security station, which can cut its power instead of locking the pods. Shoot the shield down and it rolls back one door, once.",
		"[b]The commando with the vibrosword[/b] has no blaster. It waits out of sight until one of your men is close enough, then runs in and cuts him for 3 or 4, cover or not. Point at a tile to see if it could reach him there. A raised riot shield stops the blade.",
		"[b]Their leader[/b] (★) is on the bridge. On a flagship that is the named admiral. The leader spends the first rounds wiping the computers (3 on a frigate, 4 on a capital ship, 6 on a battleship; fewer once you are in sight), then runs for the escape pods. Bring the leader down before the pods and you have a prisoner. The side panel always says how many rounds you have, and F moves the camera to the leader.",
		"[b]Security station[/b]: put a trooper on its console and the escape pods lock. Overriding that at the hatch costs the leader 3 rounds, 5 if an engineer, slicer or comms trooper did it. [b]The helm[/b]: put a trooper on it and every droid aboard shuts down; the ship is yours and so is anyone still aboard. [b]Strongboxes[/b] in the store rooms are worth 150 credits each.",
		"[b]Fall back to the gunship[/b] any time: everyone still standing gets out, the ship stays theirs, and the droids you shot stay shot if you go again. Whoever is down comes home wounded; only a man who has bled out is lost.",
		"[b]What a ship you take is worth[/b]: three times the salvage of stripping her, plans for a better ship fitting, intel on the nearest Separatist world, and Senate support (+4 frigate, +7 capital ship, +10 battleship) because a prize crew tows her home and the Republic buys the hull. She does not join your fleet.",
		"[b]A captured leader[/b]: a named admiral goes to your brig (Intelligence or the Hutts, as usual). A tactical droid is worth a 200 credit bounty and some intel. An admiral who reaches a pod comes back later with a grudge.",
		"[b]Watch her.[/b] A ship adrift over a world that is not yours is lost if your warships leave, and a Separatist relief fleet that takes the orbit back takes her with it. Nobody can board while a space battle is on overhead.",
		"[b]Standing order[/b] (the button bottom right): let Hunker board on his own and he rolls it as soon as a ship is adrift, if the odds are 60% or better. That also works while the game is closed.",
	]],
	["Ship repairs", "Your docks, paid repairs, and patching up", [
		"A ship keeps its battle damage until someone repairs it. There are three ways.",
		"[b]Your own docks (free)[/b]: park the ship at a world of yours with a working Republic Dock or Ship Factory (your home world always counts). The dock repairs about a fifth of the hull every 10 minutes and it costs nothing.",
		"[b]Paid repairs (quick)[/b]: at any outpost she can dock at, or over any world you hold, one button on her screen makes the hull whole for credits. She has to stay there until it's done. The traders give a discount for good standing.",
		"[b]Field repairs (free, slow, half a hull at most)[/b]: over any other world of yours the crew patches the hull at a fifth of a dock's pace, and only up to half a hull.",
		"No repairs in hyperspace, over enemy worlds or while a battle is on. Her screen always says where she stands.",
		"[b]Squadrons[/b] with a callsign: a dedicated squadron that reaches Ace earns a callsign from the fleet. You can change it when you rename the squadron.",
	]],
	["Pirates and Hutts", "Hails, boarding and debt", [
		"Pirates can pull a big ship out of hyperspace or board a small one when it arrives. They hail you on an open frequency: pay, talk, or fight.",
		"The Hutts lend credits at 25% interest. Pay late and they send collectors.",
	]],
	["Story", "Your clones and their stories", [
		"Hover anyone in the hub for their name, click to talk. The Story menu shows how much each clone trusts you and how far their story has got.",
	]],
	["Developer menu", "Testing tools (F10)", [
		"F10 (or Developer in the Esc menu) opens buttons that fire events straight away: raids, space battles, pods, pirates, wounds, XP, time skips. They really happen in your campaign.",
		"Its Test battle uses throwaway clones, so nothing from it is kept.",
	]],
]

var _body: RichTextLabel
var _title: Label
var _btns: Array = []


func _ready() -> void:
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.color = Color(0, 0.005, 0.015, 0.7)
	UITheme.fill(shade)
	shade.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			hide())
	add_child(shade)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.frame(Color(UITheme.PANEL, 0.9), UITheme.BLUE, 16))
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -500
	panel.offset_right = 500
	panel.offset_top = -290
	panel.offset_bottom = 290
	add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	var t := UITheme.label("Help library", 26, UITheme.ORANGE)
	t.add_theme_font_override("font", UITheme.kfont())
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	head.add_child(UITheme.button("✕", hide))
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 16)
	col.add_child(body)
	var ls := ScrollContainer.new()
	ls.custom_minimum_size.x = 290
	ls.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(ls)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 4)
	ls.add_child(list)
	for i in TOPICS.size():
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.text = String(TOPICS[i][0])
		b.custom_minimum_size.y = 34
		b.pressed.connect(_show.bind(i))
		list.add_child(b)
		_btns.append(b)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	body.add_child(right)
	_title = UITheme.label("", 20, UITheme.ORANGE)
	right.add_child(_title)
	_body = RichTextLabel.new()
	_body.bbcode_enabled = true
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_theme_font_size_override("normal_font_size", 16)
	_body.add_theme_font_size_override("bold_font_size", 16)
	right.add_child(_body)
	Sfx.wire_buttons(self)
	_show(0)


func open() -> void:
	show()
	move_to_front()


func _show(i: int) -> void:
	var tp: Array = TOPICS[i]
	_title.text = String(tp[1])
	_body.text = "\n\n".join(tp[2])
	for k in _btns.size():
		UITheme.tab_style(_btns[k], k == i)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		hide()
		get_viewport().set_input_as_handled()
