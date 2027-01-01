class_name Expeditions
extends RefCounted
## Small jobs for the other regiments: some of your men go along for a few turns
## and come home on their own, a little better at something and with something
## to show for it (skills.gd). The jobs are in expedition_jobs.gd, the screen is
## expedition_board.gd. It doesn't matter here which regiments there are: every
## channel that is open (Contacts) has a board.
##
##   tick()    the teams that are due come home, then the boards fill up
##   board()   what a regiment has up: [{"job", "pid", "until"}]
##   chance()  how likely it is to go well with these men
##   send()    off they go. One team a regiment at a time
##   _home()   did it go well, who was hurt, what he learned, what they bring.
##             Now and then one that didn't is an ambush (Ambush)
##
## Leaving a job up costs nothing with anybody. A man who is hurt out there comes
## home wounded, or doesn't come home: the rule is the one of every fight
## (Downed), so whoever has been down before needs a medic along.
##
## State: Game.contacts.out = [{"reg", "job", "pid", "back": turn, "odds", "medic",
## "won", "men": [{"t", "army", "squad", "of"}], "in": [who is home already]}],
## Game.contacts.back = the last results, newest first, trips = how many teams
## have come home, and per regiment (Contacts.state) board, next_post and did
## (the last job ids).

const PLACES := [2, 2, 3, 3, 3]    ## jobs on a board, by the step of Contacts.STEPS
const STAYS := [11, 16]            ## turns a job stays up
const LATER := [1, 3]              ## turns until the next one takes an empty place
const DONE := 2                    ## what a job that went well does for your relations
const RESULTS := 5                 ## how many results are kept
const FIND := 0.25                 ## the odds of a find, before anybody's Salvage
const MOST_FIND := 0.75
const INTEL := 20

const ODDS := [30, 95]             ## chance() stays between these
const CLASS := 16                  ## percent, when they're all of a class that does it well
const SKILL := 4                   ## ... a level, on average, of what the job trains
const LED := 5                     ## ... a sergeant or above goes along
const HURT := -20                  ## ... when they're all wounded
const ROUGH := 2.0                 ## the risk is this much higher when it goes wrong,
const UNFIT := 2.0                 ## and for a man who was wounded to begin with
const SCRAP := [20, 45]            ## credits
const PARTS := ["visor", "binos", "range", "antenna", "comms", "straps", "clip", "holster", "back_pack"]

const FINDS := {
	"intel": {"name": "Intel", "icon": "map"},
	"part": {"name": "Attachment", "icon": "helmet"},
	"scrap": {"name": "Droid scrap", "icon": "droid"},
}


# ================================================================ who is out there

static func out() -> Array:
	return Game.contacts.get_or_add("out", [])


## Every man who is away now (RankRules.away).
static func away() -> Array:
	var men := []
	for g in Game.contacts.get("out", []):
		for m in g.men:
			men.append(m.t)
	return men


## The team that is with this regiment ({} = none).
static func team(reg: String) -> Dictionary:
	for g in Game.contacts.get("out", []):
		if String(g.reg) == reg:
			return g
	return {}


static func job_of(g: Dictionary) -> Dictionary:
	return ExpeditionJobs.find(String(g.reg), String(g.job))


static func turns_left(g: Dictionary) -> int:
	if g.has("trap"):
		return Ambush.turns_left(g)
	return maxi(1, int(g.back) - int(Game.turn))


## Turns until this man is home (0 = he isn't away).
static func back_in(t: Dictionary) -> int:
	var g := team_of(t)
	return turns_left(g) if not g.is_empty() else 0


## The team he is away with ({} = none).
static func team_of(t: Dictionary) -> Dictionary:
	for g in Game.contacts.get("out", []):
		if g.men.any(func(m): return is_same(m.t, t)):
			return g
	return {}


## Where they are, as every list says it: "Expedition: back in 2 turns".
static func status(g: Dictionary) -> String:
	return ("Ambushed: %s left" if g.has("trap") else "Expedition: back in %s") % Contacts.turns(turns_left(g))


