class_name Veteran
extends RefCounted
## The veteran on Christophsis: a customs officer who knows the logo, a flat
## forty floors up, a lift. The chapter's state, who came along, and which part
## comes next. The scenes are in story/veteran/, the playable parts and their
## places in scripts/veteran/ and scripts/live/places/vet_*.gd. VetRun plays it
## from Christophsis' blockade to Minks's book, one part after another.
##
## It begins with the lead that ends the hunt for the logo (ChipStory
## "lead_scene", story/veteran/lead.txt). State: Game.sides.veteran.step
##   hunker   talk to Hunker (talk to him: "!vet_hangar")
##   hangar   story/veteran/hangar.txt: the shuttle, and who flies her
##   pilot    a pilot of your own (ChipStory.pilot_goal). It can't start
##            without one
##   ready    ready.txt: the man you picked
##   minks    talk to Minks ("!vet_pick"): which two come along (VetPick)
##   flour    flour.txt
##   run      VetRun, from state().part. It is saved at every part
##   docket   home again. A turn later Vale has something (talk: "!vet_stamp")
##   stamp    stamp.txt: the other half is in Vale's box. General Renn, Umbara
##   general  the next one: Cold Store Nine, with the 38th (Cold, scripts/cold).
##            It stays at this for good: the hunt has steps of its own
## and besides: part, men {first, second, pilot}, sets (VetLines), gives, lost,
## hurt {first, second}, air, kills {uid: n}, home_turn.
##
## Whoever stays in the lift, and the pilot, are gone for good.

const WORLD := "christophsis"
const FREE := ["torque", "halves", "dumpling"]      ## the only men of the story who can come
const STORIES := ["hangar", "ready", "flour", "stamp"]
const DOCKET_TURNS := 1        ## from coming home to Vale's half a stamp
const AFTER := 8               ## ... and to the tapping on the old channel (Beside "50")
const COME_HOME := "home"      ## the part after which the two are written down


static func state() -> Dictionary:
	return Game.sides.get("veteran", {})


static func step() -> String:
	return String(state().get("step", ""))


static func _go(to: String) -> void:
	if not Game.sides.has("veteran"):
		Game.sides.veteran = {}
	Game.sides.veteran.step = to
	Game.queue_save()
	Game.changed.emit()


## Is the lift behind you?
static func over() -> bool:
	return bool(Game.flags.get("lift_done", false))


## Turns since you came home (-1 = you haven't been).
static func turns_since() -> int:
	return Game.turn - int(Game.flags.get("lift_turn", Game.turn)) if over() else -1


## He has told you to come (the lead's scene has played).
static func begin() -> void:
	Game.sides.veteran = {"step": "hunker"}
	Game._log("Lead: Ferris Odom, retired customs lieutenant. He knows the logo. Address: Christophsis.")


# ================================================================ timing

## With the war's clock, and whenever main.gd asks what is due.
static func tick() -> void:
	match step():
		"pilot":
			if not ChipStory.pilots().is_empty():
				_go("ready")
		"docket":
			if not bool(state().get("told", false)) and Game.turn >= int(state().get("home_turn", 0)) + DOCKET_TURNS:
				state().told = true
				Game._log("Pte. Vale has read the docket. He'd like a word, sir.", "vet_docket", {})
				Game.changed.emit()


## The scene main.gd should play now ("" = none). One the game was closed in
## the middle of plays again.
static func take_due() -> String:
	tick()
	return step() if step() in STORIES else ""


static func story_path(what: String) -> String:
	return "res://story/veteran/%s.txt" % what


## A scene aboard the Mixoo-1 has played: the step after it.
static func after_story(what: String) -> void:
	match what:
		"hangar":
			if not Handbooks.known("pilot") and Handbooks.studying() != "pilot" and not Handbooks.holding("pilot"):
				Handbooks.take("pilot", "hunker")
			if _book() == "sent":
				_send_for_one()
			_go("pilot")
			tick()
		"ready":
			_go("minks")
		"flour":
			state().part = String(VetRun.PARTS[0][0])
			_go("run")
		"stamp":
			Game._log("Lead: General Renn. He runs Cold Store Nine, the prison on Umbara where you got the chip. The 38th Armoured Division is stuck outside it.")
			_go("general")


## Is the way to Christophsis waiting for a pilot, with nobody learning it?
static func needs_pilot() -> bool:
	return step() in ["pilot", "ready", "minks"] and ChipStory.pilots().is_empty() and not ChipStory.recruits().any(func(t): return Training.learning(t) == "pilot")


