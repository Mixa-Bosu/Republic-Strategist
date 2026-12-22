class_name Operation
extends RefCounted
## Missions with several detachments (Casper, Dec 22: "you may have a team whos
## job is to slice the door, then the next det deploys to secure the area and
## the last det deploys to capture the landing docks to prevent him from
## escaping"). One mission is a row of jobs. Each job is a ground battle of its
## own (Mission) with a detachment of its own, and how it goes changes the next
## one. A job that fails doesn't end the mission, it makes the next one harder.
## v0.111 (Casper: "if you dont have enough detachments or decide not to fill it
## for whatever reason, you can still run the mission but your one or two teams
## will be brought from their previous mission via LAAT to the next, and ones who
## were bleeding out are sent back to the medbay and dont come along to the next
## stage"): so every job is always done by somebody (crew).
##
##   OPS        the missions there are, as a table. A new one is a new row (and
##              a battle kind in Mission.KINDS for a job that isn't there yet)
##   offer(pid) which of them a world has, "" = an ordinary mission
##   teams(pid) who could go; suggest() who would do what; crew() who is flown
##              on to the jobs nobody was given
##   begin()    it starts: `live` is the mission that is on (never saved: the
##              war stands still until it is over)
##   next()     the job that comes now, handover() what the gunship ride shows
##   job_done() a battle is over: who's hurt, and what it does to the next one
##   dice()     the same without playing it
##   finish()   what came of all of it
##   tick()     a commander who got away turns up again somewhere else
##
## A job: id, kind (Mission.KINDS), name, icon, facts (what the plan says about
## it, as stats: [what, how much]), best (who is good at it: that fact turns
## green), foes (how many droids, before the world's own strength), quiet (no
## guns from orbit), again (what the leader says when Command sends his own team
## on to it), then: what it leaves the next job, for "clean", "messy", "lost" and
## "skip" (nobody was left on his feet to do it):
##   title     the headline on the card, state: the few words under its step
##   word      what is waiting for the next team
##   known     the droids know they're coming, and why (Mission.known)
##   rush      more droids on the way in from the first round
##   head      the round their commander comes out, escort: how many with him
##   heard     what this team's leader says over the comm to the next one
##   says      ... and what the next leader says to his men

const REP := "republic"
const CIS := "cis"

const OPS := {
	"raid": {"title": "Base raid", "icon": "door", "main": "base", "jobs": ["door", "base", "docks"],
		"panel": "Walled base: 1 to 3 detachments",
		"help": "Mission: Base raid\nJobs: Gate breach, Base assault, Dock capture\n1 detachment: any leader, flown from job to job\n2 detachments: Sergeant or higher\n3 detachments: Warrant Officer or higher"},
}

const JOBS := {
	"door": {"kind": "slice", "name": "Gate breach", "icon": "door", "foes": 6, "quiet": true,
		"facts": [["Objective", "Slice gate lock unseen"], ["Best class", "Signaller (2x speed)"]], "best": "signaller",
		"then": {
			"clean": {"title": "Gate open", "word": "Base: unaware",
				"heard": "Gate's open. They've no idea we're here.", "says": "Got that, lads?"},
			"messy": {"title": "Gate open, alarm raised", "state": "Alarm raised", "known": "gate alarm", "word": "Base: alerted",
				"heard": "Gate's open, but they heard us. It'll be hot in there.", "says": "Got that, lads? Weapons up."},
			"lost": {"title": "Gate breach failed", "known": "gate breach failed", "rush": 2, "word": "Base: alerted. Reinforcements: 2, round 1",
				"heard": "We couldn't get it open. They know you're coming.", "says": "Got that, lads? It's on us now."},
			"skip": {"known": "gate blown", "rush": 1, "word": "Base: alerted. Reinforcements: 1, round 1"}}},
	"base": {"kind": "secure", "name": "Base assault", "icon": "flag", "foes": 9,
		"facts": [["Objective", "Capture 3 buildings"], ["Priority", "Required for victory"]], "best": "",
		"again": "That was Command. The base is ours to take. Check your weapons.",
		"then": {
			"clean": {"title": "Base captured", "head": 4, "escort": 2, "word": "Commander arrives: round 4. Guards: 2",
				"heard": "The base is ours. He's running for the docks.", "says": "Got that, lads? He's ours."},
			"messy": {"title": "Base captured", "state": "Captured late", "head": 3, "escort": 3, "word": "Commander arrives: round 3. Guards: 3",
				"heard": "We've got the base. He's halfway to his shuttle, move!", "says": "Got that, lads? Go, go!"},
			"lost": {"title": "Base assault failed", "head": 2, "escort": 4, "rush": 2, "known": "base assault failed", "word": "Docks: alerted. Commander arrives: round 2. Guards: 4",
				"heard": "They threw us out. He's making for his shuttle.", "says": "Got that, lads? It's on us now."}}},
	"docks": {"kind": "docks", "name": "Dock capture", "icon": "ship", "foes": 7,
		"facts": [["Objective", "Eliminate commander"], ["Lift-off", "2 rounds, pad clear"]], "best": "",
		"again": "That was Command. He's running for the docks, and we're closest.",
		"then": {
			"clean": {"title": "Commander eliminated"},
			"messy": {"title": "Commander eliminated", "state": "Heavy losses"},
			"lost": {"title": "Commander escaped"}}},
}