## Who could go: [{t, army, squad}], in the order they are picked: whoever has
## never been down, then the man with a plaster, then the wounded; in each of
## those the reserves first, then the best for the job. Not the story's own men,
## the pilots of a squadron, anybody in a bed or on a world's defence, and nobody
## off a ship that is in a battle.
static func free_men(j := {}) -> Array:
	var all := []
	for a in Game.armies:
		if a.faction != Game.REPUBLIC or not a.has("ship") or busy(a):
			continue
		var fly: Array = a.get("wing", {}).get("pilots", [])
		for sq in a.squads:
			if Brig.guards(sq):
				continue
			for t in sq.troopers:
				if Works.busy(t) or t.get("in_infirmary", false) or t.get("hero", false) or t.has("learn") \
						or String(t.get("cast", "")) != "" or int(t.get("uid", 0)) in fly:
					continue
				all.append({"t": t, "army": a, "squad": sq})
	all.sort_custom(func(x, y):
		for what in [func(e): return _worn(e.t), func(e): return int(not e.squad.get("spare", false)), func(e): return int(not good(j, e.t))]:
			if what.call(x) != what.call(y):
				return what.call(x) < what.call(y)
		return Game.seniority(x.t) > Game.seniority(y.t))
	return all


static func _worn(t: Dictionary) -> int:
	return 2 if t.get("wounded", false) else int(Downed.before(t))


## The ones who are picked for you: one of the class it needs, then whoever does
## it best. Nobody who is wounded or whom it could kill: that is for you to
## decide, so there can be fewer than it takes.
static func best(j: Dictionary) -> Array:
	var all := free_men(j).filter(func(e): return not e.t.get("wounded", false))
	var need := String(j.get("need", ""))
	var at := all.find_custom(func(e): return Classes.of(e.t) == need) if need != "" else -1
	if at > 0:
		all.push_front(all.pop_at(at))
	var out := []
	for e in all:
		if out.size() < int(j.men) and not deadly(e.t, out.map(func(o): return o.t) + [e.t]):
			out.append(e)
	return out


## In a space battle, or over a world where one is on: nobody gets off or on.
static func busy(a: Dictionary) -> bool:
	return Game.battles.has(a.planet) and not Game.in_transit(a) or Game.ship_fighting(a)


static func good(j: Dictionary, t: Dictionary) -> bool:
	return Classes.of(t) in j.get("best", [])


## Is somebody of the class it needs among these men?
static func has_need(j: Dictionary, men: Array) -> bool:
	var need := String(j.get("need", ""))
	return need == "" or men.any(func(t): return Classes.of(t) == need)


## How likely it is to go well: {"rows": [[what, percent], ...], "total"}. A
## place that is still empty adds nothing.
static func chance(j: Dictionary, men: Array) -> Dictionary:
	var of := float(maxi(1, int(j.men)))
	var rows := [["Job", int(j.odds)]]
	var able: int = men.filter(func(t): return good(j, t)).size()
	var known := 0.0
	for id in j.train:
		for t in men:
			known += Skills.bars(t, id)
	for row in [
			["Class: %d of %d" % [able, int(j.men)], roundi(CLASS * able / of)],
			["Skills", roundi(SKILL * known / of / maxi(1, j.train.size()))],
			["Led by a sergeant", LED if men.any(func(t): return Ranks.order(String(t.get("rank", "private"))) <= Ranks.order("sergeant")) else 0],
			["Wounded", roundi(HURT * men.filter(func(t): return t.get("wounded", false)).size() / of)]]:
		if row[1] != 0:
			rows.append(row)
	return {"rows": rows, "total": clampi(rows.reduce(func(n, x): return n + int(x[1]), 0), ODDS[0], ODDS[1])}


## The odds that he is hurt, whichever way it goes. percent = chance().total.
static func risk(j: Dictionary, t: Dictionary, percent: int) -> float:
	return minf(0.9, _risk(j, t) * lerpf(ROUGH, 1.0, percent / 100.0))


static func _risk(j: Dictionary, t: Dictionary) -> float:
	return float(j.risk) * (0.5 if good(j, t) else 1.0) * Skills.tough(t) * (UNFIT if t.get("wounded", false) else 1.0)


## Would it kill him to be hurt, with these men beside him?
static func deadly(t: Dictionary, men: Array) -> bool:
	return Downed.kills(t, Downed.medic_in(men))


# ================================================================ the boards

static func has_board(reg: String) -> bool:
	return Contacts.open(reg) and not Contacts.silent(reg)


static func board(reg: String) -> Array:
	return Contacts.state(reg).get("board", []) if has_board(reg) else []