## How far you are with the pilot, for Hunker's scene: "no", "read", "pilot",
## "nobody", "sent".
static func _book() -> String:
	if not ChipStory.pilots().is_empty():
		return "pilot"
	if ChipStory.recruits().is_empty():
		return "nobody" if Kamino.used() else "sent"
	return "read" if Handbooks.known("pilot") else "no"


## A tracker campaign with nobody to train: Hunker has a pilot sent.
static func _send_for_one() -> void:
	var t := Kamino.fresh_clone()
	t.cls = "pilot"
	t.knows = ["pilot"]
	var ship := Prologue.berth([t], "Hunker's pilot")
	if not ship.is_empty():
		Game._log("%s, Pilot, has come aboard %s." % [t.name, ship.name])


# ================================================================ who can come

## Everybody on the pick's list: [{"id": "aboard" | "flying" | "med" | "away" |
## "free", "title", "men": [...]}]. Only the free ones can be picked. Of the
## others the crew stand there by name, and the rest as a number.
static func groups() -> Array:
	var out := {"free": [], "flying": [], "aboard": [], "med": [], "away": []}
	var flies := pilot()
	for a in Game.armies:
		if a.faction != Game.REPUBLIC:
			continue
		var here := Aboard.with_you(a)      # (a world's garrison and its patrol stay at their posts)
		for sq in a.get("squads", []):
			for t in sq.troopers:
				if t.get("droid", false) or t.get("hero", false):
					continue
				var id := String(t.get("cast", ""))
				if is_same(t, flies):
					out.flying.append(t)
				elif id != "" and not id in FREE or (Brig.guards(sq) or Works.busy(t)) and not t.get("wounded", false):
					out.aboard.append(t)
				elif t.get("wounded", false):
					out.med.append(t)
				elif not here:
					out.away.append(t)
				else:
					out.free.append(t)
	# (The ones with a station aren't on any roster.)
	for id in ["minks", "rook", "hunker", "chime", "vale", "pike", "tessek"]:
		if not Cast.gone(id) and not Cast.away(id) and not out.aboard.any(func(t): return String(t.get("cast", "")) == id):
			out.aboard.append({"cast": id, "name": Cast.surname(id), "rank": String(Cast.info(id).get("rank", "private")), "uid": -1})
	out.free.sort_custom(func(x, y): return _first(x) < _first(y))
	return [{"id": "free", "title": "Free to pick", "men": out.free}, {"id": "flying", "title": "Flying", "men": out.flying},
		{"id": "aboard", "title": "Needed aboard", "men": out.aboard}, {"id": "med", "title": "In the med bay", "men": out.med},
		{"id": "away", "title": "Away", "men": out.away}]


## Bell, Halves and Dumpling at the top, then by rank.
static func _first(t: Dictionary) -> int:
	var i := FREE.find(String(t.get("cast", "")))
	return i if i >= 0 else 10 + Ranks.order(String(t.get("rank", "private")))


## Who flies: the one you chose, or the one who can go today.
static func pilot() -> Dictionary:
	var all := ChipStory.pilots()
	if all.is_empty():
		return {}
	var want := int(state().get("flies", 0))
	for t in all:
		if want != 0 and int(t.get("uid", 0)) == want:
			return t
	var fit := all.filter(Works.fit)
	var here := fit.filter(func(t): return not Aboard.off(Aboard.id_of(t)))
	return (here + fit + all)[0]


static func fly_with(t: Dictionary) -> void:
	state().flies = int(t.get("uid", 0))


## Why you can't leave ("" = you can).
static func pick_problem(picked: Array) -> String:
	var p := pilot()
	if p.is_empty():
		return "Pilots: 0. Train one."
	if p.get("wounded", false):
		return "Pilot in the med bay: %s" % String(p.name)
	if Works.busy(p):
		return "%s: %s" % [p.name, Works.words(p).to_lower()]
	if Aboard.off(Aboard.id_of(p)):
		return "Pilot away: %s (%s)" % [p.name, Aboard.where(Aboard.id_of(p))]
	if groups()[0].men.size() < 2:
		return "Free to pick: %d of 2" % groups()[0].men.size()
	return "" if picked.size() == 2 else "Picked: %d of 2" % picked.size()