const ODDS := {"loose": 0.25, "medium": 0.5, "heavy": 1.0}     # how often a world is one of these
const CHIEFS := ["TK-88", "TX-41", "TA-17", "TV-09", "TR-35", "TS-62", "TB-54", "TH-21"]
const BOUNTY := 150            # for a commander who isn't one of the Separatist generals
const HOME_AGAIN := [30, 60]   # turns until one who got away turns up somewhere
const TALLY := {"clean": "check", "messy": "check", "lost": "x", "skip": "x"}
const STATE := {"clean": "Complete", "messy": "Complete", "lost": "Failed", "skip": "Skipped"}

static var live := {}         # the one that is on, or {}
static var level := -1        # tests: how hard the world is held (0 to 3), -1 = as it is


# ================================================================ who has one, and who can go

## Which mission with several detachments pid has ("" = an ordinary one). Made
## up once for a world and kept until it's fought.
static func offer(pid: String) -> String:
	if not Game.planets.has(pid):
		return ""
	var p: Dictionary = Game.planets[pid]
	if p.get("owner", "") != CIS or p.get("kind", "") == "station":
		return ""
	var fights := maxi(int(Game.flags.get("fights", 0)), (Game.flags.get("missions", []) as Array).size())
	if fights < DroidKinds.QUIET:
		return ""
	if not p.has("op"):
		var odds := float(ODDS.get(Game.defence_tier(pid), 0.5))
		var none: bool = int(Game.flags.get("ops", 0)) == 0 and not Game.planets.values().any(func(o): return String(o.get("op", "")) != "")
		if pid in Galaxy.STRONGHOLDS or pid in Galaxy.cis_core_ids() or none:
			odds = 1.0          # (and the first world that could have one has one)
		p.op = OPS.keys().pick_random() if randf() < odds else ""
	return String(p.op) if OPS.has(p.op) else ""


## The detachments at pid with anyone fit to go: [{army, sq, fit, men, boss}],
## the biggest first and the reserves last.
static func teams(pid: String) -> Array:
	var out := []
	for a in Game.armies_at(pid, REP):
		if a.get("interdicted", false):
			continue
		for sq in a.squads:
			var men: Array = sq.troopers.filter(func(t): return not t.get("wounded", false))
			if not men.is_empty():
				out.append({"army": a.id, "sq": sq, "fit": men.size(), "men": men, "boss": Game.leader_of({"troopers": men})})
	out.sort_custom(func(x, y):
		if x.sq.get("spare", false) != y.sq.get("spare", false):
			return y.sq.get("spare", false)
		return int(x.fit) > int(y.fit))
	return out


## The detachments as the rank rules want them: only the men who go down.
static func _going(picked: Array) -> Array:
	return picked.map(func(e): return {"troopers": e.men})


## Whoever is in charge of the whole mission: the senior of their commanders.
static func head_of(picked: Array) -> Dictionary:
	return RankRules.leader_for(_going(picked))


## As many detachments as anybody there can lead (a sergeant two, a warrant
## officer three: RankRules).
static func most(all: Array) -> int:
	return all.reduce(func(n, e): return maxi(n, Game.leads(e.boss)), 0)


