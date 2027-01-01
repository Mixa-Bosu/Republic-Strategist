class_name HelpLibrary
extends Control
## The ? help library: pick a topic on the left, read how it works on the right.
## Opened from the ? button at the holotable or Help in the Esc menu.

const TOPICS := [
	["The first mission", "Bastion, outpost, first space battle", [
		"[b]Opening[/b]\nLocation: Venator Bastion. Walk around, talk to the crew\nStart: talk to Commander Minks\nWar clock: stopped until the opening is over",
		"[b]1. Outpost[/b]\nType: ground tutorial\nNext step: bottom left corner, also at the holotable",
		"[b]2. Call for help[/b]\nLt. Rook: computer core\nOpen planet > Surface: build an Infirmary (tracker campaign: a Republic Dock)\nCredits short: outpost scrap pays the rest\nOrbit: shut until the droid fleet is beaten\nPte. Chime: call the Republic. Limit: 1 call, then the tower burns",
		"[b]3. Supply shuttle[/b]\nArrival: 3 turns after the call. N: next turn\nBrings: fuel, supplies (tracker campaign: a detachment)",
		"[b]4. First space battle[/b]\nStart: talk to Sgt. Hunker\nLength: about 5 minutes. Tips on screen\nShip losses: none possible",
		"[b]5. First boarding[/b]\nTarget: disabled frigate. Time limit: none\nAuto-resolve, Send Hunker, Strip: not on this one\nBoarding failed: squad patched up, try again",
		"[b]6. Defend Anaxes[/b]\nEnemy fleet: arrives after 4 turns\nPrepare: orbital defences, defence plan",
		"[b]Next[/b]\nGalaxy map: open\nTalk to Pte. Vale (duty roster). Tracker campaign: talk to Cider",
	]],
	["The chip and the hunt", "Full scan, patrols, the lead", [
		"[b]Full scan[/b]\nStart: talk to Cider\nTime: 2 turns\nMeanwhile: Mixoo-1 can't move, med bay closed",
		"[b]The logo[/b]\nStart: talk to Commander Minks\nNeeds: patrol on Anaxes, visit or campaign (Chime), 1 building (pad or orbit slot), 2 more worlds, 12 patrol turns\nReward: a lead",
		"[b]Cold Store Nine[/b]\nStart: goal list, after the docket\nMixoo-1: parked, no battle over her world\nComing down: 2 soldiers at least, 1 full detachment at most\nBrig: built, 2 Military Police on guard\nStaying aboard: needed later. Keep some good soldiers there\nFirst: 3 alarm posts. 2 of your men, Commander Bulwark, 1 trooper. A droid that sees somebody runs for an alarm",
		"[b]Patrols[/b]\nSet in: Open planet > Patrol\nLimit: 1 detachment per world\nEffect: less sabotage, theft and protest. Reputation up, max Friendly\nDroid landing: the patrol fights first\nBest: Military Police\nEnd patrol: same tab",
	]],
	["Side stories", "Emberwake, 2 Platoon, other regiments", [
		"[b]Story log[/b]\nWhere: crew records > Stories, or Stories next to Coming up (comlink, holotable)\nReady now: waits for you\nComing up: turns to go, or friendship still missing\nLater: something else comes first\nPace: new side stories 3 turns apart. Calls about missing men: at once. Personal stories: 4 turns apart per person",
		"[b]Friendship[/b]\nUp: kind answers, new questions (+1 each), dinner, cards\nCasual chat: +1 per man, every 3 turns\nWon battle: +1 with everyone aboard, once a turn\nNeeded: 20 for a personal story, 30 for Soi's mission. Later chapters: more",
		"[b]Hunker's Emberwake[/b]\nStart: Hunker's personal story, long-range array online\n1: ask on Carida (any ship)\n2: shut down the droid relay on Chandrila (a detachment)\n3: find the ship at Kuat, disable it, board it (brig: built, 2 Military Police on guard)\nFaulty shields: down for 12 seconds every now and then (Normal speed)\nCan't be stripped\nReward: the Emberwake joins your fleet. Shields after Hunker's repairs (8 turns): +25%",
		"[b]Soi: 2 Platoon[/b]\nStart: friendship with Soi (30), during the hunt for the logo\n1: reach Mygeeto, meet the 496th\n2: win a ground mission there, answer the call\n3: two teams. Team A (2 soldiers): sabotage. Team B: defence\n4: bring home 32 discs from Umbara (Soi alive)\nDefeat: try the same part again. Downed men: wounded\nReward: the 496th's channel, regular intel",
		"[b]Team A: the fortress[/b]\nC or Ctrl: crouch. Shift: run, loud\nLamplight: seen from further off\nE: switch off a B1 from behind, rig a tank, climb. Shutdown key: doesn't work on B2s\nMeter over a droid: how much it has noticed\nSpotted 3 times, or the hall woken: a ground fight at the tower, and more waves for Team B\nTanks rigged: fewer tanks for Team B",
		"[b]Mygeeto[/b]\n496th Special Environment Battalion: 2 ships in every space battle there, once met. They cost nothing\nThe Separatists come back sooner, with more ships, as long as they hold a world next door",
		"[b]Other regiments[/b]\nStart: a call for help, during the hunt for the logo\n100th Clone Company, Umbara: rescue Pte. Ante\n38th Armoured Division, Umbara: main story, Cold Store Nine\nOrder: Relieve\nReward: their commander's channel\n100th Clone Company: their armour, no channel\nAlso, 38th Armoured Division: a tank in city assaults\nShortcut: capture the whole world (not the 38th)",
	]],
	["Around the ship", "Rooms, controls, comlink", [
		"[b]Controls[/b]\nWASD: walk. Mouse: look\nE: use, talk\nF: job menu of the clone in front of you\nTab: comlink, the ship as a hologram\nRight-click: free the mouse\nEsc: menu\nStory scenes: hold Space to skip",
		"[b]Story scenes[/b]\nV: first person or corner camera. The game keeps your choice\nWASD: walk, in both\nRight-click: use the mouse",
		"[b]Gold tags[/b]\nMain story: talk to him, the campaign continues\nSide story: optional mission\nPersonal story: optional, new chapter with him\nLift button in gold: he is on that deck",
		"[b]Rooms[/b]\nWar room: holotable, research (Vale), holonet office (Chime), regiment channels\nLockers: Armoury\nHangar: gunship, craft terminal, ships, dock, squad management, supplies\nReactor room: ships. Firing range: door at the back\nBrig: door in the hangar, on the right out of the lift\nBunks: beds\nCorridor, by the bunk room: crew records\nCockpit: Hunker, space battles\nMedbay: Cider, wounded",
		"[b]Closed rooms[/b]\nNew campaign: firing range and brig not built, mess hall wrecked after the Bastion\nStart: E at the room, or its goal\nOne room at a time. Troopers: 1 to %d, no missions until it's done\nWork: 1 per trooper and turn\nMess hall: %d credits, %d supplies, work %d\nFiring range: %d credits, %d supplies, work %d, %d droid wrecks\nDroid wreck: 1 per ground mission won\nBrig: %d credits, %d supplies, work %d\nChange troopers: E at the room, any time\nCampaign from before: all open" % [Works.MOST, Works.JOBS.mess.credits, Works.JOBS.mess.supplies, Works.JOBS.mess.work, Works.JOBS.range.credits, Works.JOBS.range.supplies, Works.JOBS.range.work, Works.JOBS.range.wrecks, Works.JOBS.brig.credits, Works.JOBS.brig.supplies, Works.JOBS.brig.work],
		"[b]Comlink (Tab)[/b]\nFaces: the crew, where they stand right now\nClick a face: go to them\nClick a room: go there\nGold face: story waiting. Star: new personal story\nSmall faces: your other troopers\nWhite arrow: you\nWaiting for you: Enter for the first, Up and Down for the others\nComing up: the next stories (see Side stories)\nCalls: answered right here\nCrew records: opens from anywhere",
		"[b]Card table (mess)[/b]\nNeeds: mess hall repaired\nOptional: missions never wait for it\nThe game: All Clear, 6 hands, about 5 minutes\nYour seat: bench on the left of the long table\nE: sit down, 3 of the crew come over\nRules: button at the table\nFinished game: friendship +1 with all 3, once a turn\nUnder 3 players aboard, or in mourning: closed",
		"[b]Firing range (reactor room)[/b]\nNeeds: range built\nOptional: missions never wait for it\nDoor: at the back of the reactor room\nRack: DC-15S, E-5, DC-17. The DC-15A and the Z-6: once you've unlocked them\nE at a counter: step up, step back\nMouse: aim, left button fires, right button looks closer\nSpace: round of 20 droids. R: reload. Q or wheel: next blaster\nBoard: best round of everyone, yours too",
		"[b]Your fighter[/b]\nOptional: missions never wait for it\nStart: 1 world taken after Anaxes, then Sgt. Hunker in the hangar\nLaunch: checklist or ship list at the holotable, or E beside it on the catwalk\nWing pilot: any fit clone pilot aboard. Solo: no calls, 1 more fighter on you\nWing pilot calls for help: F, then shoot the droid behind. Nobody comes: your wing pilot flies home early\nOrders: from Cmdr. Minks, every few turns. Each stands for 8 turns\nRing course: any time, against your best time\nUpgrades and paint: terminal on the catwalk\nShot down: 2 turns of repairs",
		"[b]Flying[/b]\nMouse: steer\nW and S: faster, slower. A and D: slide\nShift: boost\nQ and E: barrel roll, shots miss you\nLeft click: guns. They overheat\nRight click: hold to lock a torpedo, let go to fire\nF: nearest target\nC: cockpit view\nShields: back after a few seconds without a hit. Hull: only repaired aboard\nLand: E, under the hangar of the Mixoo-1",
	]],
	["The holotable", "Camera and ships", [
		"[b]Camera[/b]\nWASD or middle-drag: move\nRight-drag or Q/E: turn\nWheel: zoom\nGalaxy: zoom out. Focus: home world",
		"[b]Move a ship[/b]\nClick the ship, then a world\nCancel: right-click or empty space\nPick another ship there instead: zoom in, or the ship list\nSpeed: a few turns per hyperlane. Hostile space: slower\nRisk: customs search for ships with several fittings",
		"[b]Side panel[/b]\nArrow on the left edge: hide or show",
	]],
	["Reading the map", "Colours, rings, symbols", [
		"[b]Colours[/b]\n[color=#f08a24]Orange[/color]: your command\n[color=#d64545]Red[/color]: Republic\n[color=#3d82dc]Blue[/color]: Separatists\n[color=#a36cd6]Purple[/color]: Hutts\nGrey: neutral\nDiamond: space station",
		"[b]Rings[/b]\nLarge gold: selected world\nSmall, thin: selected ship or troops\nPulsing blue: droids gathering\nPulsing red: their target",
		"[b]Lines[/b]\nGold dashes: your routes\nRed dashes: Separatist fleets\nBright lanes: major hyperspace routes, faster",
		"[b]Ships[/b]\nFlashing gold and blue: waiting for orders\n◷ waiting: told to wait",
		"[b]Droid figure with ?[/b]\nForces: unknown. Scout or buy intel",
	]],
	["Core worlds", "How to win the war", [
		"[b]Victory[/b]\nCapture all 3 Separatist core worlds",
		"[b]Geonosis[/b]\nCapture effect: droid squads +50% cost",
		"[b]Raxus[/b]\nCapture effect: a third fewer offensives",
		"[b]Muunilinst[/b]\nCapture effect: Separatist income -25%",
		"[b]Republic core worlds[/b]\nKamino: clone production\nCoruscant: Senate",
		"[b]Counter[/b]\nHexagon over the map: core worlds left. Click: show on map",
	]],
	["Transmissions and intel", "Radio and comms log", [
		"[b]Radio[/b]\nMinks: arrivals. Rook: droid moves. Hunker: space battles. Tessek: scouting\nShown when zoomed in on the holotable, otherwise saved for later\nClick: show the location",
		"[b]Comms log[/b]\nBook button at the holotable: every report with its time",
	]],
	["Help everywhere", "Right-click", [
		"[b]Right-click[/b]\nAny button, label or picture: help text",
		"[b]Hover[/b]\nMost panels: short description",
	]],
	["Regiment channels", "Commanders, relations, jobs", [
		"[b]Open it[/b]\nWar room: terminal behind Chime\nAlso: talk to Pte. Chime",
		"[b]Channels[/b]\n{channels}\nNo signal yet: help them once (see Side stories)",
		"[b]Relations[/b]\nKnown: +25% mission pay\nTrusted: their armour, transfers\nAllied: support in your fights\nBrothers: joint operation",
		"[b]Goes up[/b]\nMission won: +10\nExpedition that succeeds: +2\nTransfer accepted: +1",
		"[b]Goes down[/b]\nMission declined: -2\nAny offer unanswered: -2\nMission lost: -3\nMission cancelled or missed: -6\nAt -15: silent, no work",
		"[b]Silent[/b]\nWay back: 1 favour. Chime overhears where\n38th Armoured Division silent: no tank in city assaults",
		"[b]Mission to command[/b]\nSend: 1 ship with a detachment\nOrder: Assist\nSpace battle: none\nAllies: 2 men",
		"[b]Transfers[/b]\nTheir corporal joins you for good\nLimit: 1 at Trusted, 2 at Allied, 3 at Brothers\nPerks: 2 to pick\nTracker campaign: none",
		"[b]Support[/b]\n38th Armoured Division: 1 TX-130, attacks only\nOthers: 2 men\nFor: next ground battle\nReady again: 15 turns",
		"[b]Joint operation[/b]\nLimit: 1 per regiment\n38th Armoured Division: city assault\n496th Special Environment Battalion: siege gun\n91st Headhunters Company: base raid\n50th Saberjowl Regiment: prison break\nAllies: 3 men on every job\nReward: 400 credits, 60 supplies, support every 8 turns",
	]],
	["Expeditions", "Jobs, odds, skills", [
		"[b]Open it[/b]\nWar room: terminal behind Chime, Expeditions",
		"[b]Jobs[/b]\nFrom: every commander whose channel is open\nMen: 1 to 4. Away: 3 to 8 turns\nTeams: 1 per regiment at a time\nLeft alone: costs nothing",
		"[b]Success[/b]\nBest classes: up to +16%\nSkills the job trains: up to +20%\nSergeant or above: +5%\nWounded men: up to -20%",
		"[b]Failed[/b]\nPay and finds: none\nSkills: half\nRisk for every man: double",
		"[b]Who can go[/b]\nAnyone aboard, wounded too\nNot: story characters, squadron pilots, men in the infirmary\nNeeds a class: 1 of them in the team",
		"[b]Hurt out there[/b]\nFirst wound ever: comes home wounded\nPlaster on his record: killed\nMedic in the team: nobody is killed",
		"[b]Ambushed[/b]\nHow often: 1 failed job in 3, never with the first teams\nTime to get there: 3 turns\nGunship in the hangar: 2 of your men, 1 of theirs\nSearch: 3 places, blaster fire near the right one\nThen: everyone back to the gunship, or every droid destroyed\nAll out: half the pay, 1 extra point in every skill of the job",
		"[b]Captured[/b]\nWho: ambushed men nobody came for, or left behind\nHeld: on that world, rank and skills kept\nFree them: prison break there, or take the world",
		"[b]Skills[/b]\n{skills}\nShown: 2 bars. Top: 5 bars\nHalf a bar counts half",
		"[b]Where skills come from[/b]\nNew trooper: 3 bars, spread his own way\nNew officer: 6 bars\nThe rest: expeditions",
		"[b]Brought back[/b]\nCredits or supplies\nSometimes: intel, an attachment, droid scrap",
	]],
	["Time and resources", "Turns, speed, saving", [
		"[b]Turns[/b]\n1 turn: 10 minutes of war\nPaused: in stories, ground battles, conversations, full-screen menus, and when the game is closed",
		"[b]Speed[/b]\nSpace: pause\n+ and -: speed, 4 levels\nN: next turn, then pause\nAmber ring on the button: the story is waiting for time to pass\nAutomatic pause: ship waiting for orders, space battle, incoming call",
		"[b]Income[/b]\nEvery 3 turns: credits and supplies\nHover the timer: next 24 hours",
		"[b]Saving[/b]\nEsc menu: save, load\nAutosave: every 6 turns and at story events (last 3 kept)\nF5: quicksave. F9: quickload",
	]],
	["Credits and supplies", "The two currencies", [
		"[b]Credits[/b]\nFor: buildings, ships, fittings",
		"[b]Supplies[/b]\nFor: building upkeep, every day\nNot enough: buildings lose condition, then break down",
		"[b]Supply desk[/b]\nLocation: hangar, deck console or Bell\nShows: upkeep, building parts, Hutt loans, reputation",
	]],
	["Worlds", "Buildings and reputation", [
		"[b]Open planet[/b]\nTabs: Surface, Orbit, Patrol, Ships\nClick: a pad, an orbit slot or a ship",
		"[b]Reputation[/b]\nCalm: 10+. Friendly: 40+. Loyal: 70+\nHigh: more income, gifts\nLow: protests, sabotage, droid mercenaries\nImprove it: Chime's holonet office",
	]],
	["Chime's holonet office", "Reputation and campaigns", [
		"[b]Open it[/b]\nWar room: F at Chime\nAlso: planet panel, supply desk, Senate number over the map",
		"[b]Visits[/b]\nMarket walk: free, random result, needs a ship in orbit\nOfficials: supplies\nRelief convoy: no trouble for 1 day\nNext visit, same world: 3 hours later\nEach visit: own cooldown",
		"[b]Campaigns[/b]\nLength: 1 day, 1 world\nAt once: 2 (3 when Chime is Lance Corporal)\nHearts and minds: reputation +12\nVolunteer drive: +48 supplies per day\nStay vigilant: no sabotage, protests or rebels",
		"[b]Local voice[/b]\nLimit: 1 per world\nEffect: mood settles at Friendly, not Calm",
		"[b]Neutral worlds[/b]\nBroadcast first. Opinion 30+: half the claim time, better start",
	]],
	["Senate support", "Requisitions and broadcasts", [
		"[b]Unlocks[/b]\nAfter your first Venator is lost or down to 30% hull",
		"[b]Goes up[/b]\nWorlds captured or claimed, buildings, freed prisoners, enemy commanders, directives, happy worlds",
		"[b]Goes down[/b]\nWorlds lost, ships lost, slow decay above 60",
		"[b]Standing[/b]\nUnknown: no bonus\nNoticed: no bonus\nTrusted: requisitions -10%\nFavoured: -15%, command ship unlocked\nHero of the Republic: -25%",
		"[b]Requisitions[/b]\nCoruscant: ships\nKamino: troops, transports, bacta\nTravel by Mixoo-1: fast, she leaves the front\nTravel by freighter: slow\nFirst replacement Venator: low price",
		"[b]Broadcasts[/b]\nUnlock: Chime's first trip\nHeroes of the Republic: Senate support, reputation\nLiberation reels: reputation on captured worlds\nCall to the Outer Rim: all neutral worlds sympathetic for 1 day",
	]],
	["Your army", "Detachments, docks, Armoury", [
		"[b]New clones[/b]\nTracker campaign: export from the tracker, then Esc menu > Sync tracker. Arrival: docks, 3 turns each\nWithout tracker: order from Kamino",
		"[b]Detachments[/b]\nTerminal: Squad management, hangar back wall\nClick a clone on the right: add\nClick a clone on the projector: commander, or reserves\nClick the name: rename\nLimit: 4 soldiers. Research (Ground): 6, then 8. Tracker campaign: 8\nFull: click one of yours, then his replacement\nBigger detachment: commander first, then by rank, others wait aboard\nCorporals: max 2 per detachment\nClones from other ships: same world, free berth",
		"[b]Armoury[/b]\nLocation: lockers\nShows: kit, perks, service record, notes",
	]],
	["Ranks and leaders", "Seats, officers, commanders", [
		"[b]Rank limits[/b]\nWarrant officers: 3\nSergeants: 5\nCorporals: 14\nLance corporals, privates: no limit\nTracker campaign: no limits",
		"[b]Unassigned privates[/b]\nWho: new clones from Kamino\nName: a number\nArmour: plain only\nTraining: not yet\nPromotion: 2 battles. With one without a kill: 3\nNot counted as one without a kill: fighters, boardings by dice\nNew rank: private, 77th Expeditionary Fleet\nYou give him: a name (typed or random), armour\nPerks: none",
		"[b]XP for the next rank[/b]\nLance corporal: 8, and 3 battles won\nCorporal: 13\nSergeant: 19\nWarrant officer: 25\n2nd lieutenant (tracker campaign): 27\nLieutenant: 28\nCaptain: 34\nA rank given up for a perk: half",
		"[b]No free seat[/b]\nWaiting line: most XP first\nA seat opens: promotion or death\nList: Squad management > Ranks",
		"[b]Officers[/b]\nPosts: 1 per 32 soldiers\nPick: 1 of 3 candidates. Cost: 200 credits\nRanks: 2nd lieutenant, lieutenant, captain",
		"[b]Officer styles (whole ship)[/b]\nBold: +5 aim when attacking\nCareful: +1 turn before bleeding out\nThrifty: Kamino clones -6 supplies\nTeacher: +1 XP per battle\nCaptain: double bonus\nSame style twice: counts once",
		"[b]Commander in battle[/b]\nMark: star\nCorporal or higher: +5 aim within 4 tiles\nSergeant: +1 action for one clone, once per battle\nWarrant officer: revives everyone, once per battle\nOfficer: order of his style, once per battle (lieutenant or higher: twice)\nCost of an order: none. Needs: 1 action left",
		"[b]Commander down[/b]\nNext in rank takes over\nEveryone home alive: next rank earned, first in the waiting line\nA private: when he has his 3 battles won",
	]],
	["Clones from Kamino", "Array, orders, pickup", [
		"[b]Long-range array[/b]\nStart: Pte. Vale's duty roster, after the defence of Anaxes\nCost: 150 credits, 30 supplies (short of it: salvage pays the rest)\nTime: 12 turns",
		"[b]First 2 clones[/b]\nCost: none\nPick up: any ship, Kamino",
		"[b]Orders[/b]\nWhere: Chime's holonet office > Kamino\nPrice: 120 credits, 30 supplies per clone\nLimit: 3 clones in 6 turns\nTime: 6 turns\nClass: infantry. Training: once in the 77th\nRank: private, unassigned (see Ranks and leaders)\nArmour: plain while unassigned",
		"[b]Pickup[/b]\nSend any ship to Kamino\nLimit: free berths",
		"[b]Next chapter needs[/b]\nClones from Kamino: 2\nPilots: 1, no unassigned private. Handbook: ask Sgt. Hunker about flying\nTraining: lockers (see Classes and handbooks)",
	]],
	["Armour and kits", "What your clones wear", [
		"[b]Armour unlocked[/b]\nStart: plain, 77th Expeditionary Fleet\n4 regiments with a channel: relations Trusted (see Regiment channels)\n100th Clone Company: win their mission (see Side stories)\nClass armour: comes with the class\nUnassigned privates: plain only",
		"[b]Kits[/b]\nBy class: ARC, ARF, BARC, Pilot, Engineer, Heavy, Spec Ops, Trooper\nParatrooper: comes with Commando, picked by hand",
		"[b]Rank colours (plain armour)[/b]\n[color=#43b05c]Green[/color]: sergeant\n[color=#3d82dc]Blue[/color]: lieutenant\n[color=#d64545]Red[/color]: captain, major\n[color=#e9b824]Yellow[/color]: commander",
		"[b]Attachments[/b]\nVisor, antenna, pauldron, backpack...: 10 to 60 credits\nBought per trooper, once. On and off: free\nPauldron, ammo pouch: sergeant and up\nPromotion, new class, other armour: no parts included\nNew men: keep what they arrive in\nKilled: his attachments are lost\nComms: only with the sun visor\nAmmo pouch: only with the pauldron\nTracker campaign: free",
		"[b]Class and rank kit[/b]\nButton on the Kit tab: tries on the usual parts\nSergeant and up: pauldron\nPlain armour: holsters from warrant officer, kama from captain, sun visor with comms from major\nBuy all of it, or take it off and pick",
		"[b]Change a clone[/b]\nLockers: pick a clone, click a part\nKit tab: all other parts\nPart with a price: he tries it on, then Buy or Take off\nStory clones: always 77th Expeditionary Fleet",
		"[b]Change a company[/b]\nRegiment button in the list\nAuto: from the tracker unit name, else plain",
		"[b]Who can die[/b]\nNever: Minks, Uro, Rook, Hunker, Vale, Chime, Cider\nOther regiments' soldiers: no, only knocked out\nEveryone else: yes, from the first boarding on. See Wounds and the fallen\nTheir handbooks: in their lockers\nTheir stories: go on without them",
	]],
	["High Command", "Directives", [
		"[b]Contacts[/b]\n[color=#d64545]General Cross[/color]: army\n[color=#4f9ae8]Commodore Tallis[/color]: navy\nButton: High Command, amber when a directive is ready",
		"[b]Directives[/b]\nLimit: 1 per contact\nTime: 2 to 5 days\nReward: credits, supplies\n3 successes in a row: +50%\nFailed: longer wait\nDeclined: no penalty, new offer after a few hours\nFree prisoners: any mission or captured world counts",
	]],
	["Classes and handbooks", "Unlock and train", [
		"[b]Unlock a class[/b]\nStart: infantry\n1: ask the crew about their job, get a handbook\n2: hand it in to Pte. Vale (Classes tab)\n3: reading time 12 to 48 turns, less with research stations. Cost: none",
		"[b]Special cases[/b]\nARF, BARC: handbook from the 91st Headhunters Company\nMilitary Police: from your own memory (Cider's scans). No handbook\nSniper: Marker's handbook or Soi's. Both read: 3 turns\nHeavy: research, Z-6 rotary cannon. No handbook\nCommando: Tryouts, run by a commando squad leader. No handbook",
		"[b]Train a clone[/b]\nWhere: lockers > Classes > Train a clone, or his Class tab\nTime: 4 turns. ARF, BARC: 6. ARC, Commando: 12\nWho: anyone in a regiment. ARC, Commando: Sergeant\nUnassigned privates: after joining the 77th\nTeacher dead or wounded: +50% time\nDuring training: can still fight\nLearned classes: kept for good\nTracker roles: fixed class",
		"[b]Class limits[/b]\nInfantry: no limit\nMilitary Police, Pilot: 8\nMedic, Sniper, Signaller, Ordnance, ARF: 6\nHeavy, ARC, BARC, Commando: 4\nCounted: crew in your detachments, clones in training, clones away\nClass full: switch one to another class first\nArrives with a class: keeps it, over the limit too\nTracker campaign: no limits",
	]],
	["Classes and perks", "One of two per promotion", [
		"[b]Perks[/b]\nEach promotion: pick 1 of 2\nLance corporal, corporal: passive bonus\nSergeant: new battle button\nWarrant officer: class mastery, 2 per class\n2nd lieutenant, lieutenant, captain: officer perks, same for every class\nWhere: after the battle, or his Class tab in the lockers",
		"[b]Swap a perk[/b]\nCost: 50 credits per step, 1 rank\nHis seat: kept",
		"[b]All perks[/b]\nLockers > Classes. Left, right: next class",
	]],
	["Ground battles", "Turns, cover, missions", [
		"[b]Landing[/b]\nCall at the holotable: To the hangar, or Auto-resolve\nGunship: pick a detachment or plan the jobs, launch\nWar: on hold until then\nAttack shuttle on the pad: swap at the craft terminal first\nYour own world, garrison under attack: no gunship needed",
		"[b]Missions, attack[/b]\nCannon demolition: destroy both cannons\nPrisoner rescue: free prisoner, extract detachment. See Prisoners\nLanding zone defence: hold the zone for 7 rounds\nEliminate general: droids shut down\nArea clearance: neutralise all hostiles\nTrench assault (Mimban): take the droid trench. See Trenches",
		"[b]Missions, defence[/b]\nRelay defence, Scientist escort, Area clearance\nRelay: 1 droid in 3 goes for it, shoots it from 4 tiles or closer\nHold the line (Mimban): hold the trench for 8 rounds. See Trenches",
		"[b]Trenches[/b]\nCover: 30 from outside, 0 from inside the same stretch\nClimb out: +1 movement. Drop in: free\nShell hole: 20 cover from outside it\nMud: 2 movement per tile\nDetonators, mines, your rockets: stay on their side of the wall\nYour rockets: along a trench or from its edge, never down into it from afar\nShells, orbital strikes, droid rockets: hit both sides\nDroid trench taken: 2 soldiers and 0 hostiles inside, end of round\nYour trench lost: more hostiles than soldiers inside, 2 rounds in a row",
		"[b]Mission box[/b]\nTop left: objectives, rounds left, remaining hostiles\nGrey: optional\nRemaining hostiles: Unknown without intel\nGet the number: 25% intel on the world, or a terminal in the field",
		"[b]Actions[/b]\nPer turn: 2\nMove: 1 action\nDash: 2 actions\nBlue tile: 1 action left after\nYellow tile: ends the turn\nShoot: ends the turn (not the sidearm)",
		"[b]Keys[/b]\n1: shoot. 2: overwatch. 3: interact\n4: class ability (some classes: 4 and 5). Next: perks, order\nTab: next target. Right-click or Esc: cancel\nL: battle log, also in the Esc menu\nCorner of a button: uses left, or turns until ready",
		"[b]Hit chance[/b]\nBase aim: clones 70, B1 45, B2 50\nDistance, rifle: +30 next to the target, +12 at 5 tiles, 0 at 9\nHalf cover: -20. Full cover: -40. Point blank: half of that\nHigh ground: +15\nTarget unaware: +15",
		"[b]Critical hits[/b]\nDamage: +2\nFlanked (no cover on your side): +40 crit",
		"[b]Sight[/b]\nClones: 10 tiles. Scouts, snipers: 13. High ground: +2\nRed hologram: last seen here\nMovement ring: droid heard nearby\nMore sight: flare, sensor dart, terminal cameras\nContact on the move: clone stops, remaining steps stay free",
		"[b]Unaware droids[/b]\nRed dashed line: would see you on that tile\nThey wake up: sight, shots nearby, hits, explosions",
		"[b]Alerted droids[/b]\nAlways: their attack, landing zone defence, trench assault, enemy orbit, world lost before\nSometimes: word got out\nShown on: landing screen",
		"[b]First contact[/b]\nDroids that have just met your soldiers: move, no shots\nThe rest of their group: the same, that turn only\nFrom their next turn: shots\nOther groups on the map: about half stay at their posts, hidden\nThey join in: your soldiers in sight, or most other droids destroyed",
		"[b]Droids in a fight[/b]\nHunkered down: -20 to be hit in cover, no crits, until their next turn\nTaking cover, flanking, falling back: a move and no shot\nSmoke: officers, commandos, tactical droids. -25 to be hit inside, 1 turn, once each\nBad shot: more often one of these",
		"[b]Night[/b]\nFrom: battle 4\nSight: about a third less\nLamps and flares: visible as by day, +10 to be hit\nTarget not visible to the shooter: -15\nLamps off: interact, shoot (9 tiles), terminal, explosions\nFlares: 1 per clone, 5x5 tiles, 2 turns",
		"[b]Fog[/b]\nWhere: Mimban, every day\nSight: 8 tiles instead of 10\nTarget not visible to the shooter: -10\nThick fog: 6 tiles, -15",
		"[b]Storms[/b]\nSight, hearing: reduced. High ground: no sight bonus\nSand, snow, ash: -15 aim past 5 tiles\nThunder: every 3rd round everything is visible",
		"[b]Distress call[/b]\n1 droid with a radio, shown on the landing screen\nCall time: 2 turns\nStop it: any hit, stun, Blackout, terminal\nIf it gets through: more droids, red arrows",
		"[b]Prisoners[/b]\nObjective: free prisoner, extract detachment. Prisoner not out: mission lost\nHow: breach the cell, free him, bring him to the LAAT\nOptional: neutralise all hostiles, +60 credits\nArea clear, prisoner still locked up: enemy reinforcements in 4 to 6 rounds, shown at the top\nFall back button: mission lost, prisoner stays in his cell. Next mission there: get him out",
		"[b]Overwatch[/b]\nTarget: first droid that moves in the cone\nSniper, ARF: also a droid that shoots in the cone, hit before it fires\nBehind full cover: steps out to fire\nAim: -15, no crits\nDroid hit: its overwatch is lost. Your men keep theirs\nNormal cone: 40 degrees, 3/4 range\nSniper: 24 degrees, full range\nARF, BARC, turrets: 80 degrees, full range\nRed cones: enemy overwatch",
		"[b]Sharpshooter droids[/b]\nHealth: 4. Damage: 3 to 4. Range, sight: 13 tiles\nIts red light: visible from 13 tiles\nGoes on overwatch: 30 degree red cone, 13 tiles\nWeak up close: 4 tiles or less\nStop its overwatch: hit it, stun it, or walk around the cone",
		"[b]Rocket B2[/b]\nHealth: 6. Rockets: 2, range 11 tiles\nRed zone, 3x3: the rocket lands at the end of your turn\nDamage: 4 in the middle, 2 round it. Breaks cover\nStop the rocket: destroy it, stun it, or knock it off its tile\nCan't aim at 2 tiles or closer",
		"[b]Interact[/b]\nDoors, locked doors (Signaller), charges, terminals, lockers, prisoners, downed clones",
		"[b]Terminals, pick one[/b]\nIntel: +25% on the nearest Separatist world\nDoors: open all or lock all\nCameras: all droids visible until the end of your next turn\nRadio: distress calls blocked\nLights: off\nTurret: off, or yours (Signaller)",
		"[b]Droid buildings[/b]\nVault: loot or a captured clone\nFreed clone: joins the squad, or the reserves if it's full. Tracker campaign: goes home, +120 credits\nTurret: can't move, not counted as a hostile to destroy",
		"[b]Class abilities[/b]\nInfantry: thermal detonator, 3x3\nOrdnance: 2 detonators, or 2 RPS-6 rockets with the launcher on his back\nHeavy: Suppressing Fire\nMedic: medkit, 3 uses\nARF: mark (+15 aim and crit), sprint\nSniper: sidearm, sprint\nSignaller: +1 action for a clone\nMilitary Police: stun shot, shield\nBARC: sprint\nPilot: LAAT strafing run",
		"[b]Going down[/b]\nFirst time: bleeding, 5 turns to stabilise\nEvery time after that, in any battle: killed\nWith a medic on the team: bleeding, 5 turns, every time\nStabilise: interact, next to him. Result: wounded\nDrag: up to 2 tiles, into cover\nTime over: killed, medic or not\nBattle over: everyone still bleeding survives",
		"[b]XP[/b]\nBattle: 1. Victory: 1. Kill: 1\nXP for each rank: see Ranks and leaders",
	]],
	["Base raids", "Three jobs, one to three detachments", [
		"[b]Location[/b]: droid worlds marked \"Walled base\" on the planet panel (25% intel)\n[b]Detachments[/b]: 1 to 3, aboard any ships over that world\n[b]Mission Commander[/b]: any leader for 1 detachment, Sergeant for 2, Warrant Officer or higher for 3\n[b]Unlocks[/b]: after 3 ground battles",
		"[b]1. Gate breach[/b]\nObjective: slice gate lock\nLock: 4 points, +1 per action, +2 for a Signaller\nAlarm: 3 rounds in enemy sight\nLockdown: 5 rounds after the alarm\nOrbital strikes: none",
		"[b]2. Base assault[/b]\nObjective: capture all buildings\nCapture: 1 soldier inside, 0 droids inside, end of round\nSuccess: wins the world",
		"[b]3. Dock capture[/b]\nObjective: eliminate commander\nLift-off: 2 rounds on the pad\nBlock lift-off: 1 soldier on the pad\nReward: 150 credits, 400 for a Separatist general",
		"[b]Effects on the next job[/b]\nGate breached unseen: base unaware\nAlarm raised: base alerted\nGate breach failed: base alerted, reinforcements in round 1\nBase captured within 8 rounds: commander arrives round 4\nBase captured later: round 3, more guards\nBase assault failed: round 2, most guards, reinforcements",
		"[b]Unassigned jobs[/b]\nDone by: a detachment from an earlier job, flown in by LAAT\nWho goes: the detachment with the longest rest\nBleeding out in the last job: sent to the medbay, misses the next one\nEveryone else: wounds stay, utilities refilled\nMedkits left over: used on the flight, worst wounds first, 3 health each",
		"[b]Escaped commander[/b]\nReturns: 30 to 60 turns later, on another droid base\nHealth: +2 per escape",
	]],
	["Prison breaks", "Three jobs, one to three detachments", [
		"[b]Location[/b]: droid worlds marked \"Prison\" on the planet panel (25% intel). Any world that holds captured men of yours is one\n[b]Detachments[/b] and [b]unassigned jobs[/b]: same as a base raid",
		"[b]1. Power cut[/b]\nObjective: shut down 3 generators, all off at once\nShut down: silent, 1 action. Droids can restart it unless a soldier stands beside it\nShut down by a Signaller: locked out, no restart\nWreck: permanent, raises the alarm\nAlarm: 4 rounds in enemy sight\nBackup power: 5 rounds after the alarm",
		"[b]2. Cell block[/b]\nObjective: free 3 prisoners, extract everyone still standing\nOptional: neutralise all hostiles, +60 credits\nCell doors: a Signaller slices them, anyone can blow them (raises the alarm)\nSuccess: wins the world",
		"[b]3. Extraction[/b]\nObjective: hold landing zone, 6 rounds\nFreed prisoners: armed, fight beside you\nLost landing zone: all prisoners recaptured",
		"[b]Effects on the next job[/b]\nPower out: cells unlocked, droid sight -40%, no turrets\nPower out with an alarm: same, guards alerted\nPower still on: cells locked, guards alerted, reinforcements in round 1\nAll prisoners out quietly or within 9 rounds: no pursuit\nPrisoners out late, or one lost: pursuit\nCell block lost: 1 prisoner reaches the landing zone, bigger pursuit",
		"[b]Prisoners[/b]\nYour own captured men first, then clones from other regiments\nAfter: they join your smallest detachment on the mission if it has room, else the reserves\nTracker campaign: strangers fly home, 120 credits each\nMission ended before the extraction: half get out",
	]],
	["Siege guns", "Three jobs, one to three detachments", [
		"[b]Location[/b]: droid worlds marked \"Siege gun\" on the planet panel (25% intel)\n[b]Detachments[/b] and [b]unassigned jobs[/b]: same as a base raid",
		"[b]Energy shield[/b]\nStops, from both sides: blasters, rockets, blasts, orbital strikes\nLets through: soldiers, droids, thrown detonators, anti-armour rounds\nEdge: bright line on the ground",
		"[b]1. Shield assault[/b]\nObjective: destroy shield projector\nHealth: 12 with detachments of 4, 18 with 6, 24 with 8\nBest class: Ordnance\nOrbital strikes: none",
		"[b]2. Gun demolition[/b]\nObjective: plant 3 charges\nCharges: 1 action each. Droids can remove one unless a soldier stands beside it\nPlanted by Ordnance: can't be removed\nDetonation: start of your next turn once all 3 are set\nBlast: 3 tiles, 6 damage, hits everyone\nSuccess: wins the world",
		"[b]3. Counterattack[/b]\nObjective: hold gun site, 7 rounds\nWon: no droid counterattacks on that world for 40 turns\nLost, or mission ended before it: a droid army lands there\nGun still standing: covers the retreat, the droids learn nothing from the attack",
		"[b]Effects on the next job[/b]\nShield down within 8 rounds: gun exposed, guards unaware\nShield down later: guards alerted\nShield still up: gun shielded, no fire support, guards alerted, reinforcements in round 1\nGun destroyed within 9 rounds: normal counterattack\nGun destroyed later: extra droids in round 1\nGun still standing: more extra droids in round 1",
	]],
	["City assault", "Three jobs, one to three detachments", [
		"[b]Location[/b]: droid worlds marked \"Occupied city\" on the planet panel (25% intel)\n[b]Detachments[/b] and [b]unassigned jobs[/b]: same as a base raid",
		"[b]1. Bridge capture[/b]\nObjective: disarm 3 charges on the bridge\nCharges: 2 actions each. Ordnance: 1\nAlarm: 4 rounds in sight\nAfter the alarm: bridge explodes in 4 rounds, 8 damage to anyone on it",
		"[b]2. Street fight[/b]\nObjective: destroy 2 droid tanks\nHealth: 10 with detachments of 4, 15 with 6, 20 with 8. Armour: blasters -1\nShells: marked on the ground, land at the end of your turn\nDead zone: 1 tile around the tank\nStun: cancels its shell\nCharge on the hull: 8 damage, Ordnance 12. 1 per soldier, 2 with the supply truck",
		"[b]3. Command post[/b]\nObjective: capture command post, 3 rounds in the marked zone\nRound counts: more clones than droids inside\nSuccess: wins the world",
		"[b]Bridge saved: tank support[/b]\nFrom: 38th Armoured Division\nTX-130: 16 health, 13 tiles range, 4 to 5 damage. Can't move, fires once per turn\nLocation: streets, command post\nDestroyed in the streets: not at the command post",
		"[b]Bridge saved, 38th Armoured Division not met yet: supply truck[/b]\nItems: +1 of each, streets and command post\nCharges for tanks: 2 per soldier\nMeeting them: see Side stories",
		"[b]Effects on the next job[/b]\nBridge secured without alarm: support, streets unaware\nBridge secured, alarm raised: support, streets alerted\nBridge destroyed: no support, streets alerted, reinforcements in round 1\nTanks destroyed fast: command post unaware\nTanks destroyed late: command post alerted, reinforcements in round 1\nStreets lost: 1 droid tank at the command post, reinforcements in round 1",
	]],
	["Wounds and the fallen", "Infirmary, med bay, KIA", [
		"[b]Going down[/b]\nFirst time: 5 turns to stabilise, then wounded. Nobody comes: killed\nDown again, same battle or any later one: killed\nMedic on the team: 5 turns to stabilise, every time",
		"[b]Medic[/b]\nCounts: any medic in the battle, also while down himself\nTrain one: ask Cider for his handbook, hand it in to Vale, then the lockers",
		"[b]Wounded before[/b]\nMark: amber plaster on his picture, line on his page\nStays for good. Any wound counts\nPicking a team: \"Killed If Down\" lists them when no medic goes along",
		"[b]Auto-resolve, automatic boardings[/b]\nFirst time down: wounded\nWounded before: killed. Medic on the team: wounded",
		"[b]Shot down in a fighter[/b]\nFirst time: wounded\nWounded before: 15% killed after a win, 35% after a loss. Ship med bay: half",
		"[b]Healing[/b]\nInfirmary: 2 turns, 3 beds (upgraded: 5)\n1: their ship at the infirmary's world\n2: open the world, Surface, Infirmary\n3: Admit, one click per man\nShip med bay (Special on the ship's screen): 6 turns, 1 man at a time, by itself\nShown on screen: ask Cider",
		"[b]Fallen[/b]\nListed in the Armoury. Story clones mourn for 2 days\nMemorial hall: a niche for every one of them, roll call at the rifle. Hangar, %d credits and %d supplies to build" % [Works.JOBS.memorial.credits, Works.JOBS.memorial.supplies],
	]],
	["Hostile worlds", "Pass through, return, scout, siege, wait", [
		"[b]Arrival[/b]\nShip stops at the edge, flashes gold and blue\nClick it: orders. Keys 1 to 4. Esc: wait",
		"[b]Pass through[/b]\nContinue the route. Slow. Risk: customs search",
		"[b]Return to Anaxes[/b]\nAt the end of the route, in place of Pass through\nCard: turns to go, hostile worlds on the way",
		"[b]Scout[/b]\nNeeds: 1 small ship\nIntel grows each turn, so does the risk of detection",
		"[b]Siege[/b]\nStage 1: space battle\nStage 2: land detachments from the hangar, one at a time\nStage 3: hold against the counter-attack",
		"[b]Wait[/b]\nNo more alerts. Can still be detected\nShip stays selected: click a world to send it on",
	]],
	["Scouting and intel", "What each level shows", [
		"[b]Intel levels[/b]\n25%: ground forces, remaining hostiles in battle\n50%: warships\n75%: commander\n100%: weak spots, +15% damage in space",
		"[b]Scouting[/b]\nNeeds: small ship, order Scout\nDetected: chased off, or a space battle\nHelps: sensor baffles, ghost cloak (1 hour)",
		"[b]Buying[/b]\nBothan spies: +50%. Price: 150 credits, strongholds double",
		"[b]Always known[/b]\nYour own worlds, worlds with your troops, warships where your ships are",
	]],
	["Space battles", "Controls and tactics", [
		"[b]Length[/b]\nMax: 15 minutes. Losing side retreats\nLeave: Esc. Captains take over",
		"[b]Select[/b]\nClick a ship or its row on the left\nAbilities: bottom, keys 1 to 9\nShift+1: capital ships. Shift+2: escorts. Shift+3: squadrons\nCtrl+number: set a group. Ctrl+A: all",
		"[b]Orders[/b]\nRight-click: move or attack, also on the radar\nShift+right-click: route, up to 8 points\nCtrl+right-click: move and attack\nAlt+right-click: get behind the target",
		"[b]Camera[/b]\nRight-drag: turn. Wheel: zoom. WASD or middle-drag: move. Home: reset\nDouble-click a ship: orbit it. F: stop\nC: film camera. H: hide the interface",
		"[b]Flanking[/b]\nSide hits: +25% damage. Stern hits: +50%\nRed mark on your ship: being flanked\nFighters: no flanking bonus",
		"[b]Destroyed ships[/b]\nCrew: escape pods\nRescue: recovery bay or dropship. Otherwise they land, droid worlds capture them",
		"[b]Retreat of one ship[/b]\nRegroup: 15 minutes, then jump",
	]],
	["Fighter squadrons", "Flight decks and pilots", [
		"[b]Unlock[/b]\nPte. Vale: Flight ops\nCarriers: Venator, command ship",
		"[b]Types[/b]\nV-19 Torrent: cheap, fast to ready\nV-wing: best dogfighter\nARC-170: all-round\nY-wing: bomber, strong vs big ships. Needs a bomber bay",
		"[b]Launch[/b]\nSelect the carrier, pick a squadron on the right\nCost: supplies. Prep time: a few minutes\nReturn to hangar: repair, replacement craft (supplies)\nRight-click your own ship: escort\nWeak against: gunboats, flak, fighters\nHangar destroyed: no more launches",
		"[b]Refund[/b]\nNever launched: 100%\nSurvived a victory: 50%",
		"[b]Auto[/b]\nSupply budget per battle: 0, 30, 60 or 120",
		"[b]Dedicated squadron[/b]\n1 per carrier, launches free\nRanks: Green, Blooded, Veteran, Ace (callsign)\nSet the type: ship screen > Fighters",
		"[b]Your own pilots[/b]\nNeeds: Pilot role\nFull roster: up to +25%\nShot down: wounded. Wounded before: 15% death in a win, 35% in a loss, half with a med bay",
	]],
	["Enemy admirals", "Flagships and the brig", [
		"[b]Where[/b]\nHeavily defended worlds\n75% intel: name and tactics",
		"[b]After a victory[/b]\nDead, escaped or captured. Bounty: dead or captured\nCaptured: flagship disabled, not destroyed",
		"[b]Escaped admirals[/b]\nReturn with a counter to your last tactic\nWarning: 75% intel",
		"[b]Calls before the battle[/b]\nDroid admirals, open channel\nYour answer can change the battle. Esc: skip",
		"[b]Brig[/b]\nNeeds: brig built\nLocation: door in the hangar\nGuard: one detachment, Military Police 2 or more\nGuard on missions: none, stays aboard\nNo guard: no living admiral, Captain Teske or General Renn taken\nDroid admirals: no guard needed\nWith a prisoner: the guard can only be handed on\nCells: 7, with the second floor 15\nRepublic Intelligence: 100% intel on 1 core world, more on 2 worlds\nRansom: credits, the admiral returns",
		"[b]Brig console[/b]\nLocation: foot of the platform\nGuard, cells, evidence, upgrades\nUpgrades: after the guided tour (highest-ranking Military Police in the brig)\nInterview room: %d credits, a prisoner's intel +1 world\nTracking tag: %d credits, ransomed admirals shown on the galaxy map\nSecond floor: %d credits, 8 more cells. First: research (Systems), then the Military Police in the brig" % [Brig.UPGRADES.interview.credits, Brig.UPGRADES.tag.credits, Brig.UPGRADES.floor.credits],
		"[b]Best ship[/b]\nNeeds: victory with 2 or more ships\nReward: reputation",
	]],
	["Ships", "Repairs, crew, fleets", [
		"[b]Ship screen[/b]\nOpen: hangar console or reactor room\nQ and E: previous, next ship\nClick the name: rename, paint, record, tactics",
		"[b]Repairs[/b]\nYour docks: free, automatic\nOutposts, your worlds: credits",
		"[b]Crew[/b]\nMove men: other ship or garrison, same world",
		"[b]Fleet[/b]\nForm fleet: ships at the same world",
		"[b]Reputation[/b]\nVictory: +3. Pirates, boarding, best ship: +2 each\nKnown: 9. Respected: 27. Feared: 54. Legendary: 90\nEach level: +15% firepower\nHigh: fewer pirates, but stronger ones",
	]],
	["Ship fittings", "Weapon, defence, special", [
		"[b]Slots[/b]\nWeapon: 1. Defence: 1. Special: 1\nCost: credits. Bought levels stay",
		"[b]Weapon[/b]\nTurbolasers: damage\nIon cannons: anti-shield\nTorpedoes: anti-capital\nFlak: anti-fighter\nCarriers: bomber bay or larger flight deck",
		"[b]Defence[/b]\nHull, shields, shield recharge, repair crews, point defence",
		"[b]Special[/b]\nMed bay, berths, recovery bay, hyperdrive, sensors, terrain gear",
		"[b]Levels[/b]\nLevel 1: open\nLevels 2 and 3: research, or bought plans\nPlans: traders, pirates, dark markets (Florrum, Rodian Trade Post)",
	]],
	["Research", "Pte. Vale's desk", [
		"[b]Desk[/b]\nWar room: F at Pte. Vale\nBranches: weapons, defence, flight ops, systems, orbital, ground\nLimit: 1 project\nCost: credits, supplies. Time: hours",
		"[b]Research Stations[/b]\nLimit: 1 per world\nSpeed: +25% each, max 4\n1 station: level 2. 2 stations: level 3",
		"[b]Other plans[/b]\nTraders, dark markets, wrecks (Salvage analysis)",
	]],
	["Rough space", "Asteroids, nebulae, ion cannons", [
		"[b]Where[/b]\nHolotable: planet panel > Space. Also: Orbit tab\nFixed for each world: 0 to 3 zones",
		"[b]Asteroid field[/b]\nFrigates, capital ships: half speed, 0.6% hull damage per minute (down to 15%)\nInside: -30% damage from outside\nSmall ships, fighters: no effect",
		"[b]Nebula[/b]\nWeapon range: two thirds\nShield recharge: off\nHidden from far away",
		"[b]Planetary ion cannon[/b]\nEvery 4 minutes: biggest ship disabled for 1 minute\nCounter: destroy it first, or keep the flagship back",
		"[b]Fittings[/b]\nRock deflectors: no rock damage, 85% speed\nNebula sensors: full range, half recharge\nIon shielding: ion effects -50%",
	]],
	["Orbital defences", "Build in orbit", [
		"[b]Build[/b]\nOpen planet > Orbit\nSlots: 4 per world\nCost: credits, supplies, daily upkeep",
		"[b]Types[/b]\nSatellites: anti-fighter\nLaser mines: damage at close range\nIon mines: anti-shield (research)\nGun platform: heavy guns (research)\nFire-control relay: +15% damage for everything of yours (research)\nPlanetary Ion Cannon: surface building (research)",
		"[b]In battle[/b]\nThey fight without a fleet\nDestroyed: slot free. Damaged: repaired over hours\nScrap: 50% supplies back",
		"[b]Enemy defences[/b]\nShown with intel. Destroyed ones stay down until rebuilt",
	]],
	["Picking your fights", "First targets and retreat", [
		"[b]First targets[/b]\nFrontier worlds, up to 2 jumps away: 1 frigate, droid fighters\nOnly in the first days",
		"[b]Odds[/b]\n50% intel: enemy ships and Hunker's odds on the Siege order",
		"[b]Droid fighters[/b]\nBest: squadrons, frigates, satellites, batteries",
		"[b]Retreat[/b]\nAuto: at 30% hull of the last big ship\nBy hand: Retreat order\nEngines destroyed: can't retreat\nRepairs: free at your docks",
	]],
	["Hunker's calls", "Decisions during a space battle", [
		"[b]Call[/b]\nEvery 30 to 60 minutes of battle time\nShown: gold banner, holotable, comlink",
		"[b]Choices[/b]\n2 or 3, each with cost and effect\nGrey: requirement missing\nTime: 10 minutes. No answer: the safe option",
	]],
	["Orbital support", "Fire support and relief fleets", [
		"[b]Orbit: ours[/b]\nStrikes: 1 per Venator or command ship, 1 per 2 frigates. Max: 3\nArea: 3x3. Damage: 4 centre, 2 edge\nLimit: 1 per round\nHits allies, destroys crates",
		"[b]Orbit: enemy[/b]\nRed zone: hit at the end of your turn",
		"[b]Planetary shield[/b]\nBlocks fire support\nTime to break: 45 minutes, heavy worlds 90\nFaster: destroy the shield generator in the space battle",
		"[b]Relief fleet[/b]\nAfter your victory in orbit. Warning with origin and ETA\nChance: light worlds 1 in 3, medium 2 in 3, heavy almost always. Frontier: none at the start\nArrives during a landing: no fire support\nOrbit lost: landing force evacuated, some wounded",
		"[b]Auto-resolve[/b]\n1 strike: 3 hits",
	]],
	["Boarding", "Disabled ships", [
		"[b]Ships adrift[/b]\nWhich: disabled frigates and capital ships after a victory\nTime: 24 turns\nPrizes switch in battle: gunners disable instead of destroy",
		"[b]Craft terminal[/b]\nLocation: hangar, beside the pad\nSwaps: gunship, attack shuttle. Time: 11 seconds\nBoarding: attack shuttle. Landing: gunship",
		"[b]Options[/b]\nBoard: you command the squad\nSend Hunker: dice, odds on the card\nStrip for parts: safe, small reward, leader escapes\nNo decision: Hunker strips the ship",
		"[b]Deck plan[/b]\nLocation: on the Board card. Hangar: left. Bridge: right\nRoom names: point at the deck, or M\nNot shown: droids, crates, barricades, strongboxes",
		"[b]Squad size[/b]\nOne detachment: 4 soldiers. Research: 6, then 8\nTracker campaign: frigate 8, capital ship 10, battleship 12",
		"[b]Objective[/b]\nNeutralise all hostiles, or take the helm",
		"[b]Enemy leader[/b]\nWipes the computers: 3 to 6 rounds, then runs to the escape pods\nF: find the leader\nCaptured: brig, or 200 credits and intel",
		"[b]Ship maps[/b]\nEach class: its own map. Munificent: 1 corridor. Recusant: 2 turns. Providence: 2 ways to the bridge. Lucrehulk: through the cargo hold. Subjugator: 2 corridors beside the ion cannon\nDoors, rooms and cover: different on every ship\nTactics (on the card): barricades, hangar guards, bridge guards, extra droids, extra strongboxes or an early escape",
		"[b]Consoles[/b]\nShip's computer: records (100 credits, 15% intel, kept if you fall back) or every droid's position for 3 rounds\nSecurity: locks the pods, 3 rounds (engineer or Signaller: 5), or cuts droideka shields\nHelm: shuts down all droids\nStrongbox: 150 credits",
		"[b]Droideka[/b]\nPosition: last door before the bridge. Shield: 6\nCounter: detonator, point blank, security console",
		"[b]Vibrosword commando[/b]\nDamage: 3 to 4, ignores cover\nCounter: riot shield, distance",
		"[b]Withdraw[/b]\nFall back: everyone gets out, dead droids stay dead",
		"[b]Reward[/b]\n3x the salvage value, ship plans, intel\nSenate support: frigate +4, capital ship +7, battleship +10",
		"[b]Ship adrift lost[/b]\nYour warships leave, or a relief fleet takes the orbit",
		"[b]Standing order[/b]\nHunker boards at 60% odds or better",
	]],
	["Ship repairs", "Docks and prices", [
		"[b]Your docks[/b]\nRepublic Dock or Ship Factory: 20% hull every 10 minutes\nCost: free",
		"[b]Paid repairs[/b]\nOutposts, your worlds. Ship stays docked\nDiscount: trader standing",
		"[b]Field repairs[/b]\nYour other worlds: free, slow, up to 50% hull",
		"[b]Not possible[/b]\nIn hyperspace, at enemy worlds, during battles",
	]],
	["Pirates and Hutts", "Hails and loans", [
		"[b]Pirates[/b]\nPay, talk or fight",
		"[b]Hutt loans[/b]\nInterest: 25%\nLate: debt collectors",
	]],
	["Story", "Clones and relationships", [
		"[b]Talk[/b]\nHover: name. Click: talk\nStory menu: trust, chapters",
	]],
	["Developer menu", "Testing tools (F10)", [
		"[b]F10[/b]\nTriggers events in your campaign. Effects are real\nTest battle: nothing saved",
	]],
]

