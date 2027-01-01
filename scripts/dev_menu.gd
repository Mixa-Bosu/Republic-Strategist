class_name DevMenu
extends PanelContainer
## Developer menu: buttons that fire the game's events right away so you can
## test them, instead of waiting for the dice.
## Open it with F10 or Developer in the Esc menu.
## Everything here really happens in your campaign (it's saved), so test
## on a spare save if you care about the one you're on.

signal test_requested(pid: String, rep: Array, cis: Array, sky: String)
signal prize_test_requested(ship: String, rep: Array, organic: bool, habit: String, first: bool)   # a boarding action on a ship's deck
signal op_test_requested(pid: String, op: String, who: Array, sky: String)   # a mission with several detachments
signal brief_requested(live: Dictionary)   # only the briefing before one (CineBrief), for a made-up Operation.live
signal catch_up_requested
signal joke_requested(told: Array)      # somebody tells one in the mess; `told` gets who
signal cards_requested                  # to the card table in the mess
signal copilot_requested                # to the seat beside Hunker
signal range_requested
signal moves_requested(which: String)    # a story in story/dev
signal promotion_requested(men: Array)   # PromotionView's list, [[man, the rank he had]]
signal cold_requested(what: String)     # the hunt for General Renn: "" = Cold.try_out has set where, "pick" who comes, or one scene
signal soi_requested                    # Soi's chapter, from the part that Soi.try_out has set
signal ridge_requested                  # Rook's, from the part that Ridge.try_out has set
signal relief_requested(army_id: int)   # down beside the regiment that called from the world this ship is at
signal chapter_requested(what: String)   # the veteran's chapter from this part on ("" = where it stands), or one of its scenes
signal title_card_requested(what: Variant)   # a chapter's number, or a key of ChapterCard.QUOTES
signal space_test_requested   # open the battle map on Game.battles["test"]
signal free_roam_requested(told: Array)      # the test campaign behind the story (FreeRoam); `told` gets why not, or ""
signal own_campaign_requested(told: Array)   # and back to your own
signal free_mission_requested(kind: String, told: Array)

const GS := preload("res://scripts/game_state.gd")
const TEST_RANKS := ["private", "lance", "corporal", "sergeant", "warrant", "2lt", "lieutenant", "captain"]

# Test battle setup.
var _mix := {"infantry": 2, "mp": 1, "medic": 1, "arf": 1, "sniper": 1, "signaller": 1}
var _rank_i := 3
var _droids := 2
var _special := 0
var _defend := true
var _sky := 0
const TEST_SKY := [["", "Sky: as it is"], ["ours", "Sky: ours (2 calls)"], ["theirs", "Sky: theirs (2 salvos)"], ["contested", "Sky: contested"]]
var _test_box: VBoxContainer
# The perks they come with, who else comes, and the compound.
var _lean := 0                  # which of each pair of perks the test clones get
var _uro := false             # Captain Uro in the test squad (Cast.guest)
var _compound := 0
var _mission_i := 0          # which mission the test fight has (0 = any)
var _world_i := 0            # where it is fought: _test_worlds (0 = any)
const TRENCH_WORLD := "mimban"   # the missions with trenches are always fought here
const TEST_SPECIAL := ["Special droids: none", "Special droids: a few", "Special droids: more", "Special droids: stronghold"]   # (DroidKinds.MIX)
const TEST_COMPOUND := [["", "Compound: 3 in 4"], ["always", "Compound + turret: always"], ["none", "Compound: none"]]
var _deck_i := 0             # which class of DeckPlans.SHIPS, or (last) your first boarding
var _habit_i := 0            # 0 = any, then DeckPlans.HABITS
var _brief_i := 0            # which one the briefing is: the story's (CineBrief.STORY), then a mission's (Operation.OPS)
var _organic := false
var _again := -1             # whose fight came last in free roam (_caller)

var _status: Label
var _speed_btn: Button
var _fleet_btn: Button
var _threat := 0               # which droid admiral calls next
var _fleet := 1
var _terrain_btn: Button
var _sky_btn: Button
var _terrain := 0
const TEST_TERRAIN := [["world", "The world's own"], ["both", "Rocks + nebula"], ["asteroids", "Asteroids"], ["nebula", "Nebula"], ["none", "Open space"]]

## Test fleets for the space test battles.
const TEST_FLEETS := [
	{"name": "Small", "ships": ["venator", "mixoo"]},
	{"name": "Standard", "ships": ["venator", "venator", "frigate", "mixoo"]},
	{"name": "Big", "ships": ["venator", "venator", "venator", "venator", "venator", "command", "frigate", "frigate", "mixoo"]},
]