## The two you picked and the one who flies. From here on it's them.
static func take(a: Dictionary, b: Dictionary) -> void:
	var s := state()
	var row := VetLines.sort_out(a, b)
	s.men = {"first": row.first, "second": row.second, "pilot": pilot()}
	s.sets = row.sets
	s.gives = ["first", "second"].pick_random()
	for k in ["lost", "part", "hurt", "air", "kills"]:
		s.erase(k)
	_go("flour")


# ================================================================ who came along

## With nobody picked (a test, the dev menu) these are the men of the script.
const STAND_INS := {"first": {"cast": "halves"}, "second": {"cast": "dumpling"},
	"pilot": {"name": "CT-7712", "rank": "private", "role": "Pilot", "cls": "pilot", "reg": "77", "uid": 912, "body": {"marks": "none"}}}


## "first", "second", "pilot"; after the lift also "mate" (he has the
## respirator) and "lost". {} for anybody else.
static func man(role: String) -> Dictionary:
	role = role_of(role)
	if not STAND_INS.has(role):
		return {}
	var kept: Dictionary = state().get("men", {}).get(role, STAND_INS[role])
	# (As he is now, if he's still on the roster: he may have a name by now.)
	var now := _on_roster(int(kept.get("uid", 0)))
	return kept if now.is_empty() else now


static func _on_roster(uid: int) -> Dictionary:
	if uid == 0:
		return {}
	for a in Game.armies:
		if a.faction == Game.REPUBLIC:
			for sq in a.squads:
				for t in sq.troopers:
					if int(t.get("uid", 0)) == uid:
						return t
	for t in Game.fallen:
		if int(t.get("uid", 0)) == uid:
			return t
	return {}


## What the others call him: "Halves", or his number.
static func name_of(role: String) -> String:
	var t := man(role)
	if String(t.get("cast", "")) != "":
		return Cast.surname(String(t.cast))
	return String(t.get("name", role.capitalize()))


## "mate" and "lost" as "first" or "second".
static func role_of(role: String) -> String:
	var lost := String(state().get("lost", "first"))
	if role == "lost":
		return lost
	if role == "mate":
		return "second" if lost == "first" else "first"
	return role


## His own line for a moment (VetLines): Veteran.line("mate", "flies").
static func line(role: String, moment: String) -> String:
	return VetLines.of(role, moment)


## Is he this one? Veteran.is_man("second", "dumpling")
static func is_man(role: String, id: String) -> bool:
	return String(man(role).get("cast", "")) == id


# ================================================================ what the scenes read

## Everything story/veteran/*.txt asks about who is who (Game.flags), as it is now.
static func set_flags() -> void:
	var f: Dictionary = Game.flags
	f.v_book = _book()
	f.v_wings = "yes" if Wings.yours() else "no"
	f.v_pilot = name_of("pilot") if state().has("men") else String(pilot().get("name", "Pilot"))
	f.v_help = _venator()
	f.v_skulls = "yes" if Finds.found("contagion") else "no"
	f.v_soi = "no" if Cast.gone("tessek") else "yes"
	f.v_bell = "no" if Cast.gone("torque") else "yes"
	f.v_kamino = "yes" if Kamino.used() else "no"
	f.v_38 = "known" if Beside.step("38") == "done" else "new"
	f.v_gives = String(state().get("gives", "first"))
	f.v_roof = "no"
	for n in 2:
		var role: String = ["first", "second"][n]
		f["v_" + role] = name_of(role)
		f["v_who_" + role] = _who_is(role)
		for m in ["street", "lift", "given", "speaks", "worn"]:
			f["v%d_%s" % [n + 1, m]] = VetLines.of(role, m)
	f.v_pair = VetLines.pair()
	set_lost_flags()


## The ones that only make sense once somebody has been left without.
static func set_lost_flags() -> void:
	var f: Dictionary = Game.flags
	f.v_lost = name_of("lost")
	f.v_mate = name_of("mate")
	f.v_who_lost = _who_is("lost")
	f.v_who_mate = _who_is("mate")
	f.v_lost_named = "yes" if CloneNames.has_name(man("lost")) else "no"
	f.v_mate_named = "yes" if CloneNames.has_name(man("mate")) else "no"
	f.v_unnamed = "no" if CloneNames.has_name(man("pilot")) else "yes"
	f.vl_does = VetLines.of("lost", "does")
	f.vl_stays = VetLines.of("lost", "stays", Cast.gone("dumpling" if is_man("lost", "halves") else "halves"))
	f.v_eve = VetLines.kind("mate")
	f.v_dumpling = "no" if Cast.gone("dumpling") or is_man("lost", "dumpling") or is_man("pilot", "dumpling") else "yes"
	f.vm_evening = VetLines.of("mate", "evening", f.v_dumpling == "no")
	f.v_pilot_line = _ink("pilot", String(f.get("v_epitaph", "Kept_the_engine_warm.")).replace("_", " "))
	f.v_lost_line = _ink("lost", _goodbye())


