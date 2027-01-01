class_name Soi
extends RefCounted
## Corporal Soi's story in the campaign (story/soi/*.txt).
##
##   1  He tells you about 2 Platoon (story/soi/ask.txt): AFTER turns into the
##      hunt, once he knows you well enough (Cast.MISSION_REL)
##   2  The first ship of yours over Mygeeto is welcomed by the 496th (met.txt),
##      whether you've heard about them or not. From then on their ships fight
##      beside yours there (allies)
##   3  A ground mission won on Mygeeto: with the men still on their feet you
##      get the call from Jygat. SoiRun plays what comes of it, one part after
##      another, and saves as each begins
##   4  The 496th's channel, their armour and what their scouts hear (Beside._met)
##   5  If he's alive: the discs of 2 Platoon, still on Umbara (SoiDiscs)
##
## Game.sides.soi = {
##   v 2        this story (1, or nothing: the short one in older saves. See sync)
##   ask        "" | "ready" he wants a word | "told"
##   met        the 496th have welcomed you
##   won        you've won on the ground there: the call can come
##   step       "" | "call" it has come | "run" | "done"
##   linked     their commander takes your calls
##   part       which part of SoiRun you're in
##   men, r, team_a   who is down there, who came to help, the two for the tower (uids)
##   caught, rigged, hurt {"uid": health he lacks}, down [uids], kills {"uid": n}, fights {"uid": n}, foes
##   discs      "" | "open" | "won" | "done"    the last thing: Umbara
## }
## Beside.FIGHTS["496"] is still there for their names; nothing starts by it.

const WORLD := "mygeeto"
const AFTER := 6
const LEAST := 3               ## two climb and one holds the wall with the three
const MOST := 9                ## two and seven: what the field has room for with the three
const FILL := 6                ## men from the ships come down until there are so many
const STORIES := {"soi_ask": "ask", "soi_met": "met", "soi_home": "home"}
const DISCS := 32
const SHIPS := [["venator", "Cold Comfort"], ["frigate", "Last Lamp"]]      ## what the 496th have over Mygeeto
const TOWER := 2


static func state() -> Dictionary:
	if not Game.sides.has("soi"):
		Game.sides.soi = {"step": "", "v": 2}
	return Game.sides.soi


static func step() -> String:
	return String(state().get("step", ""))


## Does Commander Greystar take your calls? (Beside.step("496"))
static func linked() -> bool:
	return bool(state().get("linked", false))


## The way it is with him: "with" the men on Mygeeto, aboard a "ship", "hurt"
## or "dead".
static func at() -> String:
	if Cast.gone("tessek"):
		return "dead"
	var t := him()
	if t.get("wounded", false) and step() != "run":
		return "hurt"
	return String(state().get("at", "ship"))


## His own entry on the roster; in a campaign that hasn't got him on one, a
## Corporal Soi all the same.
static func him() -> Dictionary:
	if Cast.gone("tessek"):
		return {}
	var t := Game.cast_trooper("tessek")
	if t.is_empty():
		t = {"uid": -3070, "name": "Soi", "rank": "corporal", "role": "", "cls": "infantry", "cast": "tessek", "ally": true}
	return t


## A campaign was loaded. One from before this story: whoever had met the 496th
## keeps their channel, and everything else begins here.
static func sync() -> void:
	if not Game.sides.has("soi"):
		return
	var s: Dictionary = Game.sides.soi
	if int(s.get("v", 1)) >= 2:
		return
	if String(s.get("step", "")) in ["won", "done"]:
		s.linked = true
	s.step = ""
	for k in ["due", "tries", "unhurt", "home_turn"]:
		s.erase(k)
	s.v = 2


# ================================================================ the clock