## The same paragraphs in a campaign from before the escape pods (Pods), by
## their heading. "" = not in there at all.
const BEFORE_PODS := {
	"[b]3. Supply shuttle[/b]": "[b]3. Supply shuttle[/b]\nArrival: 3 turns after the call. N: next turn\nBrings: fuel, supplies, 2 troopers (tracker campaign: a detachment)",
	"[b]Next[/b]": "[b]Reward[/b]\nNew clones: Looker, Starrs, Finch, Plasma, Crowe (Mixoo-1)",
	"[b]Other regiments[/b]": "[b]Other regiments[/b]\nStart: talk to Capt. Uro\n38th Armoured Division, Umbara: main story, Cold Store Nine\n91st Headhunters Company, Saleucami: destroy 2 guns\n100th Clone Company, Umbara: rescue Pte. Ante\n50th Saberjowl Regiment, Utapau: destroy TX-19\nOrder: Relieve\nReward: their commander's channel\n100th Clone Company: their armour, no channel\nAlso, 38th Armoured Division: a tank in city assaults\nAlso, 91st Headhunters Company: ARF and BARC handbook\nShortcut: capture the whole world (not the 38th)",
	"[b]Long-range array[/b]": "[b]Long-range array[/b]\nUnlocks: second world, or after 12 hours\nStart: talk to Pte. Chime\nCost: 150 credits, 30 supplies\nTime: 2 hours",
	"[b]First 2 clones[/b]": "",
	"[b]Next chapter needs[/b]": "",
}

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
	var t := UITheme.title("Help library", 28)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	head.add_child(UITheme.key_button("Esc", "Close", hide))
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
	UITheme.scroll_into(ls, list)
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