## How many jobs are up and can be taken.
static func open_jobs() -> int:
	var n := 0
	for reg in Contacts.PEOPLE:
		if team(reg).is_empty():
			n += board(reg).size()
	return n


static func tick() -> void:
	Ambush.tick()
	_home()
	for reg in Contacts.PEOPLE:
		if has_board(reg):
			fill(reg)
		elif Contacts.open(reg):
			Contacts.state(reg).erase("board")
	_announce()


## Takes down what has been up long enough and puts something else in its place.
static func fill(reg: String) -> void:
	var s := Contacts.state(reg)
	var first: bool = not s.has("board")
	var b: Array = s.get_or_add("board", [])
	var was := b.size()
	for p in b.duplicate():
		if Game.turn >= int(p.until):
			b.erase(p)
	if b.size() < was:
		s.next_post = maxi(int(s.get("next_post", 0)), Game.turn + randi_range(LATER[0], LATER[1]))
	var wait: bool = Game.turn < int(s.get("next_post", 0))
	if wait and (not team(reg).is_empty() or b.any(func(p): return _easy(ExpeditionJobs.find(reg, String(p.job))))):
		return
	var places := b.size() + 1 if wait else int(PLACES[Contacts.step(reg)])
	while b.size() < places:
		var j := _next(reg, b, first)
		if j.is_empty():
			return
		first = false
		b.append({"job": String(j.id), "pid": _place(reg, j), "until": Game.turn + randi_range(STAYS[0], STAYS[1])})


## The next job to go up. There is always one on a board for two men or fewer who
## can be anybody; the very first is a short one as well. A class nobody has the
## handbook for yet is never asked for.
static func _next(reg: String, b: Array, first: bool) -> Dictionary:
	var up := b.map(func(p): return String(p.job))
	if not team(reg).is_empty():
		up.append(String(team(reg).job))
	var can := ExpeditionJobs.all(reg).filter(func(j): return not String(j.id) in up and int(j.get("from", 0)) <= Contacts.step(reg) \
			and (not j.has("need") or Handbooks.known(String(j.need))))
	if not b.any(func(p): return _easy(ExpeditionJobs.find(reg, String(p.job)))):
		var few := can.filter(func(j): return _easy(j) and (int(j.turns) <= 3 or not first))
		if not few.is_empty():
			can = few
	var did: Array = Contacts.state(reg).get("did", [])
	var fresh := can.filter(func(j): return not String(j.id) in did)
	can = fresh if not fresh.is_empty() else can
	return can.pick_random() if not can.is_empty() else {}


## Nearly anybody can take it.
static func _easy(j: Dictionary) -> bool:
	return int(j.men) <= 2 and not j.has("need")


## Where it is: one of the three nearest Separatist worlds that suit it ("" = they
## have none left, and then it's at home).
static func _place(reg: String, j: Dictionary) -> String:
	var kinds: Array = j.get("on", ContactJobs.LIKES.get(reg, []))
	for strict in ([true, false] if not kinds.is_empty() else [false]):
		var can := _worlds(func(pid): return not strict or Terrain.biome_key(pid) in kinds)
		if not can.is_empty():
			return can.slice(0, 3).pick_random()
	return ""


## Separatist worlds, the nearest to your flagship first.
static func _worlds(suits: Callable) -> Array:
	var ship := Game.mixoo_ship()
	var at: Vector2 = Game.planets[ship.planet].pos if not ship.is_empty() and Game.planets.has(ship.planet) else Game.planets[Game.HOME].pos
	var can: Array = Game.planets.keys().filter(func(pid):
		return Game.planets[pid].owner == Game.CIS and not Game.is_station(pid) and not Veteran.shut(pid) and suits.call(pid))
	can.sort_custom(func(x, y): return at.distance_to(Game.planets[x].pos) < at.distance_to(Game.planets[y].pos))
	return can


static func world_name(pid: String) -> String:
	return String(Game.planets[pid if Game.planets.has(pid) else Game.HOME].name)


## For the war room's list, until you've had a look at them ("" = nothing).
static func calling() -> String:
	var n := open_jobs() if not Game.contacts.get("seen_jobs", false) else 0
	return "Expeditions: %d" % n if n > 0 else ""