## With the war's clock and after every war step (SideStories.tick). into: how
## many turns the hunt has been on.
static func tick(into: int) -> void:
	var s := state()
	if String(s.get("ask", "")) == "" and step() == "" and into >= AFTER and _free() and Cast.close_enough("tessek", Cast.MISSION_REL) and SideStories.queue() == 0:
		s.ask = "ready"
		SideStories.called()
		Game._log("Cpl. Soi would like a word, sir. He says it isn't about the scopes.", "soi_ask", {})
		Game.changed.emit()
	# (A world you held before any of this.)
	if s.get("met", false) and not s.get("won", false) and String(Game.planets.get(WORLD, {}).get("owner", "")) == Game.REPUBLIC:
		s.won = true
	_ring()


## Aboard, on his feet, and able to come and talk.
static func _free() -> bool:
	return not Cast.gone("tessek") and not Game.cast_wounded("tessek") and not Envoy.away("tessek")


## A ship of yours is over their world.
static func over() -> bool:
	return Game.armies_at(WORLD, Game.REPUBLIC).any(func(a): return a.has("ship") and not Game.in_transit(a))


## The ground there is yours, for now (main.gd, after any fight on a world).
## men: who was still on his feet.
static func landed(pid: String, men: Array) -> void:
	var s := state()
	if pid != WORLD or not s.get("met", false) or step() != "":
		return
	s.won = true
	s.men = men.filter(func(t): return not t.get("ally", false) and int(t.get("uid", 0)) > 0).map(func(t): return int(t.uid))
	_ring(true)


## The three raise their comms: when you've won there, the 496th know you, and
## Soi has let you close enough (the men in his story are his). Right after the
## fight, or later, once he has told you about them.
static func _ring(now := false) -> void:
	var s := state()
	if step() != "" or not s.get("won", false) or not s.get("met", false):
		return
	if not Cast.close_enough("tessek", Cast.MISSION_REL) or not now and _free() and String(s.get("ask", "")) != "told":
		return
	s.step = "call"
	s.ring = true
	Game.queue_save()
	Game.changed.emit()


# ================================================================ the scenes aboard

static func take_due() -> String:
	var s := state()
	if String(s.get("due", "")) != "":
		return String(s.due)
	if String(s.get("discs", "")) == "won" and not Game.cast_wounded("tessek"):
		return "soi_home"
	if not s.get("met", false) and step() == "" and over():
		return "soi_met"
	return ""


static func story_path(what: String) -> String:
	return "res://story/soi/%s.txt" % String(STORIES[what])


## Who "soi" is in a scene aboard: himself, or nobody.
static func names() -> Dictionary:
	return {"soi": null if Cast.gone("tessek") or Game.cast_wounded("tessek") else "tessek"}


static func set_flags() -> void:
	var f: Dictionary = Game.flags
	var s := state()
	f.soi_at = at() if step() in ["call", "run"] else ("dead" if Cast.gone("tessek") else ("hurt" if Game.cast_wounded("tessek") else "with"))
	f.soi_told = "yes" if String(s.get("ask", "")) == "told" else "no"
	f.soi_met = "yes" if s.get("met", false) else "no"
	f.soi_linked = "yes" if linked() else "no"
	f.soi_close = "yes" if Cast.close_enough("tessek", Cast.MISSION_REL) else "no"
	var mine := team("a") if s.has("team_a") else []
	f.soi_team = "none" if not f.soi_at in ["with", "ship"] or not s.has("team_a") else ("a" if mine.any(_is_him) else "b")
	f.soi_caught = "yes" if s.get("caught", false) else "no"
	f.soi_left = "yes" if not him().is_empty() and s.get("left", []).any(func(u): return int(u) == int(him().uid)) else "no"
	f.soi_seen = "yes" if s.get("seen", false) else "no"
	f.soi_two = "yes" if s.has("team_a") and team("b").size() > 1 else "no"
	f.soi_rigged = str(int(s.get("rigged", 0)))
	f.soi_fell = String(s.get("fell", "no"))


