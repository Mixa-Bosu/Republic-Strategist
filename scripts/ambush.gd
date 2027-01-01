class_name Ambush
extends RefCounted
## Now and then an expedition that goes wrong is an ambush: the men are pinned
## down on that world, their commander calls, and you have TURNS turns to go and
## get them out. Two of your men and one of theirs fly down in a gunship, look
## for them (battle/search_rescue.gd) and bring them back to it. Whoever is left
## there, or never looked for, is captured: he keeps his rank, his skills and his
## kit, and the prison there is where he sits until somebody breaks him out
## (Operation "prison") or the world is taken.
##
##   falls_in()  is this failed expedition one? (Expeditions._home)
##   spring()    it is: the call
##   tick()      the turns run out, or the world is yours meanwhile
##   row()       the fight, for battle.start_relief
##   over()      how it went: who came home, who didn't
##
## State: the team's own entry in Game.contacts.out has "trap" = {"ends": turn}
## for as long as they hold out. There is never more than one.

const ODDS := 0.34        ## of a failed one
const FIRST := 3          ## never before this many teams have come home
const SAFE := 0.1         ## nor on a job with less risk than this (loading crates)
const TURNS := 3          ## to get there
const SEATS := 2          ## men of yours in the gunship
const PAY := 0.5          ## of the job's, with everybody out
const EXTRA := 1          ## points on top in every skill the job trains
const THANKS := 6         ## relations, with everybody out
const SOME := 2           ## ... and with a man or more left there

## What a regiment sends along: the class, by its key. He is one of the men who
## fight beside you on their jobs (ContactJobs), the first of that class.
const SENDS := {"38": "ordnance", "496": "medic", "91": "barc", "50": "arf"}

## Droids by how many men are pinned: [at the three places, in each lot after].
const DROIDS := [[["B1", 4], ["OOM", 1]], [["B1", 5], ["B2", 1], ["OOM", 1]], [["B1", 6], ["B2", 1], ["OOM", 1]], [["B1", 6], ["B2", 2], ["OOM", 1]]]
const LOTS := [[1, 2], [2, 2], [2, 3], [3, 3]]


# ================================================================ is there one

## The team that is pinned down now ({} = none).
static func live() -> Dictionary:
	for g in Game.contacts.get("out", []):
		if g.has("trap"):
			return g
	return {}


static func turns_left(g: Dictionary) -> int:
	return maxi(1, int(g.trap.ends) - int(Game.turn))


static func falls_in(g: Dictionary, j: Dictionary) -> bool:
	return can(g, j) and randf() < ODDS


## Could it be one at all? Somebody has to be able to go and fetch them, too.
static func can(g: Dictionary, j: Dictionary) -> bool:
	return live().is_empty() and trips() >= FIRST and float(j.risk) >= SAFE and (g.get("in", []) as Array).is_empty() \
		and _theirs(String(g.get("pid", ""))) and free_men().size() >= SEATS


static func trips() -> int:
	return maxi(int(Game.contacts.get("trips", 0)), Expeditions.results().size())


static func _theirs(pid: String) -> bool:
	return Game.planets.has(pid) and Game.planets[pid].owner == Game.CIS and not Veteran.shut(pid)


## It is: they hold out, and their commander calls.
static func spring(g: Dictionary) -> void:
	g.trap = {"ends": int(Game.turn) + TURNS}
	var reg := String(g.reg)
	g.say = line(g, "trap")
	Contacts._tell(reg, "Ambushed on %s: %s. Time left: %s. Gunship: hangar." % [world(g), names(g), Contacts.turns(TURNS)], String(g.say))
	Game.auto_pause("expedition ambushed on %s" % world(g))
	Game.queue_save()
	Game.changed.emit()


static func tick() -> void:
	var g := live()
	if g.is_empty():
		return
	if not _theirs(String(g.pid)):
		# (Somebody took the world from the droids: they walk out.)
		g.erase("trap")
		g.back = Game.turn
		return
	if int(Game.turn) >= int(g.trap.ends):
		_close(g, {}, "taken")
	elif turns_left(g) == 1 and not g.trap.has("told"):
		g.trap.told = true
		Contacts._chime("Ambushed on %s: %s. Time left: 1 turn." % [world(g), names(g)], "reg_trap", String(g.reg), {"planet": world(g)})


static func world(g: Dictionary) -> String:
	return Expeditions.world_name(String(g.get("pid", "")))


