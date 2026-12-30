class_name Cold
extends RefCounted
## Cold Store Nine: the hunt for General Renn on Umbara (scenes 24 to 29 of the
## script). It begins where the lift's chapter ends (Veteran.step "general",
## which stays there for good). ColdRun plays it in one go, from the ride down to
## the crews coming home; the brig is a scene of its own a turn later. The scenes
## are story/cold/*.txt, the places scripts/live/places/cold_*.gd, the two fights
## ColdFight.
##
## State: Game.sides.cold {
##   step    ""     pick who comes down with you ("cold_pick" on the goal list)
##           run    ColdRun, from `part`. It is saved at every part
##           home   he is in the brig. A turn later he talks
##           brig   ("cold_brig")
##           done
##   men     who came down with you: [uid]
##   two     the two of them who go to the alarm posts with Commander Bulwark
##   mark    where that goes on from (ColdAlarms.mark), as long as it isn't won
##   board   who went with Rook, Vale and Chime: [uid], out of whoever was left
##   fates   {uid: "up" | "wounded" | "dead"}: who went down in a fight so far, and
##           what became of him (Downed). Bulwark's own men are in it too
##   lost    [uid] of those who died: they are off the roster already
##   hurt, kills, fights, foes     how it went so far (ColdFight.out)
##   home_turn, told, trial }
##
## It goes wrong, and Renn flees into space with few droids aboard. Rook, Vale
## and Chime board his ship, with whoever you add from the men left on the Mixoo.
## Losing one of the three = that fight again. For everybody else a fight in here
## is like any other: whoever goes down has to be stabilised, and the second time
## he dies without a medic. A fight that is lost is played again, so only a won
## one counts. Whoever is wounded stays behind from there on (standing); with
## fewer than LEAST left, men of the 38th come along (squad).

const WORLD := "umbara"
const THREE := ["rook", "vale", "chime"]
const LEAST := 2               ## come down with you
const FILL := [3, 5]           ## room besides the three: at least, at most (a shuttle takes eight)
const WAIT := 1                ## turns from coming home to the brig
const CREWS := 19              ## of Bulwark's men
static var ready := true       ## the campaign goes there (the dev menu always does)


static func state() -> Dictionary:
	return Game.sides.get("cold", {})


static func step() -> String:
	return String(state().get("step", ""))


static func _go(to: String) -> void:
	if not Game.sides.has("cold"):
		Game.sides.cold = {}
	Game.sides.cold.step = to
	Game.queue_save()
	Game.changed.emit()


## Has the way there opened? (the docket has been read)
static func open() -> bool:
	return Game.phase == "campaign" and Veteran.step() == "general"


## Is he in the brig?
static func over() -> bool:
	return step() in ["home", "brig", "done"]


## ... and has he told you what the chip is?
static func told() -> bool:
	return step() == "done"


# ================================================================ who comes

## Everybody of yours aboard who is fit for it, senior first. Nobody the story
## can't do without goes down with you (Cast.stays: they have a station), and
## nobody who guards the brig.
static func free_men() -> Array:
	var out := []
	for a in Game.armies:
		if a.faction != Game.REPUBLIC or not Aboard.with_you(a):
			continue
		for sq in a.get("squads", []):
			if Brig.guards(sq):
				continue
			for t in sq.troopers:
				if t.get("droid", false) or t.get("hero", false) or t.get("wounded", false) or Cast.stays(t):
					continue
				if String(t.get("cast", "")) in THREE:
					continue
				out.append(t)
	out.sort_custom(TeamSize.before)
	return out


## Those of them who are still up there when Rook asks.
static func left_aboard() -> Array:
	var gone: Array = state().get("men", [])
	return free_men().filter(func(t): return not gone.any(func(u): return int(u) == int(t.uid)))


## How many can come down with you, and how many fit in beside the three.
static func most() -> int:
	return TeamSize.limit()


static func fill() -> int:
	return clampi(TeamSize.limit() - THREE.size(), FILL[0], FILL[1])