static func after_story(what: String) -> void:
	var s := state()
	s.erase("due")
	match what:
		"soi_ask":
			s.ask = "told"
			if not s.get("met", false):
				Game._log("Reach Mygeeto: 496th Special Environment Battalion")
		"soi_met":
			s.met = true
			if Game.battles.has(WORLD):
				allies(Game.battles[WORLD])          # (you went straight at them: they come in behind you)
			Game._log("Allies at Mygeeto: 496th Special Environment Battalion. Their ships join your space battles there.", "soi_met", {})
		"soi_home":
			s.discs = "done"
			if not Cast.gone("tessek"):
				Game.add_rel("tessek", 15)
	_ring()


# ================================================================ the sky over Mygeeto

## What fights beside you at a world, as [kind, name], once they've welcomed you:
## in the space over Mygeeto the 496th always support your battles.
static func beside(pid: String) -> Array:
	return SHIPS if pid == WORLD and state().get("met", false) else []


## Their ships in a battle over Mygeeto (SpaceCombat.start_at): nothing you own,
## so they earn nothing, cost nothing and are there again next time, and they
## pull out when they're badly hurt like yours do. Units marked `ally`.
static func allies(b: Dictionary) -> void:
	var there := beside(String(b.get("pid", "")))
	if there.is_empty() or b.get("test", false) or b.units.any(func(u): return u.has("ally")):
		return
	var top: bool = b.get("rep_top", true)
	# Beside your line, a little behind it: on the open side of it. A wave of
	# their own when you're the ones attacking (they get a shot of their own).
	var wave: int = b.get("waves", []).size() if top else 0
	for i in there.size():
		var at := Vector2(2380.0 + 270.0 * i, 250.0 + 60.0 * i)
		if not top:
			at.y = 1750.0 - at.y
		var u: Dictionary = Game.space._unit(Game.REPUBLIC, there[i][0], at, {"name": there[i][1], "ally": "496", "doctrine": "nearest", "wave": wave})
		if Game.space.CARRIERS.has(u.kind):
			var flight := {"kind": "arc170", "left": 0.0, "prep": 1.0, "paid": 0, "free": true}
			u.hangar = {"bays": 2, "queue": [flight, flight.duplicate()], "rate": 1.0, "bomber": false, "types": []}
		b.units.append(u)
	if top and b.has("waves"):
		b.waves.append({"id": wave, "at": Game._now(), "fleet": -1, "title": Regiments.title("496")})
	Game.space._log(b, "496th beside you: %s" % ", ".join(there.map(func(s): return s[1])))


## Mygeeto is contested: the Separatists come for it sooner, with more, and again
## and again for as long as a world of theirs is next to it.
static func never_let_go(pid: String) -> bool:
	return pid == WORLD


## How long until they come, against the usual. The first time they're quick.
static func wait_for(pid: String) -> float:
	if not never_let_go(pid):
		return 1.0
	var n := int(state().get("came", 0))
	return 0.7 if n == 0 else 1.6


static func they_send(pid: String, usual: Array) -> Array:
	if not never_let_go(pid):
		return usual
	var s := state()
	s.came = int(s.get("came", 0)) + 1
	var out := [{"kind": "munificent"}, {"kind": "recusant"}, {"kind": "vulture"}, {"kind": "vulture"}]
	if int(s.came) > 2:
		out.append({"kind": "munificent"})
	if beside(pid).is_empty():
		return out.slice(0, 3)          # (nobody there to help you yet)
	return out


# ================================================================ 2 Platoon's discs

## The last thing he has to do (SoiDiscs): thirty-two of them are still on
## Umbara. Open once the three have been got out of Jygat and he's alive; a ship
## there is all it takes. It's a landing like the ones beside another regiment
## (Beside.FIGHTS), without a space battle: the gunship goes in with no lights.
const UMBARA := "umbara"
const JOB := {"world": UMBARA, "mission": "clear", "title": "2 Platoon's discs: Umbara", "men": ["piton", "drift", "ash"], "along": "soi_discs",
	"known": "", "edge": {}, "discs": true,
	"card": "With you: Soi, Piton, Drift, Ash. Discs: 32. Droids: not alerted.",
	"down": "Landed: Umbara. Soi: \"That's the ridge, sir. They're still where we left them.\"",
	"own": {}}