func _ready() -> void:
	add_theme_stylebox_override("panel", UITheme.frame(Color(0.02, 0.025, 0.04, 0.97), Color("ff6b5b"), 16))
	mouse_filter = Control.MOUSE_FILTER_STOP
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 0.5
	anchor_bottom = 0.5
	offset_left = -470
	offset_right = 470
	offset_top = -300
	offset_bottom = 300
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	var t := UITheme.label("DEVELOPER MENU", 26, Color("ff6b5b"))
	t.add_theme_font_override("font", UITheme.kfont())
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	head.add_child(UITheme.button("✕", func(): hide()))
	col.add_child(UITheme.label("Fires events right now, in this campaign (it's saved). F10 opens and closes this menu.", 13, UITheme.MUTED, true))
	_status = UITheme.label("", 14, UITheme.GOLD, true)
	col.add_child(_status)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	scroll.add_child(body)

	var free := [
		["Skip to free roam", _free_roam, "New test campaign: story finished, crew aboard, all classes and regiments, 3 warships at Anaxes, a world for each mission.\nYour campaign: saved first, never changed\nAgain: starts it over", true],
		["Back to my campaign", _own_campaign, "Loads your newest save.\nFree roam: stays under Load game", true],
	]
	for kind in FreeRoam.ATTACK.keys() + FreeRoam.DEFEND.keys():
		free.append([FreeRoam.title_of(kind), _free_mission.bind(kind), "World: %s, %s\nYour first Venator is there at once. Free roam only." % [
			_name_of(FreeRoam.world_of(kind)), "defence" if FreeRoam.DEFEND.has(kind) else "landing"]])
	_section(body, "FREE ROAM", free)
	_section(body, "TIME", [
		["Speed: NORMAL", _speed, "Cycle the war clock's speed: slow, normal, fast, fastest (the same as the buttons over the map)."],
		["Skip 1 turn", func(): return _skip(Game.TICK_SECONDS), "Jump the war clock forward one turn (10 minutes)."],
		["Skip 6 turns", func(): return _skip(6 * Game.TICK_SECONDS), "Six turns (an hour) forward: sieges, docks and upkeep all move on."],
		["Skip 1 day", func(): return _skip(86400.0), "A whole day (144 turns) forward."],
	])
	_speed_btn = body.get_child(1).get_child(1).get_child(0)
	_test_box = VBoxContainer.new()
	_test_box.add_theme_constant_override("separation", 6)
	body.add_child(_test_box)
	_build_test()
	_section(body, "SEPARATISTS", [
		["Droid raid", _droid_raid, "Droids land on one of your garrisoned worlds: ground battle."],
		["Offensive now", _offensive, "The droids pick a target and launch their next offensive straight away."],
		["Rebel trouble", _trouble, "Sabotage, a missing convoy or protests on one of your worlds."],
		["Break a building", _break, "One of your buildings breaks down (needs repairs)."],
	])
	_section(body, "SPACE", [
		["Space battle", _space_battle, "A Separatist fleet jumps in where your first ship is."],
		["Pods: live battle", _pods_live, "In a running space battle, one of your crewed ships is lost and her crew bails out."],
		["Pods: friendly", func(): return _pods(false), "A squad's escape pods land on one of your worlds."],
		["Pods: captured", func(): return _pods(true), "A squad's escape pods come down on a droid world and get captured."],
	])
	_section(body, "SPACE TEST (v0.23)", [
		["Test: loose world", func(): return _space_test("loose"), "A throwaway space battle against a loosely held Separatist world (1-2 h). Nothing is kept, and squadrons are free. Use SPEED on the battle map to run it faster."],
		["Test: medium world", func(): return _space_test("medium"), "A throwaway space battle against medium defences (2-3 h): at least one capital ship."],
		["Test: heavy world", func(): return _space_test("heavy"), "A throwaway battle against a heavy world (up to 6 h): up to six capital ships, a named admiral, a planetary shield and reinforcements."],
		["Test: droid admiral", _threat_test, "A throwaway battle against Abacus, Cinder or Ledger (they take turns): you hear the threat on the open channel before it starts."],
		["Fleet: Standard", _cycle_fleet, "Which test fleet you bring: Small (Venator + Mixoo-1), Standard (2 Venators, a frigate, Mixoo-1) or Big (5 Venators, a command ship, 2 frigates, Mixoo-1)."],
		["Terrain: The world's own", _cycle_terrain, "What the test battle's space is like: the world's own charts, an asteroid field and a nebula together, one of the two, or open space."],
		["Sky: The world's own", _cycle_sky, "The painted sky behind every space battle (v0.34): each world keeps its own, or force Galaxy, Corona or Red eclipse to see them."],
	])
	var tsec: Node = body.get_child(body.get_child_count() - 1)
	_fleet_btn = tsec.get_child(1).get_child(3)
	_terrain_btn = tsec.get_child(1).get_child(4)
	_sky_btn = tsec.get_child(1).get_child(5)
	_section(body, "ORBITAL DEFENCES (v0.30)", [
		["Orbital research", _orbital_research, "Every project in the Orbital branch is researched: all platform types, the planetary ion cannon and ion shielding."],
		["Build defences", _orbital_build, "Your home world's orbit slots are filled and in service now: satellites, laser mines, a gun platform and a fire-control relay."],
		["Ion cannon", _orbital_cannon, "A Planetary Ion Cannon appears in a free building slot on your home world."],
		["Raid my home", _orbital_raid, "A Separatist raid (two frigates and fighters) drops out over your home world. With defences in orbit you get a space battle even if no ship of yours is there."],
	])
	_section(body, "HUNKER'S CALLS & ORBIT (v0.33)", [
		["Hunker call now", _dev_call, "In a running space battle, Sgt. Hunker radios in with the next situation that fits. You get the usual ten minutes."],
		["Relief fleet now", _dev_relief, "Where your ships hold the orbit of a Separatist world, a relief fleet drops out of hyperspace right away: a space battle overhead while the ground fight carries on."],
		["Cut their shield", _dev_shield, "Where your ships hold the orbit of a shielded Separatist world, the fleet finishes cutting through now and fire support opens up."],
	])
	_section(body, "BOARDING (v0.36)", [
		["Ship adrift", func(): return _dev_derelict("providence", false), "A disabled Providence destroyer is left adrift over the world your first ship with troops is at (your home world otherwise). The Prizes button lights up: board her, roll it, or strip her."],
		["Frigate adrift", func(): return _dev_derelict("munificent", false), "The same with a Munificent frigate: the short deck."],
		["Flagship adrift", func(): return _dev_derelict("lucrehulk", true), "A disabled battleship with a named Separatist admiral still on her bridge: catch the admiral for your brig."],
		["Clock runs out", _dev_prize_expire, "Every ship adrift is out of time now: Hunker deals with them (strips them, or boards by the dice if the standing order is on)."],
	])
	_section(body, "FIRST MISSION & KAMINO (v0.40)", [
		["Resupply now", _dev_resupply, "First mission, on Anaxes with the outpost taken: skips Rook's intel, the building and Chime's call. The Venator Steadfast, the resupply and the two new troopers are here now (the crew's paint too)."],
		["Win the sky", _dev_sky, "First mission, with the Steadfast here: the space tutorial over Anaxes is fought out in an instant. Their frigate is left adrift for you to board."],
		["Retaliation now", _dev_attack, "First mission, after the sky is taken: the fleet from the nearest Separatist world arrives now (the defence lesson)."],
		["End first mission", _dev_free, "First mission: whatever is adrift is stripped, the blockade is gone and the closing scene plays when you close this menu. The war starts after it."],
		["Crew paint on/off", _dev_paint, "Vale's V, Chime's stripe and Cider's visor frame, and the talk about them: switch the story flag by hand. Leave and re-enter a room to see the troopers change."],
		["Array online", _dev_array, "No-tracker campaign: Chime's long-range array on the Mixoo-1 is built and online now. Order clones in his holonet office, on the Kamino page."],
		["Clones ready", _dev_clones, "No-tracker campaign: four fresh troopers are waiting on Kamino now. Send any ship there to pick them up."],
	])
	_section(body, "SQUADRONS & ADMIRALS (v0.23.1)", [
		["Add 4 pilots", _add_pilots, "Four throwaway Pilot clones board your first carrier, to try assigning pilots to her dedicated squadron (Ships tab, Tactics)."],
		["Staff the brig", _staff_brig, "Two Military Police on guard in the brig, two new men if you have none."],
		["Brig, second floor", _brig_floor, "Cells 8 to 15 stand from the next time you come to the hangar. Again: only the ground floor."],
		["Capture an admiral", _capture_admiral, "A Separatist admiral lands in your brig: hand them to Intelligence or ransom them."],
		["Admiral grudge", _grudge, "Every living admiral remembers being beaten by your fighters and brings the counter next time."],
		["Squadron +5 XP", _wing_xp, "Your first carrier's dedicated squadron gains 5 XP. At 30 it makes Ace and earns a callsign."],
		["Damage my ships", _damage_ships, "Every ship of yours drops to 35% hull, to try repairs: free at your docks, paid at the large trade outposts."],
	])
	_section(body, "RESEARCH & FITTINGS", [
		["Finish research", _finish_research, "The running project finishes now. With none running, the cheapest open one is completed for free."],
		["All plans", _all_plans, "Every project researched, the plans for every fitting held (dark gear too)."],
		["Fit out a ship", _fit_out, "Your first ship gets the best weapon, defence and special there is, for free."],
		["Research Station", _add_lab, "A Research Station appears in a free slot on your home world."],
	])
	_section(body, "PIRATES & HUTTS", [
		["Pirate hail", func(): return _pirates("interdict"), "Pirates pull your first ship out of hyperspace and hail it."],
		["Boarding party", func(): return _pirates("board"), "Pirates try to board your first ship."],
		["Debt collectors", func(): return _pirates("collect"), "The Hutts send collectors after your first ship."],
		["Stopped & searched", _searched, "Your first ship gets stopped and searched."],
	])
	_section(body, "TROOPS", [
		["+5 XP to all", _xp, "Every clone gets 5 XP (promotions, perk points)."],
		["4 new men aboard", _new_men, "Four unassigned privates, as they come from Kamino, on the first ship with room. Their shuttle sets them down in the hangar first."],
		["New men: battle, 1 kill", _new_men_fight.bind(1), "Every unassigned private has been in a battle and got a droid. After 2 of these he joins the 77th Expeditionary Fleet: you name him and pick his armour."],
		["New men: battle, no kills", _new_men_fight.bind(0), "Every unassigned private has been in a battle and got nobody: he needs 3 battles now."],
		["Wound one", _wound, "A random healthy clone gets wounded (first wound)."],
		["KIA one", _kia, "A random clone is killed in action (memorial, mourning, tracker KIA sync)."],
		["Heal everyone", _heal, "Every wounded clone is back on his feet."],
		["Dock arrivals now", _docks, "Docks and infirmaries finish whatever they're working on."],
		["Mess hall: wreck / repair", _works_room.bind("mess"), "The mess hall is a wreck again, or repaired."],
		["Firing range: shut / build", _works_room.bind("range"), "The firing range is shut off again, or built."],
		["Brig: strip / build", _works_room.bind("brig"), "The brig isn't there yet, or it's built. Prisoners and guards stay on your books."],
		["Memorial hall: shut / build", _works_room.bind("memorial"), "The memorial hall is shut off again, or built."],
		["Memorial: 12 more names", _names, "Twelve made-up troopers more on your list of the fallen. Only for looking at the hall: they stay in this campaign."],
		["Rooms: finish the job", _works_done, "The room your troopers are at work on is finished now. Stand in front of it to see it."],
		["Droid wreck +1", _works_wreck, "One more droid wreck comes aboard for the firing range."],
		["A joke in the mess", _joke, "Stand in the mess: two of them sit down and one tells a joke, to see who chuckles."],
		["Card table", _cards, "To your seat at the card table in the mess: E sits you down, the three come over in about 12 seconds."],
		["Co-pilot's seat", _copilot, "To the cockpit: E at the seat beside Hunker sits you down, E or walking gets you up. He says something within half a minute."],
		["Firing range", _range, "To the firing range behind the reactor room: a blaster off the rack, then a lane."],
	])
	_section(body, "ARMOUR (v0.80)", [
		["Meet: 496th Special Environment Battalion", func(): return _meet("496"), "Their armour is in the lockers, as if they'd welcomed you over Mygeeto. (The story itself doesn't move.)"],
		["Meet: 38th Armoured Division", func(): return _meet("38"), "Their armour is in the lockers, as if you'd met them on Umbara. (The story itself doesn't move.)"],
		["Meet: 91st Headhunters Company", func(): return _meet("91"), "Their armour is in the lockers, as if you'd blown the guns on Saleucami with them. (The story itself doesn't move.)"],
		["Meet: 100th Clone Company", func(): return _meet("100"), "Their armour is in the lockers, as if you'd got Ante off Umbara. (The story itself doesn't move.)"],
		["Meet: 50th Saberjowl Regiment", func(): return _meet("50"), "Their armour is in the lockers, as if you'd taken down TX-19 on Utapau. (The story itself doesn't move.)"],
		["Meet: 83rd Chemical Warfare Regiment", func(): return _meet("83"), "Their armour is in the lockers, ponchos and radio backpacks too. (Nothing in the story opens it yet.)"],
		["Miasma Company aboard", _miasma, "Creed, Hex, Litmus, Acrid, Moth and Flamsley on the first ship with room, in the reserves, to try out. Again: they leave."],
		["Unlock every regiment", func(): return _meet("*"), "Every regiment's armour opens in the Armoury, to look at."],
		["Open the regiment channels", _channels.bind("open"), "All four commanders take your calls (the terminal behind Chime)."],
		["Next commander calls", _channels.bind("call"), "The first one with nothing on calls right away."],
		["Relations +15, all", _channels.bind("up"), "With everyone whose channel is open. Known 10, Trusted 30, Allied 55, Brothers 80."],
		["Relations -15, all", _channels.bind("down"), "At -15 a regiment goes silent, and a favour wins it back."],
		["Expeditions home now", _channels.bind("home"), "Every team that is with another regiment is back: it went well or it didn't, somebody may be hurt, or dead."],
		["Expedition ambushed", _channels.bind("ambush"), "A team that is away is ambushed now (one is sent first if nobody is away). 3 turns to go and get them, from the gunship in the hangar."],
		["New expeditions", _channels.bind("jobs"), "Every board is wiped and filled again."],
		["Skills +5, everyone", _channels.bind("skills"), "Five points in every skill, for every man who can go on an expedition."],
		["Lock them again", _lock_armour, "Back to plain armour and the 77th Expeditionary Fleet's, plus whatever the story has already earned you."],
	])
	var eggs := []
	for id in Finds.LIST:
		eggs.append(["Find: %s" % Finds.LIST[id].name, func(): return _find_it(id), "As if you'd just picked it up: the reveal plays once this menu is closed."])
	eggs.append(["Highlight the hiding spots", _mark_finds, "On or off: a beam of light and a name on every spot, through the walls, also where you've already been. One on another deck shows at the lift."])
	eggs.append(["Hide them all again", _hide_finds, "Every skin you found is locked and its little figure is back where it was. The answer says where they are."])
	_section(body, "SECRETS ABOARD (v0.116)", eggs)
	_section(body, "TOOL BOARD IN THE HANGAR", [
		["Hang up everything", _tool_board.bind("all"), "All there is to win in the war hangs there, each with a turn of its own."],
		["Take everything down", _tool_board.bind("none"), "Nothing but what hangs there in a new campaign, and the droids counted so far are forgotten. What the campaign itself knows comes back."],
		["One more piece", _tool_board.bind("more"), "The next one that isn't there yet. Somebody comes to look at it after a while and has a word to say when you're there."],
	])
	_section(body, "MOVES", [
		["Brace up, helmet, salute", _moves.bind("moves"), "A corridor with three men in it. Pick a move and they do it, or walk by and see all of them.\nV: from the corner. In a story: [brace ID], [helmet ID arm], [salute ID]", true],
		["Run and fire", _moves.bind("charge"), "The outpost's yard and the last droid in it. Pick who charges it, firing as they run.\nV: from the corner. In a story: [charge ID MARK at TARGET]", true],
	])
	_section(body, "CALLS FOR HELP (v0.89)", [
		["Next call", _next_call, "The next regiment calls for help now: somebody aboard wants a word with you about it."],
		["Down beside them", _relieve_now, "Your first ship with a detachment is there already, and lands beside whoever has called (or would call next)."],
		["Missing men home", _pod_home, "The next escape pod's men are back aboard, without the fight: Captain Uro's squad, then Looker and Crowe, then Starrs."],
	])
	var vet := [
		["Start: the lead", _vet_lead, "The hunt for the logo is over: the patrol has somebody who knows it. The chapter from its first scene."],
		["Pick your two men", _vet_pick, "The shuttle, the book and the pilot are behind you: talk to Minks and pick who comes along. Three men from Kamino come aboard if you're short."],
	]
	for p in VetRun.PARTS:
		if p[1] != "name" and VetRun.here(p):
			vet.append([String(p[3]) + (" (2)" if p[0] == "ink2" else ""), func(): return _vet_part(String(p[0])), "Scene or part \"%s\", and everything after it. A try-out: nobody dies, and the story goes back to where it was." % p[0]])
	vet.append(["The docket", func(): return _vet_scene("stamp"), "The scene after it: the other half of the stamp is in Vale's box."])
	_section(body, "THE VETERAN ON CHRISTOPHSIS (v0.168)", vet)
	var cold := [["Pick who comes", _cold_start, "The docket is read: pick who comes down to Umbara. The whole hunt from its beginning."]]
	for p in ColdRun.PARTS:
		cold.append([String(p[3]) + (" (%s)" % {"cine": "flight", "fight": "fight", "pick": "page"}[p[1]] if p[1] != "story" else ""), func(): return _cold_part(String(p[0])),
			"Part \"%s\", and everything after it. A try-out: nothing is booked, and the story goes back to where it was." % p[0]])
	cold.append(["General Renn in the brig", func(): return _cold_scene("brig"), "The end of the hunt: what the chip is."])
	cold.append(["Thank you (page)", func(): return _cold_scene("thanks"), "The page after it: the end of the story so far."])
	_section(body, "GENERAL RENN ON UMBARA (v0.221)", cold)
	_section(body, "HUNKER'S VENATOR (v0.181)", [
		["His next talk", _ember_talk, "The next part of Hunker's own story is open now, friends or not: talk to him in the cockpit."],
		["The gun deck", func(): return _ember("fire"), "The scene from years ago: Cpl. Hunker, his moustache and the fire. Close this menu to see it."],
		["The broadcast", func(): return _ember("news"), "The war room hears that the Separatists have the Emberwake. Close this menu to see it, and so on for the rest."],
		["The freighter captain", func(): return _ember("carida_call"), "A call from Carida: a man who waved at the ship."],
		["Droid relay: land", func(): return _ember("relay"), "The detachment lands at the droid relay on Chandrila right away. Don't let them raise the alarm."],
		["After the relay", func(): return _ember("relay_won"), "What was on it: the ship is booked in at Kuat."],
		["The queue at Kuat", func(): return _ember("yards"), "Three Venators, and one of them is the Emberwake. The battle comes after it. Your first warship is moved there."],
		["Battle of Kuat", func(): return _ember("fight"), "Straight to the battle, with the ship found out already."],
		["Emberwake adrift", func(): return _ember("adrift"), "The ship is disabled over Kuat: board it (Prizes)."],
		["Emberwake taken", func(): return _ember("won"), "The last scenes: Hunker's ship is ours."],
		["Shields repaired", func(): return _ember("done"), "Hunker's repairs on the Emberwake finish now."],
		["Not told yet", func(): return _ember(""), "Back to before the broadcast. What Hunker has told you stays told."],
	])
	_section(body, "SOI AND THE 496TH (v0.185)", [
		["Soi wants a word", func(): return _soi_part("ask"), "The start of Soi's own story, friends or not: talk to him at the scopes."],
		["Over Mygeeto", func(): return _soi_part("met"), "Your first ship is over Mygeeto and Commander Greystar calls. Close this menu to see it. From then on two ships of the 496th are in every battle there."],
		["The call", func(): return _soi_part("call"), "Mygeeto is yours, your men are on the ice, and three men need help. The whole chapter from here."],
		["The fortress", func(): return _soi_part("sneak"), "Team A, seen from behind: through the walls to the foot of the tower. C to crouch."],
		["Caught: the fight", func(): return _soi_part("tower"), "The alarm went: Team A fights its way to the tower."],
		["The tower", func(): return _soi_part("climb"), "The climb up through the clouds, and the array."],
		["The stronghold", func(): return _soi_part("hold"), "Team B in Jygat: the waves."],
		["The cannons", func(): return _soi_part("guns"), "Team B takes the cannons back."],
		["The command hub", func(): return _soi_part("shot"), "One shot over the valley, and the ledge after it."],
		["Umbara: land", func(): return _soi_part("discs"), "Soi's extra mission: a detachment lands with Soi, Piton, Drift and Ash. 32 discs, and droids that don't know yet."],
		["The discs come home", func(): return _soi_part("home"), "The last scene. Close this menu to see it."],
		["Not told yet", func(): return _soi_part(""), "Back to before all of it."],
	])
	var ridge := [
		["Three in the morning", func(): return _ridge_part("bunks"), "The start of Lt. Rook's own story, friends or not: somebody nods off at the console. Close this menu to see it."],
		["Vale's report", func(): return _ridge_part("report"), "What became of the last men on the ridge. Close this menu to see it."],
		["Rook at the lockers", func(): return _ridge_part("ready"), "The report has been read out: talk to Lt. Rook."],
	]
	for p in RidgeRun.PARTS:
		if RidgeRun.here(p):
			ridge.append([String(p[3]) + (" (2)" if p[0] == "told" else ""), func(): return _ridge_part(String(p[0])), "Scene or part \"%s\", and everything after it." % p[0]])
	ridge.append(["The file", func(): return _ridge_part("file"), "The turn after it: Minks's book, and Vale's papers. Close this menu to see it."])
	ridge.append(["Report corrected", func(): return _ridge_part("done"), "All of it has been: what they say about it afterwards."])
	ridge.append(["Rook asks", func(): return _ridge_part("asks"), "He'd like a night on that ridge again: talk to Lt. Rook. Needs a ship at Mimban, if there is a Mimban."])
	ridge.append(["The ridge again", func(): return _ridge_part("mission"), "The mission, Talk or Listen, and the last scene after it."])
	ridge.append(["The last scene", func(): return _ridge_part("last"), "The night after it, at the set."])
	ridge.append(["Not told yet", func(): return _ridge_part(""), "Back to before all of it."])
	_section(body, "ROOK ON MIMBAN", ridge)
	_section(body, "YOUR FIGHTER (v0.238)", [
		["Hunker's surprise", _wings.bind("gift"), "Sgt. Hunker waits by the ladder in the hangar, without a world taken for it. The lesson comes after it."],
		["Yours, and taught", _wings.bind("taught"), "The V-19 is on its cradle and the lesson is behind you. Orders come from now on."],
		["Order: scouts", _wings.bind("scouts"), "Cmdr. Minks wants the droid scouts gone. Launch at the holotable or up on the catwalk."],
		["Order: listening posts", _wings.bind("posts"), "The same with three listening posts."],
		["Order: courier", _wings.bind("courier"), "The same with a droid courier."],
		["Harder orders", _wings.bind("harder"), "The next order from these buttons is one step harder, up to 5 of 5, and then back to 1."],
		["Two clone pilots", _wings.bind("pilots"), "Two clones aboard the Mixoo-1 are pilots now, for your wing."],
		["Repairs done", _wings.bind("mended"), "It flies again after you were shot down."],
		["Not yours yet", _wings.bind(""), "Back to before Hunker's surprise, upgrades and all."],
	])
	_section(body, "CLASSES (v0.86)", [
		["Next memory", _next_memory, "The next thing you remember comes back to you now, scene and all: Military Police, then the shield line and its heavy armour. Close this menu to see it."],
		["Get every handbook", func(): return _books("got"), "Every handbook is yours, as if you'd asked everyone and fought beside the 91st Headhunters Company. Hand them in at the research table, Classes tab."],
		["Finish reading", func(): return _books("read"), "Vale finishes the handbook he's on."],
		["Finish training", _trained, "Everyone who is learning a class has learned it."],
		["Unlock every class", func(): return _books("known"), "Every class and its armour, at once."],
		["Forget them again", func(): return _books(""), "Back to infantry only, and nobody has given you a book."],
	])
	_section(body, "COMMS (v0.19)", [
		["Arrival chatter", func(): return _radio("arrived"), "Commander Minks radios in that your first ship has arrived. Zoom in on the map to see it (close this menu)."],
		["Droids massing", func(): return _radio("massing"), "Lt. Rook warns that droids are massing (just the transmission, nothing moves)."],
		["Red alert: on / off", _red_alert, "The ship goes to red with nobody attacking: lights, march, and the crew to their stations. Close this menu to see it. Press it again to call it off."],
		["Space battle chatter", func(): return _radio("battle"), "Sgt. Hunker calls in a space battle (just the transmission)."],
		["Scout report", func(): return _radio("scouted"), "Cpl. Soi reports a finished scouting run (just the transmission)."],
	])
	_section(body, "ORDERS & RADIO (v0.20)", [
		["Ship awaiting orders", _to_edge, "Puts your first ship at the edge of the nearest Separatist world, waiting for orders. Close this menu and click it."],
		["Catch-up radio", _catch_up, "A few things 'happened' while the map was covered: the team catches you up over the radio once you close this menu."],
		["Radio sound", _play_radio, "Plays the radio key-up (B, slower, with static) that starts every transmission."],
		["Dock delivery call", func(): return _radio("delivered"), "Pte. Vale radios in a new clone at the dock (just the transmission)."],
		["Building done call", func(): return _radio("built"), "Pte. Bell radios in a finished building (just the transmission)."],
	])
	_section(body, "HIGH COMMAND (v0.28)", [
		["Army directive now", func(): return _directive("hc_army", "offer"), "General Cross offers a new ground directive right away. Open High Command at the holotable (or click his call) to accept it."],
		["Navy directive now", func(): return _directive("hc_navy", "offer"), "Commodore Tallis offers a new space directive right away."],
		["Complete directives", func(): return _directive("", "done"), "Every accepted directive counts as done: rewards, radio call and all."],
		["Run out the clock", func(): return _directive("", "fail"), "Every accepted directive runs out of time (a failed directive)."],
	])
	_section(body, "CHIME, SENATE & ENVOY (v0.30)", [
		["Lose a Venator (council)", _dev_lose_venator, "Your first Venator is destroyed for real: Commander Minks calls the council in the hub (click him), and Chime gets promoted and sent off."],
		["Wreck a Venator (council)", _dev_hurt_venator, "Your first Venator drops to a quarter of her hull for real: badly hurt is enough for Commander Minks to call the council (v0.32)."],
		["Senate support +20", _dev_support, "Adds 20 Senate support."],
		["Chime arrives now", _dev_envoy_arrive, "Chime reaches Coruscant or Kamino right away and the requisition office opens."],
		["Orders ready now", _dev_orders_now, "Everything Chime has on order is delivered now."],
		["Chime home now", _dev_envoy_home, "Chime is back in the hub right away (the first time, with the Senate's Information Office brief)."],
		["Finish campaigns now", _dev_campaigns_now, "Every holonet campaign Chime is running finishes now, with all its reputation."],
	])
	_section(body, "CUTSCENES (v0.47)", [
		["Gunship ride: new / classic", _dev_ride, "Switches the ride before a ground battle. NEW: the clones lock and load on the way down, and on the map they jump out of the gunship and run to their places. CLASSIC: the v0.46.3 ride and fly-over, kept exactly as they were. Your pick is remembered, and this button works any time (the title screen and the opening too).", true],
		["Ride weather: next", _dev_look, "v0.55: every world has its own sky on the ride down (Kamino a thunderstorm, Mygeeto a blizzard, Christophsis at night...). Each click picks the next one for EVERY world, so you can see them all from one test battle; after the last it goes back to each world's own. Not remembered after you quit.", true],
	])
	var cards := []
	for i in CrewFile.MAIN.size():
		cards.append(["%d: %s" % [i + 1, CrewFile.MAIN[i].title], title_card_requested.emit.bind(i + 1), "The card before chapter %d." % (i + 1), true])
	for key: String in ChapterCard.QUOTES:
		var line: Array = ChapterCard.QUOTES[key]
		cards.append([Cast.info(line[1]).short, title_card_requested.emit.bind(key), "\"%s\" The card before this side story." % line[0], true])
	_section(body, "TITLE CARDS", cards)
	_section(body, "MUSIC (your own tracks)", [
		["Open my music folder", _open_music, "Opens the folder in your app data where your own music goes. Name a file like the track it replaces (music_hub, music_menu, music_dawnbreaker, battlefront...), .mp3, .ogg or .wav. It never goes to GitHub."],
		["Reload music", _reload_music, "Starts the current track again, so a file you just dropped in plays straight away."],
	])
	_section(body, "CREDITS & STORY", [
		["+1000 credits", _cash, "Free money."],
		["+100 supplies", _supplies, "Free supplies."],
		["Supply drop again", _drop, "Reset today's daily supply drop."],
		["Minks check-in", _checkin, "Commander Minks checks in on you right away (hub)."],
	])
	Sfx.wire_buttons(self)