## What the one who came back writes about the one who didn't.
static func _goodbye() -> String:
	if is_man("lost", "dumpling") and is_man("mate", "halves"):
		return "Always had one for you."
	if is_man("lost", "halves") and is_man("mate", "dumpling"):
		return "Finished his letter."
	return VetLines.of("mate", "book")


static func _ink(role: String, words: String) -> String:
	var t := man(role)
	return "%s|%s|%s" % [name_of(role), String(t.get("num", _number(t))), words]


static func _number(t: Dictionary) -> String:
	return String(Cast.info(String(t.cast)).get("num", "")) if String(t.get("cast", "")) != "" else ""


static func _who_is(role: String) -> String:
	var k := VetLines.kind(role)
	return "kamino" if k in VetLines.KAMINO else k


## The ship that comes in shooting if the pilot calls.
static func _venator() -> String:
	for a in Game.armies:
		if a.faction == Game.REPUBLIC and String(a.get("ship", "")) == "venator":
			return String(a.name).trim_prefix("Venator ").trim_prefix("the ")
	return "Mixoo-1"


## Who says whose lines, for a man who has fallen (only a campaign from before
## v0.164 can have lost one of them).
static func stand_in() -> Dictionary:
	var out := Pods.stand_in()
	for e in [["hunker", ["rook", "minks"]], ["rook", ["minks"]], ["vale", ["chime", "minks"]], ["chime", ["vale", "minks"]], ["dumpling", ["halves", "chime"]], ["halves", ["dumpling", "chime"]], ["tessek", ["chime"]], ["torque", ["chime"]]]:
		if Cast.gone(String(e[0])) and not out.has(e[0]):
			for w in e[1]:
				if not Cast.gone(w):
					out[String(e[0])] = w
					break
	return out


## Who is who, for the scene player.
static func names() -> Dictionary:
	var out := {}
	for r in ["first", "second", "pilot", "mate", "lost"]:
		out[r] = man(r)
	return out


# ================================================================ the lift

## What you said when they both looked at you. "first" = he wears it, so the
## other one stays; "second" the other way round; "cant" = one of them speaks
## up and gives it to his brother.
static func chose(what: String) -> void:
	var s := state()
	s.chose = what
	match what:
		"first":
			s.lost = "second"
		"second":
			s.lost = "first"
		_:
			s.lost = String(s.get("gives", "first"))
	set_lost_flags()


## A man of yours got one of them (the landing).
static func add_kills(role: String, n: int) -> void:
	var k: Dictionary = state().get_or_add("kills", {})
	k[role] = int(k.get(role, 0)) + n


## Home, with one of them: the pilot and the one from the lift go off the
## roster and onto the memorial, and it stands in all three records.
static func come_home() -> void:
	if over() or state().has("trial"):
		return
	var s := state()
	Game.flags.lift_done = true
	Game.flags.lift_turn = Game.turn
	s.home_turn = Game.turn
	for role in ["mate", "pilot", "lost"]:
		var t := man(role)
		var on_list := not _on_roster(int(t.get("uid", 0))).is_empty()
		# (A dev-menu run with nobody of yours in it buries nobody.)
		if not on_list or not s.has("men"):
			continue
		var kills: Dictionary = s.get("kills", {})
		Game.log_fight(t, WORLD, true, int(kills.get(role_of(role), 0)), role != "mate")
		if role == "mate":
			continue
		# (In a campaign with your own collection he only dies in the game: the
		# tracker never hears of it.)
		t.game_only = true
		s.men[role_of(role)] = t
		_bury(t)
	Game.queue_save()
	Game.changed.emit()


static func _bury(t: Dictionary) -> void:
	for a in Game.armies:
		if a.faction != Game.REPUBLIC:
			continue
		for sq in a.squads:
			for i in (sq.troopers as Array).size():
				if is_same(sq.troopers[i], t):
					sq.troopers.remove_at(i)
					a.squads = a.squads.filter(func(q): return not q.troopers.is_empty())
					Game._killed(t, WORLD)
					return


## Whoever of the two is still only a number gets a name before the ink dries.
static func nameless() -> Array:
	return ["pilot", "lost"].map(func(r): return man(r)).filter(func(t): return state().has("men") and not CloneNames.has_name(t))