## topic: the page to open it at (its name), or where it was left.
func open(topic := "") -> void:
	for i in TOPICS.size():
		if String(TOPICS[i][0]) == topic:
			_show(i)
	if topic == "":
		for i in TOPICS.size():
			if _title.text == String(TOPICS[i][1]):
				_show(i)       # (some pages change with the campaign)
	show()
	move_to_front()


func _show(i: int) -> void:
	var tp: Array = TOPICS[i]
	_title.text = String(tp[1])
	_body.text = "\n\n".join(_lines(tp))
	for k in _btns.size():
		UITheme.tab_style(_btns[k], k == i)


## What a page says in this campaign.
static func _lines(tp: Array) -> Array:
	var out: Array = tp[2].duplicate()
	if Game.phase != "new" and not Pods.used():
		out = out.map(func(l): return String(BEFORE_PODS.get(String(l).get_slice("\n", 0), l))).filter(func(l): return l != "")
	elif String(tp[0]) == "Side stories":
		# (Nothing about them before the night they're gone.)
		var gone := Pods.all_missing().map(func(id): return Cast.short_of(id))
		if not gone.is_empty():
			out.append("[b]Missing men[/b]\nNames: %s\nCalls: Pte. Chime, after the hunt for the logo\nOrder: Relieve\nOptional: none of them wounded (trust +%d with the regiment that found them)" % [", ".join(gone), Beside.POD_THANKS])
	return out.map(func(l): return String(l).replace("{channels}", _channels()).replace("{skills}", _skills()))


static func _skills() -> String:
	return "\n".join(Skills.ALL.map(func(id): return "%s: %s" % [Skills.title(id), Skills.gives(id, 2)]))


## Every regiment with a channel. The commander's name only once he takes calls.
static func _channels() -> String:
	return "\n".join(Contacts.ORDER.map(func(reg):
		if Contacts.open(reg):
			return "%s: %s" % [Contacts.surname(reg), Contacts.unit(reg)]
		return "%s: %s" % [Contacts.unit(reg), "no signal yet" if Contacts.PEOPLE.has(reg) else "story to come"]))


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		hide()
		get_viewport().set_input_as_handled()
