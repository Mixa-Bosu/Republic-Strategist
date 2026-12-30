class_name Ridge
extends RefCounted
## Lieutenant Rook's story in the campaign: a ridge on Mimban, six men in three
## holes and a joke with a long middle.
##
##   1  Somebody nods off at Chime's console, and Rook has the whole bunk room
##      up at three in the morning (bunks.txt). From the turn he has told you
##      about his eleven (Talks, "Eleven names"), and once Mimban is near
##   2  Two to four turns later Vale reads out what became of the last men on
##      that ridge (report.txt). Rook goes back to his lockers
##   3  You talk to him: RidgeRun plays what he tells you, part by part
##   4  The turn after it: Minks's book and Vale's papers (file.txt)
##   5  Two turns after that, once a ship of yours is over Mimban, he asks for
##      a night on the same ridge: the mission (RidgeFight) and the last scene
##      (RidgeLast), both in RidgeRun
##
## Game.sides.ridge = {
##   v 1
##   step       ""      nothing yet
##              bunks   the night has been
##              report  Vale has the report: he reads it out as soon as there's room
##              ready   you've heard it: "Talk to Lt. Rook"
##              run     RidgeRun, from `part`
##              told    he has told you all of it
##              done    the report is corrected
##              asks    he'd like to go back there for a night: "Talk to Lt. Rook"
##              night   RidgeRun, from `part` (its NIGHT)
##              over    six men out, six men back, and the joke to its end
##   near       the turn all of it could begin
##   since      the turn of the last scene
##   due        the scene main.gd should play now
##   part       which part of RidgeRun you're in
##   mark_in, mark   a checkpoint in that part (VetPart.reached), and which part
##   carry      on his way to command: what he brings from the last part of it
##   run        what he has found on that way (RunStory)
##   res        {part: what it said when it was over}
##   men        who goes with him: [uid] nine of them, the first six in the holes
##   out        how that fight went (RidgeFight.out), for the report
## }

const TITLE := "The ridge"
const WORLD := "mimban"
const KNOWN := "rook_2"        ## he has gone through his eleven names with you
const FIRST := 2               ## turns from then to the night
const SOON := 2                ## ... from the night to the report, if you're over Mimban,
const LATE := 4                ## ... and if you aren't
const AGAIN := 2               ## ... and from the file to the night he asks for
const STORIES := {"ridge_bunks": "bunks", "ridge_report": "report", "ridge_file": "file"}
## Who has to be aboard and on his feet for each of them.
const NEEDS := {"ridge_bunks": ["rook"], "ridge_report": ["rook", "vale"], "ridge_file": ["rook", "minks", "vale"]}
const FIVE := ["Mutter", "Dibs", "Bump", "Snag", "Lobe"]
## Whoever else is about in those scenes, by his name in a story.
const ABOUT := ["minks", "vale", "chime", "soi", "hunker", "uro", "looker", "crowe", "cider", "marker", "finch", "halves", "dumpling", "bell"]
## Who is up first when Finch isn't aboard (he sleeps in his bed, too).
const EARLY := ["finch", "crowe", "halves", "looker", "dumpling", "cider", "marker"]


static func state() -> Dictionary:
	if not Game.sides.has("ridge"):
		Game.sides.ridge = {"v": 1, "step": ""}
	return Game.sides.ridge


static func step() -> String:
	return String((Game.sides.get("ridge", {}) as Dictionary).get("step", ""))


static func _to(what: String) -> void:
	var s := state()
	s.step = what
	s.since = Game.turn
	Game.queue_save()
	Game.changed.emit()


## Has he told you?
static func told() -> bool:
	return step() == "told" or corrected()


## ... and does the report say so?
static func corrected() -> bool:
	return step() in ["done", "asks", "night", "over"]


## All of it, the night on the ridge too.
static func over() -> bool:
	return step() == "over"


## Is there something for RidgeRun to play?
static func on() -> bool:
	return step() in ["run", "night"]


# ================================================================ the clock