## Why you can't go now ("" = you can). He is to be taken alive: there has to be
## a cell for him.
static func problem() -> String:
	if not Brig.working():
		return Brig.problem()
	for id in THREE:
		if Cast.away(id):
			return "%s: off the ship" % Cast.short_of(id)
	if not Game.ground_call.is_empty():
		return "Ground mission: hangar"
	var ship := Game.mixoo_ship()
	if not ship.is_empty():
		if Game.in_transit(ship):
			return "Mixoo-1: under way"
		if Game.battles.has(String(ship.planet)):
			return "Space battle: %s" % String(Game.planets[ship.planet].name)
		if ChipStory.drained(ship):
			return "Mixoo-1: engines off, scan running"
	var n := free_men().size()
	return "" if n >= LEAST else "Fit soldiers aboard: %d. Needed: %d" % [n, LEAST]


## They're picked: down you go.
static func take(men: Array) -> void:
	var s := {"step": "run", "part": "", "men": men.map(func(t): return int(t.uid))}
	if state().has("trial"):
		s.trial = state().trial
	Game.sides.cold = s
	Game.queue_save()
	Game.changed.emit()


static func pick_board(men: Array) -> void:
	state().board = men.map(func(t): return int(t.uid))


static func _them(key: String) -> Array:
	return (state().get(key, []) as Array).map(func(u): return Game.trooper_by_uid(int(u))).filter(func(t): return not t.is_empty())


## Who came down with you (soldiers), without those who died.
static func men() -> Array:
	return _them("men").filter(func(t): return fate(int(t.uid)) != "dead")


## Who fills up the boarding party.
static func board() -> Array:
	return _them("board").filter(func(t): return fate(int(t.uid)) != "dead")


## What became of him in a fight so far: "" (nothing), "up" (went down and stands
## again), "wounded" or "dead".
static func fate(uid: int) -> String:
	var s := state()
	if (s.get("down", []) as Array).any(func(d): return int(d) == uid):
		return "wounded"               # (a save from before the fates)
	return String((s.get("fates", {}) as Dictionary).get(str(uid), ""))


static func _stands(t: Dictionary) -> bool:
	return fate(int(t.uid)) in ["", "up"]


## Those of yours down there who are on their feet.
static func standing() -> Array:
	return men().filter(_stands)


## Who goes in with you: them, and men of Bulwark's if there are fewer than LEAST.
static func squad() -> Array:
	var got := standing()
	for i in 6:
		if got.size() >= LEAST:
			break
		var t := trooper(i)
		if _stands(t):
			got.append(t)
	return got


## The two for the alarm posts. (Nobody picked, in a try-out: the first two.)
static func two() -> Array:
	var got := _them("two").filter(_stands)
	return got if got.size() == LEAST else standing().slice(0, LEAST)


static func pick_two(who: Array) -> void:
	state().two = who.map(func(t): return int(t.uid))
	state().erase("mark")
	Game.queue_save()


## ... those of them who are on their feet afterwards.
static func two_back() -> Array:
	return _them("two").filter(_stands)


## Rook, Vale and Chime as soldiers for that one fight. None of them is on a
## roster of yours, so nothing is booked on them; each has a number of his own
## (ColdFight tells them apart by it).
static func three() -> Array:
	var out := []
	for i in THREE.size():
		var t := Cast.guest(THREE[i])
		t.uid = -3210 - i
		if THREE[i] == "chime":
			t.cls = "signaller"
		out.append(t)
	return out


## Commander Bulwark and his men: the first one used to fit alarms and goes to the
## yard with him (ColdAlarms), the others fill up a squad that is too small. They
## are the 38th's: nothing is booked on them.
static func bulwark() -> Dictionary:
	var t := Beside._man("38", "bulwark", -3301)
	t.name = "Bulwark"
	return t


static func trooper(i := 0) -> Dictionary:
	# (the first is the one with the spanner: ColdLandCamp.LOOKS)
	var cls := "ordnance" if i == 0 else "infantry"
	var t := {"name": "Trooper", "rank": "corporal" if i == 0 else "private", "role": String(Classes.info(cls).role), "cls": cls, "reg": "38", "uid": 7506 if i == 0 else 7810 + i * 101}
	t.look = TrooperRig.look_for(t)
	t.merge({"uid": -3302 - i, "ally": true}, true)
	return t


## Who is who in the scene that plays now (ColdRun, the scene player's names).
static func cast_for(called: String) -> Dictionary:
	var out := {"you": null}
	var put := func(word: String, who: Array, n: int) -> void:
		for i in n:
			out[word + str(i + 1)] = who[i] if i < who.size() else null
	put.call("m", _there(called), 8)
	if called in ["who", "bridge"]:
		put.call("b", board().filter(_stands), FILL[1])
	return out