## Chime tells you about the boards once. After that they are simply there.
static func _announce() -> void:
	if Game.contacts.get("told", false) or open_jobs() == 0 or not Contacts.running():
		return
	Game.contacts.told = true
	for reg in Contacts.PEOPLE:
		if not board(reg).is_empty():
			Contacts._chime("Expeditions open: %s" % Contacts.unit(reg), "reg_board", reg)
			return


# ================================================================ sending them

## What a team brings back for certain: {"credits", "supplies"}.
static func loot(reg: String, j: Dictionary, men: Array) -> Dictionary:
	var k := 1.0 + Skills.PAY / 100.0 * _salvage(men)
	if Contacts.step(reg) >= 1:
		k *= Contacts.PAY_MORE
	var out := {}
	for id in j.loot:
		out[id] = roundi(int(j.loot[id]) * k)
	return out


static func find_odds(j: Dictionary, men: Array) -> float:
	return 0.0 if String(j.find) == "" else minf(MOST_FIND, FIND + Skills.FIND / 100.0 * _salvage(men))


static func _salvage(men: Array) -> float:
	return men.reduce(func(n, t): return n + Skills.bars(t, "salvage"), 0.0)


static func xp(j: Dictionary) -> int:
	return maxi(1, roundi(int(j.turns) / 3.0))


## Off they go. picked = entries of free_men(). Returns what's wrong, or "".
static func send(reg: String, id: String, picked: Array) -> String:
	var b := board(reg)
	var at := b.find_custom(func(p): return String(p.job) == id)
	if at < 0 or not team(reg).is_empty():
		return "Not available"
	var j := ExpeditionJobs.find(reg, id)
	var men := picked.map(func(e): return e.t)
	if picked.size() != int(j.men):
		return "Men needed: %d" % int(j.men)
	if not has_need(j, men):
		return "Needs: %s" % String(Classes.info(String(j.need)).name)
	var free := free_men()      # (a battle can have started while you were picking)
	for e in picked:
		if not free.any(func(f): return is_same(f.t, e.t) and is_same(f.squad, e.squad)):
			return "%s: not available" % e.t.name
	var pid := String(b[at].get("pid", ""))
	var odds := int(chance(j, men).total)
	b.remove_at(at)
	var s := Contacts.state(reg)
	var did: Array = s.get_or_add("did", [])
	did.append(id)
	while did.size() > 3:
		did.pop_front()
	s.next_post = Game.turn + int(j.turns)
	var gone := []
	for e in picked:
		e.of = e.squad.troopers.size()
	for e in picked:
		e.squad.troopers.erase(e.t)
		e.t.erase("lead")
		gone.append({"t": e.t, "army": int(e.army.id), "squad": String(e.squad.name), "of": int(e.of)})
	out().append({"reg": reg, "job": id, "pid": pid, "back": Game.turn + int(j.turns), "odds": odds, "medic": Downed.medic_in(men), "men": gone, "in": []})
	Game.tidy_teams()
	Contacts._tell(reg, "Expedition: %s, %s. Men: %s. Back in: %s." % [String(j.title), Contacts.unit(reg), ", ".join(gone.map(func(m): return String(m.t.name))), Contacts.turns(int(j.turns))],
		ContactLines._one(ExpeditionJobs.words(reg, "send", gone.size()), "send" + reg))
	Game.queue_save()
	Game.changed.emit()
	return ""


# ================================================================ coming home

static func _home() -> void:
	for g in out().duplicate():
		if Game.turn < int(g.back) or g.has("trap"):
			continue
		var j := job_of(g)
		if not g.has("won"):
			g.won = randf() * 100.0 < float(g.get("odds", j.odds))
			if not g.won and Ambush.falls_in(g, j):
				Ambush.spring(g)
				continue
		var home: Array = g.get_or_add("in", [])      # (they can come home in two parts)
		for m in g.men.duplicate():
			var a := Game.army_by_id(int(m.army))
			if not a.is_empty() and busy(a):
				continue           # (the shuttle can't put down in the middle of a battle)
			g.men.erase(m)
			home.append(_back(g, j, m))
		if not g.men.is_empty():
			continue
		out().erase(g)
		RankRules.settle()
		_pay(g, j, home)