## With the war's clock and after every war step (SideStories.tick).
static func tick() -> void:
	var s := state()
	if String(s.get("due", "")) != "":
		return
	match step():
		"":
			if not Game.story.get("done", {}).has(KNOWN) or not Cast.close_enough("rook", Cast.STORY_REL) or not near():
				return
			if not s.has("near"):
				s.near = Game.turn
			if Game.turn >= int(s.near) + FIRST and _can("ridge_bunks"):
				s.due = "ridge_bunks"
				Game.changed.emit()
		"bunks":
			var n := Game.turn - int(s.get("since", 0))
			if n >= LATE or n >= SOON and there():
				_to("report")
				s.due = "ridge_report"
		"told":
			if Game.turn > int(s.get("since", 0)):
				s.due = "ridge_file"
				Game.changed.emit()
		"done":
			if Game.turn >= int(s.get("since", 0)) + AGAIN and problem() == "" and calm() and here("rook"):
				_to("asks")


## Is Mimban any business of yours yet? A world of yours is next to it, or a
## fleet of yours is there. In a galaxy without it this never holds him up.
static func near() -> bool:
	if not Game.planets.has(WORLD):
		return true
	return there() or String(Game.planets[WORLD].owner) == Game.REPUBLIC \
		or (Game.planets[WORLD].links as Array).any(func(l): return Game.planets.has(l) and String(Game.planets[l].owner) == Game.REPUBLIC)


static func there() -> bool:
	return Game.planets.has(WORLD) and Game.armies_at(WORLD, Game.REPUBLIC).any(func(a): return a.has("ship"))


## Aboard, and on his feet. (id: his name in a story)
static func here(word: String) -> bool:
	var id := String(VnBust.ALIAS.get(word, word))
	return not Cast.gone(id) and not Cast.away(id) and not Game.cast_wounded(id)


## Nothing else is going on: none of the chapters, and nobody waits for you in
## the hangar.
static func calm() -> bool:
	return SideStories._open() and Game.ground_call.is_empty() and Veteran.step() in ["", "general"] and Cold.step() in ["", "done"] \
		and not Soi.step() in ["call", "run"] and not Emberwake.hunting() and Beside.asking("rook") == ""


static func _can(what: String) -> bool:
	return calm() and (NEEDS[what] as Array).all(here)


# ================================================================ the scenes aboard

## The one to play now ("" = none). One the game was closed in the middle of
## plays again.
static func take_due() -> String:
	var what := String(state().get("due", ""))
	return what if what != "" and _can(what) else ""


static func story_path(what: String) -> String:
	return "res://story/ridge/%s.txt" % String(STORIES.get(what, what))


## Who is in them: whoever isn't aboard or is in bed with a wound is left out,
## and somebody else has Finch's bunk and his one line.
static func names() -> Dictionary:
	var out := {}
	for w in ABOUT:
		if not here(w):
			out[w] = null
	if not here("finch"):
		for w in EARLY:
			if here(w):
				out.finch = w
				out[w] = null          # (not twice)
				break
	return out


static func after_story(what: String) -> void:
	var s := state()
	s.erase("due")
	match what:
		"ridge_bunks":
			_to("bunks")
		"ridge_report":
			_to("ready")
			Game._log("Lt. Rook has gone back to his lockers.", "ridge_report", {})
		"ridge_file":
			Game.add_rel("rook", 8)
			_to("done")
			Game._log("Report corrected: Mimban, the ridge. On watch: %s, %s, %s, %s, %s." % FIVE, "ridge_file", {})


# ================================================================ what he tells you

## He's at his lockers, and you've heard the report. Or he'd like to go back.
static func asking(id: String) -> bool:
	return id == "rook" and here("rook") and Game.ground_call.is_empty() and (step() == "ready" or step() == "asks" and problem() == "")


## What's in the way of that night ("" = nothing).
static func problem() -> String:
	if not Game.ground_call.is_empty():
		return "Ground mission: hangar"
	if not Game.planets.has(WORLD):
		return ""
	if not there():
		return "Needs: a ship at Mimban"
	return "Space battle: Mimban" if Game.battles.has(WORLD) else ""


static func _too_far() -> bool:
	return Game.planets.has(WORLD) and not there()


