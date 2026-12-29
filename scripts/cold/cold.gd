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
##   board   who went with Rook, Vale and Chime: [uid], out of whoever was left
##   hurt, down, kills, fights, foes     how it went so far (ColdFight.out)
##   home_turn, told, trial }
##
## It goes wrong, and Renn flees into space with few droids aboard. Rook, Vale
## and Chime board his ship, with whoever you add from the men left on the Mixoo.
## Losing one of the three = that fight again. Of the others nobody dies in
## here: whoever goes down is wounded when it's over.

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
## can't do without goes down with you (Cast.safe: they have a station), and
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
				if t.get("droid", false) or t.get("hero", false) or t.get("wounded", false) or Cast.safe(t):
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


## Who is down there with you (soldiers).
static func men() -> Array:
	return _them("men")


## Who fills up the boarding party.
static func board() -> Array:
	return _them("board")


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


## Who is who in the scene that plays now (ColdRun, the scene player's names).
static func cast_for(called: String) -> Dictionary:
	var out := {"you": null}
	var put := func(word: String, who: Array, n: int) -> void:
		for i in n:
			out[word + str(i + 1)] = who[i] if i < who.size() else null
	put.call("m", _there(called), 8)
	if called in ["who", "bridge"]:
		put.call("b", board(), FILL[1])
	return out


## Who comes along inside: m1 at the last lock is whoever opened it, and nobody
## who went down in the prison walks about in it a minute later (as long as two
## of them are on their feet).
static func _there(called: String) -> Array:
	var all := men()
	if not called in ["cells", "office"]:
		return all
	var down: Array = state().get("down", [])
	var up := all.filter(func(t): return not down.any(func(d): return int(d) == int(t.uid)))
	for t in all:
		if up.size() < LEAST and not up.has(t):
			up.append(t)
	if called == "cells":
		var by := up.find_custom(func(t): return int(t.uid) == int(state().get("by", 0)))
		if by > 0:
			up.push_front(up.pop_at(by))
	return up


static func set_flags() -> void:
	var f: Dictionary = Game.flags
	f.c_men = str(men().size())
	f.c_board = str(board().size())
	f.c_first = "yes" if not ["496", "91", "50"].any(func(r): return Contacts.open(r)) else "no"      # (his is the first of the five)


# ================================================================ how it went

## A fight is won: what it cost them, and who did what (ColdFight.out).
static func book(won: Dictionary, fought: Array) -> void:
	var s := state()
	var hurt: Dictionary = s.get_or_add("hurt", {})
	var lack: Dictionary = won.get("hurt", {})
	for u in lack:
		hurt[str(u)] = int(lack[u])
	var kills: Dictionary = s.get_or_add("kills", {})
	for u in won.get("kills", {}):
		kills[str(u)] = int(kills.get(str(u), 0)) + int(won.kills[u])
	var down: Array = s.get_or_add("down", [])
	for u in won.get("down", []):
		if not down.any(func(d): return int(d) == int(u)):
			down.append(int(u))
	var fights: Dictionary = s.get_or_add("fights", {})
	for t in fought:
		fights[str(t.uid)] = int(fights.get(str(t.uid), 0)) + 1
	s.foes = int(s.get("foes", 0)) + int(won.get("foes", 0))
	if won.has("open"):
		s.by = int(won.get("by", 0))
		s.block = int(won.open[-1]) + 1 if not (won.open as Array).is_empty() else 3


## All of it is over: experience, records, who has to lie down for a while. The
## card for the report (BattleReport.ground).
static func finish() -> Dictionary:
	var s := state()
	var rows := []
	var down: Array = s.get("down", [])
	var kills: Dictionary = s.get("kills", {})
	var fights: Dictionary = s.get("fights", {})
	for t in men() + three() + board():
		var u := int(t.uid)
		var fell: bool = down.any(func(d): return int(d) == u)
		var k := int(kills.get(str(u), 0))
		rows.append({"t": t, "army": -3, "kills": k, "rank": RankRules.step(t), "down": fell, "dead": false, "ko": bool(t.get("ally", false))})
		if t.get("ally", false) or s.has("trial"):
			continue
		# (As after any fight: one for being there, one for the win, one for each droid.)
		Game.award_xp(t, 2 * int(fights.get(str(u), 1)) + k, true)
		Game.log_fight(t, WORLD, true, k, fell)
		if fell:
			t.wounded = true
			t.scarred = true
	var card := {"won": true, "title": "General Renn captured", "place": String(Game.planets.get(WORLD, {}).get("name", "Umbara")), "what": "Cold Store Nine", "foes": int(s.get("foes", 0)),
		"foes_left": 0, "droids": true, "men": rows, "freed": ["%d tank crew, 38th Armoured Division" % CREWS],
		"lines": [["comm", "Channel open: Commander Bulwark"]]}
	if s.has("trial"):
		run_back()
		return card
	for k in ["part", "hurt", "down", "kills", "fights", "foes", "men", "board", "by", "block"]:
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