## Can this ship's men go now? (Muster.relief_row, main._start_relief)
static func here(a: Dictionary) -> bool:
	return String(state().get("discs", "")) == "open" and String(a.get("planet", "")) == UMBARA and a.has("ship") and not Game.in_transit(a) \
		and not Cast.gone("tessek") and not Game.cast_wounded("tessek")


static func ship_there() -> Dictionary:
	for a in Game.armies_at(UMBARA, Game.REPUBLIC):
		if here(a) and not Game.battles.has(UMBARA) and not Beside.party(a).is_empty():
			return a
	return {}


static func row() -> Dictionary:
	var out := JOB.duplicate(true)
	out.droids = Contacts._droids({"foes": 4}, UMBARA)
	return out


## He goes, whoever else does. mine: the detachment that was picked, as
## battle.relief_pool has it. In it he goes first; if he isn't in it he comes
## with the three, on nobody's list.
static func comes(mine: Array) -> Array:
	for i in mine.size():
		if _is_him(mine[i].t):
			mine.push_front(mine.pop_at(i))
			return []
	return [{"t": him(), "army": -3}]


## The fight on the ridge is over (main.gd). seen: their alarm went. up: who was
## on his feet at the end. (He may have come from another detachment: main.gd
## only has the one that went.)
static func discs_over(won: bool, seen: bool, up := []) -> Array:
	if String(state().get("discs", "")) != "open":
		return []
	var t := Game.cast_trooper("tessek")
	if not t.is_empty() and not up.any(func(x): return is_same(x, t) or int(x.get("uid", 0)) == int(t.uid)):
		t.wounded = true
	if not won:
		Game._log("2 Platoon's discs: still on Umbara. Can be tried again.")
		return []
	state().discs = "won"
	state().seen = seen
	Game._log("2 Platoon's discs recovered: %d" % DISCS)
	return []


# ================================================================ who goes

static func _is_him(t: Dictionary) -> bool:
	return String(t.get("cast", "")) == "tessek"


static func _fit(uid: int) -> Dictionary:
	if uid == -3070:
		return him()
	return Game.trooper_by_uid(uid)


static func _there(uid: int) -> bool:
	for a in Game.armies_at(WORLD, Game.REPUBLIC):
		if not Game.in_transit(a):
			for sq in a.squads:
				if not Brig.guards(sq) and sq.troopers.any(func(t): return int(t.uid) == uid and Works.fit(t)):
					return true
	return false


## The men on the ice who can take the call: whoever won the ground and is
## still up, or else the best detachment you have there now; then who comes
## down to them. {"men", "more"}, without Soi: he comes either way.
static func gather() -> Dictionary:
	var men: Array = (state().get("men", []) as Array).filter(func(u): return _there(int(u))).map(func(u): return Game.trooper_by_uid(int(u)))
	if men.size() < 2 and Game.planets.has(WORLD):
		men = Game.landing_team(Game.field_squad(WORLD))
	men = men.duplicate()
	men.sort_custom(TeamSize.before)
	var here := men.any(_is_him)
	men = men.filter(func(t): return not _is_him(t)).slice(0, MOST - 1)
	var more := []
	for a in Game.armies_at(WORLD, Game.REPUBLIC):
		if Game.in_transit(a):
			continue
		for sq in a.squads:
			if Brig.guards(sq):
				continue
			for t in sq.troopers:
				if Works.fit(t) and not _is_him(t) and not men.any(func(m): return is_same(m, t)):
					more.append(t)
	more.sort_custom(TeamSize.before)
	return {"men": men, "more": more.slice(0, clampi(FILL - men.size(), 0, 3)), "here": here}


## Why you can't answer them now ("" = you can).
static func problem() -> String:
	if String(Game.planets.get(WORLD, {}).get("owner", "")) != Game.REPUBLIC:
		return "Mygeeto: in enemy hands"
	if Game.battles.has(WORLD):
		return "Space battle: Mygeeto"
	var g := gather()
	var n: int = g.men.size() + g.more.size() + (1 if _coming() else 0)
	return "" if n >= LEAST and not g.men.is_empty() else "Fit soldiers at Mygeeto: %d. Needed: %d" % [n, LEAST]