## The detachments a plan sends, each of them once.
static func sent(plan: Dictionary) -> Array:
	var out := []
	for id in plan:
		if not out.any(func(e): return is_same(e, plan[id])):
			out.append(plan[id])
	return out


## "" = they can go, or what is wrong. plan: {job id: one of teams()}.
static func problem(_kind: String, plan: Dictionary) -> String:
	return "Detachments: 0 assigned" if plan.is_empty() else RankRules.mission_problem(_going(sent(plan)))


## Who does which job, the ones nobody was given included: {job id: {team,
## own (you gave it to them), from (the job they are flown in from, "" = they
## come fresh off the ship)}}. The team that has had the longest rest goes.
static func crew(kind: String, plan: Dictionary) -> Dictionary:
	var out := {}
	if plan.is_empty():
		return out
	var jobs: Array = OPS[kind].jobs
	for id in plan:
		out[id] = {"team": plan[id], "own": true, "from": ""}
	for i in jobs.size():
		if out.has(jobs[i]):
			continue
		var best := {}
		var most_rest := -1
		for e in sent(plan):
			var rest := 99
			for k in jobs.size():
				if out.has(jobs[k]) and is_same(out[jobs[k]].team, e):
					rest = mini(rest, absi(k - i))
			if rest > most_rest or rest == most_rest and int(e.fit) > int(best.fit):
				best = e
				most_rest = rest
		out[jobs[i]] = {"team": best, "own": false, "from": ""}
	for i in jobs.size():
		for k in i:
			if is_same(out[jobs[k]].team, out[jobs[i]].team):
				out[jobs[i]].from = jobs[k]
	return out


## Who would do what: the biggest detachment takes the main job, whoever is
## good at another one gets that. As many as anyone here can lead: they are
## flown on to the jobs that are left.
static func suggest(kind: String, all: Array) -> Dictionary:
	var op: Dictionary = OPS[kind]
	var left: Array = all.filter(func(e): return not e.sq.get("spare", false))
	if left.is_empty():
		left = all.duplicate()
	var plan := {}
	var room := clampi(most(left), 1, op.jobs.size())
	# A specialist first, as long as somebody else can take the main job.
	for id in op.jobs:
		var good: Array = left.filter(func(e): return good_at(e, id))
		if id != op.main and not good.is_empty() and left.size() > 1 and room > 1:
			plan[id] = good[-1]
			left.erase(good[-1])
	if not left.is_empty():
		plan[op.main] = left.pop_front()
	for id in op.jobs:
		if not plan.has(id) and not left.is_empty() and plan.size() < room:
			plan[id] = left.pop_front()
	return plan


static func good_at(e: Dictionary, id: String) -> bool:
	return String(JOBS[id].best) == "signaller" and e.men.any(func(t): return Abilities.can_slice(t))


## Do they expect you? "" = no.
static func expected(pid: String) -> String:
	var p: Dictionary = Game.planets[pid]
	if p.get("beat_us", false):
		return "previous attack"
	if String(Game.orbit_state(pid).get("state", "")) == "theirs":
		return "enemy ships in orbit"
	return ""


# ================================================================ it starts

## plan: {job id: {army, sq, men}}. how: {test, sky} for the dev menu.
static func begin(pid: String, kind: String, plan: Dictionary, how := {}) -> void:
	var op: Dictionary = OPS[kind]
	var test := bool(how.get("test", false))
	live = {"pid": pid, "kind": kind, "test": test, "sky": String(how.get("sky", "")), "known": "" if test else expected(pid),
		"jobs": [], "at": -1, "strikes": -1, "men": [], "foes": 0, "off": false, "chief": {}, "bounty": 0,
		"teams": sent(plan), "out": []}
	var who := crew(kind, plan)
	for id in op.jobs:
		live.jobs.append({"id": id, "foes": [], "went": ""})
		_give(live.jobs[-1], who[id].team)
	_call_droids()


## This team does that job, with everyone of theirs who is still on his feet.
static func _give(j: Dictionary, e: Dictionary) -> void:
	j.team = e
	j.army = int(e.army)
	j.sq = e.sq
	j.men = _fit(e)
	j.boss = Game.leader_of({"troopers": j.men})