static func talk() -> Dictionary:
	if step() == "asks":
		return {"id": "chat", "title": TITLE, "nodes": {
			"start": {"say": ["They've dug the ridge out again, sir. Same trench. Same three holes.", "They need a man on the set tonight."],
				"opts": [["\"Who have they got?\"", "who", 0], ["\"Not tonight, Rook.\"", "wait", 0]]},
			"who": {"say": ["Nobody yet, sir. I said I'd ask you first."],
				"opts": [["\"It's yours, Rook. Pick your men.\"", "!side_ridge>", 2], ["\"Not tonight, Rook.\"", "wait", 0]]},
			"wait": {"say": ["Yes, sir. It'll be dark there tomorrow as well."], "opts": [["\"I'll be back.\"", "", 0]]}}}
	return {"id": "chat", "title": TITLE, "nodes": {
		"start": {"say": ["Sir. There's a rifle here wants cleaning."],
			"opts": [["\"Give it here, Rook.\"", "!side_ridge>", 2], ["\"Later, Rook.\"", "wait", 0]]},
		"wait": {"say": ["It'll keep, sir."], "opts": [["\"I'll be back.\"", "", 0]]}}}


## You said yes: main.gd starts RidgeRun.
static func act() -> void:
	if step() == "ready":
		state().part = ""
		_to("run")
	elif step() == "asks" and problem() == "":
		pick()
		state().part = ""
		_to("night")


## Everything RidgeRun has to say about a part that's over.
static func book(part: String, res: Dictionary) -> void:
	var all: Dictionary = state().get_or_add("res", {})
	all[part] = res.duplicate(true)


## What a part said, or `other` if it hasn't been played (Ridge.got("set", "let_go", 0)).
static func got(part: String, what: String, other: Variant = null) -> Variant:
	return (state().get("res", {}).get(part, {}) as Dictionary).get(what, other)


## His way to command, for the lines about it in told.txt: whether he went at
## all, and what became of Epsilon (RunStory; "" if they never met).
static func set_flags() -> void:
	var s := state()
	Game.flags.ridge_run = "yes" if s.has("run") else "no"
	Game.flags.ridge_epsilon = String((s.get("run", {}) as Dictionary).get("epsilon", ""))


## He has told you all of it.
static func finish() -> void:
	var s := state()
	for k in ["part", "mark", "mark_in", "carry"]:
		s.erase(k)
	Game.add_rel("rook", 12)
	_to("told")


# ================================================================ the night on the ridge

## Rook picks them himself: the nine who have been at it longest of whoever is
## fit and at Mimban. The first six go out, an old hand and a new one to a hole.
static func pick() -> void:
	var men := []
	for a in Game.armies:
		if a.faction != Game.REPUBLIC or Game.in_transit(a) or Game.planets.has(WORLD) and String(a.get("planet", "")) != WORLD:
			continue
		for sq in a.squads:
			if not Brig.guards(sq):
				men.append_array(sq.troopers.filter(func(t): return Works.fit(t) and String(t.get("cast", "")) != "rook"))
	men.sort_custom(TeamSize.before)
	men = men.slice(0, 9)
	while men.size() < 9:
		men.append(_local(men.size()))
	state().men = [men[0], men[8], men[1], men[7], men[2], men[6], men[3], men[4], men[5]].map(func(t): return int(t.uid))


## One of the men who hold the ridge now, when you haven't got nine.
static func _local(i: int) -> Dictionary:
	return {"uid": -3400 - i, "name": "CT-%d" % (7204 + i * 137), "rank": "private", "role": "", "cls": "infantry", "ally": true}


static func him() -> Dictionary:
	var t := Game.cast_trooper("rook")
	return t if not t.is_empty() else Cast.guest("rook")


## Everybody who is in it, he first: {"trench": [four], "holes": [six]}
static func teams() -> Dictionary:
	var all := []
	for u in state().get("men", []):
		var t := {} if int(u) <= -3400 and int(u) > -3420 else Game.trooper_by_uid(int(u))
		all.append(t if not t.is_empty() else _local(clampi(-3400 - int(u), 0, 19) if int(u) < 0 else all.size()))
	while all.size() < 9:
		all.append(_local(all.size()))
	return {"holes": all.slice(0, 6), "trench": [him()] + all.slice(6, 9)}


