class_name ChipStory
extends RefCounted
## The chip story after Anaxes (v0.51). Casper (Dec 21): "Then the medics
## full scan with the Mixoo-1 med facilities (drains power), origin unknown,
## strange logo. Minks begins sending out patrols on Anaxes cities asking
## around about the logo, this then introduces you to the propaganda system,
## taking planets as well as building on them, and a NEW mechanic, assigning
## troopers to patrol a planet ... After you take a couple of planets as well
## as patrolling planets, you come across a new lead, someone knows the logo
## (story ends there for now)."
##
## Steps (Game.chip.step), each waiting on the one before:
##   scan        Cider asks for the full scan (talk to Cider: "!chip_scan")
##   full_scan   its story plays (story/chip/full_scan.txt)
##   scanning    SCAN_TURNS turns; the Mixoo-1 has no power to spare: she
##               can't leave her world and her med bay patches nobody up
##   scan_result the results (story/chip/scan_result.txt): origin unknown.
##               Straight after it your first memory comes back (memories.gd)
##   patrols_ask Minks has an idea (talk to Minks: "!chip_patrols")
##   patrols     its story plays (story/chip/patrols.txt)
##   hunt        the checklist: a patrol on Anaxes, something from Chime's
##               office, a building, two more worlds, PATROL_TURNS turns of
##               patrolling. A few turns in, Cider wants to try something on
##               the chip, for the second memory. Nothing waits for that one
##   lead_scene  the lead (story/veteran/lead.txt)
##   lead        someone knows the logo. From here on it is the veteran's
##               chapter (Veteran), which waits for a pilot of your own
## The patrols themselves are game_state.gd's (set_patrol, _run_patrols).

const SCAN_TURNS := 2
const NEW_WORLDS := 2       # worlds to take once the hunt starts
const PATROL_TURNS := 12    # turns of patrolling, all worlds added up
const STORIES := {"full_scan": "res://story/chip/full_scan.txt", "scan_result": "res://story/chip/scan_result.txt",
	"patrols": "res://story/chip/patrols.txt", "lead_scene": "res://story/veteran/lead.txt"}
## What the patrols hear while they ask around: a line in the comms log now and
## then. Each of them once in a campaign, and RUMOUR_GAP turns apart (Casper,
## Dec 25: "A child on anaxes drew the eye... is repeated too often").
const RUMOUR_GAP := 3
const RUMOURS := [
	"The patrol on %s showed the logo round a cantina. Nobody's seen it. One old spacer spat on the floor and left.",
	"The patrol on %s asked the dock crews about the eye. A shrug from every one of them.",
	"The patrol on %s left a picture of the logo with the market wardens. They'll ask around.",
	"A child on %s drew the eye back at the patrol and ran off laughing. Probably nothing.",
	"The patrol on %s checked the customs records for the mark. Nothing on any crate this year.",
	"The patrol on %s bought a map to the people behind the logo. It's a map of the market.",
	"Somebody on %s scratched an eye into a wall by the docks. Up close it's a face. A bad one.",
	"The patrol on %s asked a tattooist about the logo. Half price, today only.",
	"A mechanic on %s looked at the logo for a long time. Then he asked the patrol to hold his ladder.",
	"The patrol on %s tried the scrap dealers. Four have never seen the logo. The fifth asked what it's worth.",
	"A pilot on %s has seen the eye on a ship. Which ship, and which year: not sure.",
	"The patrol on %s searched the old cargo yard for the logo. Found: one mouse droid. Angry.",
]


static func state() -> Dictionary:
	return Game.chip


static func step() -> String:
	return String(Game.chip.get("step", ""))


static func active() -> bool:
	return step() != ""


## The war has begun (Prologue.begin_war): Cider wants his scan.
static func start() -> void:
	Game.chip = {"step": "scan", "due": "", "patrol_turns": 0}


## Saves from before v0.51 that are past the opening start the chapter here.
static func sync() -> void:
	if Game.chip.is_empty() and Game.phase == "campaign" and not Prologue.active() and Game.game_over == "":
		start()
	Memories.sync()


# ================================================================ timing

## With the war's clock (game_state.gd), and after every war step.
static func tick() -> void:
	var s := state()
	Memories.tick()
	match step():
		"scanning":
			if Game.turn >= int(s.get("scan_turn", 0)):
				_set_due("scan_result")
		"hunt":
			if _hunt_done():
				_set_due("lead_scene")


static func _set_due(what: String) -> void:
	var s := state()
	if String(s.get("due", "")) == what and step() == what:
		return
	s.due = what
	s.step = what
	Game.changed.emit()