## The last page is written: the days after it.
static func run_over() -> void:
	# (a part picked in the dev menu when you were really on your way: then this
	# was the way, or you'd be back at that part for ever)
	if String((state().get("trial", {}) as Dictionary).get("step", "")) == "run":
		state().erase("trial")
		come_home()
	if state().has("trial"):
		Game.sides.veteran = state().trial
		if Game.sides.veteran.is_empty():
			Game.sides.erase("veteran")
		Game.queue_save()
		Game.changed.emit()
		return
	state().erase("part")
	_go("docket")


## The dev menu: the way there and back from any part of it, with the men you
## picked (or the script's own). Nobody dies of it, and where the story stood
## is put back at the end.
static func try_out(part: String) -> void:
	if step() == "run" and state().has("men") and not state().has("trial"):
		state().part = part         # (you're on your way already: on from there)
		Game.changed.emit()
		return
	var was: Dictionary = state().get("trial", state().duplicate(true))
	var s := {"step": "run", "part": part, "trial": was, "gives": "first", "lost": String(was.get("lost", "first"))}
	for k in ["men", "sets"]:
		if was.has(k):
			s[k] = was[k]
	Game.sides.veteran = s
	Game.changed.emit()


# ================================================================ a world nobody can take yet

## Christophsis has a blockade "you could walk across" until the lift is behind
## you: no ship of the Republic flies there, and nobody asks you to.
static func shut(pid: String) -> bool:
	return pid == WORLD and Game.phase == "campaign" and not over() and Game.planets.has(WORLD) and Game.planets[WORLD].owner != Game.REPUBLIC


## ... and none gets past it (Game.find_route). "" = the lane is open.
static func blocked() -> String:
	return WORLD if shut(WORLD) else ""


static func shut_text() -> String:
	return "Christophsis: blockade, no way through yet"


## Before the lead's scene: an old campaign may hold the world already. The
## droids have it back by the time the General hears of it.
static func retake() -> void:
	if not Game.planets.has(WORLD) or over():
		return
	var p: Dictionary = Game.planets[WORLD]
	if p.owner == Game.REPUBLIC:
		var to := _nearest_own()
		if to == "":
			return
		for a in Game.armies:
			if a.faction == Game.REPUBLIC and String(a.planet) == WORLD:
				a.planet = to
				a.path = []
				a.erase("hop")
		p.owner = Game.CIS
		p.erase("patrol")
		p.erase("siege")
		Game.battles.erase(WORLD)
		Game._set_tier(WORLD, "heavy", "captured")
		p.fleet = []
		Game._report("The Separatists took Christophsis back. Your men are safe: %s." % String(Game.planets[to].name), "lost", {"planet": p.name})
	send_back()


## Nobody can ask you to go there meanwhile: what somebody asked for before is
## called off.
static func _call_off() -> void:
	for reg in Contacts.PEOPLE:
		if String(Contacts.offer(reg).get("pid", "")) == WORLD:
			Contacts.state(reg).offer = {}
			Contacts._rest(reg)


## Ships of yours on their way there turn round; one that is there already goes
## to the nearest world of yours.
static func send_back() -> void:
	if not shut(WORLD):
		return
	_call_off()
	var to := _nearest_own()
	for a in Game.armies:
		if a.faction != Game.REPUBLIC or to == "":
			continue
		var path: Array = a.get("path", [])
		if String(a.planet) == WORLD and path.is_empty() and not Game.battles.has(WORLD):
			a.planet = to
		elif WORLD in path:
			a.path = []
			a.erase("hop")
			if String(a.planet) == WORLD:
				a.planet = to


static func _nearest_own() -> String:
	var best := ""
	var bd := INF
	for pid in Game.planets:
		if pid == WORLD or Game.planets[pid].owner != Game.REPUBLIC or Game.is_station(pid):
			continue
		var d: float = (Game.planets[pid].pos as Vector2).distance_to(Game.planets[WORLD].pos)
		if d < bd:
			bd = d
			best = pid
	return best


# ================================================================ a loaded game