## m1, m2 ... of a scene. At the tanks it is whoever of yours is on his feet, the
## two who come back from the yard first. Inside it is the squad, and m1 at the
## last lock is whoever opened it.
static func _there(called: String) -> Array:
	match called:
		"line":
			return men()
		"easy":
			var back := two_back()
			return back + standing().filter(func(t): return not back.any(func(o): return is_same(o, t)))
	var all := squad()
	if called == "cells":
		var by := all.find_custom(func(t): return int(t.uid) == int(state().get("by", 0)))
		if by > 0:
			all.push_front(all.pop_at(by))
	return all


static func set_flags() -> void:
	var f: Dictionary = Game.flags
	f.c_men = str(squad().size())
	f.c_board = str(board().size())
	f.c_back = str(two_back().size())      # (how many of the two came back on their feet)
	f.c_easy = "yes" if two_back().size() == LEAST and _stands(trooper()) else "no"      # (nobody went down at the alarm posts)
	f.c_first = "yes" if not ["496", "91", "50"].any(func(r): return Contacts.open(r)) else "no"      # (his is the first of the five)


# ================================================================ how it went

## A fight is won: what it cost them, and who did what (ColdFight.out). Whoever
## died in it is off the roster from here on. All else goes on their records when
## the chapter is over (finish).
static func book(won: Dictionary, fought: Array) -> void:
	var s := state()
	_mend()
	var hurt: Dictionary = s.get_or_add("hurt", {})
	var lack: Dictionary = won.get("hurt", {})
	for u in lack:
		hurt[str(u)] = int(lack[u])
	var kills: Dictionary = s.get_or_add("kills", {})
	for u in won.get("kills", {}):
		kills[str(u)] = int(kills.get(str(u), 0)) + int(won.kills[u])
	var fights: Dictionary = s.get_or_add("fights", {})
	for t in fought:
		fights[str(t.uid)] = int(fights.get(str(t.uid), 0)) + 1
	s.foes = int(s.get("foes", 0)) + int(won.get("foes", 0))
	if won.has("open"):
		s.by = int(won.get("by", 0))
		s.block = int(won.open[-1]) + 1 if not (won.open as Array).is_empty() else 3
	s.erase("mark")
	for u in won.get("fates", {}):
		var how := String(won.fates[u])
		if how == "fine":
			continue
		s.fates[str(u)] = how
		if how == "dead":
			(s.get_or_add("lost", []) as Array).append(int(u))
		var t := Game.trooper_by_uid(int(u))
		if t.is_empty() or t.get("ally", false) or s.has("trial"):
			continue
		if how != "dead":
			# (That he has been down is on his record from now on. Whoever has to
			# lie down for it does so at the end: finish().)
			Downed.book(t, "up", WORLD)
			continue
		Game.log_fight(t, WORLD, true, int(kills.get(str(u), 0)), true)
		Downed.book(t, "dead", WORLD)


## A save from before the fates kept only who went down.
static func _mend() -> void:
	var s := state()
	var fates: Dictionary = s.get_or_add("fates", {})
	for u in s.get("down", []):
		fates[str(int(u))] = "wounded"
	s.erase("down")


## All of it is over: experience, records, who has to lie down for a while. The
## card for the report (BattleReport.ground).
static func finish() -> Dictionary:
	var s := state()
	_mend()
	var rows := []
	var kills: Dictionary = s.get("kills", {})
	var fights: Dictionary = s.get("fights", {})
	for t in men() + three() + board():
		var u := int(t.uid)
		var how := fate(u)
		var k := int(kills.get(str(u), 0))
		rows.append({"t": t, "army": -3, "kills": k, "rank": RankRules.step(t), "down": how == "wounded", "dead": false, "ko": bool(t.get("ally", false))})
		if t.get("ally", false) or s.has("trial"):
			continue
		# (As after any fight: one for being there, one for the win, one for each droid.)
		Game.award_xp(t, 2 * int(fights.get(str(u), 1)) + k, true)
		Game.log_fight(t, WORLD, true, k, how != "")
		Downed.book(t, "wounded" if how == "wounded" else "fine", WORLD)
	for u in s.get("lost", []):
		var t := Game.trooper_by_uid(int(u))
		for f in Game.fallen:
			if t.is_empty() and int(f.get("uid", 0)) == int(u):
				t = f
		if not t.is_empty():
			rows.append({"t": t, "army": -3, "kills": int(kills.get(str(int(u)), 0)), "rank": RankRules.step(t), "down": true, "dead": true, "ko": false})
	var card := {"won": true, "title": "General Renn captured", "place": String(Game.planets.get(WORLD, {}).get("name", "Umbara")), "what": "Cold Store Nine", "foes": int(s.get("foes", 0)),
		"foes_left": 0, "droids": true, "men": rows, "freed": ["%d tank crew, 38th Armoured Division" % CREWS],
		"lines": [["comm", "Channel open: Commander Bulwark"]]}
	if s.has("trial"):
		run_back()
		return card
	for k in ["part", "hurt", "fates", "lost", "kills", "fights", "foes", "men", "two", "mark", "board", "by", "block"]:
		s.erase(k)
	s.home_turn = Game.turn
	_go("home")
	Game._log("General Renn: in the brig, Mixoo-1.")
	open_channel()
	return card