## The story main.gd should play now ("" = none). A scene the game was
## closed in the middle of plays again.
static func take_due() -> String:
	var s := state()
	var d := String(s.get("due", ""))
	s.due = ""
	if d == "" and STORIES.has(step()):
		d = step()
	return d if d != "" else Memories.due()


static func story_path(what: String) -> String:
	return Memories.story_path(what) if what.begins_with("memory_") else String(STORIES.get(what, ""))


## Who says whose lines in it, for a man who has fallen (Beside.stand_in).
static func stand_in(what: String) -> Dictionary:
	if what.begins_with("memory_"):
		return Memories.stand_in()
	var who := {"tessek": "chime", "soi": "chime"} if Game.cast_dead("tessek") else {}
	who.merge(Memories.stand_in())   # (a campaign from before v0.96 may have lost Cider)
	return who


## A story has played: the step after it.
static func after_story(what: String) -> void:
	var s := state()
	if what.begins_with("memory_"):
		Memories.after_story(what)
	match what:
		"full_scan":
			s.step = "scanning"
			s.scan_turn = Game.turn + SCAN_TURNS
			var m := Game.mixoo_ship()
			if not m.is_empty():
				s.drained = int(m.id)
			Game._log("Cider's full scan is running. The Mixoo-1's power all goes to her med bay: she can't leave %s for %d turns." % [_mixoo_world(), SCAN_TURNS])
		"scan_result":
			s.step = "patrols_ask"
			s.erase("drained")
			Memories.after_scan()
			Game._log("The scan is done and the Mixoo-1 has her power back. The chip's maker: unknown.")
		"patrols":
			s.step = "hunt"
			s.since = Game._now()
			s.start_worlds = _worlds()
			s.patrol_turns = 0
			Game._log("Minks's patrols are asking about the logo on Anaxes. Every world you take is a world they can ask on.")
		"lead_scene":
			s.step = "lead"
			s.lead_turn = Game.turn
			Veteran.begin()
	Game.queue_save()
	Game.changed.emit()


# ================================================================ the Mixoo-1's power

## The full scan has every watt she has: no flying, no med bay.
static func drained(a: Dictionary) -> bool:
	return step() == "scanning" and not a.is_empty() and int(state().get("drained", -1)) == int(a.get("id", -2))


## Cider says why the Mixoo-1 can't fly (v0.54: in a dialogue box).
static func drained_say() -> Array:
	var n := maxi(1, int(state().get("scan_turn", 0)) - Game.turn)
	return [Memories.doctor(), "Every watt she has is in my scanner, sir. %s.\n*The Mixoo-1 can't leave until the full scan is done." % ("One more turn" if n == 1 else "%d more turns" % n)]


static func _mixoo_world() -> String:
	var m := Game.mixoo_ship()
	if m.is_empty() or not Game.planets.has(String(m.planet)):
		return "her world"
	return String(Game.planets[m.planet].name)


# ================================================================ the hunt

static func _worlds() -> Array:
	var out := []
	for pid in Game.planets:
		var p: Dictionary = Game.planets[pid]
		if p.owner == Game.REPUBLIC and not Game.is_station(pid):
			out.append(pid)
	return out


static func new_worlds() -> int:
	var was: Array = state().get("start_worlds", [])
	return _worlds().filter(func(pid): return not was.has(pid)).size()


## Things done since the hunt began (economy hooks): "propaganda", "built", "patrol_home".
static func note(what: String) -> void:
	if step() != "hunt" or bool(state().get(what, false)):
		return
	state()[what] = true
	Game.changed.emit()


## Something new stands on a world of yours or over it. Every world has one pad,
## and Anaxes' has been full since the opening, so the orbit slots count too
## (Casper, Dec 23, got stuck building in orbit). Saves from before that: what
## was put up there since the hunt began.
static func has_built() -> bool:
	if bool(state().get("built", false)):
		return true
	var since := float(state().get("since", 0.0))
	return Game.planets.values().any(func(p): return p.owner == Game.REPUBLIC and String(p.get("orbitals_of", "")) == Game.REPUBLIC \
		and p.get("orbitals", []).any(func(o): return String(o.get("kind", "")) != "" and float(o.get("ready_at", 0.0)) > since))


## Where there's room to build, as [world, tab]: a free pad, else a free
## orbit slot. Anaxes first.
static func build_spot() -> Array:
	var worlds := _worlds()
	worlds.sort_custom(func(a, b): return a == Game.HOME and b != Game.HOME)
	for pid in worlds:
		if Game.planets[pid].get("slots", []).any(func(sl): return sl.unlocked and String(sl.kind) == ""):
			return [pid, "surface"]
	for pid in worlds:
		if Game.orbitals(pid).any(func(o): return o.is_empty()):
			return [pid, "orbit"]
	return [Game.HOME, "surface"]


