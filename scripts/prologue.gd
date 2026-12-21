class_name Prologue
extends RefCounted
## The opening (Casper's chip story, Dec 21; before that the 5th Fleet
## opening of Dec 18). Used by every new campaign, with or without the
## tracker (Casper: "one story for both").
##
## v0.49: it starts aboard the Bastion. story/chip/opening.txt (who you are,
## the chip, the 77th's rescue, High Command's holocall) -> step "setup": the
## hub opens in the Bastion's hangar and you get set up with the crew until
## you tell Commander Minks to begin -> step "sabotage": story/chip/sabotage.txt
## (the Bastion is lost, the visions, Cider's scan and the chip's logo, no
## fuel, down to Anaxes) -> step "outpost" and on as before.
##
## After the intro (story/fifth/intro.txt) and the outpost fight (the ground
## tutorial, battle.gd), the hub opens on a first mission with a checklist:
## hear Lt. Rook's intel, build on the outpost's pad, and have Pte Chime call
## for help on the outpost's long-range tower (story/fifth/comms.txt). Two days
## later the Venator Steadfast arrives with fuel, supplies and two troopers
## from the Corellia garrison (a squad of your own clones in a tracker
## campaign). Sgt Hunker then takes back the sky over Anaxes: the space
## tutorial, with his tips on screen, ends with a crippled Separatist frigate
## to board. Once she's dealt with, Anaxes is free (story/fifth/anaxes_free.txt)
## and the war's clock starts.
##
## While the opening runs the war waits: no war steps, credit drops,
## directives, Senate moods or holonet campaigns (game_state.gd _process and
## catch_up), and ships stay at Anaxes. Buildings and space battles run.
##
## State lives in Game.prologue (saved): {step, intel, built, called, due}.
## step: rescue -> setup -> sabotage -> outpost -> foothold -> skies -> space
## -> board -> free; {} = over. Until the outpost is taken the game's phase
## is still "tutorial" (main.gd resume_opening picks the scene back up).

const HOME := "anaxes"
## What's left of the droid navy over Anaxes (Rook's intel): one frigate to
## board, two vulture wings and a gun platform.
const BLOCKADE := ["munificent", "vulture", "vulture", "platform"]
## The Steadfast's resupply.
const RESUPPLY_SUPPLIES := 60
const RESUPPLY_CREDITS := 150
## The space tutorial runs this much faster than the war's clock (Casper,
## Dec 18: "lets let the space battle take only about 5 minutes"). With AUTO
## on, the fight is about 45 minutes of game time, so 10x is four and a half
## minutes on screen. With AUTO off it is nearly twice that, so after
## SPACE_HURRY seconds on screen the clock runs faster and faster
## (space_speed) and it still ends at about five and a half. The SPEED
## button on the battle map takes over from this the moment you press it.
const SPACE_SPEED := 10.0
const SPACE_HURRY := 240.0
const SPACE_TOP_SPEED := 60.0
const SPACE_TARGET := 300.0   # what the battle map's clock counts down from
## The crippled frigate's droids, as a share of a full garrison: an easy
## first boarding.
const PRIZE_GARRISON := 0.4
## Your ships can't drop below this share of their hull in the space
## tutorial (above the 15% where a captain pulls out of the line).
const SPACE_FLOOR := 0.35
## Casper's two troopers from the Corellia garrison: plain unassigned armour.
## Both are regular troopers (Casper, Dec 18, v0.40.1: "lets get rid of Husk's
## bodygroups, hes just a regular trooper"; he was a sniper in v0.40).
const NEWCOMERS := [
	{"name": "Vulpes", "num": "CT-4417", "rank": "private", "role": "", "reg": "unassigned"},
	{"name": "Husk", "num": "CT-6250", "rank": "private", "role": "", "reg": "unassigned"},
]


static func state() -> Dictionary:
	return Game.prologue


static func step() -> String:
	return String(Game.prologue.get("step", ""))


static func active() -> bool:
	return step() != ""


## A new campaign starts here: the opening story, the Bastion, then the outpost.
static func setup() -> void:
	Game.prologue = {"step": "rescue", "intel": false, "built": false, "called": false, "due": ""}
	# The comms scene tells the two campaigns apart ([jump_if tracker yes ...]).
	Game.flags.tracker = "yes" if Game.json_led else "no"