## Who of a team can still go: whoever went down is on his way to the medbay.
static func _fit(e: Dictionary) -> Array:
	return (e.men as Array).filter(func(t): return not t.get("wounded", false) and not (live.out as Array).any(func(o): return is_same(o, t)))


## After every job: who is left for the ones to come. A team with nobody on his
## feet can't be flown on: another one goes, or the job isn't done.
static func _muster() -> void:
	for i in range(int(live.at) + 1, live.jobs.size()):
		var j: Dictionary = live.jobs[i]
		if j.went != "":
			continue
		if _fit(j.team).is_empty():
			var able: Array = live.teams.filter(func(e): return not _fit(e).is_empty())
			able.sort_custom(func(x, y): return _fit(x).size() > _fit(y).size())
			if able.is_empty():
				j.went = "skip"
				continue
			_give(j, able[0])
		else:
			_give(j, j.team)


## The job this team did last before job i ({} = they come fresh off the ship).
static func _last_of(i: int) -> Dictionary:
	for k in range(i - 1, -1, -1):
		if live.jobs[k].went != "skip" and is_same(live.jobs[k].team, live.jobs[i].team):
			return live.jobs[k]
	return {}


## Who stands where: the world's own droids over the jobs somebody does, and
## made-up ones where that isn't enough. Its general, if it has one, is the
## commander who runs for the docks.
static func _call_droids() -> void:
	var pid: String = live.pid
	var real := []
	if not live.test:
		for a in Game.enemies_at(pid):
			for sq in a.squads:
				for t in sq.troopers:
					if t.get("boss", false) and live.chief.is_empty():
						live.chief = {"t": t, "army": a.id}
					else:
						real.append({"t": t, "army": a.id})
	if live.chief.is_empty():
		live.chief = {"t": _new_chief(), "army": -1}
	real.shuffle()
	var hard := _hard(pid, live.test)
	var on: Array = live.jobs.filter(func(j): return j.went == "")
	var many := _shares(on.map(func(j): return [j.id, j.men.size()]), real.size(), hard)
	for j in on:
		j.want = many[j.id]
	while not real.is_empty():
		var short: Dictionary = on[0]
		for j in on:
			if float(j.foes.size()) / int(j.want) < float(short.foes.size()) / int(short.want):
				short = j
		if short.foes.size() >= int(short.want):
			break
		short.foes.append(real.pop_back())
	var n := 0
	for j in on:
		var squads := []
		var lack: int = int(j.want) - j.foes.size()
		while lack > 0:
			for sq in Game.make_droid_army(1).squads:
				sq.troopers = sq.troopers.slice(0, lack)
				lack -= sq.troopers.size()
				squads.append(sq)
		DroidKinds.mix(squads, hard)
		for sq in squads:
			for t in sq.troopers:
				n += 1
				t.uid = -6300 - n
				j.foes.append({"t": t, "army": -1})


static func _hard(pid: String, test: bool) -> int:
	return level if level >= 0 else (1 if test else DroidKinds.level_for(pid))


## How many droids each job gets: {job id: n}. jobs: [[id, how many of ours]].
static func _shares(jobs: Array, real: int, hard: int) -> Dictionary:
	var out := {}
	for j in jobs:
		out[j[0]] = int(JOBS[j[0]].foes) + hard + clampi(int(j[1]) - 6, -2, 2)
	var sum: int = out.values().reduce(func(n, x): return n + x, 0)
	var more := clampf(float(real) / maxf(1.0, sum), 1.0, 1.5)
	for id in out:
		out[id] = roundi(int(out[id]) * more)
	return out


## The same for the plan, before anyone goes down ({} = no intel on them).
static func hostiles(pid: String, plan: Dictionary, test := false) -> Dictionary:
	if not test and not Game.knows_ground(pid):
		return {}
	var real := 0
	if not test:
		for a in Game.enemies_at(pid):
			for sq in a.squads:
				real += sq.troopers.filter(func(t): return not t.get("boss", false)).size()
	return _shares(plan.keys().map(func(id): return [id, plan[id].men.size()]), real, _hard(pid, test))