static func _coming() -> bool:
	return not Cast.gone("tessek") and not Game.cast_wounded("tessek")


## You answer: who is there is written down, and SoiRun begins.
static func answer() -> void:
	var g := gather()
	var s := state()
	s.at = "with" if g.here else "ship"
	if not _coming():
		s.at = "dead" if Cast.gone("tessek") else "hurt"
	s.men = g.men.map(func(t): return int(t.uid))
	s.r = g.more.map(func(t): return int(t.uid))
	s.step = "run"
	s.part = ""
	s.erase("ring")
	for k in ["team_a", "caught", "rigged", "left", "hurt", "down", "lost", "fell", "kills", "fights", "foes"]:
		s.erase(k)


## Everybody of yours who is in it: [soldiers], Soi first.
static func everybody() -> Array:
	var s := state()
	var out := []
	if String(s.get("at", "")) in ["with", "ship"] and not him().is_empty():
		out.append(him())
	for u in s.get("men", []) + s.get("r", []):
		var t := Game.trooper_by_uid(int(u))
		if not t.is_empty() and out.size() < MOST:
			out.append(t)
	return out


## The two of Team A, or everybody else. Soi is first in his.
static func team(which: String) -> Array:
	var a: Array = state().get("team_a", [])
	return everybody().filter(func(t): return a.any(func(u): return int(u) == int(t.uid)) == (which == "a"))


static func pick(two: Array) -> void:
	state().team_a = two.map(func(t): return int(t.uid))


## What they fit into (not a jetpack, not a launcher).
const BAGS := ["pack", "radio", "arc"]


## Which of Team A has the detonators on his back: whoever wears a backpack
## anyway, else the first of them, who puts one on for this.
static func carrier(two: Array) -> int:
	for i in two.size():
		if String(Bodygroups.of(two[i]).get("back", "none")) in BAGS:
			return i
	return 0


## Team A as they go in: copies of the two, the pack on whoever carries it.
static func packed(two: Array) -> Array:
	if two.is_empty():
		return two
	var out := two.map(func(t): return (t as Dictionary).duplicate())
	var t: Dictionary = out[carrier(two)]
	var b := Bodygroups.of(t).duplicate()
	if String(b.get("back", "none")) in BAGS or t.get("has_pack", false):
		return out
	var fits: Variant = Bodygroups.parts_for(t, String(b.armour)).get("back", ["none", "pack"])
	# (under a poncho only the radio pack shows)
	b.back = "radio" if fits is Array and "radio" in fits and (b.get("poncho", false) or not "pack" in fits) else "pack"
	t.body = b
	t.erase("locker")            # (lent for the day: it isn't his)
	t["has_pack"] = true
	return out


## Who is who in the part that plays now (SoiRun, the scene player's names).
static func cast_for(called: String) -> Dictionary:
	var out := {"you": null}
	var up := String(state().get("at", "")) in ["with", "ship"]
	out.soi = "tessek" if up and not Cast.gone("tessek") else null
	var a := packed(team("a")) if called in ["split", "hold", "guns", "after"] else team("a")
	var b := team("b")
	var put := func(word: String, men: Array, most: int) -> void:
		for i in most:
			out[word + str(i + 1)] = men[i] if i < men.size() else null
	match called:
		"call":
			var rest := everybody().filter(func(t): return not _is_him(t))
			var on_foot: int = mini((state().get("men", []) as Array).size(), 5)
			put.call("m", rest.slice(0, on_foot), 5)
			put.call("r", rest.slice(on_foot), 3)
		"split", "hold", "guns":
			out.first = a[0] if a.size() > 0 else null
			out.second = a[1] if a.size() > 1 else null
			put.call("b", b, 7)
		"after":
			put.call("t", (b + a).filter(func(t): return not _is_him(t)), 4)
	return out