static func names(g: Dictionary) -> String:
	return ", ".join(g.men.map(func(m): return String(m.t.name)))


## Their commander's line about it.
static func line(g: Dictionary, what: String, men := -1) -> String:
	var n: int = g.men.size() if men < 0 else men
	return ContactLines._one(ExpeditionJobs.words(String(g.reg), what, n), what + String(g.reg)).format({"world": world(g)})


# ================================================================ who goes

## Everybody who could go down: [{t, army, squad}], off any ship of yours that
## isn't in a battle, a medic and whoever can't be killed by it first. The
## story's own men who belong to a detachment are among them.
static func free_men() -> Array:
	var all := []
	for a in Game.armies:
		if a.faction != Game.REPUBLIC or not a.has("ship") or Expeditions.busy(a):
			continue
		var fly: Array = a.get("wing", {}).get("pilots", [])
		for sq in a.squads:
			if Brig.guards(sq):
				continue
			for t in sq.troopers:
				if Works.fit(t) and not t.get("in_infirmary", false) and not t.get("hero", false) and not t.has("learn") and not int(t.get("uid", 0)) in fly:
					all.append({"t": t, "army": a, "squad": sq})
	all.sort_custom(func(x, y):
		for what in [func(e): return int(Downed.before(e.t)), func(e): return -_worth(e.t)]:
			if what.call(x) != what.call(y):
				return what.call(x) < what.call(y)
		return Game.seniority(x.t) < Game.seniority(y.t))
	return all


## How good he is at it: sharp eyes, soft feet, and steady hands.
static func _worth(t: Dictionary) -> int:
	return Skills.level(t, "awareness") + Skills.level(t, "stealth") + Skills.level(t, "aim") + mini(4, Ranks.order("private") - Ranks.order(String(t.get("rank", "private"))))


## The two who are picked for you.
static func best() -> Array:
	return free_men().slice(0, SEATS)


## The man their regiment sends along.
static func ally(reg: String) -> Dictionary:
	var ids := []
	for j in ContactJobs.COMMAND.get(reg, []):
		for id in j.men:
			if not id in ids:
				ids.append(id)
	if Beside.FIGHTS.has(reg):
		for id in Beside.FIGHTS[reg].men:
			if not id in ids:
				ids.append(id)
	if ids.is_empty():
		var t: Dictionary = Kamino.fresh_clone()
		t.merge({"ally": true, "uid": -3000, "unit": Contacts.unit(reg), "cls": String(SENDS.get(reg, "infantry"))}, true)
		return t
	var of := ids.filter(func(id): return String(Cast.info(id).get("cls", "infantry")) == String(SENDS.get(reg, "")))
	return Beside._man(reg, String(of[0] if not of.is_empty() else ids[0]), -3000)


# ================================================================ the fight

## Its row, for battle.start_relief. picked = entries of free_men().
static func row(g: Dictionary, picked: Array) -> Dictionary:
	var i := clampi(g.men.size(), 1, DROIDS.size()) - 1
	var late: int = TURNS - turns_left(g)
	return {"search": true, "world": String(g.pid), "title": "Search and rescue: %s" % world(g), "mission": "clear", "along": "", "men": [], "droids": DROIDS[i],
		"lots": LOTS[i], "known": "", "edge": {}, "storm": false, "down": "Landed: %s, %s" % [world(g), Contacts.unit(String(g.reg))], "late": late,
		"team": picked.map(func(e): return {"t": e.t, "army": int(e.army.id)}), "ally": ally(String(g.reg)), "pinned": g.men.map(func(m): return {"t": m.t, "army": int(m.army)}),
		"medic": g.get("medic", false), "own": {"pay": pay(g)}}


static func pay(g: Dictionary) -> Dictionary:
	var out := {}
	var got := Expeditions.loot(String(g.reg), Expeditions.job_of(g), g.men.map(func(m): return m.t))
	for k in got:
		out[k] = roundi(int(got[k]) * PAY)
	return out