## The outpost is taken: the Mixoo-1 sets down in the canyon, Anaxes is
## yours to build on, and the first mission begins.
static func outpost_won() -> void:
	var mixoo := Game.mixoo_ship()
	mixoo.planet = HOME
	mixoo.erase("space_pos")
	var p: Dictionary = Game.planets[HOME]
	p.owner = Game.REPUBLIC
	p.defence = 0     # the shipyard's guns are the droids' for now (begin_war)
	p.slots = []
	for i in Game.SLOT_COUNT:
		p.slots.append({"unlocked": i == 0, "kind": ""})
	# Vale and Chime stay in the command hub from now on.
	for sq in mixoo.squads:
		sq.troopers = sq.troopers.filter(func(t): return not String(t.get("cast", "")) in Cast.HUB_ONLY)
	Game.phase = "campaign"
	state().step = "foothold"
	Game._log("Dawnbreaker Company takes a Separatist outpost in the canyons of Anaxes.")
	Game.changed.emit()


## Chime's call got through: two days later the Steadfast is here.
static func arrivals() -> void:
	var ven := Game.make_venator()
	var squad := {"name": "Corellia Garrison", "troopers": []}
	for n in NEWCOMERS:
		squad.troopers.append(n.duplicate())
	ven.squads = [squad]
	if Game.json_led:
		# Tracker campaign: a detachment of your own clones came instead.
		var det: Dictionary = Game._starting_detachment()
		if not det.is_empty():
			ven.squads = [det]
	Game.add_army(ven, Game.REPUBLIC, HOME)
	Game.econ.add_supplies(RESUPPLY_SUPPLIES)
	Game.credits[Game.REPUBLIC] += RESUPPLY_CREDITS
	state().step = "skies"
	repaint()
	Game._log("The Venator Steadfast reaches Anaxes with fuel, supplies and fresh troopers: +%d supplies, +%d credits." % [RESUPPLY_SUPPLIES, RESUPPLY_CREDITS])
	Game.changed.emit()


## The crew's own paint (Casper, Dec 18: "lets not change their armour until
## after the first mission where we unlock the hub, and talking to them reveals
## they decided to give it a paint over with the resupplies they got to
## commemorate the 5th fleet"). Vale's V, Chime's stripe and Pike's visor frame
## appear from here on (bodygroups.gd reads the flag) and they'll tell you why
## (Talks.PAINT). Two names for one flag: both threads' code may read either.
static func repaint() -> void:
	Game.flags["fifth_repaint"] = true
	Game.flags["memorial_paint"] = "yes"


## The tutorial battle's speed after this many seconds on screen.
static func space_speed(real: float) -> float:
	if real <= SPACE_HURRY:
		return SPACE_SPEED
	return minf(SPACE_SPEED + (real - SPACE_HURRY) / 3.0, SPACE_TOP_SPEED)


## After a load, saves from v0.40 and before: the player's own "Commander
## (You)" trooper leaves the army (Casper: the commander doesn't take part in
## battles), and Husk goes back to a regular trooper if he was the sniper he
## arrived as in v0.40 and hasn't been trained since.
static func sync_roster() -> void:
	for a in Game.armies:
		if a.faction != Game.REPUBLIC:
			continue
		for sq in a.squads:
			sq.troopers = sq.troopers.filter(func(t): return not (t.get("hero", false) and String(t.get("look", "")) == "officer"))
			for t in sq.troopers:
				if String(t.get("num", "")) == "CT-6250" and String(t.get("name", "")) == "Husk" \
						and String(t.get("cls", "")) == "sniper" and t.get("perks", []).is_empty():
					t.erase("cls")
					t.erase("body")
		a.squads = a.squads.filter(func(sq): return not sq.troopers.is_empty())


## After a load: a campaign that is already past the resupply (every save from
## before v0.40 too) has the paint.
static func sync_paint() -> void:
	if Game.phase == "campaign" and not step() in ["outpost", "foothold"]:
		repaint()


## Hunker's go: the blockade is real now, and the space tutorial starts.
## Returns the battle key.
static func start_space() -> String:
	if Game.battles.has(HOME):
		return HOME
	var a := _blockade()
	if a.is_empty():
		var ships := []
		for k in BLOCKADE:
			ships.append({"kind": k})
		a = Game.add_army({"name": "Separatist blockade", "squads": [], "ships": ships, "blockade": true}, Game.CIS, HOME)
	# Everyone starts the fight whole (a tutorial is no place for old damage).
	for r in Game.armies_at(HOME, Game.REPUBLIC):
		if r.get("ship", "") != "":
			r.erase("hull")
			r.path = []
	var b: Dictionary = Game.space.start_at(HOME, "defence")
	b.tutorial = true
	b.no_calls = true        # Hunker's tips instead of his calls
	b.no_relief = true
	b.speed = SPACE_SPEED
	b.seen = Game.play_secs
	Game.space._log(b, "Sgt Hunker: \"Steadfast, Mixoo-1, weapons free. Let's take back our sky!\"")
	state().step = "space"
	Game.changed.emit()
	return HOME