# ================================================================ how it went

## A fight is won: what it cost them, and who did what (SoiFight.out).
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
	# (Whoever has to lie down for it does so at the end: finish(). The dead are
	# gone now, and the parts that are left go on without them.)
	for u in won.get("fate", {}):
		var t := Game.trooper_by_uid(int(u))
		if t.is_empty():
			continue
		if String(won.fate[u]) == "dead":
			Game.log_fight(t, WORLD, true, int(kills.get(str(u), 0)), true)
			if _is_him(t):
				s.fell = String(won.get("what", ""))      # (the scenes after it say so)
			Downed.book(t, "dead", WORLD)
			s.get_or_add("lost", []).append(int(u))
		elif String(won.fate[u]) != "fine":
			Downed.book(t, "up", WORLD)


## What each of them goes into the next part without ({uid: health}): between
## two parts Ash, or whoever carries the bag, gets half of it back.
static func patched() -> Dictionary:
	var out := {}
	var hurt: Dictionary = state().get("hurt", {})
	for u in hurt:
		out[int(u)] = int(ceilf(float(hurt[u]) * 0.5))
	return out


## All of it is over: experience, records, who has to lie down for a while. The
## card for the report (BattleReport.ground).
static func finish() -> Dictionary:
	var s := state()
	var men := []
	var down: Array = s.get("down", [])
	var kills: Dictionary = s.get("kills", {})
	var fights: Dictionary = s.get("fights", {})
	var a := team("a")
	for t in everybody():
		var u := int(t.uid)
		var fell: bool = down.any(func(d): return int(d) == u)
		var k := int(kills.get(str(u), 0))
		men.append({"t": t, "army": -3, "kills": k, "rank": RankRules.step(t), "down": fell, "dead": false, "ko": bool(t.get("ally", false))})
		if t.get("ally", false):
			continue
		# (As after any fight: one for being there, one for the win, one for each droid.
		# The two who climbed the tower get two more.)
		Game.award_xp(t, 2 * int(fights.get(str(u), 1)) + k + (2 if a.any(func(x): return is_same(x, t)) else 0), true)
		Game.log_fight(t, WORLD, true, k, fell)
		Downed.book(t, "wounded" if fell else "fine", WORLD)
	for t in Game.fallen:
		if (s.get("lost", []) as Array).any(func(u): return int(u) == int(t.get("uid", -1))):
			men.append({"t": t, "army": -3, "kills": int(kills.get(str(int(t.uid)), 0)), "rank": RankRules.step(t), "down": true, "dead": true, "ko": false})
	s.step = "done"
	s.part = ""
	s.ask = "told"
	s.linked = true
	s.home_turn = Game.turn
	if not Cast.gone("tessek"):
		Game.add_rel("tessek", 12)
		s.discs = "open"
	Beside._met("496")
	for k in ["men", "r", "team_a", "left", "hurt", "down", "lost", "fell", "kills", "fights", "ring"]:
		s.erase(k)
	var lines := [["star", "Jygat held. Array and command hub destroyed"], ["comm", "Intel from the 496th: every %d turns" % SideStories.LINK_TURNS]]
	return {"won": true, "title": "Jygat held", "place": String(Game.planets.get(WORLD, {}).get("name", "Mygeeto")), "what": "Four parts", "foes": int(s.get("foes", 0)), "foes_left": 0,
		"droids": true, "men": men, "lines": lines, "freed": []}


# ================================================================ the hub