## The test battle panel: how many of each class, their rank (which
## decides their perks), how many droid squads, and defence or siege.
func _build_test() -> void:
	for c in _test_box.get_children():
		c.queue_free()
	_test_box.add_child(UITheme.label("TEST BATTLE  ·  throwaway clones, nothing is kept", 14, UITheme.BLUE))
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 14)
	row.add_theme_constant_override("v_separation", 6)
	_test_box.add_child(row)
	for id in Classes.ORDER:
		var box := HBoxContainer.new()
		box.add_theme_constant_override("separation", 4)
		row.add_child(box)
		var l := UITheme.label(String(Classes.info(id).name), 14, Color(Classes.info(id).col))
		box.add_child(l)
		box.add_child(_step(func(): _set_mix(id, -1), "−"))
		box.add_child(UITheme.label(str(int(_mix.get(id, 0))), 16, UITheme.TEXT))
		box.add_child(_step(func(): _set_mix(id, 1), "+"))
	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 10)
	_test_box.add_child(row2)
	var rk := UITheme.button("Rank: %s" % Ranks.info(TEST_RANKS[_rank_i]).n, func():
		_rank_i = (_rank_i + 1) % TEST_RANKS.size()
		_build_test())
	rk.tooltip_text = "Their rank decides their perks (one at lance corporal, corporal and sergeant, a mastery at warrant officer) and what their leader can do for them."
	rk.set_meta("help", rk.tooltip_text)
	row2.add_child(rk)
	row2.add_child(UITheme.label("Droid squads", 14, UITheme.TEXT))
	row2.add_child(_step(func():
		_droids = maxi(1, _droids - 1)
		_build_test(), "−"))
	row2.add_child(UITheme.label(str(_droids), 16, UITheme.TEXT))
	row2.add_child(_step(func():
		_droids = mini(4, _droids + 1)
		_build_test(), "+"))
	var side := UITheme.button("Defending a world" if _defend else "Siege landing", func():
		_defend = not _defend
		_build_test())
	side.tooltip_text = "Defence turns on Steadfast and Home Territory. Siege turns on Forward Observer."
	side.set_meta("help", side.tooltip_text)
	row2.add_child(side)
	var sky := UITheme.button(String(TEST_SKY[_sky][1]), func():
		_sky = (_sky + 1) % TEST_SKY.size()
		_build_test())
	sky.tooltip_text = "Who holds the orbit over the test fight. Ours: you get two fire support calls to aim. Theirs: their ships shell you twice, marked a turn ahead. Contested: nobody gets anything."
	sky.set_meta("help", sky.tooltip_text)
	row2.add_child(sky)
	var rowx := HFlowContainer.new()
	rowx.add_theme_constant_override("h_separation", 10)
	rowx.add_theme_constant_override("v_separation", 6)
	_test_box.add_child(rowx)
	var lean := UITheme.button("Perks: %s of each pair" % ("second" if _lean else "first"), func():
		_lean = 1 - _lean
		_build_test())
	lean.tooltip_text = "Every rank offers two perks. The test clones all take the first one or all take the second one."
	lean.set_meta("help", lean.tooltip_text)
	rowx.add_child(lean)
	var uro := UITheme.button("Capt. Uro: %s" % ("yes" if _uro else "no"), func():
		_uro = not _uro
		_build_test())
	uro.tooltip_text = "Brings Captain Uro along, as he comes on story missions: he can be knocked out but never killed."
	uro.set_meta("help", uro.tooltip_text)
	rowx.add_child(uro)
	var cmp := UITheme.button(String(TEST_COMPOUND[_compound][1]), func():
		_compound = (_compound + 1) % TEST_COMPOUND.size()
		_build_test())
	cmp.tooltip_text = "The droid compound on the field: doors, a terminal, sometimes a locked vault with loot or a captured clone, and its gun turret."
	cmp.set_meta("help", cmp.tooltip_text)
	rowx.add_child(cmp)
	var spc := UITheme.button(TEST_SPECIAL[_special], func():
		_special = (_special + 1) % TEST_SPECIAL.size()
		_build_test())
	spc.tooltip_text = "Commando droids, droidekas with a shield, and on a stronghold a tactical droid. They take the place of plain B1s."
	spc.set_meta("help", spc.tooltip_text)
	rowx.add_child(spc)
	var rad := UITheme.button("Radio droid: %s" % ("yes" if DroidRadio.force == 1 else "no"), func():
		DroidRadio.force = -1 if DroidRadio.force == 1 else 1
		_build_test())
	rad.tooltip_text = "One of the B1s carries a long-range radio and calls for more droids unless you stop it. On Clear them out and Take the general."
	rad.set_meta("help", rad.tooltip_text)
	rowx.add_child(rad)
	var rkt := UITheme.button("Rocket B2: %s" % ("yes" if DroidRocket.force == 1 else "by chance"), func():
		DroidRocket.force = -1 if DroidRocket.force == 1 else 1
		_build_test())
	rkt.tooltip_text = "A B2 with a rocket launcher: marks a red zone, the rocket lands when your turn ends."
	rkt.set_meta("help", rkt.tooltip_text)
	rowx.add_child(rkt)
	var skies := ["", "clear", "night", "storm"]
	var air := UITheme.button("Weather: %s" % ["as it is", "clear", "night", "storm"][skies.find(FieldAir.force)], func():
		FieldAir.force = skies[(skies.find(FieldAir.force) + 1) % skies.size()]
		_build_test())
	air.tooltip_text = "Night: lamps, hand flares, nobody sees far. Storm: what that world gets, sand, snow, ash, thunder or fog. Stays set for real landings too, until you change it back."
	air.set_meta("help", air.tooltip_text)
	row2.add_child(air)
	var kinds := _mission_kinds()
	_mission_i = _mission_i % kinds.size()
	var job := UITheme.button("Mission: %s" % (String(Mission.KINDS[kinds[_mission_i]].title) if kinds[_mission_i] != "" else "any"), func():
		_mission_i += 1
		_build_test())
	job.tooltip_text = Mission.brief(Mission.KINDS[kinds[_mission_i]]) if kinds[_mission_i] != "" else "What the fight is about. Attacking and defending have different ones."
	job.set_meta("help", job.tooltip_text)
	rowx.add_child(job)
	var worlds := _test_worlds()
	var dug := _is_dug(kinds[_mission_i])
	var place := UITheme.button("World: %s" % (String(Game.planets[TRENCH_WORLD].name) if dug else ("any" if _world_i == 0 else String(Game.planets[worlds[_world_i]].name))), func():
		_world_i = (_world_i + 1) % worlds.size()
		_build_test())
	place.disabled = dug
	place.tooltip_text = "Where it is fought, whoever holds it. One world for each kind of ground. Trenches: only on Mimban."
	place.set_meta("help", place.tooltip_text)
	rowx.add_child(place)
	var n := 1 if _uro else 0
	for id in _mix:
		n += int(_mix[id])
	var go := UITheme.button("▶ START (%d clones)" % n, _start_test)
	go.add_theme_color_override("font_color", UITheme.ORANGE)
	go.disabled = n == 0
	row2.add_child(go)
	# Boarding test: the same clones storm a drifting Separatist ship.
	var row3 := HBoxContainer.new()
	row3.add_theme_constant_override("separation", 10)
	_test_box.add_child(row3)
	row3.add_child(UITheme.label("BOARDING TEST", 14, UITheme.BLUE))
	var classes: Array = DeckPlans.SHIPS.keys()
	var dk := UITheme.button("Ship: %s" % (String(classes[_deck_i]).capitalize() if _deck_i < classes.size() else "first boarding"), func():
		_deck_i = (_deck_i + 1) % (classes.size() + 1)
		_build_test())
	dk.tooltip_text = "Whose deck it is: every class has a map of its own. First boarding: the frigate over Anaxes, with Vale on the comms and no auto-resolve."
	dk.set_meta("help", dk.tooltip_text)
	row3.add_child(dk)
	var ways: Array = DeckPlans.HABITS.keys()
	var hb := UITheme.button("Tactics: %s" % ("any" if _habit_i == 0 else String(DeckPlans.HABITS[ways[_habit_i - 1]].shown)), func():
		_habit_i = (_habit_i + 1) % (ways.size() + 1)
		_build_test())
	hb.tooltip_text = "How the commander runs the ship (DeckPlans.HABITS)."
	hb.set_meta("help", hb.tooltip_text)
	hb.disabled = _deck_i >= classes.size()
	row3.add_child(hb)
	var ld := UITheme.button("Leader: officer" if _organic else "Leader: tactical droid", func():
		_organic = not _organic
		_build_test())
	ld.tooltip_text = "Who runs for the escape pods. The rules are the same; only who you put in binders changes."
	ld.set_meta("help", ld.tooltip_text)
	row3.add_child(ld)
	var board := UITheme.button("▶ BOARD (%d clones)" % n, _start_prize_test)
	board.add_theme_color_override("font_color", UITheme.ORANGE)
	board.disabled = n == 0
	row3.add_child(board)
	# A mission with several detachments: three of these squads.
	var row4 := HBoxContainer.new()
	row4.add_theme_constant_override("separation", 10)
	_test_box.add_child(row4)
	row4.add_child(UITheme.label("3 × %d CLONES" % n, 14, UITheme.BLUE))
	for id in Operation.OPS:
		var raid := UITheme.button("▶ %s" % Operation.OPS[id].title.to_upper(), _start_op_test.bind(id))
		raid.add_theme_color_override("font_color", UITheme.ORANGE)
		raid.disabled = n == 0
		raid.tooltip_text = "Detachments: 3, size as above"
		raid.set_meta("help", raid.tooltip_text)
		row4.add_child(raid)
	var brief := UITheme.button("▶ BRIEFING", _start_brief)
	brief.add_theme_color_override("font_color", UITheme.ORANGE)
	brief.disabled = n == 0
	brief.tooltip_text = "Cutscene: the Admiral's in the opening first, then 3 detachments, a new mission each time"
	brief.set_meta("help", brief.tooltip_text)
	row4.add_child(brief)
	Sfx.wire_buttons(_test_box)