## A patrol walked its beat for a turn (game_state._run_patrols).
static func patrol_turn(pid: String) -> void:
	if step() != "hunt":
		return
	var s := state()
	s.patrol_turns = int(s.get("patrol_turns", 0)) + 1
	if pid == Game.HOME:
		s.patrol_home = true
	if Game.turn >= int(s.get("rumour_at", 0)) and randf() < 0.25:
		_rumour(pid)


## Something they haven't told you yet (nothing, once you have heard it all).
static func _rumour(pid: String) -> void:
	var s := state()
	var told: Array = s.get("rumours", []).map(func(i): return int(i))
	var new := range(RUMOURS.size()).filter(func(i): return not told.has(i))
	if new.is_empty():
		return
	var i: int = new.pick_random()
	s.rumours = told + [i]
	s.rumour_at = Game.turn + RUMOUR_GAP
	Game._log(RUMOURS[i] % Game.planets[pid].name, "patrol", {"planet": Game.planets[pid].name})


static func _hunt_done() -> bool:
	for o in steps_left():
		if not o.done:
			return false
	return Pods.manned()      # (two men from Kamino, before anybody goes anywhere)


## The hub's checklist after the opening (command_room._refresh_mission).
static func objectives() -> Array:
	return steps_left() + Pods.objectives() + ([Memories.objective()] if Memories.asking() else [])


## What this step of the story waits for.
static func steps_left() -> Array:
	var s := state()
	match step():
		"scanning":
			var n := maxi(0, int(s.get("scan_turn", 0)) - Game.turn)
			var left := "1 turn" if n <= 1 else "%d turns" % n
			return [{"text": "Cider's scan: results in %s (Mixoo-1 can't move until then)" % left, "done": false, "act": "next_turn", "wait": left}]
		"scan":
			return [{"text": "Talk to %s (full scan, Mixoo-1 med bay)" % ("Cider" if Memories.doctor() == "pike" else Cast.short_of(Memories.doctor())), "done": false, "act": "talk_" + Memories.doctor()}]
		"patrols_ask":
			return [{"text": "Talk to Commander Minks (scan results)", "done": false, "act": "talk_minks"}]
		"hunt":
			var worlds := new_worlds()
			var turns := int(s.get("patrol_turns", 0))
			return [
				{"text": "Send a patrol to Anaxes (Open planet > Patrol, best: Military Police)", "done": bool(s.get("patrol_home", false)) or not Game.patrol_of(Game.HOME).is_empty(), "act": "patrol_home"},
				{"text": "Improve reputation (visit or campaign, Chime's office)", "done": bool(s.get("propaganda", false)), "act": "office"},
				{"text": "Construct 1 building (free pad or orbit slot)", "done": has_built(), "act": "open_build"},
				{"text": "New worlds captured: %d/%d" % [mini(worlds, NEW_WORLDS), NEW_WORLDS], "done": worlds >= NEW_WORLDS, "act": ""},
				{"text": "Patrol turns: %d/%d (asking about the logo)" % [mini(turns, PATROL_TURNS), PATROL_TURNS], "done": turns >= PATROL_TURNS, "act": ""},
			]
		"lead":
			return Veteran.objectives()
	return []


## Your own men who can fly (Casper: "you cant start the story mission like i
## said without a pilot"). Nobody of the story: "one of the new lads".
static func pilots() -> Array:
	return _flyers(func(t): return Classes.of(t) == "pilot")


static func _flyers(is_one: Callable) -> Array:
	var out := []
	for a in Game.armies:
		if a.faction != Game.REPUBLIC:
			continue
		for sq in a.squads:
			for t in sq.troopers:
				if is_one.call(t) and String(t.get("cast", "")) == "" and not t.get("droid", false):
					out.append(t)
	return out


## The men somebody could make a pilot of.
static func recruits() -> Array:
	return _flyers(func(_t): return true)


## Why the next chapter can't start yet ("" = it can). The chapter asks this.
static func chapter_problem() -> String:
	if step() != "lead":
		return "Lead: not found yet"
	if not Pods.manned():
		return "Pick up 2 clones: Kamino"
	if pilots().is_empty():
		return "Pilots: 0. Train one."
	return ""