static func _new_chief() -> Dictionary:
	var taken: Array = Game.flags.get("runaways", []).map(func(r): return String(r.t.name))
	for a in Game.armies:
		for sq in a.get("squads", []):
			for t in sq.troopers:
				if t.get("boss", false):
					taken.append(String(t.name))
	var free := CHIEFS.map(func(c): return "Tactical droid " + c).filter(func(c): return not c in taken)
	return {"name": free.pick_random() if not free.is_empty() else "Tactical droid T-%02d" % (10 + randi() % 90), "rank": "commander", "role": "",
		"droid": true, "model": "tactical", "boss": true, "bounty": BOUNTY, "uid": -6300}


static func chief_name() -> String:
	return String(live.chief.t.name).replace("Tactical droid ", "")


static func job(id: String) -> Dictionary:
	for j in live.jobs:
		if j.id == id:
			return j
	return {}


# ================================================================ from one job to the next

## What the job before leaves this one: one of its `then` rows, or {}.
static func _left_by(i: int) -> Dictionary:
	if i <= 0:
		return {}
	var was: Dictionary = live.jobs[i - 1]
	return JOBS[was.id].then.get(String(was.went), {})


## The next job somebody does ({} = that was the last one).
static func coming() -> int:
	if live.is_empty() or live.off:
		return -1
	for i in range(int(live.at) + 1, live.jobs.size()):
		if live.jobs[i].went == "":
			return i
	return -1


## On to it. What battle.start_job wants to know: {pid, id, kind, title, men,
## foes, edge, quiet, last, test, sky, strikes}.
static func next() -> Dictionary:
	var i := coming()
	if i < 0:
		return {}
	live.at = i
	var j: Dictionary = live.jobs[i]
	var d: Dictionary = JOBS[j.id]
	var on: Array = live.jobs.filter(func(o): return o.went != "skip")
	var edge := _left_by(i).duplicate()
	if live.known != "" and not edge.has("known"):
		if d.get("quiet", false):
			edge.alert = 1       # (they expect somebody: a round less before the alarm)
		elif i == 0:
			edge.known = live.known
	edge.chief = live.chief.t
	return {"pid": live.pid, "id": j.id, "kind": d.kind, "test": live.test, "sky": live.sky, "quiet": d.get("quiet", false), "last": coming() < 0, "strikes": live.strikes,
		"title": "%s %d/%d: %s" % [OPS[live.kind].title, on.find(j) + 1, on.size(), d.name],
		"men": j.men.map(func(t): return {"t": t, "army": j.army}), "foes": j.foes, "edge": edge}


## For the gunship ride (LaatLoader.handover, agreed with its thread). Call it
## after next(): the first job is an ordinary ride, the others start as the
## leader shuts his commlink.
static func handover() -> Dictionary:
	var i := int(live.at)
	var here: Dictionary = live.jobs[i]
	# (Every team has one gunship, however many jobs it still has to do.)
	var later := []
	for j in live.jobs.slice(i + 1):
		if j.went == "" and not is_same(j.team, here.team) and not later.any(func(o): return is_same(o.team, j.team)):
			later.append(j)
	var out := {"from": "", "says": "", "heard": "", "heard_from": {}, "went": "clean", "ships": 1 + later.size(), "others": later.map(func(j): return j.men)}
	var before: Array = live.jobs.slice(0, i).filter(func(j): return j.went != "skip")
	if before.is_empty():
		return out
	var was: Dictionary = before[-1]
	var row: Dictionary = JOBS[was.id].then[was.went]
	out.from = "comlink"
	out.went = {"clean": "clean", "messy": "loud"}.get(was.went, "lost")
	if is_same(was.team, here.team):
		out.says = String(JOBS[here.id].get("again", ""))     # (nobody to hear from: it's Command that sends them on)
		return out
	out.says = String(row.get("says", ""))
	out.heard_from = was.get("caller", {})
	if not out.heard_from.is_empty():
		out.heard = String(row.get("heard", ""))
	return out