## The missions a test fight can have on this side ("" = whatever comes up).
func _mission_kinds() -> Array:
	var side := "defend" if _defend else "attack"
	return [""] + Mission.KINDS.keys().filter(func(k): return side in Mission.KINDS[k].on)


## The world on the button: one of these if it says "any".
func _world_for(any: Array) -> String:
	if _is_dug(_mission_kinds()[_mission_i % _mission_kinds().size()]):
		return TRENCH_WORLD
	return String(any.pick_random()) if _world_i == 0 else String(_test_worlds()[_world_i])


func _is_dug(kind: String) -> bool:
	return Mission.KINDS.get(kind, {}).has("trench")


## The worlds a test fight can be on: "" (any), and one for each kind of ground.
func _test_worlds() -> Array:
	var by := {}
	for pid in Game.planets:
		var ground := Terrain.biome_key(pid)
		if String(Game.planets[pid].get("kind", "")) != "station" and (not by.has(ground) or pid == ground):
			by[ground] = pid
	return [""] + by.values()


func _step(fn: Callable, text: String) -> Button:
	var b := UITheme.button(text, fn)
	b.custom_minimum_size = Vector2(34, 32)
	return b


func _set_mix(id: String, d: int) -> void:
	var n := 0
	for k in _mix:
		n += int(_mix[k])
	if d > 0 and n >= 8:
		_status.text = "8 clones max on the field."
		return
	_mix[id] = clampi(int(_mix.get(id, 0)) + d, 0, 8)
	_build_test()


func _start_test() -> void:
	if Game.phase != "campaign":
		_status.text = "Needs a running campaign (for the map)."
		return
	var worlds: Array = _my_worlds() if _defend else Game.planets.keys().filter(func(pid):
		return Game.planets[pid].owner == Game.CIS)
	if worlds.is_empty():
		_status.text = "No world to fight on."
		return
	var kind: String = _mission_kinds()[_mission_i % _mission_kinds().size()]
	var pid := _world_for(worlds)
	var rep := _test_clones()
	var k := rep.size()
	var cis := []
	var droids: Dictionary = Game.make_droid_army(_droids)
	DroidKinds.mix(droids.squads, _special)
	for sq in droids.squads:
		for t in sq.troopers:
			k += 1
			t.uid = -1000 - k
			cis.append({"t": t, "army": -1})
	hide()
	Compound.force = String(TEST_COMPOUND[_compound][0])
	Mission.force = kind
	Mission.force_side = "defend" if _defend else "attack"
	test_requested.emit(pid, rep, cis, String(TEST_SKY[_sky][0]))


## The made-up clones of a test fight, by the class mix and rank picked above.
func _test_clones() -> Array:
	var rank: String = TEST_RANKS[_rank_i]
	var rep := []
	var k := 0
	for id in _mix:
		for i in int(_mix[id]):
			k += 1
			var t := {"name": "%s %d" % [Classes.info(id).name, i + 1], "num": "TEST-%02d" % k, "rank": rank,
				"role": String(Classes.info(id).role), "uid": -1000 - k, "test": true}
			if id == "infantry":
				t.role = ""
			Perks.fill(t, _lean)
			rep.append({"t": t, "army": -1})
	if _uro:
		rep.append({"t": Cast.guest("uro"), "army": -1})
	return rep


func _start_prize_test() -> void:
	if Game.phase != "campaign":
		_status.text = "Needs a running campaign."
		return
	hide()
	var classes: Array = DeckPlans.SHIPS.keys()
	var first := _deck_i >= classes.size()
	prize_test_requested.emit("munificent" if first else String(classes[_deck_i]), _test_clones(), _organic and not first,
		"" if _habit_i == 0 or first else String(DeckPlans.HABITS.keys()[_habit_i - 1]), first)


## Three made-up detachments and a droid world for the test of a mission with
## several of them. The first one brings a Signaller.
func _start_op_test(op: String) -> void:
	var worlds := Game.planets.keys().filter(func(p): return Game.planets[p].owner == Game.CIS)
	if Game.phase != "campaign" or worlds.is_empty():
		_status.text = "Needs a running campaign, and a droid world."
		return
	hide()
	Compound.force = ""
	Mission.force_side = "attack"
	op_test_requested.emit(_world_for(worlds), op, test_teams(3), String(TEST_SKY[_sky][0]))


func _start_brief() -> void:
	var worlds := Game.planets.keys().filter(func(p): return Game.planets[p].owner == Game.CIS)
	if worlds.is_empty():
		worlds = Game.planets.keys()
	hide()
	var teams := brief_teams()
	var kinds: Array = CineBrief.STORY.keys() + Operation.OPS.keys()
	brief_requested.emit({"pid": _world_for(worlds), "kind": kinds[_brief_i % kinds.size()], "teams": teams, "jobs": teams})
	_brief_i += 1


## [rank, class] of every man of three made-up detachments, their leader first.
const BRIEF_TEAMS := [
	[["captain", "infantry"], ["corporal", "signaller"], ["lance", "infantry"], ["private", "infantry"], ["private", "mp"]],
	[["lieutenant", "arc"], ["corporal", "infantry"], ["private", "ordnance"], ["private", "infantry"]],
	[["sergeant", "medic"], ["corporal", "heavy"], ["private", "infantry"], ["private", "arf"]],
]


## Who the briefing is played with: the campaign's own three best detachments,
## or, as long as it hasn't got three, made-up ones.
func brief_teams() -> Array:
	var ours := []
	for pid in Game.planets:
		ours += Operation.teams(pid).filter(func(e): return not e.sq.get("spare", false))
	if ours.size() >= CineBrief.LEADERS.size():
		ours.sort_custom(func(x, y): return Game.team_worth(x.sq) > Game.team_worth(y.sq))
		return ours.slice(0, CineBrief.LEADERS.size())
	var out := []
	var names := []
	for i in BRIEF_TEAMS.size():
		var men := []
		for row: Array in BRIEF_TEAMS[i]:
			var called := CloneNames.roll()
			while called in names:
				called = CloneNames.roll()
			names.append(called)
			men.append({"name": called, "num": CloneNames.number(), "rank": row[0], "cls": row[1], "role": String(Classes.info(row[1]).role), "reg": "77",
				"uid": -5000 - names.size(), "test": true})
		out.append({"army": -1, "sq": {"name": String(Game.TEAM_NAMES[i]), "troopers": men}, "fit": men.size(), "men": men, "boss": men[0]})
	return out


func test_teams(n: int) -> Array:
	var out := []
	for i in n:
		var men: Array = _test_clones().map(func(e): return e.t).filter(func(t): return i == 0 or not t.has("cast"))
		for t in men:
			if t.has("num"):
				t.uid = int(t.uid) - 100 * (i + 1)
				t.name = "%s %d" % [String(t.name).rsplit(" ", true, 1)[0], men.find(t) + 1 + i * men.size()]
		if i == 0 and not men.any(func(t): return Abilities.can_slice(t)):
			men[-1].role = String(Classes.info("signaller").role)
			Perks.fill(men[-1], _lean)
		men[0].rank = "warrant" if i == 0 else String(men[0].rank)
		out.append({"army": -1, "sq": {"name": String(Game.TEAM_NAMES[i]), "troopers": men}, "fit": men.size(), "men": men, "boss": men[0]})
	return out


func _meet(reg: String) -> String:
	for r in (Bodygroups.REGS.keys().filter(func(k): return not Bodygroups.REGS[k].has("find")) if reg == "*" else [reg]):
		Regiments.meet(r, reg == "*")
	return "In the lockers: plain, %s." % ", ".join(Bodygroups.REGS.keys().filter(Regiments.unlocked).map(Regiments.title))


## The regiment channels (Contacts).
func _channels(what: String) -> String:
	if Game.phase != "campaign" or Prologue.active():
		return "Not before the opening is over."
	if what == "open":
		for reg in Contacts.PEOPLE:
			Contacts.meet(reg, true)
	elif not Contacts.any_open():
		return "No channel is open yet."
	match what:
		"call":
			var free := Contacts.PEOPLE.keys().filter(func(r): return Contacts.open(r) and Contacts.offer(r).is_empty())
			if free.is_empty():
				return "All of them have asked you something already."
			var s := Contacts.state(free[0])
			Game.contacts.next_call = 0
			s.next = 0
			Contacts._turn(free[0])
			if Contacts.offer(free[0]).is_empty():
				return "Nothing for you: %s." % Contacts.unit(free[0])
		"up", "down":
			for reg in Contacts.PEOPLE:
				Contacts.add(reg, 15 if what == "up" else -15)
		"home":
			for g in Expeditions.out():
				g.back = Game.turn
			Expeditions._home()
		"ambush":
			return _ambush()
		"jobs":
			for reg in Contacts.PEOPLE:
				for k in ["board", "next_post", "did"]:
					Contacts.state(reg).erase(k)
				if Expeditions.has_board(reg):
					Expeditions.fill(reg)
			return "Jobs up: %d." % Expeditions.open_jobs()
		"skills":
			for e in Expeditions.free_men():
				Skills.train(e.t, {"aim": 5, "awareness": 5, "reflexes": 5, "endurance": 5, "stealth": 5, "salvage": 5})
	Game.queue_save()
	Game.changed.emit()
	return ", ".join(Contacts.PEOPLE.keys().filter(Contacts.open).map(func(r): return "%s: %s (%d)" % [Contacts.unit(r), Contacts.word(r), Contacts.rel(r)]))


## The first team that can be ambushed is. With nobody away one goes out first.
func _ambush() -> String:
	if not Ambush.live().is_empty():
		return "Ambushed already: %s." % Ambush.names(Ambush.live())
	Game.contacts.trips = maxi(Ambush.trips(), Ambush.FIRST)
	for turn in 2:
		for g in Expeditions.out():
			if Ambush.can(g, Expeditions.job_of(g)):
				g.won = false
				Ambush.spring(g)
				return "Ambushed on %s: %s. Gunship: hangar." % [Ambush.world(g), Ambush.names(g)]
		for reg in Contacts.PEOPLE:
			if not Contacts.open(reg) or not Expeditions.team(reg).is_empty():
				continue
			for e in Expeditions.board(reg):
				var j := ExpeditionJobs.find(reg, String(e.job))
				if float(j.risk) >= Ambush.SAFE and Expeditions.team(reg).is_empty():
					Expeditions.send(reg, String(e.job), Expeditions.best(j))
	return "Nobody who can be ambushed: too few men left aboard, or no job with any risk."


# ---------------------------------------------------------------- the veteran's chapter

func _vet_problem() -> String:
	return "Not before the war has begun (finish Anaxes)." if Game.phase != "campaign" or Prologue.active() else ""


func _vet_lead() -> String:
	if _vet_problem() != "":
		return _vet_problem()
	for k in ["lift_done", "lift_turn"]:
		Game.flags.erase(k)
	Game.sides.erase("veteran")
	Game.chip.step = "lead_scene"
	Game.chip.due = "lead_scene"
	Veteran.retake()
	Game.changed.emit()
	return "Close this menu: Commander Minks has news."