## One man of a team: hurt or not, and what he learned. A job that went wrong
## teaches him half as much.
static func _back(g: Dictionary, j: Dictionary, m: Dictionary) -> Dictionary:
	var t: Dictionary = m.t
	var r := {"uid": int(t.get("uid", 0)), "name": Ranks.called(t), "short": String(t.name), "up": {}, "hurt": false, "dead": false}
	if randf() < minf(0.9, _risk(j, t) * (1.0 if g.won else ROUGH)):
		if Downed.kills(t, g.get("medic", false)):
			r.dead = true
			Game.lost_away(t, String(g.get("pid", "")))
			return r
		r.hurt = true
		t.wounded = true
		t.scarred = true
	var gains := {}
	for id in j.train:
		gains[id] = int(j.train[id]) if g.won else ceili(int(j.train[id]) * 0.5)
	r.up = Skills.train(t, gains)
	t.trips = int(t.get("trips", 0)) + 1
	t.home_at = Game.turn
	Game.award_xp(t, xp(j), true)
	_put_back(m)
	return r


## The last of them is aboard: what they bring, and what their commander says.
static func _pay(g: Dictionary, j: Dictionary, home: Array) -> void:
	var reg := String(g.reg)
	var men := home.map(func(m): return _man(int(m.uid))).filter(func(t): return not t.is_empty())
	var r := {"reg": reg, "job": String(g.job), "pid": String(g.get("pid", "")), "turn": Game.turn, "won": g.won, "loot": {}, "find": {}, "men": home, "seen": false}
	if g.won:
		r.loot = loot(reg, j, men)
		Game.credits[Game.REPUBLIC] += int(r.loot.get("credits", 0))
		Game.econ.add_supplies(int(r.loot.get("supplies", 0)))
		if not men.is_empty() and randf() < find_odds(j, men):
			r.find = _find(String(j.find), men)
	var dead: int = home.filter(func(m): return m.dead).size()
	var how := "home"
	if dead > 0:
		how = "dead" if dead == 1 else "lost"
	elif not g.won:
		how = "fail"
	elif home.any(func(m): return m.hurt):
		how = "hurt"
	r.line = ContactLines._one(ExpeditionJobs.words(reg, how, home.size()), how + reg)
	keep(r)
	Contacts._tell(reg, summary(r), String(r.line))
	if g.won:
		Contacts.add(reg, DONE)
	Game.queue_save()
	Game.changed.emit()


static func _man(uid: int) -> Dictionary:
	for t in RankRules.men():
		if int(t.get("uid", 0)) == uid:
			return t
	return {}


## The same, on the memorial too.
static func find_man(uid: int) -> Dictionary:
	var t := _man(uid)
	if t.is_empty():
		for f in Game.fallen:
			if int(f.get("uid", 0)) == uid:
				return f
	return t


## What else they came across: {"kind", "text"}. A kind there is nothing of any
## more is scrap, and that sells.
static func _find(kind: String, men: Array) -> Dictionary:
	match kind:
		"intel":
			var pid := _world()
			if pid != "":
				var was := Game.intel_level(pid)
				Game.scouting[pid] = mini(100, was + INTEL)
				Game._intel_reveals(pid, was)
				return {"kind": kind, "text": "Intel: %s, %d%%" % [Game.planets[pid].name, Game.intel_level(pid)]}
		"part":
			for t in men:
				var id := _part(t)
				if id != "":
					GearShop.issue(t)
					t.locker.append(id)
					return {"kind": kind, "text": "%s: %s" % [GearShop.label(id), t.name]}
	var n := randi_range(SCRAP[0], SCRAP[1])
	Game.credits[Game.REPUBLIC] += n
	return {"kind": "scrap", "text": "Droid scrap: +%d credits" % n}


## The nearest Separatist world you don't know all about.
static func _world() -> String:
	var can := _worlds(func(pid): return Game.intel_level(pid) < 100)
	return can[0] if not can.is_empty() else ""


## An attachment he hasn't got and can wear at his rank ("" = none).
static func _part(t: Dictionary) -> String:
	if not GearShop.pays(t):
		return ""      # (they're all free in a LEGO campaign)
	var kit := Bodygroups.kit_of(t)
	var fits := Bodygroups.parts(kit)
	var his := GearShop.owned(t) + GearShop.own(t, kit)
	var can := PARTS.filter(func(id):
		if id in his or GearShop.rank_for(t, id) != "":
			return false
		return "pack" in fits.get("back", []) if id == "back_pack" else fits.has(id))
	return String(can.pick_random()) if not can.is_empty() else ""