## The night is over: experience, records, who has to lie down for a while. The
## card for the report (BattleReport.ground).
static func finish_night() -> Dictionary:
	var s := state()
	var out: Dictionary = s.get("out", {})
	var down: Array = out.get("down", [])
	var kills: Dictionary = out.get("kills", {})
	var fate: Dictionary = out.get("fate", {})
	var rows := []
	var t2 := teams()
	for t in t2.trench + t2.holes:
		var u := int(t.uid)
		var fell: bool = down.any(func(d): return int(d) == u)
		var k := int(kills.get(u, kills.get(str(u), 0)))
		rows.append({"t": t, "army": -3, "kills": k, "rank": RankRules.step(t), "down": fell, "dead": false, "ko": bool(t.get("ally", false))})
		if t.get("ally", false):
			continue
		# (As after any fight: one for being there, one for the win, one for each droid.)
		Game.award_xp(t, 2 + k, true)
		Game.log_fight(t, WORLD, true, k, fell)
		var how := String(fate.get(u, fate.get(str(u), "fine")))
		Downed.book(t, "wounded" if fell and how != "dead" else how, WORLD)
	var card := {"kind": "ridge", "won": true, "title": "Ridge held", "place": String(Game.planets.get(WORLD, {}).get("name", "Mimban")), "what": TITLE, "foes": int(out.get("foes", 0)),
		"foes_left": 0, "droids": true, "men": rows, "freed": [], "lines": [["star", "Men out: 6. Men back: 6"]]}
	for k in ["part", "men", "out"]:
		s.erase(k)
	Game.add_rel("rook", 10)
	_to("over")
	Game._log("The ridge held for a night. Men out: 6. Men back: 6.", "ridge_night", {})
	return card


# ================================================================ the hub

## The line for the hub's checklist.
static func objectives() -> Array:
	if asking("rook"):
		return [{"text": "Talk to %s" % Cast.short_of("rook"), "done": false, "act": "talk_rook"}]
	if step() == "asks" or step() == "done" and Game.turn >= int(state().get("since", 0)) + AGAIN:
		if _too_far():
			return [{"text": "Rook: reach Mimban", "done": false, "act": "world_" + WORLD}]
	return []


## His entry in the crew's files (CrewFile): {state, line, act, short}.
static func entry() -> Dictionary:
	match step():
		"over":
			return {"state": "done"}
		"done", "asks" when _too_far():
			return {"state": "now", "line": "Reach Mimban", "act": "world_" + WORLD}
		"ready" when not Game.ground_call.is_empty():
			return _waits("Ground mission: hangar")
		"asks" when problem() != "":
			return _waits(problem())
		"ready", "run", "asks", "night":
			return {"state": "now", "line": "Ready to talk", "act": "talk_rook"} if here("rook") else _waits("Waits for: Lt. Rook")
		"":
			if not Game.story.get("done", {}).has(KNOWN):
				return {"state": "locked"}
			if not near():
				return {"state": "now", "line": "Reach Mimban", "act": "world_" + WORLD}
	if not calm():
		return _waits("Opens after: another mission")
	return {"state": "wait", "line": "Next scene: starts by itself" if told() else "Opens by itself. Next turns", "act": "", "short": "In a few turns"}


static func _waits(line: String) -> Dictionary:
	return {"state": "wait", "line": line, "act": "", "short": "Waiting"}


# ================================================================ the test menu

## The campaign as it is when `what` begins (DevMenu): "" | a scene aboard
## ("bunks", "report", "file") | "ready" | a part of RidgeRun | "done" | "asks" | "over".
## Returns what's in the way.
static func try_out(what: String) -> String:
	for w in NEEDS.get("ridge_" + what, ["rook"]):
		if what != "" and not here(w):
			return "%s: not aboard, or wounded" % Cast.short_of(w)
	Game.sides.erase("ridge")
	var s := state()
	if what == "":
		return ""
	if not SideStories._open():
		Game.chip.step = "hunt"
		Game.chip.due = ""
	Game.story.get_or_add("done", {})[KNOWN] = true
	Game.add_rel("rook", maxi(0, Cast.STORY_REL - Game.rel("rook")))
	s.near = Game.turn
	match what:
		"bunks", "report", "file":
			_to({"bunks": "", "report": "report", "file": "told"}[what])
			s.due = "ridge_" + what
			if not calm():
				return "Another chapter is on. This one waits for it."
		"ready", "done", "asks", "over":
			_to(what)
		"mission", "last":
			pick()
			s.part = what
			_to("night")
		_:
			s.part = what
			_to("run")
	return ""