func _vet_pick() -> String:
	if _vet_problem() != "":
		return _vet_problem()
	Game.chip.step = "lead"
	Game.chip.due = ""
	Game.chip.lead_turn = Game.turn
	Game.flags.erase("lift_done")
	Veteran.retake()
	Veteran.begin()
	if ChipStory.recruits().size() < 3:
		_new_men()
	Handbooks.open("pilot", true)
	if ChipStory.pilots().is_empty():
		var men := ChipStory.recruits()
		if men.is_empty():
			return "No man from Kamino aboard to make a pilot of."
		Training.set_class(men[0], "pilot")
	Game.sides.veteran.step = "minks"
	Game.changed.emit()
	return "Talk to Commander Minks. Pilot: %s." % String(Veteran.pilot().get("name", "?"))


func _vet_part(part: String) -> String:
	if _vet_problem() != "":
		return _vet_problem()
	hide()
	Veteran.try_out(part)
	chapter_requested.emit("")
	return ""


## The hunt for General Renn from its beginning, or a part of it (Cold).
func _cold_start() -> String:
	if _vet_problem() != "":
		return _vet_problem()
	Game.chip.step = "lead"
	Game.chip.due = ""
	Game.flags["lift_done"] = true
	if not Game.flags.has("lift_turn"):
		Game.flags["lift_turn"] = Game.turn
	Game.sides.veteran = {"step": "general"}
	Game.sides.erase("cold")
	_staff_brig()
	Game.changed.emit()
	if Cold.problem() != "":
		return Cold.problem()
	hide()
	Cold.act("cold_pick")
	cold_requested.emit("pick")
	return ""


func _cold_part(part: String) -> String:
	if _vet_problem() != "":
		return _vet_problem()
	if Cold.free_men().is_empty():
		return "Nobody aboard who is fit to go."
	Works.finish("brig", true)
	hide()
	Cold.try_out(part)
	cold_requested.emit("")
	return ""


func _cold_scene(what: String) -> String:
	hide()
	cold_requested.emit(what)
	return ""


func _vet_scene(what: String) -> String:
	hide()
	chapter_requested.emit(what)
	return ""


# ---------------------------------------------------------------- Hunker's Venator

## The next chapter he hasn't told you, whatever it waits for.
func _ember_talk() -> String:
	for ch in Talks.PLOT.hunker:
		if Game.story.get("done", {}).has(ch.id):
			continue
		if String(ch.get("after", "")) == "mended" and Emberwake.step() != "done":
			return "The last one waits for the ship: Shields repaired."
		Game.story.early = ch.id
		Game.changed.emit()
		return "Talk to Sergeant Hunker: \"%s\"." % String(ch.get("title", ch.id))
	return "Hunker has told you all of it."


## His story at this point: a scene of it plays once the menu is closed.
func _ember(what: String) -> String:
	if _vet_problem() != "":
		return _vet_problem()
	var s := Emberwake.state()
	if what == "fire":
		s.fire = "due"
		Game.changed.emit()
		return "Close this menu."
	if Game.battles.has(Emberwake.KUAT):
		return "There's a space battle over Kuat. Finish that one first."
	# (as if it had all come to this by itself: the hunt is on, he has said her name)
	Game.story.done[Emberwake.NAMED] = true
	if not SideStories._open():
		Game.chip.step = "hunt"
		Game.chip.due = ""
	for d in Game.derelicts().filter(func(x): return x.has("story")):
		Game._prize_gone(d)
	Game.armies.erase(Emberwake.army())
	for k in ["adrift", "seen", "hull", "warned"]:
		s.erase(k)
	s.pid = Emberwake.KUAT
	s.step = what
	match what:
		"relay":
			var a := _ember_ship(Emberwake.CHANDRILA, true)
			if a.is_empty():
				return "No ship of yours carries a detachment that's fit to fight."
			hide()
			relief_requested.emit(int(a.id))
			return ""
		"yards":
			_ember_ship(Emberwake.KUAT, false)
		"fight":
			_ember_ship(Emberwake.KUAT, false)
			Game.flags["ember_first"] = "ours"
			Emberwake.engage()
			Game.changed.emit()
			return "The battle over Kuat is on."
		"adrift":
			_ember_ship(Emberwake.KUAT, true)
			Game.add_derelict({"pid": Emberwake.KUAT}, Emberwake.ship(), "", "guns")
			Game.changed.emit()
			Game.prize_adrift.emit(Emberwake.KUAT)
			return "The Emberwake is adrift over Kuat. Open the Prizes."
		"won", "done":
			if Emberwake.flies().is_empty():
				Emberwake.prize_taken({"pid": Emberwake.KUAT}, "caught")
			if what == "done":
				s.step = "refit"
				Emberwake._mended()
				Game.changed.emit()
				return "The Emberwake's shields hold."
	Game.changed.emit()
	return "Close this menu." if what != "" else "Nobody has heard of the Emberwake yet."


## Your own fighter (Wings), any state of it.
var _wings_step := 0

func _wings(what: String) -> String:
	if what == "":
		Game.sides.erase("wings")
		Wings.tick()
		return "Hunker hasn't shown you anything yet."
	var s := Wings.state()
	if not s.has("had"):
		s.had = Wings._worlds()
	match what:
		"gift":
			s.gift = "ready"
			return "Close this menu: the ladder in the hangar."
		"taught":
			s.gift = "told"
			s.lesson = true
			return "It's yours: the ladder in the hangar, or the checklist at the holotable."
		"scouts", "posts", "courier":
			s.gift = "told"
			s.lesson = true
			s.hurt = 0
			s.order = {"kind": what, "level": _wings_step, "turn": Game.turn, "seed": randi() % 100000}
			return "%s, %d of 5." % [Wings.KINDS[what].name, _wings_step + 1]
		"harder":
			_wings_step = (_wings_step + 1) % 5
			return "The next one is %d of 5." % (_wings_step + 1)
		"pilots":
			var n := 0
			for c in _clones():
				if n < 2 and int(c.a.id) == int(Game.mixoo_ship().get("id", -1)) and String(c.t.get("cast", "")) == "" and not c.t.get("wounded", false) and Classes.of(c.t) != "pilot":
					Training.set_class(c.t, "pilot")
					n += 1
			var a := Game.mixoo_ship()
			while n < 2 and Kamino.used() and Game.ship_capacity(a) > Game.army_size(a):
				var t := Kamino.fresh_clone()
				var sq: Dictionary = Game.reserves_of(a)
				sq.troopers.append(t)
				Game._tag(sq)
				Game._reserves_last(a)
				Training.set_class(t, "pilot")
				n += 1
			return "%d new pilots aboard." % n
		"mended":
			s.hurt = 0
			s.erase("soot")
	return "Done."


## Corporal Soi's story, any part of it (Soi.try_out has the campaign's side).
func _soi_part(what: String) -> String:
	if _vet_problem() != "":
		return _vet_problem()
	if Game.battles.has(Soi.WORLD) and what in ["met", "call", "sneak", "tower", "climb", "hold", "cannons", "guns", "shot"]:
		return "There's a space battle over Mygeeto. Finish that one first."
	if not what in ["", "ask", "home"]:
		if _ember_ship(Soi.UMBARA if what == "discs" else Soi.WORLD, true).is_empty():
			return "No ship of yours carries a detachment that's fit to fight."
	var no := Soi.try_out(what)
	Game.changed.emit()
	if no != "":
		return no
	match what:
		"":
			return "Soi hasn't told you anything yet."
		"ask":
			return "Soi wants a word: at the scopes."
		"met", "call", "home":
			return "Close this menu."
		"discs":
			hide()
			relief_requested.emit(int(Soi.ship_there().id))
			return ""
	hide()
	soi_requested.emit()
	return ""


## Lieutenant Rook's story, or a part of it (Ridge).
func _ridge_part(what: String) -> String:
	if _vet_problem() != "":
		return _vet_problem()
	var no := Ridge.try_out(what)
	Game.changed.emit()
	if no != "":
		return no
	match what:
		"":
			return "Rook hasn't told you anything yet."
		"ready":
			return "Rook is at the lockers."
		"bunks", "report", "file":
			return "Close this menu."
		"done":
			return "Report corrected."
		"asks":
			return "Rook would like a word." if Ridge.problem() == "" else Ridge.problem()
	hide()
	ridge_requested.emit()
	return ""


## A ship of yours, there now. men: with a detachment. Else a warship (a new
## Venator if you have none).
func _ember_ship(pid: String, men: bool) -> Dictionary:
	for a in Game.armies:
		if a.faction != Game.REPUBLIC or not a.has("ship") or Game.battles.has(a.planet):
			continue
		if Beside.party(a).is_empty() if men else not String(a.ship) in ["venator", "frigate", "mixoo", "command"]:
			continue
		if a.has("fleet"):
			Game.leave_fleet(a)
		a.planet = pid
		a.path = []
		for k in ["stance", "waiting", "pending_path", "hop"]:
			a.erase(k)
		return a
	return {} if men else Game.add_army({"name": "Venator Trial", "ship": "venator", "squads": []}, Game.REPUBLIC, pid)


## The first regiment you haven't fought beside yet ("" = you've met them all).
func _caller() -> String:
	var all := Beside.FIGHTS.keys().filter(func(r): return not Beside.FIGHTS[r].has("story"))
	var left := all.filter(func(r): return not Beside.step(r) in ["won", "done"])
	if left.is_empty() and Game.test_campaign():
		_again += 1      # (free roam: they have all been, so once more round)
		return String(all[_again % all.size()])
	return "" if left.is_empty() else String(left[0])


func _next_call() -> String:
	var reg := _caller()
	if reg == "":
		return "Every regiment has had its fight."
	Game.sides.intro = "done"   # (no need to wait for Captain Uro's introductions)
	Beside.state(reg).step = "ask"
	_found(reg)
	Game.changed.emit()
	return "%s has a call from the %s. Talk to him." % [String(Cast.info(Beside.asker(reg)).short), Regiments.title(reg)]


## Men of yours are down there with them (Pods): it can't be over before it began.
func _found(reg: String) -> void:
	Game.flags[reg + "_ours"] = "yes" if Game.planets[String(Beside.FIGHTS[reg].world)].owner == Game.REPUBLIC else "no"


## The men from the escape pods, one lot after the other.
func _pod_home() -> String:
	if not Pods.used():
		return "This campaign has no missing men."
	for p in Pods.PODS:
		if Pods.is_lost(p):
			Pods.bring_home(p)
			return "%s: back aboard." % String(Pods.PODS[p].squad)
	return "Nobody is missing."


func _relieve_now() -> String:
	var reg := _caller()
	if reg == "":
		return "Every regiment has had its fight."
	for a in Game.armies:
		if a.faction == Game.REPUBLIC and not a.squads.is_empty():
			if a.has("fleet"):
				Game.leave_fleet(a)
			_found(reg)
			a.planet = String(Beside.FIGHTS[reg].world)
			a.path = []
			for k in ["stance", "waiting", "pending_path", "hop"]:
				a.erase(k)
			Game.sides.intro = "done"
			Beside.state(reg).step = "relief"
			if Beside.party(a).is_empty():
				return "Nobody fit to fight aboard %s." % a.name
			hide()
			relief_requested.emit(int(a.id))
			return ""
	return "No ship of yours carries a detachment."


func _books(what: String) -> String:
	match what:
		"":
			Game.handbooks = {}
		"read":
			if Handbooks.studying() == "":
				return "Vale isn't reading anything."
			Game.handbooks.study.ends = GS._now()
			Handbooks.tick(GS._now())
		_:
			for id in Handbooks.ORDER:
				if what == "got":
					Handbooks.take(id)
				else:
					Handbooks.open(id, true)
	Game.changed.emit()
	return "Unlocked: %s." % ", ".join(Handbooks.known_list().map(func(c): return String(Classes.info(c).name)))


func _next_memory() -> String:
	if not Memories.scanned():
		return "Not before Cider's full scan."
	for id in Memories.LIST:
		if not Memories.had(id):
			Memories.bring(id)
			return "Coming back to you. Close this menu."
	return "You've remembered everything there is so far."


func _trained() -> String:
	var n := 0
	for a in Game.armies:
		for s in a.squads:
			for t in s.troopers:
				if t.has("learn"):
					t.learn.ends = GS._now()
					n += 1
	Training.tick(GS._now())
	Game.changed.emit()
	return "%d done." % n


func _find_it(id: String) -> String:
	Finds.hide_again(id)
	Finds.take(id)
	return "Found. Close this menu."


func _mark_finds() -> String:
	Finds.marked = not Finds.marked
	return "Highlight: on. Close this menu and walk." if Finds.marked else "Highlight: off."


func _hide_finds() -> String:
	var where := []
	for id in Finds.LIST:
		Finds.hide_again(id)
		where.append("%s: %s" % [Finds.LIST[id].name, Finds.LIST[id].spot])
	return "Hidden again. " + ". ".join(where) + "."


func _lock_armour() -> String:
	Game.armour_open.clear()
	Regiments.sync()
	for reg in Contacts.PEOPLE:       # (theirs come from their commander)
		if Contacts.open(reg) and int(Contacts.state(reg).best) >= Contacts.TRUSTED:
			Regiments.meet(reg, true)
	Finds.sync()
	return _meet("77")


func toggle() -> void:
	visible = not visible
	if visible:
		move_to_front()
		_status.text = "" if Game.phase == "campaign" else "Start or continue a campaign first: most of these need one."
		_speed_btn.text = "SPEED: %s" % Game.speed_name()


func _tool_board(what: String) -> void:
	Trophies.try_out(what)
	Game.changed.emit()