## Campaigns that got the old ending of the hunt (a dock hand who knew the
## logo) hear the new one. The 38th are met on Umbara now, further on in it.
static func sync() -> void:
	if ChipStory.step() == "lead" and state().is_empty() and not over():
		Game.chip.step = "lead_scene"
		Game.chip.due = "lead_scene"
	if Beside.step("38") in ["ask", "call", "relief"]:
		Beside.state("38").step = ""
		Beside.state("38").erase("due")
	elif Beside.step("38") == "won":
		# (Won, and saved before they could say thank you. That scene is gone:
		# you know them. Contacts.sync, a moment later, opens their channel.)
		Beside.state("38").step = "done"
		Beside.state("38").erase("due")
		Game.flags[String(Regiments.STORY["38"])] = true
		Beside.uro_joins()
	send_back()


# ================================================================ the hub

static func objectives() -> Array:
	match step():
		"hunker":
			return [{"text": "Talk to %s (way to Christophsis)" % Cast.short_of(who_flies()), "done": false, "act": "talk_" + who_flies()}]
		"pilot":
			if ChipStory.recruits().is_empty() and Kamino.used():
				return [{"text": "Recruits: 0. Pick up clones: Kamino", "done": false, "act": "world_" + Kamino.WORLD}]
			return [ChipStory.pilot_goal()]
		"minks":
			return [{"text": "Talk to %s (2 men for Christophsis)" % Cast.short_of("minks"), "done": false, "act": "talk_minks"}]
		"run":
			return [{"text": "Christophsis: under way", "done": false, "act": "vet_run"}]
		"docket":
			if state().get("told", false):
				return [{"text": "Talk to %s (the docket)" % Cast.short_of(reader()), "done": false, "act": "talk_" + reader()}]
			return [{"text": "The docket: Vale is reading it", "done": false, "act": "next_turn", "wait": "1 turn"}]
		"general":
			return Cold.objectives()
	return []


static func who_flies() -> String:
	return "minks" if Cast.gone("hunker") else "hunker"


static func reader() -> String:
	return "minks" if Cast.gone("vale") or Envoy.away("vale") else "vale"


## Has this man something to say about it right now?
static func urgent(id: String) -> bool:
	match step():
		"hunker":
			return id == who_flies()
		"minks":
			return id == "minks"
		"docket":
			return id == reader() and bool(state().get("told", false))
	return false


static func talk(_id: String) -> Dictionary:
	var n := {}
	var title := ""
	match step():
		"hunker":
			title = "The way there"
			n.start = {"say": ["Sir! Minks says you want to go somewhere I'm not allowed to ask about.", "Come and look at the shuttle. I'll do the not asking down there."] if who_flies() == "hunker" else ["The hangar, sir. We should talk about how you get there."],
				"opts": [["\"Show me.\"", "!vet_hangar>", 1], ["\"Not now.\"", "wait", 0]]}
			n.wait = {"say": ["She's not going anywhere, sir. That's the problem."] if who_flies() == "hunker" else ["Whenever you're ready, sir."], "opts": [["\"Soon.\"", "", 0]]}
		"minks":
			title = "Two men"
			n.start = {"say": ["Two men, sir. That was the deal. Your choice.", "Not the ones with a station, though. Somebody has to be on the table and on the guns and on the engines while you're away."],
				"opts": [["\"Let me see who's free.\"", "!vet_pick>", 1], ["\"Not yet.\"", "wait", 0]]}
			n.wait = {"say": ["He'll wait, sir. I don't know how long."], "opts": [["\"Not long.\"", "", 0]]}
		"docket":
			title = "The docket"
			n.start = {"say": ["Sir. The docket. I have read what is left of it.", "I would like you to see it on the holotable. It is mostly a hole."] if reader() == "vale" else ["Sir. We've read what's left of that docket. You should see it."],
				"opts": [["\"Show me.\"", "!vet_stamp>", 1], ["\"In a minute.\"", "wait", 0]]}
			n.wait = {"say": ["Of course, sir. I have it in a folder. The folder is in a folder."] if reader() == "vale" else ["Yes, sir."], "opts": [["\"Thank you.\"", "", 0]]}
	return {"id": "chat", "title": title, "nodes": n}


## What was asked for in a talk. "pick" is main.gd's (VetPick).
static func act(what: String) -> void:
	match what:
		"vet_hangar" when step() == "hunker":
			_go("hangar")
		"vet_pick" when step() == "minks":
			state().picking = true
			Game.changed.emit()
		"vet_stamp" when step() == "docket":
			_go("stamp")


## The pick should open (main.gd asks once).
static func take_pick() -> bool:
	var on := step() == "minks" and bool(state().get("picking", false))
	if on:
		state().erase("picking")
	return on


static func title() -> String:
	if step() == "general":
		return Cold.title()
	return "The docket" if step() in ["docket", "stamp"] else "Three chairs"