static func _blockade() -> Dictionary:
	for a in Game.armies_at(HOME, Game.CIS):
		if a.get("blockade", false):
			return a
	return {}


## Every second while the opening runs (Game._process): moves it on.
static func tick() -> void:
	var s := state()
	match step():
		"foothold":
			if not bool(s.built) and Game.planets[HOME].get("slots", []).any(func(sl): return String(sl.get("kind", "")) != ""):
				s.built = true
				Game.changed.emit()
		"space":
			if Game.battles.has(HOME):
				return
			if not Game.derelicts(HOME).is_empty():
				for d in Game.derelicts(HOME):
					d.garrison = minf(float(d.get("garrison", 1.0)), PRIZE_GARRISON)
				s.step = "board"
				Game.changed.emit()
			elif _blockade().is_empty():
				_set_due("free")
			else:
				# Somehow they held on (can't really happen: your ships can't
				# go under SPACE_FLOOR). Patch up and go again.
				s.step = "skies"
				Game.message.emit("Sgt Hunker: \"We got knocked about, sir. Patch up and we go again.\"")
				Game.changed.emit()
		"board":
			if Game.derelicts(HOME).is_empty():
				_set_due("free")


static func _set_due(what: String) -> void:
	var s := state()
	if String(s.get("due", "")) == what:
		return
	s.due = what
	if what == "free":
		s.step = "free"
	Game.queue_save()
	Game.prologue_event.emit(what)


## main.gd takes the next scene that is due ("comms", "free" or ""), once
## nothing covers the hub.
static func take_due() -> String:
	var s := state()
	var d := String(s.get("due", ""))
	s.due = ""
	if d == "":
		# The game was closed during the scene: play it again.
		if step() == "free":
			d = "free"
		elif step() == "sabotage":
			d = "sabotage"
		elif step() == "foothold" and bool(s.get("called", false)):
			d = "comms"
	return d


## Anaxes is free: the war begins (and the clocks start now).
static func begin_war() -> void:
	var p: Dictionary = Game.planets[HOME]
	p.defence = 2       # Anaxes' shipyard guns: your home doesn't fall to the first raid
	var a := _blockade()
	if not a.is_empty():
		Game.armies.erase(a)
	for r in Game.armies_at(HOME, Game.REPUBLIC):
		if r.get("ship", "") != "":
			r.erase("hull")   # the Steadfast's yard crews patch everyone up
	Game.prologue = {}
	var now := Game._now()
	Game.next_tick_at = now + Game.TICK_SECONDS
	Game.next_income_at = now + Game.INCOME_SECONDS
	Game.story.checkin_at = now + 3600.0
	Game._log("Anaxes is free. The war for the Outer Rim begins.")
	Game.changed.emit()


## Why a ship can't leave yet (Game.move_army).
static func stay_line() -> String:
	if step() in ["rescue", "setup", "sabotage"]:
		return "Sgt Hunker: \"We're parked in the Bastion's hangar, sir. Nobody's flying anywhere till the Admiral says so.\""
	if step() in ["outpost", "foothold"]:
		return "Sgt Hunker: \"Not a drop of fuel for a jump, sir. We're not going anywhere till help comes.\""
	return "Commander Minks: \"Anaxes first, sir. Then the rest of the galaxy.\""