## Bulwark's channel ("You've got my channel now"): the first projector behind
## Chime, unless you knew another regiment before him.
static func open_channel() -> void:
	var b := Beside.state("38")
	if String(b.get("step", "")) == "done":
		return
	b.step = "done"
	b.home_turn = Game.turn
	b.erase("due")
	Beside._met("38")
	Contacts.state("38").greeted = true      # (you've shaken his hand)


# ================================================================ timing

static func tick() -> void:
	if step() == "home" and Game.turn >= int(state().get("home_turn", 0)) + WAIT:
		_go("brig")
		Game._log("General Renn: ready for questions. Lt. Rook: at the brig.", "cold_brig", {})


## The scene main.gd should play now ("" = none).
static func take_due() -> String:
	tick()
	var on := step() == "brig" and bool(state().get("due", false))
	if on:
		state().erase("due")
	return "brig" if on else ""


static func story_path(what: String) -> String:
	return "res://story/cold/%s.txt" % what


static func after_story(what: String) -> void:
	if what == "brig" and step() == "brig":
		Game._log("The chip is an eye. In range of a Separatist mast, they see what you see.")
		_go("done")


## What was asked for on the goal list. true = main.gd opens the pick.
static func act(what: String) -> void:
	match what:
		"cold_pick" when open() and step() == "" and problem() == "":
			Game.sides.get_or_add("cold", {}).picking = true
			Game.changed.emit()
		"cold_brig" when step() == "brig":
			state().due = true
			Game.changed.emit()


static func take_pick() -> bool:
	var on := step() == "" and bool(state().get("picking", false))
	if on:
		state().erase("picking")
	return on


# ================================================================ the hub

static func objectives() -> Array:
	if not ready:
		return [{"text": "Capture General Renn, Cold Store Nine, Umbara (next update)", "done": false, "act": ""}]
	match step():
		"":
			var no := problem()
			if no != "":
				return [{"text": "Capture General Renn, Umbara (%s)" % no, "done": false, "act": ""}] + Brig.objectives()
			return [{"text": "Capture General Renn, Umbara: pick who comes", "done": false, "act": "cold_pick"}]
		"run":
			return [{"text": "Cold Store Nine: under way", "done": false, "act": "cold_run"}]
		"home":
			return [{"text": "General Renn: in the brig, not talking yet", "done": false, "act": "next_turn", "wait": "1 turn"}]
		"brig":
			return [{"text": "Question General Renn: brig", "done": false, "act": "cold_brig"}]
		"done":
			return [{"text": "More in a later update", "done": false, "act": ""}]
	return []


static func title() -> String:
	return "General Renn" if step() != "done" else "Main story"


# ================================================================ the test menu

## The dev menu: any part of it, with your own men. Nothing is booked, and
## where the story stood is put back at the end.
static func try_out(part: String) -> void:
	if step() == "run" and not state().has("trial"):
		state().part = part         # (you're on your way already: on from there)
		Game.changed.emit()
		return
	var was: Dictionary = state().get("trial", state().duplicate(true))
	var all := free_men()
	Game.sides.cold = {"step": "run", "part": part, "trial": was, "men": all.slice(0, mini(most(), maxi(LEAST, all.size() - 2))).map(func(t): return int(t.uid))}
	state().board = left_aboard().slice(0, 2).map(func(t): return int(t.uid))
	Game.changed.emit()


static func run_back() -> void:
	Game.sides.cold = state().get("trial", {})
	if Game.sides.cold.is_empty():
		Game.sides.erase("cold")
	Game.queue_save()
	Game.changed.emit()