func _section(parent: Control, title: String, items: Array) -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	parent.add_child(box)
	box.add_child(UITheme.label(title, 14, UITheme.BLUE))
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 8)
	box.add_child(flow)
	for it in items:
		var fn: Callable = it[1]
		# (a fourth entry of true: the button works without a running campaign)
		var anywhere: bool = it.size() > 3 and bool(it[3])
		var b := UITheme.button(it[0], func(): _run(fn, anywhere))
		b.custom_minimum_size = Vector2(205, 40)
		b.set_meta("help", it[2])
		b.tooltip_text = it[2]
		flow.add_child(b)


func _run(fn: Callable, anywhere := false) -> void:
	if Game.phase != "campaign" and not anywhere:
		_status.text = "Needs a running campaign."
		return
	var res = fn.call()
	_status.text = String(res) if res != null else "Done."
	if Game.phase == "campaign":
		Game.queue_save()
		Game.changed.emit()


# ---------------------------------------------------------------- free roam

func _free_roam() -> String:
	var told := []
	free_roam_requested.emit(told)
	return String(told[0])


func _own_campaign() -> String:
	var told := []
	own_campaign_requested.emit(told)
	return String(told[0])


func _free_mission(kind: String) -> String:
	var told := []
	free_mission_requested.emit(kind, told)
	return String(told[0])


func _name_of(pid: String) -> String:
	for p in Galaxy.PLANETS:
		if p.id == pid:
			return String(p.name)
	return pid


# ---------------------------------------------------------------- helpers

func _ships() -> Array:
	return Game.armies.filter(func(a): return a.faction == Game.REPUBLIC and String(a.get("ship", "")) != "")


func _clones() -> Array:
	var out := []
	for a in Game.armies:
		if a.faction != Game.REPUBLIC:
			continue
		for sq in a.squads:
			for t in sq.troopers:
				if not t.get("hero", false) and not t.get("droid", false):
					out.append({"t": t, "sq": sq, "a": a})
	return out


func _my_worlds() -> Array:
	return Game.planets.keys().filter(func(pid): return Game.planets[pid].owner == Game.REPUBLIC \
		and Game.planets[pid].get("kind", "") != "station")


# ---------------------------------------------------------------- events

func _speed() -> String:
	Game.set_speed(Game.speed % (Game.SPEEDS.size() - 1) + 1)
	_speed_btn.text = "SPEED: %s" % Game.speed_name()
	return "War clock: %s (%d game seconds a second)." % [Game.speed_name().to_lower(), int(Game.SPEEDS[Game.speed])]


func _skip(secs: float) -> String:
	Game.skip_clock(secs)
	Game.catch_up()
	return "Skipped %s." % GS.duration_text(secs)


func _droid_raid() -> String:
	var worlds := _my_worlds().filter(func(pid):
		return Game.enemies_at(pid).is_empty() and Game.armies_at(pid, Game.REPUBLIC).any(func(a): return Game.fit_count(a) > 0))
	if worlds.is_empty():
		return "No world of yours has fit troops on the ground to defend it."
	var pid: String = worlds[randi() % worlds.size()]
	var d: Dictionary = Game.add_army(Game.make_droid_army(2), Game.CIS, pid)
	d.name = "Droid raiders"
	Game.hold = true
	Game.contact.emit([pid])
	return "Droids are landing on %s!" % Game.planets[pid].name


func _offensive() -> String:
	Game._plan_offensive()
	if Game.ai_op.is_empty():
		return "The droids found nothing to attack."
	Game.ai_op.launch = Game.turn
	Game.catch_up()
	return "Offensive launched from %s towards %s." % [Game.planets[Game.ai_op.get("staging", "")].name if Game.ai_op.has("staging") else "their worlds",
		Game.planets[Game.ai_op.get("target", "")].name if Game.ai_op.has("target") else "you"]


func _trouble() -> String:
	var w := _my_worlds()
	if w.is_empty():
		return "You don't hold any worlds."
	Game.econ._trouble(Game.planets[w[randi() % w.size()]])
	return "Trouble stirred up (see the message)."


func _break() -> String:
	for pid in _my_worlds():
		var s: Dictionary = Game.econ._random_building(Game.planets[pid])
		if not s.is_empty():
			s.broken = true
			s.cond = 0.0
			return "The %s on %s broke down." % [Game.BUILDINGS[s.kind].name, Game.planets[pid].name]
	return "No building with upkeep to break."


func _cycle_fleet() -> String:
	_fleet = (_fleet + 1) % TEST_FLEETS.size()
	_fleet_btn.text = "FLEET: %s" % String(TEST_FLEETS[_fleet].name).to_upper()
	return "Test fleet: %s (%s)." % [TEST_FLEETS[_fleet].name, ", ".join(TEST_FLEETS[_fleet].ships)]


func _cycle_terrain() -> String:
	_terrain = (_terrain + 1) % TEST_TERRAIN.size()
	_terrain_btn.text = "TERRAIN: %s" % String(TEST_TERRAIN[_terrain][1]).to_upper()
	return "Test battles: %s." % String(TEST_TERRAIN[_terrain][1]).to_lower()


## Space battle skies: the world's own, then each painting in turn.
func _cycle_sky() -> String:
	var order: Array = [""] + SpaceSkies.SKIES.keys()
	SpaceSkies.force = order[(order.find(SpaceSkies.force) + 1) % order.size()]
	var label: String = "The world's own" if SpaceSkies.force == "" else String(SpaceSkies.SKIES[SpaceSkies.force].name)
	_sky_btn.text = "SKY: %s" % label.to_upper()
	return "Space battles: %s sky." % label.to_lower()


# ---- orbital defences

func _orbital_research() -> String:
	var n := 0
	for id in Research.NODES:
		if Research.NODES[id].branch == "orbital" and not Game.lab.is_done(id):
			Game.lab_state.done[id] = true
			for m in Research.NODES[id].gives:
				Game.lab.learn(m)
			n += 1
	Game.changed.emit()
	return "%d Orbital projects researched." % n if n > 0 else "The Orbital branch is already done."


func _orbital_build() -> String:
	var list: Array = Game.orbitals(Game.HOME)
	var want := ["sat", "mines", "platform", "comsat"]
	for i in mini(list.size(), want.size()):
		list[i] = {"kind": want[i], "hull": 1.0, "ready_at": Game._now() - 1.0}
	Game.changed.emit()
	return "Orbital defences in service over %s." % Game.planets[Game.HOME].name


func _orbital_cannon() -> String:
	var p: Dictionary = Game.planets[Game.HOME]
	if p.get("slots", []).any(func(sl): return sl.kind == "ioncannon"):
		return "Your home world already has a Planetary Ion Cannon."
	for sl in p.get("slots", []):
		if sl.get("unlocked", false) and String(sl.kind) == "":
			sl.kind = "ioncannon"
			sl.cond = 100.0
			Game.changed.emit()
			return "Planetary Ion Cannon built on %s." % p.name
	return "No free building slot on %s." % p.name


func _orbital_raid() -> String:
	var pid: String = Game.HOME
	if Game.battles.has(pid):
		return "There's already a battle over %s." % Game.planets[pid].name
	var a: Dictionary = Game.add_army({"name": "Separatist Raiders", "squads": [],
		"ships": [{"kind": "munificent"}, {"kind": "munificent"}, {"kind": "vulture"}, {"kind": "vulture"}]}, Game.CIS, pid)
	Game._enemy_arrives(a, [])
	if Game.battles.has(pid):
		return "Raiders over %s! The battle is on." % Game.planets[pid].name
	return "Raiders arrived over %s, but nothing there can fight them in space (no ships of yours, no orbital defences)." % Game.planets[pid].name


## Hunker's calls and orbital support.
func _dev_call() -> String:
	var HK := preload("res://scripts/space/hunker_calls.gd")
	for key in Game.battles:
		var b: Dictionary = Game.battles[key]
		if b.get("kind", "") == "pirate" or String(b.get("over", "")) != "":
			continue
		if b.has("call"):
			return "Hunker is already waiting on a call over %s. His call at the holotable (or the comlink) opens it." % b.label
		for id in HK.ORDER:
			if id in b.get("calls_done", []):
				continue
			if Game.space.raise_call(b, id):
				return "Hunker on the radio over %s: %s." % [b.label, HK.shown(b.call).title]
		b.calls_done = []
		return "Nothing new fits the battle over %s right now. Try again in a moment." % b.label
	return "Needs a running space battle. Try Space battle or a Space test first."


func _dev_relief() -> String:
	for a in _ships():
		if Game.in_transit(a) or not Game.planets.has(a.planet):
			continue
		var pid: String = a.planet
		if Game.planets[pid].owner != Game.CIS or Game.battles.has(pid):
			continue
		Game._plan_relief(pid, true)
		var why: String = Game._launch_relief(pid, true)
		if why != "":
			return why
		if Game.battles.has(pid):
			return "A relief fleet is over %s! The battle is on, and the ground fight carries on underneath." % Game.planets[pid].name
		return "A relief fleet reinforced %s." % Game.planets[pid].name
	return "Needs a ship of yours in orbit over a Separatist world with no space battle running (win the space stage of a siege first)."


# ---------------------------------------------------------------- the first mission and Kamino

func _dev_resupply() -> String:
	if not Prologue.step() in ["foothold", "runner"]:
		return "Only in the first mission, after the outpost and before the supply shuttle lands (now: %s)." % _step_name()
	var s := Prologue.state()
	s.intel = true
	s.built = true
	s.called = true
	s.due = ""
	Prologue.arrivals()
	Game.queue_save()
	return "The supply shuttle has been and gone: Halves, Dumpling and the resupply are here, and the Steadfast waits. Talk to Sgt. Hunker (or press the button on the mission list) to take back the sky."


func _dev_sky() -> String:
	if not Prologue.step() in ["skies", "space"]:
		return "Only in the first mission with the Steadfast at Anaxes (now: %s). Use Resupply now first." % _step_name()
	Prologue.start_space()
	var b: Dictionary = Game.battles.get(Prologue.HOME, {})
	var guard := 0
	while not b.is_empty() and String(b.over) == "" and guard < 2000:
		Game.space.step(b, 20.0)
		b.last += 20.0
		guard += 1
	if not b.is_empty():
		Game.space._finish(b)
	Prologue.tick()
	Game.changed.emit()
	return "The sky over Anaxes is yours. %s" % ("Their frigate is adrift: answer Hunker's call at the holotable or on the comlink." if Prologue.step() == "board" else "Nothing was left to board.")


func _dev_attack() -> String:
	var st := Prologue.step()
	if st in ["board", "space", "skies"]:
		return "Win the sky and deal with the frigate first (now: %s)." % _step_name()
	if st == "noticed":
		Prologue.dig_in()
	if Prologue.step() != "dig_in":
		return "Only while Anaxes digs in for the retaliation (now: %s)." % _step_name()
	Prologue.state().attack_at = Game._now()
	return "Close this menu: the fleet from %s arrives and the defence lesson starts." % String(Game.flags.get("retaliate_from", "their nearest world"))


func _dev_free() -> String:
	if not Prologue.active():
		return "The first mission is already over."
	if Prologue.step() in ["rescue", "setup", "sabotage", "outpost", "foothold", "runner"]:
		return "Use Resupply now first (now: %s)." % _step_name()
	var ret := Prologue._retaliation()
	if not ret.is_empty():
		Game.armies.erase(ret)
	Game.battles.erase(Prologue.HOME)
	for d in Game.derelicts(Prologue.HOME).duplicate():
		d.first = false      # (she'd have to be boarded: Game.must_board)
		Game.strip_prize(d)
	Prologue._set_due("free")
	Game.changed.emit()
	return "Close this menu: the closing scene plays, then the war begins."


func _dev_paint() -> String:
	if bool(Game.flags.get("fifth_repaint", false)):
		Game.flags.erase("fifth_repaint")
		Game.flags.erase("memorial_paint")
		return "The crew's paint is OFF: Vale, Chime and Cider in regular 77th Expeditionary Fleet armour, as before the supplies came in."
	Prologue.repaint()
	return "The crew's paint is ON: Vale, Chime and Cider wear their marks for the 77th Expeditionary Fleet and will tell you why."


func _dev_array() -> String:
	if not Kamino.used():
		return "A tracker campaign gets its clones from your tracker, not Kamino."
	var s := Kamino.state()
	s.array = "online"
	Game.changed.emit()
	return "The long-range array is online. Open Chime's holonet office: the Kamino page is there."


func _dev_clones() -> String:
	if not Kamino.used():
		return "A tracker campaign gets its clones from your tracker, not Kamino."
	var s := Kamino.state()
	s.array = "online"
	s.waiting = Kamino.waiting() + 4
	Kamino.tick(Game._now())
	Game.changed.emit()
	return "Four troopers are waiting on Kamino (%d in all). Send any ship there." % Kamino.waiting()


func _step_name() -> String:
	return {"": "the first mission is over", "rescue": "the opening story", "setup": "aboard the Bastion",
		"sabotage": "the Bastion's sabotage", "outpost": "the outpost battle", "runner": "the supply shuttle is on her way",
		"noticed": "they noticed: the scene is due", "dig_in": "digging in for the retaliation", "defend": "the defence lesson is running", "foothold": "holding the outpost",
		"skies": "the Steadfast is here", "space": "the space tutorial is running", "board": "their frigate is adrift",
		"free": "the closing scene is due"}.get(Prologue.step(), Prologue.step())


## Part 6: leaves a crippled ship adrift where a detachment of yours can reach her.
func _dev_derelict(kind: String, with_admiral: bool) -> String:
	var pid: String = Game.HOME
	for a in _ships():
		if not Game.in_transit(a) and Game.planets.has(a.planet) and not a.get("squads", []).is_empty():
			pid = a.planet
			break
	var admiral := ""
	if with_admiral:
		for adm in Admirals.LIST:
			if not Game.admirals.has(adm.id):
				admiral = adm.id
				break
	var d: Dictionary = Game.add_derelict({"pid": pid}, {"kind": kind, "flag": with_admiral}, admiral, "guns")
	Game.changed.emit()
	Game.prize_adrift.emit(pid)
	return "The %s is adrift over %s%s. Close this menu: Hunker is on the line (or answer his call at the holotable)." % [
		Game.prize_title(d), Game.planets[pid].name, ", %s aboard" % String(d.leader.name) if d.has("leader") else ""]