## A battle of ours is over. Call it before the report card is made.
static func job_done(b, winner: String) -> void:
	var j: Dictionary = live.jobs[live.at]
	# (Anyone who didn't fit on the field is on his feet too.)
	var fallen: Array = b.units.filter(func(u): return u.side == REP and u.hp <= 0)
	live.out.append_array(fallen.map(func(u): return u.t))      # (the ones who were lifted out alive are in the medbay too)
	var down: Array = fallen.filter(func(u): return not b._lifted(u)).map(func(u): return u.t)
	var up: Array = j.men.filter(func(t): return not down.any(func(d): return is_same(d, t)))
	j.guard = b.units.any(func(u): return u.side == REP and b._perk(u, "medic_guardian")) and not b._guard_used
	var fell: Array = b.units.filter(func(u): return u.side == CIS and u.hp <= 0 and int(u.army) >= 0).map(func(u): return u.t)
	if not JOBS[j.id].get("quiet", false):
		live.strikes = int(b.strikes)
	if b.mission != null and not b.mission.boss.is_empty():
		live.caught = int(b.mission.boss.hp) <= 0
	_settle(j, ("clean" if b.mission.clean(winner) else "messy") if winner == REP else "lost", up, fell, b.report)
	if live.off:
		call_off()              # (the gunships had to pull them all out)
	if coming() < 0:
		j.report.lines = []     # (the last card says itself what became of their commander)


static func _settle(j: Dictionary, went: String, up: Array, fell: Array, report: Dictionary) -> void:
	j.went = went
	j.report = report
	live.foes += int(report.get("foes", 0))
	if not live.test:
		# (The ones who weren't on this job haven't come to any harm.)
		var away: Array = j.sq.troopers.filter(func(t): return not j.men.any(func(m): return is_same(m, t)))
		Game.squad_home(int(j.army), j.sq, up + away, went != "lost", live.pid, j.get("guard", false))
		Game.droids_gone(live.pid, fell)
	for m in report.get("men", []):
		_add_up(m)
	var fit: Array = up.filter(func(t): return not t.get("wounded", false) and j.men.has(t))
	j.caller = Game.leader_of({"troopers": fit})
	_muster()


## One line for every man on the last card, however many jobs he did.
static func _add_up(m: Dictionary) -> void:
	for o in live.men:
		if is_same(o.t, m.t):
			o.kills = int(o.kills) + int(m.kills)
			for k in ["down", "dead", "ko"]:
				if m.get(k, false):
					o[k] = true
			return
	live.men.append(m.duplicate())


## You call it off between two jobs: whoever hasn't gone yet stays aboard.
static func call_off() -> void:
	live.off = true
	for j in live.jobs:
		if j.went == "":
			j.went = "skip"


static func won() -> bool:
	return job(OPS[live.kind].main).went in ["clean", "messy"]


# ================================================================ without playing it

## The dice for the job that comes now.
static func dice() -> void:
	var set_up := next()
	if set_up.is_empty():
		return
	var j: Dictionary = live.jobs[live.at]
	var edge: Dictionary = set_up.edge
	var ours: Array = j.men.map(func(t): return {"t": t, "hp": 3 + int(Game.rank_info(String(t.rank)).hp) + int(t.get("armour", 0))})
	var theirs: Array = j.foes.map(func(e): return {"t": e.t, "army": e.army, "hp": 3 + int(Game.rank_info(String(e.t.rank)).hp)})
	for k in int(edge.get("rush", 0)):
		theirs.append({"t": {"rank": "private"}, "army": -1, "hp": 3})
	var many := theirs.size()
	var lucky := 55
	if edge.get("known", "") != "" or int(edge.get("alert", 0)) > 0:
		lucky -= 30
	if good_at(j, j.id):
		lucky += 25
	var sure := randi() % 100 < lucky
	var before := ours.size()
	var fell := []
	var kills := {}
	# (Whoever has the jump on the other side shoots first.)
	var order := [REP, CIS] if edge.get("known", "") == "" else [CIS, REP]
	for r in 12:
		for side in order:
			var foes: Array = theirs if side == REP else ours
			for u in (ours if side == REP else theirs):
				if foes.is_empty():
					break
				var aim: int = (60 if side == REP else 25) + int(Game.rank_info(String(u.t.rank)).bonus)
				if randi() % 100 < aim:
					var hit: Dictionary = foes.pick_random()
					hit.hp -= 2
					if hit.hp <= 0:
						foes.erase(hit)
						if side == REP:
							kills[u.t.uid] = int(kills.get(u.t.uid, 0)) + 1
							fell.append(hit)
		if ours.is_empty() or theirs.is_empty() or sure and set_up.quiet and r >= 1:
			break
	var ok := not ours.is_empty() and (theirs.is_empty() or sure)
	if j.id == "docks":
		live.caught = ok
	var up: Array = ours.map(func(u): return u.t)
	live.out.append_array(j.men.filter(func(t): return not up.has(t)))
	var went := "lost" if not ok else ("clean" if sure and ours.size() * 3 >= before * 2 else "messy")
	var men: Array = j.men.map(func(t): return {"t": t, "kills": int(kills.get(t.uid, 0)), "rank": String(t.rank), "down": not up.has(t), "army": j.army})
	if not live.test:
		for t in j.men:
			if up.has(t):
				Game.award_xp(t, (2 if ok else 1) + int(kills.get(t.uid, 0)), true)
			Game.log_fight(t, live.pid, ok, int(kills.get(t.uid, 0)), not up.has(t))
		if ok:
			Game.battle_spoils(live.pid, (Mission.KINDS[set_up.kind].pay as Dictionary).merged({"intel": []}), [], int(j.army), String(j.sq.get("name", "")))
	_settle(j, went, up, fell.filter(func(u): return int(u.army) >= 0).map(func(u): return u.t),
		{"won": ok, "place": Game.planets[live.pid].name, "foes": many - theirs.size(), "foes_left": theirs.size(), "droids": true, "men": men, "kind": set_up.kind})