## Back in his own detachment, else with his ship's reserves, else in the
## reserves of whoever has a bunk. (Never a detachment of its own: they go by
## their names, and two teams can come home with nowhere to go.)
static func _put_back(m: Dictionary) -> void:
	var a := Game.army_by_id(int(m.army))
	if a.is_empty() or a.faction != Game.REPUBLIC or Game.army_size(a) >= Game.ship_capacity(a):
		a = Contacts.bunk()
		if a.is_empty():
			a = Game.mixoo_ship()      # (somebody strings up a hammock)
		if a.is_empty():
			Prologue.berth([m.t], "Back from expedition")
			return
	for sq in a.squads if int(a.id) == int(m.army) else []:
		# (A detachment from before there was a limit is as big again as it was.)
		var full: bool = TeamSize.room(sq) <= 0 and sq.troopers.size() >= int(m.get("of", 0))
		if String(sq.name) == String(m.squad) and not full and RankRules.corporal_problem(m.t, sq) == "":
			sq.troopers.append(m.t)
			return
	Game.reserves_of(a).troopers.append(m.t)
	Game._reserves_last(a)


## A detachment was renamed or moved to another ship: its men who are away still
## find it (Game.rename_team, Game.move_squad).
static func team_moved(army_id: int, was: String, to_army: int, to: String) -> void:
	for g in Game.contacts.get("out", []):
		for m in g.men:
			if int(m.army) == army_id and String(m.squad) == was:
				m.army = to_army
				m.squad = to


# ================================================================ the results

static func results() -> Array:
	return Game.contacts.get_or_add("back", [])


static func keep(r: Dictionary) -> void:
	var all := results()
	Game.contacts.trips = maxi(int(Game.contacts.get("trips", 0)), all.size()) + 1
	all.push_front(r)
	all.resize(mini(all.size(), RESULTS))


## How it went, in a word.
static func verdict(r: Dictionary) -> String:
	return {"saved": "Rescued", "some": "Partly rescued", "taken": "Captured"}.get(String(r.get("trap", "")), "Success" if r.won else "Failed")


## A result of this regiment's you haven't looked at ("" = of anybody's). {} =
## none.
static func news(reg := "") -> Dictionary:
	for r in Game.contacts.get("back", []):
		if not r.seen and (reg == "" or String(r.reg) == reg):
			return r
	return {}


## "40 credits, 10 supplies".
static func loot_text(got: Dictionary) -> String:
	return ", ".join(["credits", "supplies"].filter(func(k): return int(got.get(k, 0)) > 0).map(func(k): return "%d %s" % [int(got[k]), k]))


## One line for the log.
static func summary(r: Dictionary) -> String:
	var out := ["%s: %s, %s" % ["Back" if r.won else verdict(r), String(ExpeditionJobs.find(String(r.reg), String(r.job)).title), Contacts.unit(String(r.reg))]]
	for k in ["credits", "supplies"]:
		if int(r.loot.get(k, 0)) > 0:
			out.append("%s: +%d" % [k.capitalize(), int(r.loot[k])])
	if not r.find.is_empty():
		out.append("Found: %s" % String(r.find.text).replace(": ", ", "))
	for m in r.men:
		for id in m.up:
			out.append("%s: %s %d" % [String(m.short), Skills.title(id), int(m.up[id])])
	for how in [["hurt", "Wounded"], ["dead", "Killed"], ["taken", "Captured"]]:
		var who: Array = r.men.filter(func(m): return m.get(how[0], false)).map(func(m): return String(m.short))
		if not who.is_empty():
			out.append("%s: %s" % [how[1], ", ".join(who)])
	return ". ".join(out) + "."


## What a regiment teaches most, as points for a man who comes over from it.
static func taught(reg: String) -> Dictionary:
	var sum := {}
	for j in ExpeditionJobs.all(reg):
		for id in j.train:
			sum[id] = int(sum.get(id, 0)) + int(j.train[id])
	var by := sum.keys()
	by.sort_custom(func(x, y): return int(sum[x]) > int(sum[y]))
	return {by[0]: int(Skills.NEED[2]), by[1]: int(Skills.NEED[1])} if by.size() > 1 else {}