## The same as a line on the checklist, with the way to get one.
static func pilot_goal() -> Dictionary:
	if not pilots().is_empty():
		return {"text": "Train a pilot", "done": true, "act": ""}
	var training := _flyers(func(t): return Training.learning(t) == "pilot")
	if not training.is_empty():
		training.sort_custom(func(a, b): return Training.turns_left(a) < Training.turns_left(b))
		var left := Prologue.turns_until(float(training[0].learn.ends))
		return {"text": "Train a pilot (%s: %s)" % [String(training[0].name), left], "done": false, "act": "next_turn", "wait": left}
	if Handbooks.known("pilot"):
		return {"text": "Train a pilot (locker room: Training)", "done": false, "act": "lockers"}
	if Handbooks.studying() == "pilot":
		return {"text": "Train a pilot (Vale is reading the handbook)", "done": false, "act": ""}
	if Handbooks.holding("pilot"):
		return {"text": "Train a pilot (handbook to hand in: research)", "done": false, "act": "research"}
	return {"text": "Train a pilot (ask %s about flying)" % Cast.short_of("hunker"), "done": false, "act": "talk_hunker"}


static func title() -> String:
	match step():
		"scan", "scanning":
			return "The full scan"
		"lead":
			return Veteran.title()
	return "The logo"


## The world the lead comes from: the one your patrols have walked longest
## (besides Anaxes, if there's any other).
static func pick_lead_world() -> String:
	var best := ""
	var best_n := -1
	for pid in _worlds():
		var n := int(Game.planets[pid].get("patrol_turns", 0))
		if pid == Game.HOME:
			n -= 1000
		if pid == Veteran.WORLD:
			continue      # (they are about to go there)
		if n > best_n:
			best_n = n
			best = pid
	if best == "":
		best = Game.HOME
	return String(Game.planets[best].name)


# ================================================================ talks

static func urgent(id: String) -> bool:
	match step():
		"scan":
			return id == Memories.doctor()   # Cider (his hub id is still "pike"), or who stands in for him
		"patrols_ask":
			if id == "minks":
				return true
		"lead":
			if Veteran.urgent(id):
				return true
	return Memories.asking() and id == Memories.doctor()


## Has this man still got something to do in it? (Cast.tag) Cider until the
## last test on the chip, Soi until he has brought you the lead.
static func needs(id: String) -> bool:
	match id:
		"pike":
			return not Memories.LIST.keys().all(func(m): return Memories.had(m))
		"tessek":
			return step() != "lead"
	return false


static func talk(id: String) -> Dictionary:
	if Memories.asking() and id == Memories.doctor() and step() != "patrols_ask":
		return Memories.talk()
	if step() == "lead":
		return Veteran.talk(id)
	var n := {}
	if step() == "scan":
		var ship := Game.mixoo_ship()
		if not ship.is_empty() and Game.in_transit(ship):   # (said in the box: his refusal in act() never showed)
			n.start = {"say": ["That full scan, sir. I need the Mixoo-1 parked at a world for it. I'm not running this mid-lane."],
				"opts": [["\"Once we've arrived, then.\"", "", 0]]}
			return {"id": "chat", "title": "The full scan", "nodes": n}
		n.start = {"say": ["Sir. Now nobody's shooting at us, I want that full scan. The Mixoo-1's med bay can see every layer of that chip, not just its outline.",
			"It drinks power, though. While it runs she's got nothing left for her engines or my other patients: %d turns parked wherever she is." % SCAN_TURNS,
			"Say when, sir."],
			"opts": [["\"Do it now, Cider.\"", "!chip_scan>", 2], ["\"Not yet. Soon.\"", "wait", 0]]}
		n.wait = {"say": ["Don't leave it long, sir. Whatever that thing is, it isn't getting any quieter."],
			"opts": [["\"I won't.\"", "", 0]]}
		return {"id": "chat", "title": "The full scan", "nodes": n}
	n.start = {"say": ["General. Nobody knows that logo. Not High Command, not Cider's scanner, not the archives.",
		"So we ask the people who might. Spacers, dock crews, market wardens. Somebody, somewhere, has seen that eye before.",
		"I want patrols in the cities of Anaxes, sir. Troopers on the streets, showing the logo round and asking."],
		"opts": [["\"Send them out, Commander.\"", "!chip_patrols>", 2], ["\"Give me a moment.\"", "wait", 0]]}
	n.wait = {"say": ["Of course, sir. The streets aren't going anywhere."],
		"opts": [["\"Thank you, Minks.\"", "", 0]]}
	return {"id": "chat", "title": "Asking around", "nodes": n}


static func act(what: String) -> void:
	match what:
		"chip_scan":
			var m := Game.mixoo_ship()
			if not m.is_empty() and Game.in_transit(m):
				Game.speak.emit(Memories.doctor(), "Once she's parked at a world, sir. I'm not running this mid-lane.", "")
				return
			_set_due("full_scan")
		"chip_patrols":
			_set_due("patrols")
		"chip_test":
			Memories.act()