# ================================================================ the cards

## The jobs as the row of steps on a card: [{icon, name, word, state}], state is
## "clean", "messy", "lost", "skip", "next" or "later".
static func steps() -> Array:
	var out := []
	var now := coming()
	for i in live.jobs.size():
		var j: Dictionary = live.jobs[i]
		var s := String(j.went)
		if s == "":
			s = "next" if i == now else "later"
		out.append({"icon": JOBS[j.id].icon, "name": JOBS[j.id].name, "state": s,
			"word": String(JOBS[j.id].then.get(s, {}).get("state", STATE.get(s, j.sq.get("name", ""))))})
	return out


## The card between two jobs: who's hurt, and what is waiting for the next team.
static func between() -> Dictionary:
	var j: Dictionary = live.jobs[live.at]
	var card := BattleReport.ground(j.report)
	var row: Dictionary = JOBS[j.id].then[j.went]
	card.title = String(row.title)
	card.sub = "%s: %s, %s" % [OPS[live.kind].title, Game.planets[live.pid].name, String(j.sq.get("name", ""))]
	card.steps = steps()
	j.told = true
	card.gains = card.gains.filter(func(g): return not g[0] in ["flag", "med"])
	var hurt: int = j.men.filter(func(t): return live.out.any(func(o): return is_same(o, t))).size()
	if hurt > 0:
		card.gains.push_front(["med", "Medbay: %d" % hurt])
	var i := coming()
	if i >= 0:
		var n: Dictionary = live.jobs[i]
		var from := _last_of(i)
		card.next = "Next up: %s%s. %s" % [n.sq.get("name", ""), " (%d/%d men, LAAT from: %s)" % [n.men.size(), n.team.men.size(), JOBS[from.id].name] if not from.is_empty() else "",
			String(_left_by(i).get("word", ""))]
	return card


## What the button to the next job says, and the one that calls it off.
static func go_word() -> String:
	return "Deploy %s" % live.jobs[coming()].sq.get("name", "next detachment")


static func stop_word() -> String:
	return "End mission" if won() else "Abort mission"