func _dev_prize_expire() -> String:
	var all: Array = Game.derelicts()
	if all.is_empty():
		return "Nothing is adrift. Use Ship adrift first."
	for d in all:
		d.until = Game._now()
	Game._run_prizes()
	Game.changed.emit()
	return "Time ran out on %d ship%s. Check the radio log for what Hunker did with them." % [all.size(), "" if all.size() == 1 else "s"]


func _dev_shield() -> String:
	for pid in Game.planets:
		var p: Dictionary = Game.planets[pid]
		if not p.get("planet_shield", false) or not Game.hostile(p.owner):
			continue
		if Game.orbit_state(pid).state != "ours":
			continue
		p.shield_cut_at = Game._now()
		Game._run_shield_cuts()
		Game.changed.emit()
		return "The fleet has cut through the shield over %s." % p.name
	return "Needs your ships holding the orbit of a Separatist world whose planetary shield is still up."


## Chime, the Senate and the envoy, for real in the campaign: takes your first
## Venator away, which calls the council.
func _dev_lose_venator() -> String:
	for a in Game.armies.duplicate():
		if a.faction == Game.REPUBLIC and a.get("ship", "") == "venator":
			Envoy.state().venators[str(a.id)] = String(a.name)
			Game.armies.erase(a)
			Envoy.tick(Game._now(), false)
			Game.changed.emit()
			return "%s is gone. Commander Minks wants everyone in the hub: click him." % a.name
	Envoy.state().council = "due"
	Envoy.state().lost_ship = "Steadfast"
	Game.changed.emit()
	return "No Venator left to lose, so the council is just called. Click Commander Minks."


func _dev_hurt_venator() -> String:
	for a in Game.armies:
		if a.faction == Game.REPUBLIC and a.get("ship", "") == "venator":
			a.hull = SpaceStats.max_hull(a) * 0.25
			Envoy.tick(Game._now(), false)
			Game.changed.emit()
			if String(Envoy.state().council) == "due":
				return "%s is down to a quarter of her hull. Commander Minks wants everyone in the hub: click him." % a.name
			return "%s is down to a quarter of her hull (the council has already happened)." % a.name
	return "You have no Venator to wreck."


func _dev_support() -> String:
	Senate.add(20, "Developer menu")
	Game.changed.emit()
	return "Senate support is %d (%s)." % [Senate.support(), Senate.standing()]


func _dev_envoy_arrive() -> String:
	var s := Envoy.state()
	if String(s.state) == "home":
		if not Envoy.unlocked():
			s.council = "done"
			s.promoted = true
		Envoy.send("coruscant", "freighter")
	if String(s.state) == "out":
		s.ship_id = -1
		s.arrive_at = 0.0
		Envoy.tick(Game._now(), false)
	return "Chime is at %s: the requisition office is open (Chime's office, Requisitions)." % Game.planets[Envoy.dest()].name if Envoy.there() else "Chime isn't on his way anywhere."


func _dev_orders_now() -> String:
	var n: int = Envoy.state().get("orders", []).size()
	for o in Envoy.state().get("orders", []):
		o.ready_at = 0.0
	Envoy.tick(Game._now(), false)
	return "%d order%s delivered." % [n, "" if n == 1 else "s"]


func _dev_envoy_home() -> String:
	var s := Envoy.state()
	if String(s.state) == "home":
		return "Chime is already home."
	s.state = "back"
	s.ship_id = -1
	s.back_at = 0.0
	Envoy.tick(Game._now(), false)
	return "Chime is back in the hub."


func _dev_campaigns_now() -> String:
	var n := 0
	for pid in Holonet.running():
		var c: Dictionary = Game.planets[pid].campaign
		c.until = 0.0
		c.next_at = 0.0
		n += 1
	Holonet.tick(Game._now(), false)
	return "%d campaign%s finished." % [n, "" if n == 1 else "s"]


## Switches the gunship ride before a ground battle between the full one and the
## classic one.
func _dev_ride() -> String:
	var classic := CineLaat.style() != "classic"
	CineLaat.set_style("classic" if classic else "full")
	if classic:
		return "Gunship ride: CLASSIC. The v0.46.3 ride, and the gunship flies over the field as it did."
	return "Gunship ride: NEW. Lock and load on the way down; on the map the clones jump out and run to their places."


## The weather on the gunship ride: each world's own, then every sky in turn, on
## any world.
func _dev_look() -> String:
	var order: Array = [""] + CineWeather.names()
	CineWeather.force = String(order[(order.find(CineWeather.force) + 1) % order.size()])
	if CineWeather.force == "":
		return "Ride weather: EACH WORLD'S OWN again."
	var n := order.find(CineWeather.force)
	return "Ride weather: %s (%d of %d), on every world until you switch back. Start a ground battle or a TEST BATTLE to see it." % [
		String(CineWeather.look(CineWeather.force).title).to_upper(), n, order.size() - 1]


func _open_music() -> String:
	DirAccess.make_dir_recursive_absolute("user://music")
	var dir := ProjectSettings.globalize_path("user://music")
	OS.shell_open(dir)
	return "Your music folder: %s\nDrop in music_hub.mp3 (or .ogg / .wav), then Reload music. You can also use the local_music folder next to project.godot.\nWhich track plays where: data/music.json." % dir


func _reload_music() -> String:
	Sfx.reload_music()
	var mine := Sfx.local_music_path(Sfx._music_name)
	return ("Playing your file: %s" % mine) if mine != "" else "Playing the game's own track (%s). No file of yours for it yet." % Sfx._music_name


## High Command directives: offer one now, or finish / fail the accepted ones
## (for real, in the campaign).
func _directive(id: String, what: String) -> String:
	var out := []
	for o in Directives.OFFICERS:
		if id != "" and o != id:
			continue
		var d := Directives.of(o)
		var who := String(Cast.info(o).name)
		match what:
			"offer":
				if d.state != "idle":
					out.append("%s already has \"%s\" (%s)." % [who, Directives.title(d), d.state])
					continue
				d.next_at = Game._now()
				Directives._offer(o, d)
				out.append("%s: %s" % [who, Directives.title(d)] if d.state == "offer" else "%s has nothing that fits right now." % who)
			"done":
				if d.state == "active":
					out.append("Done: %s" % Directives.title(d))
					Directives._done(o, d)
			"fail":
				if d.state == "active":
					out.append("Failed: %s" % Directives.title(d))
					d.ends_at = Game._now()
					Directives._fail(o, d)
	Game.changed.emit()
	return "\n".join(out) if not out.is_empty() else "No accepted directive. Open High Command at the holotable and accept one first."


func _space_test(tier: String) -> String:
	var worlds: Array = Game.planets.keys().filter(func(pid): return Game.planets[pid].owner == Game.CIS and Game.planets[pid].get("kind", "") != "station")
	var core: Array = worlds.filter(func(pid): return pid in Galaxy.cis_core_ids() or pid in Galaxy.STRONGHOLDS)
	if tier == "heavy" and not core.is_empty():
		worlds = core
	elif worlds.size() > core.size():
		worlds = worlds.filter(func(pid): return not core.has(pid))
	if worlds.is_empty():
		return "No Separatist world to test against."
	var pid: String = worlds.pick_random()
	Game.space.start_test(pid, TEST_FLEETS[_fleet].ships, tier, TEST_TERRAIN[_terrain][0])
	hide()
	space_test_requested.emit.call_deferred()
	return "Test battle over %s (%s defences)." % [Game.planets[pid].name, tier]


## The droid admirals' threats, one after the other.
func _threat_test() -> String:
	var ids := Threats.LINES.keys()
	var id: String = ids[_threat % ids.size()]
	_threat += 1
	var pid := String(Admirals.by_id(id).home)
	if pid == "":
		pid = "utapau"
	var b: Dictionary = Game.space.start_test(pid, TEST_FLEETS[_fleet].ships, "heavy", TEST_TERRAIN[_terrain][0])
	b.admiral = id
	for u in b.units:
		if u.has("admiral"):
			u.admiral = id
	hide()
	space_test_requested.emit.call_deferred()
	return "%s is on the air over %s." % [Admirals.by_id(id).name, Game.planets[pid].name]


func _space_battle() -> String:
	var ships := _ships().filter(func(a): return not Game.in_transit(a))
	if ships.is_empty():
		return "You need a ship that isn't travelling."
	var pid: String = ships[0].planet
	if Game.battles.has(pid):
		return "There's already a battle over %s." % Game.planets[pid].name
	var p: Dictionary = Game.planets[pid]
	if Game.enemy_ships_at(pid).is_empty():
		# A raiding fleet (warships only, no troops) jumps in.
		Game.add_army({"name": "Separatist Raiders", "squads": [],
			"ships": [{"kind": "munificent"}, {"kind": "vulture"}, {"kind": "vulture"}]}, Game.CIS, pid)
	Game._begin_space(pid, "siege" if p.owner != Game.REPUBLIC else "defence")
	return "Separatist ships over %s!" % p.name


func _pods_live() -> String:
	for key in Game.battles:
		var b: Dictionary = Game.battles[key]
		for u in b.units:
			if u.side != Game.REPUBLIC or not u.has("army_id") or u.hull <= 0.0 or u.get("gone", false):
				continue
			var a := Game.army_by_id(u.army_id)
			if a.is_empty() or a.get("ship", "") == "mixoo" or a.squads.is_empty():
				continue
			u.hull = 0.0
			Game.space._destroyed(b, u)
			return "%s is lost over %s. Escape pods away!" % [a.name, b.label]
	return "Needs a running space battle with one of your crewed ships (not Mixoo-1). Try Space battle first."


func _pods(captured: bool) -> String:
	var src := _ships().filter(func(a): return not a.squads.is_empty())
	if src.is_empty():
		return "None of your ships has a squad aboard."
	var a: Dictionary = src[0]
	var sq: Dictionary = a.squads.pop_front()
	var worlds: Array = Game.planets.keys().filter(func(pid): return Game.planets[pid].owner == Game.CIS) if captured else _my_worlds()
	if worlds.is_empty():
		a.squads.push_front(sq)
		return "No world to land on."
	var pid: String = worlds[randi() % worlds.size()]
	Game.pods_landed({"pid": pid}, {"squad": sq.name, "troopers": sq.troopers, "phase": sq.get("phase", ""), "spare": sq.get("spare", false)})
	return "%s's escape pods came down on %s." % [sq.name, Game.planets[pid].name]


func _pirates(kind: String) -> String:
	var ships := _ships()
	if ships.is_empty():
		return "You need a ship."
	var a: Dictionary = ships[0]
	if Game.encounters.any(func(e): return e.army_id == a.id):
		return "%s is already dealing with someone." % a.name
	if kind == "interdict":
		a.interdicted = true
	Game._new_encounter(a, kind)
	return "%s is being hailed." % a.name


func _searched() -> String:
	var ships := _ships().filter(func(a): return not Game.in_transit(a))
	if ships.is_empty():
		return "You need a ship that isn't travelling."
	var a: Dictionary = ships[0]
	a.hop = int(a.get("hop", 1)) + 6
	var text := "%s was stopped and searched at %s! An hour lost." % [a.name, Game.planets[a.planet].name]
	if not a.get("modules", []).is_empty() and not Game.ship_has(a, "smuggler_hold"):
		text += " They took her %s." % Galaxy.module_name(Game.fittings.confiscate(a)).to_lower()
	Game._report(text)
	return text


func _xp() -> String:
	var n := 0
	for c in _clones():
		Game.award_xp(c.t, 5, true)
		while not RankRules.seasoned(c.t):      # (a private needs the battles too)
			Game.log_fight(c.t, Game.HOME, true, 0, false)
		n += 1
	RankRules.settle()
	return "%d clones got 5 XP." % n


func _new_men() -> String:
	if not Kamino.used():
		return "A tracker campaign gets its clones from your tracker, not Kamino."
	for a in _ships():
		var n := mini(4, Game.ship_capacity(a) - Game.army_size(a))
		if n <= 0:
			continue
		var sq: Dictionary = Game.reserves_of(a)
		var came := []
		for i in n:
			came.append(Kamino.fresh_clone())
			sq.troopers.append(came[-1])
		Game._tag(sq)
		Game._reserves_last(a)
		Kamino.shuttle_in(a, came)
		Game.changed.emit()
		return "%d unassigned privates aboard %s, in the reserves." % [n, a.name]
	return "No ship has room."


## Miasma Company to try out: ordinary men on your roster, dressed as the six
## of them. The story's own will be something else.
func _miasma() -> String:
	var here := _clones().filter(func(c): return c.t.has("tries"))
	if not here.is_empty():
		for c in here:
			c.sq.troopers.erase(c.t)
		Game.changed.emit()
		return "Miasma Company has left."
	for a in _ships():
		if Game.ship_capacity(a) - Game.army_size(a) < Cast.MIASMA.size():
			continue
		Regiments.meet("83", true)
		Cast.meet(Cast.MIASMA)
		var sq: Dictionary = Game.reserves_of(a)
		for id in Cast.MIASMA:
			var ci := Cast.info(id)
			var t := {"name": Cast.surname(id), "num": CloneNames.number(), "rank": String(ci.rank), "role": String(Classes.info(ci.cls).role), "cls": String(ci.cls),
				"reg": "83", "tries": id}
			t.body = Bodygroups.defaults_for(t, String(ci.kit))
			t.body.merge(ci.body, true)
			t.body.armour = String(ci.kit)
			sq.troopers.append(t)
		Game._tag(sq)
		Game._reserves_last(a)
		Game.changed.emit()
		return "Creed, Hex, Litmus, Acrid, Moth and Flamsley are aboard %s, in the reserves." % a.name
	return "No ship has room for %d." % Cast.MIASMA.size()