## The first mission's checklist in the hub: [{text, done, act}] where act
## is "" or one of talk_rook, talk_chime, talk_hunker, open_home, watch, prizes.
static func objectives() -> Array:
	var s := state()
	var st := step()
	if st == "setup":
		return [{"text": "Get set up aboard the Bastion. When you're ready, tell Commander Minks to start the search for the chip's schematics", "done": false, "act": "talk_minks"}]
	if st in ["", "rescue", "sabotage", "outpost", "free"]:
		return []
	var out := [
		{"text": "Hear what Lt. Rook found in the outpost's computer core", "done": bool(s.intel), "act": "talk_rook"},
		{"text": "Build on the outpost's pad: open Anaxes and pick a building", "done": bool(s.built), "act": "open_home"},
	]
	var ready: bool = bool(s.intel) and bool(s.built)
	out.append({"text": "Have Pte Chime call for help on the outpost's comms tower" if ready else "Then: call for help on the outpost's comms tower",
		"done": bool(s.called), "act": "talk_chime" if ready else ""})
	if st == "foothold":
		return out
	out.append({"text": "Take back the sky over Anaxes with Sgt Hunker", "done": st in ["board", "free"], "act": "talk_hunker" if st == "skies" else ("watch" if st == "space" else "")})
	if st == "board":
		out.append({"text": "Board the crippled frigate (or have her stripped)", "done": false, "act": "prizes"})
	return out


static func title() -> String:
	if step() == "setup":
		return "ABOARD THE BASTION"
	return "FIRST MISSION · ANAXES"


# ================================================================ talks

## Takes over this character's conversation right now.
static func urgent(id: String) -> bool:
	var s := state()
	match step():
		"setup":
			return id == "minks" or SETUP_TALKS.has(id)
		"foothold":
			if id == "rook":
				return not bool(s.intel)
			if id == "chime":
				return bool(s.intel) and bool(s.built) and not bool(s.called)
		"skies":
			return id == "hunker"
	return false


static func talk(id: String) -> Dictionary:
	if step() == "setup":
		return _setup_talk(id)
	match id:
		"rook":
			return _rook()
		"chime":
			return _chime()
		"hunker":
			return _hunker()
	return {}


## What an "!pro_..." option does.
static func act(what: String) -> void:
	var s := state()
	match what:
		"pro_intel":
			s.intel = true
		"pro_call":
			s.called = true
			_set_due("comms")
		"pro_skies":
			_set_due("skies")
		"pro_begin":
			s.step = "sabotage"
			_set_due("sabotage")
	Game.queue_save()
	Game.changed.emit()


static func _rook() -> Dictionary:
	var n := {}
	n.start = {"say": ["Sir. Their computer core was half wiped. Droids are sloppy about backups.",
		"Deployment orders. This lot landed four days ago. Four. They've barely unpacked.",
		"And their navy over Anaxes? One Munificent frigate, two vulture wings and a gun platform. That's the whole blockade.",
		"They think nobody's coming for this world."],
		"opts": [["\"Then we show them somebody is.\"", "!pro_intel>show", 2], ["\"Could we take them with what we have?\"", "!pro_intel>what", 0]]}
	n.show = {"say": ["That's the idea, sir. But not with the Mixoo-1 alone. She's a corvette with a cough.",
		"We need a real ship. This outpost has a long-range tower, though. Droid kit, but it reaches.",
		"Chime's the one to make it work. Get us dug in here first, then talk to him."],
		"opts": [["\"Good work, Lieutenant.\"", "", 1]]}
	n.what = {"say": ["With the Mixoo-1? She'd last a minute. Two, if Hunker's feeling lucky.",
		"We need a real ship. This outpost has a long-range tower, though. Droid kit, but it reaches.",
		"Chime's the one to make it work. Get us dug in here first, then talk to him."],
		"opts": [["\"Understood.\"", "", 0]]}
	return {"id": "chat", "title": "Rook's intel", "nodes": n}


static func _chime() -> Dictionary:
	var n := {}
	n.start = {"say": ["Sir! Rook says we need a ship. I've been poking at the outpost's comms tower.",
		"It's droid kit, but it's long-range. With some coaxing it'll reach the relay at Corellia.",
		"Once. Maybe twice. Then the droids trace it, and their towers are built to fry themselves when that happens.",
		"vale|Which is why the request must be correctly formatted.",
		"...Ready when you are, sir."],
		"opts": [["\"Make the call, Chime.\"", "!pro_call>", 1], ["\"Not yet.\"", "", 0]]}
	return {"id": "chat", "title": "The comms tower", "nodes": n}


static func _hunker() -> Dictionary:
	var n := {}
	n.start = {"say": ["Sir! The Steadfast's crew says she's ready. The Mixoo-1's ready. I'm ready. I was born ready. Well. Decanted ready.",
		"One Venator and our little corvette against a frigate, two vulture wings and a gun platform.",
		"I'll be on the comm the whole way, so if you've never fought a space battle, don't worry. I'll talk you through it."],
		"opts": [["\"Let's take back our sky.\"", "!pro_skies>", 2], ["\"Give me a minute first.\"", "", 0]]}
	return {"id": "chat", "title": "Take back the sky", "nodes": n}