## It's over: the world changes hands (or doesn't), and what became of their
## commander. Returns the card for all of it.
static func finish() -> Dictionary:
	var pid: String = live.pid
	var place := String(Game.planets[pid].name)
	var ok := won()
	var out: bool = live.off and job(OPS[live.kind].main).went == "skip"      # (called off before the job that counts)
	var caught: bool = live.get("caught", false) and job("docks").get("went", "skip") != "skip"
	var chief: Dictionary = live.chief.t
	var lines := []
	if not live.test:
		var p: Dictionary = Game.planets[pid]
		var real := int(live.chief.army) >= 0
		if caught:
			Game.droids_gone(pid, [chief])
			live.bounty = Game._general_down(chief)
		elif ok:
			if real:
				Game.droids_gone(pid, [chief])
			_got_away(chief, pid)
		var keep := {}
		for a in Game.armies_at(pid):
			keep[a.id] = []
			for sq in a.squads:
				if a.faction == REP or not ok:
					keep[a.id].append_array(sq.troopers)
		p.erase("op")
		p.mission = JOBS[OPS[live.kind].main].kind
		Mission.done_at(pid)
		Game.flags["ops"] = int(Game.flags.get("ops", 0)) + 1
		Game.apply_battle(pid, keep, REP if ok else CIS)
		if ok:
			p.erase("beat_us")
		else:
			p.beat_us = true
	if caught:
		lines.append(["star", "%s eliminated%s" % [chief_name(), ": +%d credits" % int(live.bounty) if int(live.bounty) > 0 else ""]])
	elif ok:
		lines.append(["ship", "%s escaped" % chief_name()])
	var spoils := {"credits": 0, "supplies": 0}
	for j in live.jobs:
		if not j.get("told", false):       # (who took over, who moved up: RankRules.home)
			lines.append_array(j.get("report", {}).get("lines", []))
		for k in spoils:
			spoils[k] += int(j.get("report", {}).get(k, 0))
	var card := BattleReport.ground({"won": ok, "place": place, "foes": live.foes, "foes_left": 0, "droids": true, "men": live.men, "test": live.test, "lines": lines,
		"credits": spoils.credits, "supplies": spoils.supplies, "kind": ("raid" if caught else "raid_away") if ok else "", "name": chief_name(),
		"title": ("Base captured: %s" if ok else ("Raid aborted: %s" if out else "Raid failed: %s")) % place})
	card.steps = steps()
	card.sub = OPS[live.kind].title
	live = {}
	return card


# ================================================================ the one who got away

static func _got_away(t: Dictionary, pid: String) -> void:
	t.fled = int(t.get("fled", 0)) + 1
	t.erase("home")
	if not Game.flags.has("runaways"):
		Game.flags["runaways"] = []
	Game.flags.runaways.append({"t": t, "from": pid, "due": int(Game.turn) + randi_range(HOME_AGAIN[0], HOME_AGAIN[1])})


## Every turn: one whose time has come takes over another droid world. It is a
## base raid again, and he is the one running for the shuttle.
static func tick() -> void:
	var away: Array = Game.flags.get("runaways", [])
	for r in away.duplicate():
		if int(r.due) > int(Game.turn):
			continue
		var pid := _new_post(String(r.from))
		if pid == "":
			r.due = int(Game.turn) + 10
			continue
		away.erase(r)
		var guard: Array = Game.make_droid_army(1).squads[0].troopers.slice(0, 3)
		var sq := {"name": "%s's guard" % String(r.t.name).replace("Tactical droid ", ""), "troopers": [r.t] + guard}
		r.t.erase("uid")
		Game.enlist(Game.armies_at(pid, CIS)[0], sq)
		var p: Dictionary = Game.planets[pid]
		p.op = "raid"
		p.erase("mission")
		Game._report("%s sighted on %s. Last seen: %s." % [r.t.name, p.name, Game.planets[r.from].name], "runaway", {"name": r.t.name, "from": Game.planets[r.from].name, "planet": p.name, "pid": pid})


## The droid world with troops on it, and no general yet, nearest to ours.
static func _new_post(from: String) -> String:
	var best := ""
	var far := INF
	for pid in Game.planets:
		var p: Dictionary = Game.planets[pid]
		if pid == from or p.get("owner", "") != CIS or p.get("kind", "") == "station" or Game.battles.has(pid) or not Game.armies_at(pid, REP).is_empty():
			continue
		var here := Game.armies_at(pid, CIS)
		if here.is_empty() or here.any(func(a): return a.squads.any(func(s): return s.troopers.any(func(t): return t.get("boss", false)))):
			continue
		var d := INF
		for o in Game.planets.values():
			if o.get("owner", "") == REP:
				d = minf(d, (o.pos as Vector2).distance_to(p.pos))
		if d < far or best == "":
			far = d
			best = pid
	return best