## The gunship is back. how = {uid: "home" | "hurt" | "dead" | "left"} for every
## man of theirs (SearchRescue.fates). Returns [[icon, line]] for the report.
static func over(how: Dictionary) -> Array:
	var g := live()
	if g.is_empty():
		return []
	var ids: Array = g.men.map(func(m): return int(m.t.get("uid", 0)))
	var yours := _left_behind(how.keys().filter(func(id): return how[id] == "left" and not int(id) in ids), String(g.pid))
	var left: int = ids.filter(func(id): return how.get(id, "left") == "left").size()
	var out: int = ids.filter(func(id): return how.get(id, "left") in ["home", "hurt"]).size()
	var before := Contacts.rel(String(g.reg))
	var r := _close(g, how, "saved" if left == 0 and out > 0 else ("some" if out > 0 else ("taken" if left > 0 else "none")))
	var lines := []
	var held: Array = r.men.filter(func(m): return m.get("taken", false)).map(func(m): return String(m.short)) + yours
	if not held.is_empty():
		lines.append(["lock", "Captured: %s. Held on %s" % [", ".join(held), Expeditions.world_name(String(r.pid))]])
	for m in r.men:
		for id in m.up:
			lines.append([String(Skills.INFO[id].icon), "%s: %s %d" % [String(m.short), Skills.title(id), int(m.up[id])]])
	if Contacts.rel(String(g.reg)) != before:
		lines.append(["comm", "%s: relations %+d, %s" % [Contacts.unit(String(g.reg)), Contacts.rel(String(g.reg)) - before, Contacts.word(String(g.reg))]])
	return lines


## Men of the search team who were still lying out there when it lifted off: out
## of their squads and into the prison with the others. Returns their names.
static func _left_behind(ids: Array, pid: String) -> Array:
	var took := []
	for a in Game.armies:
		if a.faction != Game.REPUBLIC:
			continue
		for sq in a.squads:
			for t in (sq.troopers as Array).duplicate():
				if t.has("uid") and int(t.uid) in ids:
					sq.troopers.erase(t)
					took.append(t)
	if not took.is_empty():
		_hold(pid, took)
		Game.tidy_teams()
	return took.map(func(t): return String(t.name))


static func _hold(pid: String, men: Array) -> void:
	Game.planets[pid].get_or_add("captives", []).append({"name": "Reserves", "phase": "", "spare": true, "troopers": men})


## It's over for the whole team, one way or the other: the result goes on the
## board, and their commander says so.
static func _close(g: Dictionary, how: Dictionary, what: String) -> Dictionary:
	var j := Expeditions.job_of(g)
	var reg := String(g.reg)
	var loot := pay(g) if what == "saved" else {}      # (before they learn anything from it)
	var home := []
	var held := []
	for m in g.men:
		var t: Dictionary = m.t
		var h := String(how.get(int(t.get("uid", 0)), "left"))
		var r := {"uid": int(t.get("uid", 0)), "name": Ranks.called(t), "short": String(t.name), "up": {}, "hurt": h == "hurt", "dead": h == "dead", "taken": h == "left"}
		home.append(r)
		if h == "dead":
			continue           # (he is on the memorial already: Game.bled_out)
		if h == "left":
			held.append(t)
			continue
		var gains := {}
		for id in j.train:
			gains[id] = int(j.train[id]) + EXTRA
		r.up = Skills.train(t, gains)
		t.trips = int(t.get("trips", 0)) + 1
		t.home_at = Game.turn
		Game.award_xp(t, Expeditions.xp(j), true)
		Expeditions._put_back(m)
	home.append_array(g.get("gone", []))
	Expeditions.out().erase(g)
	if not held.is_empty():
		_hold(String(g.pid), held)
	RankRules.settle()
	var words := line(g, what if what != "none" else "dead", home.size())
	var r := {"reg": reg, "job": String(g.job), "pid": String(g.pid), "turn": Game.turn, "won": false, "trap": what, "loot": loot, "find": {}, "men": home, "seen": false, "line": words}
	Expeditions.keep(r)
	Contacts._tell(reg, Expeditions.summary(r), words)
	Contacts.add(reg, {"saved": THANKS, "some": SOME}.get(what, 0))
	Game.queue_save()
	Game.changed.emit()
	return r


## Killed out there (Game.bled_out): he is off the team's list, and the result
## still names him.
static func fell(t: Dictionary) -> bool:
	for g in Game.contacts.get("out", []):
		for m in g.men:
			if is_same(m.t, t):
				g.men.erase(m)
				g.get_or_add("gone", []).append({"uid": int(t.get("uid", 0)), "name": Ranks.called(t), "short": String(t.name), "up": {}, "hurt": false, "dead": true, "taken": false})
				return true
	return false