func _new_men_fight(kills: int) -> String:
	var men := RankRules.men().filter(RankRules.unassigned)
	if men.is_empty():
		return "Nobody is unassigned. \"4 new men aboard\" gets you some."
	for t in men:
		Game.log_fight(t, Game.HOME, true, kills, false)
	RankRules.settle()
	Game.changed.emit()
	var new_ones := RankRules.newcomers()
	if new_ones.is_empty():
		return "Battles now: %s" % ", ".join(men.map(func(t): return "%s %d of %d" % ([t.name] + RankRules.battles(t))))
	promotion_requested.emit(new_ones.map(func(t): return [t, Ranks.UNASSIGNED]))
	return "Joined: %d, %s" % [new_ones.size(), Regiments.title(Regiments.HOME)]


func _first_carrier() -> Dictionary:
	for a in _ships():
		if Game.space.is_carrier(a.ship):
			return a
	return {}


func _add_pilots() -> String:
	var a := _first_carrier()
	if a.is_empty():
		return "You need a Venator or a command ship."
	var sq: Dictionary = Game.make_clone_squad()
	sq.name = "Test pilots"
	sq.troopers = sq.troopers.slice(0, 4)
	for t in sq.troopers:
		t.role = "Pilot"
	Game._tag(sq)
	a.squads.append(sq)
	Game.changed.emit()
	return "Four pilots boarded %s. Assign them under Fighters on her page." % a.name


## Two Military Police on guard in the brig, if there's nobody: men you have, or
## two new ones.
func _staff_brig() -> String:
	Works.finish("brig", true)
	if Brig.working():
		return "On guard: %s, Military Police %d." % [Brig.squad().get("name", "Coruscant Guard"), Brig.watch()]
	var ship := Game.mixoo_ship()
	if ship.is_empty():
		return "No Mixoo-1 in this campaign."
	Handbooks.open("mp", true)
	var sq := Brig.squad()
	if sq.is_empty():
		sq = Game.new_team(ship)
		sq.duty = Brig.DUTY
	while Game.patrol_mps(sq) < Brig.LEAST:
		sq.troopers.append({"name": CloneNames.roll(), "num": CloneNames.number(), "rank": "private", "role": "", "cls": "mp", "reg": Regiments.HOME, "knows": ["mp"]})
	Game._tag(sq)
	Game.changed.emit()
	return "On guard: %s, two new men." % sq.name


func _brig_floor() -> String:
	Works.finish("brig", true)
	var up: Array = (Game.flags.get("brig_up", []) as Array).duplicate()
	if Brig.has("floor"):
		up.erase("floor")
	else:
		up.append("floor")
	Game.flags["brig_up"] = up
	Game.changed.emit()
	return "Cells in the brig: %d." % Brig.cells()


func _capture_admiral() -> String:
	Works.finish("brig", true)
	for adm in Admirals.LIST:
		if not Game.admirals.has(adm.id):
			Game.admirals[adm.id] = "captured"
			Game.admiral_grudge[adm.id] = {"how": "fighters", "at": "the dev menu"}
			Game.changed.emit()
			Game.prisoner_taken.emit(adm.id)
			return "%s is in your brig." % adm.name
	return "No admirals left to capture."


func _grudge() -> String:
	var n := 0
	for adm in Admirals.LIST:
		if not Game.admirals.has(adm.id):
			Game.admiral_grudge[adm.id] = {"how": "fighters", "at": "the dev menu"}
			n += 1
	Game.changed.emit()
	return "%d admirals now expect your fighters." % n


func _wing_xp() -> String:
	var a := _first_carrier()
	if a.is_empty():
		return "You need a Venator or a command ship."
	var w: Dictionary = Game.wing_of(a)
	w.xp = int(w.get("xp", 0)) + 5
	Game.wing_callsign_check(a)
	Game.changed.emit()
	return "%s: %d XP (%s)." % [Game.space.wing_title(w), int(w.xp), Game.space.wing_rank(int(w.xp))]


func _finish_research() -> String:
	var act: Dictionary = Game.lab.active()
	if act.is_empty():
		var best := ""
		for id in Research.NODES:
			if not Game.lab.is_done(id) and Research.NODES[id].needs.all(func(n): return Game.lab.is_done(n)):
				if best == "" or int(Research.NODES[id].credits) < int(Research.NODES[best].credits):
					best = id
		if best == "":
			return "Everything is researched."
		Game.lab_state.active = {"id": best, "started": GS._now() - 10.0, "ends": GS._now() - 1.0, "credits": 0, "supplies": 0}
	else:
		act.ends = GS._now() - 1.0
	Game.lab.tick(GS._now())
	Game.changed.emit()
	return String(Game.intel[0].text)


func _all_plans() -> String:
	for id in Research.NODES:
		Game.lab_state.done[id] = true
	for mid in Galaxy.MODULES:
		Game.lab_state.known[mid] = true
	Game.lab_state.active = {}
	Game.changed.emit()
	return "Every project done, the plans for everything held."


func _fit_out() -> String:
	var ships := _ships()
	if ships.is_empty():
		return "You have no ship."
	var a: Dictionary = ships[0]
	for fam in ["turbolaser", "shield", "medbay"]:
		Game.fittings._put(a, fam, Fittings.levels(fam))
	Game.changed.emit()
	return "%s: level 3 turbolasers, level 3 shields and a med bay." % a.name


func _add_lab() -> String:
	var p: Dictionary = Game.planets[Game.HOME]
	if p.get("slots", []).any(func(sl): return sl.kind == "lab"):
		return "Your home world already has a Research Station."
	for sl in p.get("slots", []):
		if sl.get("unlocked", false) and String(sl.kind) == "":
			sl.kind = "lab"
			sl.cond = 100.0
			Game.changed.emit()
			return "Research Station built on %s." % p.name
	return "No free building slot on %s." % p.name


func _damage_ships() -> String:
	var n := 0
	for a in Game.armies:
		if a.faction == Game.REPUBLIC and a.has("ship"):
			a.hull = SpaceStats.max_hull(a) * 0.35
			a.erase("repair")
			n += 1
	Game.changed.emit()
	return "%d ships are down to 35%% hull." % n


func _wound() -> String:
	var ok := _clones().filter(func(c): return not c.t.get("wounded", false))
	if ok.is_empty():
		return "Nobody healthy to wound."
	var c: Dictionary = ok[randi() % ok.size()]
	c.t.wounded = true
	c.t.scarred = true
	return "%s is wounded." % c.t.name


func _kia() -> String:
	var all := _clones()
	if all.is_empty():
		return "No clones."
	var c: Dictionary = all[randi() % all.size()]
	c.sq.troopers.erase(c.t)
	c.a.squads = c.a.squads.filter(func(s): return not s.troopers.is_empty())
	var pid: String = c.a.get("planet", Game.HOME)
	Game._killed(c.t, pid)
	return "%s was killed in action." % c.t.name


func _names() -> String:
	var regs := ["unassigned", "38", "91", "100", "50", "496", "77", "83"]
	for i in 12:
		var n := Game.fallen.size()
		var reg: String = regs[n * 3 % regs.size()]
		var t := {"name": CloneNames.NICKNAMES.pick_random(), "num": CloneNames.number(), "rank": ["private", "private", "corporal", "private", "sergeant"][n % 5], "role": "", "reg": reg, "uid": 900000 + n,
			"battles": [], "fell": {"at": Time.get_unix_time_from_system(), "p": Game.place_name(Game.planets.keys().pick_random()), "turn": Game.turn}}
		if reg == "unassigned":
			t.unassigned = true
		else:
			t.body = {"armour": reg + "_trooper"}
		Game.fallen.push_front(t)
	Game.changed.emit()
	return "Fallen: %d" % Game.fallen.size()


func _joke() -> String:
	Works.finish("mess", true)
	if Game.mourning() != "":
		return "The ship is in mourning: nobody laughs now."
	var told := []
	joke_requested.emit(told)
	return "Close this menu: %s, in the mess." % told[0] if not told.is_empty() and told[0] != "" else "Nobody's about to tell one."


func _works_room(id: String) -> String:
	if Works.state().is_empty():
		Game.flags.works = {"shut": [], "wrecks": int(Works.JOBS.range.wrecks)}
	if Works.closed(id):
		Works.finish(id, true)
		return "%s: open." % Works.JOBS[id].name
	(Works.state().shut as Array).append(id)
	Game.changed.emit()
	return "%s: closed." % Works.JOBS[id].name


func _works_done() -> String:
	var id := String(Works.job().get("id", ""))
	if id == "":
		return "No job is running."
	Works.finish(id)
	return "%s: finished." % Works.JOBS[id].name


func _works_wreck() -> String:
	if Works.state().is_empty():
		return "This campaign has every room already."
	Works.state().wrecks = int(Works.state().get("wrecks", 0)) + 1
	Game.changed.emit()
	return "Droid wrecks: %d." % Works.state().wrecks


func _cards() -> String:
	if Game.mourning() != "":
		return "The ship is in mourning: nobody plays now."
	Works.finish("mess", true)
	cards_requested.emit()
	return "Close this menu: you're at the card table."


func _copilot() -> String:
	copilot_requested.emit()
	return "Close this menu: you're in the cockpit."


func _moves(which: String) -> String:
	hide()
	moves_requested.emit(which)
	return ""


func _range() -> String:
	Works.finish("range", true)
	range_requested.emit()
	return "Close this menu: you're at the firing range."


func _heal() -> String:
	var n := 0
	for c in _clones():
		if c.t.get("wounded", false):
			c.t.erase("wounded")
			c.t.erase("in_infirmary")
			n += 1
	return "%d clone%s patched up." % [n, "" if n == 1 else "s"]


func _docks() -> String:
	var before := Game.arrivals.size()
	for k in 60:
		for pid in Game.planets:
			for s in Game.planets[pid].get("slots", []):
				if s.has("ready_at"):
					s.ready_at = 0.0
				for pt in s.get("patients", []):
					if typeof(pt) == TYPE_DICTIONARY and pt.has("ready_at"):
						pt.ready_at = 0.0
		if not Game._run_buildings():
			break
	return "Docks and infirmaries finished. %d arrivals delivered." % (before - Game.arrivals.size())


func _cash() -> String:
	Game.credits[Game.REPUBLIC] += 1000
	return "+1000 credits."


func _supplies() -> String:
	Game.econ.add_supplies(100)
	return "+100 supplies."


func _drop() -> String:
	Game.last_drop_day = "0"
	Game.catch_up()
	return "The daily supply drop came in."


## Fire a transmission with made-up but plausible details. Only the radio:
## nothing in the campaign changes.
func _radio(kind: String) -> String:
	var ships := _ships()
	var ship: String = ships[0].name if not ships.is_empty() else "Mixoo-1"
	var here: String = Game.planets[Game.HOME].name
	var cis := Game.planets.keys().filter(func(id): return Game.planets[id].owner == Game.CIS)
	var foe: String = Game.planets[cis[randi() % cis.size()]].name if not cis.is_empty() else "Geonosis"
	var info := {"ship": ship, "planet": here, "staging": foe, "target": here}
	if kind in ["battle", "scouted"]:
		info.planet = foe
	info.text = "%s: test transmission." % kind
	Game.radio.emit(kind, info)
	return "Transmission sent. Close this menu and zoom in on the map to see it."


func _red_alert() -> String:
	return "Red alert. Close this menu." if ShipAlert.drill() else "Called off."


func _play_radio() -> String:
	Sfx.play("call_in", -3.0)
	return "Radio call played. Fire a transmission above to hear the static under it."


## Your first ship jumps to the edge of the nearest Separatist world.
func _to_edge() -> String:
	var ships := _ships().filter(func(a): return not Game.in_transit(a))
	if ships.is_empty():
		return "No ship to move."
	var a: Dictionary = ships[0]
	var from: Vector2 = Game.planets[a.planet].pos
	var best := ""
	for id in Game.planets:
		var p: Dictionary = Game.planets[id]
		if p.owner != Game.CIS or Game.is_station(id) or Game.battles.has(id):
			continue
		if best == "" or from.distance_to(p.pos) < from.distance_to(Game.planets[best].pos):
			best = id
	if best == "":
		return "No Separatist world left."
	if a.has("fleet"):
		Game.leave_fleet(a)
	a.planet = best
	a.path = []
	for k in ["stance", "waiting", "pending_path", "hop"]:
		a.erase(k)
	Game.changed.emit()
	return "%s is at the edge of %s, awaiting orders. Close this menu and click it." % [a.name, Game.planets[best].name]


## A few things "happen" while you're away, then the catch-up plays.
func _catch_up() -> String:
	var ships := _ships()
	var ship: String = ships[0].name if not ships.is_empty() else "Mixoo-1"
	var here: String = Game.planets[Game.HOME].name
	var names := ["Trooper Brick", "Trooper Lug", "Trooper Patch"]
	for n in names:
		Game.missed_radio.append({"kind": "delivered", "info": {"name": n, "planet": here, "ship": ship, "pid": Game.HOME, "text": "%s has arrived at the %s dock." % [n, here]}})
	Game.missed_radio.append({"kind": "built", "info": {"building": "Barracks", "planet": here, "pid": Game.HOME, "text": "Barracks built on %s." % here}})
	Game.missed_radio.append({"kind": "arrived", "info": {"ship": ship, "planet": here, "pid": Game.HOME, "text": "%s arrived at %s." % [ship, here]}})
	catch_up_requested.emit()
	return "Close this menu: the team catches you up."


func _checkin() -> String:
	Game.story.checkin_at = 0.0
	return "Commander Minks wants a word. He's in the hub."