# ================================================================ aboard the Bastion (v0.49)

## A word with each of the crew in the Bastion's hangar, the night before the
## search starts (Casper, Dec 21: "As you begin to get setup the traitor stuff
## happens"). Minks's talk is the one that moves the story on. Hub ids: Soi is
## "tessek", Cider "pike", Marker "sully", Bell "torque".
const SETUP_TALKS := {
	"rook": [["Sir. Rook. I held the hatch while Cider got you out.",
		"I've pulled the convoy's nav logs off the Mixoo-1's sensors. Where they'd been, where they were taking you.",
		"Somebody built that thing in your head. Somebody who builds things has an address."],
		"\"Good work, Lieutenant.\""],
	"hunker": [["Sir! Sergeant Hunker, pilot, genius, and the only man in this regiment who's flown a frigate into a convoy's armpit.",
		"The Bastion's deck crew are topping us up tonight. First time the Mixoo-1's had a full tank in her life. She's emotional. I'm emotional.",
		"*He pats the helmet he never takes off.* Don't ask about the helmet, sir. Long story. Bad haircut."],
		"\"I won't ask. Yet.\""],
	"pike": [["Lance Corporal Cider, sir. Medic. I'm the one who pulled you out of stasis.",
		"Your vitals are fine. Better than fine. Which is the part that worries me.",
		"Whatever's in your head is very quiet. I'd like to keep it that way. Tell me the moment you feel anything odd. Headaches, lights, anything."],
		"\"I will, Cider.\""],
	"tessek": [["Corporal Soi, sir. Used to be 212th, till they disbanded my platoon. The 77th needed people, so here I am.",
		"Half my old platoon went to the 496th instead. Freezing their shebs off somewhere, probably.",
		"The 77th's alright, though. Small. Everyone knows everyone."],
		"\"Glad to have you, Corporal.\""],
	"vale": [["Private Vale, sir. I have filed the after-action report for your rescue. Four copies.",
		"chime|Nobody reads them, Vale.",
		"Regulations require that they be written, not read."],
		"\"Carry on, Private.\""],
	"chime": [["Private Chime, sir! First mission, and we pulled a general out of a Separatist convoy. Not a bad start, is it?",
		"Vale and me came out of Kamino the same week. He's been telling me to stop daydreaming ever since.",
		"vale|You are daydreaming right now.",
		"...I'm listening, sir. Promise."],
		"\"Good to have you aboard, Chime.\""],
	"sully": [["Private Marker, sir. Rear guard on the way out. Nothing got past me. Mostly because nothing tried.",
		"Is it true, sir? That they put something in your head?",
		"...Sorry. None of my business. Glad you're out, sir."],
		"\"It's true. We'll deal with it.\""],
	"torque": [["Private Bell, sir. I blew the hatch on your transport. Bit more charge than I needed.",
		"Bit more. Not a lot more. The droids won't be using that hold again, put it that way.",
		"Anything needs opening, sir, you know where I am."],
		"\"I'll remember that, Bell.\""],
}


static func _setup_talk(id: String) -> Dictionary:
	if id == "minks":
		return _minks_setup()
	if not SETUP_TALKS.has(id):
		return {}
	var e: Array = SETUP_TALKS[id]
	var n := {"start": {"say": e[0], "opts": [[e[1], "", 1]]}}
	return {"id": "chat", "title": "Aboard the Bastion", "nodes": n}


static func _minks_setup() -> Dictionary:
	var n := {}
	n.start = {"say": ["Sir. The Admiral's given us a corner of the Bastion's intelligence section, and Rook's already filling it with star charts.",
		"We start with the convoy. Where it came from, who crewed it, who signed for you. Then we pull the thread.",
		"Cider wants you in the Bastion's med bay first thing for a proper look at that chip.",
		"Whenever you're ready, sir, say the word and we begin."],
		"opts": [["\"Let's begin, Commander.\"", "!pro_begin>", 2], ["\"Give me a few minutes with the crew first.\"", "wait", 0]]}
	n.wait = {"say": ["Take your time, sir. They'd like that. Most of them have never met a general who wasn't a hologram."],
		"opts": [["\"I won't be long.\"", "", 0]]}
	return {"id": "chat", "title": "Where the search starts", "nodes": n}