## Lines for the hub's checklist.
static func objectives() -> Array:
	var out := []
	var s := state()
	if asking("tessek"):
		out.append({"text": "Talk to %s" % (Cast.short_of("tessek") if Cast.known("tessek") else "a crew member"), "done": false, "act": "talk_tessek"})
	if step() == "call":
		var no := problem()
		if no == "":
			out.append({"text": "Answer the call from Mygeeto", "done": false, "act": "soi_answer"})
		else:
			out.append({"text": "Answer the call from Mygeeto (%s)" % no, "done": false, "act": "world_" + WORLD})
	elif step() == "" and String(s.get("ask", "")) == "told":
		if not s.get("met", false):
			out.append({"text": "Soi: reach Mygeeto, find the 496th", "done": false, "act": "world_" + WORLD})
		elif not s.get("won", false):
			out.append({"text": "Soi: win a ground mission on Mygeeto", "done": false, "act": "world_" + WORLD})
	if String(s.get("discs", "")) == "open" and not Cast.gone("tessek"):
		if Game.cast_wounded("tessek"):
			out.append({"text": "2 Platoon's discs, Umbara (Soi: wounded)", "done": false, "act": ""})
		else:
			out.append({"text": "Soi: bring home 2 Platoon's discs, Umbara", "done": false, "act": "world_" + UMBARA if ship_there().is_empty() else "soi_discs"})
	return out


## He wants a word.
static func asking(id: String) -> bool:
	return id == "tessek" and String(state().get("ask", "")) == "ready" and _free()


static func talk() -> Dictionary:
	return {"id": "chat", "title": "2 Platoon", "nodes": {
		"start": {"say": ["Sir. Have you got a minute? It isn't about the scopes.", "It isn't about anything, really. I'd just like to tell somebody."],
			"opts": [["\"I've got a minute, Soi.\"", "!side_soi>", 2], ["\"Later, Soi.\"", "wait", 0]]},
		"wait": {"say": ["Yes, sir. It's kept this long."], "opts": [["\"I'll find you.\"", "", 0]]}}}


## You said yes.
static func act() -> void:
	if String(state().get("ask", "")) == "ready":
		state().due = "soi_ask"
		Game.changed.emit()


## His entry in the crew's files (CrewFile): {state, line, act, short}.
static func entry() -> Dictionary:
	var s := state()
	if step() == "done":
		return {"state": "done"}
	if asking("tessek"):
		return {"state": "now", "line": "Ready to talk", "act": "talk_tessek"}
	if step() == "call":
		return {"state": "now", "line": "Answer the call from Mygeeto" if problem() == "" else problem(), "act": "soi_answer" if problem() == "" else "world_" + WORLD}
	if s.get("met", false) and not s.get("won", false):
		return {"state": "now", "line": "Win a ground mission on Mygeeto", "act": "world_" + WORLD}
	if String(s.get("ask", "")) == "told":
		return {"state": "now", "line": "Reach Mygeeto", "act": "world_" + WORLD}
	return {"state": ""}


# ================================================================ the test menu

## The campaign as it is when `what` begins (DevMenu): "" | ask | met | call | a
## part of SoiRun | discs | home. A ship with men is where it has to be already.
## Returns what's in the way.
static func try_out(what: String) -> String:
	if what != "" and (Cast.gone("tessek") or Game.cast_wounded("tessek")) and what in ["ask", "discs", "home"]:
		return "Soi: %s" % ("not aboard" if Cast.gone("tessek") else "wounded")
	Game.sides.erase("soi")
	var s := state()
	if what == "":
		return ""
	if not SideStories._open():
		Game.chip.step = "hunt"
		Game.chip.due = ""
	Game.add_rel("tessek", maxi(0, Cast.MISSION_REL - Game.rel("tessek")))
	match what:
		"ask":
			s.ask = "ready"
			return ""
		"met":
			s.ask = "told"
			return ""
	s.ask = "told"
	s.met = true
	s.won = true
	if what in ["discs", "home"]:
		Contacts.meet("496", true)
		s.step = "done"
		s.linked = true
		s.discs = "open" if what == "discs" else "won"
		return ""
	Game.planets[WORLD].owner = Game.REPUBLIC
	if problem() != "":
		return problem()
	if what == "call":
		_ring(true)
		return ""
	answer()
	var all := everybody()
	pick(all.slice(0, 2) if what in ["sneak", "tower", "climb"] else all.slice(1, 3))
	s.part = what
	s.caught = what == "tower"
	return ""
