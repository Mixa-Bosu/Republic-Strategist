class_name Brig
extends RefCounted
## The Mixoo-1's brig: who guards it, who sits in it, and what can't be done
## without it.
##
##   built     a new campaign starts without it: your men build it (Works)
##   on duty   one detachment of the Mixoo-1's (sq.duty = "brig") with at least
##             LEAST Military Police in it. The rest of it can be any class.
##             They stay aboard: every list of men for a mission leaves them out
##   working   two of those police fit for duty. Only then can anybody be taken
##             alive: a living admiral or the Emberwake's captain (Game.
##             prize_problem), General Renn (Cold.problem)
##   cells     CELLS, and UPSTAIRS more with a second floor (upgrade "floor").
##             Droid admirals leave a memory core and need none
##
## A tracker campaign has the figures you own and no others. With no police
## among them and nobody who could be trained, two of the Coruscant Guard stand
## in (lent).

const DUTY := "brig"
const LEAST := 2
const CELLS := 7
const UPSTAIRS := 8                 # and on its second floor


# ================================================================ the guard

static func guards(sq: Dictionary) -> bool:
	return String(sq.get("duty", "")) == DUTY


## The detachment on duty ({} = nobody).
static func squad() -> Dictionary:
	for sq in Game.mixoo_ship().get("squads", []):
		if guards(sq):
			return sq
	return {}


## Is he one of the men on duty there?
static func on_duty(t: Dictionary) -> bool:
	return squad().get("troopers", []).any(func(m): return is_same(m, t))


## Military Police in a detachment, wounded or not.
static func police(sq: Dictionary) -> Array:
	return sq.get("troopers", []).filter(func(t): return Classes.of(t) == "mp")


## The men on duty in the order they get their posts: the commander, the police fit
## for it from the highest rank down, the rest.
static func roster() -> Array:
	var sq := squad()
	var men: Array = sq.get("troopers", [])
	if men.is_empty():
		return []
	var boss := Game.leader_of(sq)
	var fit := men.filter(func(t): return not is_same(t, boss) and Classes.of(t) == "mp" and not t.get("wounded", false))
	fit.sort_custom(above)
	return men.filter(func(t): return is_same(t, boss)) + fit + men.filter(func(t): return not is_same(t, boss) and not fit.any(func(m): return is_same(m, t)))


## Does he outrank him?
static func above(x: Dictionary, y: Dictionary) -> bool:
	var a := Game.rank_order(String(x.get("rank", "private")))
	var b := Game.rank_order(String(y.get("rank", "private")))
	return a < b if a != b else TeamSize.before(x, y)


## Two of the Coruscant Guard stand in: too few police of your own, and nobody
## who could become one.
static func lent() -> bool:
	if not Game.json_led or not Memories.had("guard"):
		return false
	var n := 0
	for t in _ours() + Game.arrivals:
		if Classes.of(t) == "mp" or Classes.can_pick(t):
			n += 1
			if n >= LEAST:
				return false
	return true


## Every clone in your detachments, on whatever ship or world.
static func _ours() -> Array:
	var out := []
	for a in Game.armies:
		if a.faction == Game.REPUBLIC:
			for sq in a.get("squads", []):
				out.append_array(sq.troopers)
	return out


## Police on their feet and on duty.
static func watch() -> int:
	return LEAST if lent() else Game.patrol_mps(squad())


## Is there a brig behind the hangar's back wall at all?
static func built() -> bool:
	return Works.open(DUTY)


static func working() -> bool:
	return built() and watch() >= LEAST


## "Military Police: 1/2", and only the number once there are enough of them.
static func counted(what := "Military Police") -> String:
	var n := watch()
	return "%s: %d" % [what, n] if n >= LEAST else "%s: %d/%d" % [what, n, LEAST]


## Nobody can be locked up: why ("" = the brig works).
static func problem() -> String:
	if not built():
		return "Brig: %s" % Works.sub(DUTY).to_lower()
	return "" if working() else "Brig: Military Police %d/%d" % [watch(), LEAST]


# ================================================================ who has the duty

## Why this detachment can't take the duty ("" = it can).
static func post_problem(a: Dictionary, sq: Dictionary) -> String:
	if Game.phase != "campaign" or Prologue.active():
		return "Not available in the first mission"
	if a.is_empty() or not is_same(a, Game.mixoo_ship()):
		return "Not aboard Mixoo-1"
	if sq.get("spare", false):
		return "Reserves: not a detachment"
	if not built():
		return problem()
	if Works.holds(sq) != "":
		return Works.holds(sq)
	var n := Game.patrol_mps(sq)
	return "" if n >= LEAST else "Fit Military Police: %d/%d" % [n, LEAST]


## This detachment takes the duty, from whoever has it. "" = done, else why not.
static func post(a: Dictionary, sq: Dictionary) -> String:
	var why := post_problem(a, sq)
	if why != "":
		return why
	var was := squad()
	if is_same(was, sq):
		return ""
	was.erase("duty")
	sq.duty = DUTY
	_forget(a, sq)
	Game._log("Brig: %s on guard" % sq.name)
	Game.queue_save()
	Game.changed.emit()
	return ""


## Whatever they were picked for goes to somebody else.
static func _forget(a: Dictionary, sq: Dictionary) -> void:
	for pid in Game.landing_choice.keys():
		if int(Game.landing_choice[pid].army) == int(a.id) and String(Game.landing_choice[pid].squad) == String(sq.name):
			Game.landing_choice.erase(pid)
	var fly: Array = a.get("wing", {}).get("pilots", [])
	for t in sq.troopers:
		fly.erase(int(t.uid))


## The brig can't be closed: why ("" = it can).
static func close_problem() -> String:
	var n := held().size()
	return "" if n == 0 else "Prisoners in the cells: %d" % n


## Everybody out of it goes back to being an ordinary detachment.
static func close() -> String:
	var why := close_problem()
	if why != "":
		return why
	var sq := squad()
	if not sq.is_empty():
		sq.erase("duty")
		Game._log("Brig closed: %s off guard" % sq.name)
		Game.queue_save()
		Game.changed.emit()
	return ""


## Why he can't be taken off guard, or stop being police ("" = he can): the
## detachment on duty never has fewer than two of them. `for_him`: who takes his place.
static func leave_problem(t: Dictionary, for_him := {}) -> String:
	if Classes.of(t) != "mp" or not on_duty(t):
		return ""
	var left := police(squad()).filter(func(m): return not is_same(m, t)).size()
	if not for_him.is_empty() and Classes.of(for_him) == "mp":
		left += 1
	return "" if left >= LEAST else "Brig: at least %d Military Police" % LEAST


# ================================================================ who sits in it

static func cells() -> int:
	return CELLS + (UPSTAIRS if has("floor") else 0)


## Everybody locked up in it: [{id, name, who, kind, cell}], by cell (from 0).
## kind: "admiral" (Game.prisoners; you decide what becomes of him), "captain"
## (Teske of the Emberwake), "general" (Renn)
static func held() -> Array:
	var out := []
	for id in Game.prisoners():
		var a: Dictionary = Admirals.by_id(id)
		if not a.droid:
			out.append({"id": id, "name": a.name, "who": a.who, "kind": "admiral"})
	if String(Game.sides.get("ember", {}).get("captain", "")) == "caught":
		out.append({"id": "teske", "name": Emberwake.CAPTAIN, "who": "Emberwake", "kind": "captain"})
	if Cold.over():
		out.append({"id": "renn", "name": "General Renn", "who": "Umbara", "kind": "general"})
	_give_cells(out)
	out.sort_custom(func(x, y): return int(x.cell) < int(y.cell))
	return out


## The droid admirals' memory cores in the evidence locker.
static func cores() -> Array:
	return Game.prisoners().filter(func(id): return Admirals.by_id(id).droid)


## Is a droid's core all that waits for your decision?
static func only_cores() -> bool:
	return not cores().is_empty() and cores().size() == Game.prisoners().size()


## Everybody keeps the cell he was put in (Game.flags.brig_cells: id -> cell).
## The one opposite the door is Renn's.
static func _give_cells(all: Array) -> void:
	var had: Dictionary = Game.flags.get("brig_cells", {})
	var now := {}
	for e in all:
		if e.id == "renn":
			now[e.id] = CELLS / 2
		elif had.has(e.id):
			now[e.id] = int(had[e.id])
	for i in [2, 4, 1, 5, 0, 6, 3] + (range(CELLS, cells()) as Array):
		for e in all:
			if not now.has(e.id) and not i in now.values():
				now[e.id] = i
	for e in all:
		e.cell = int(now.get(e.id, 0))
	if now.hash() != had.hash():
		Game.flags.brig_cells = now


# ================================================================ what it's fitted with

## What you can buy at your console (BrigBoard), once you've been shown round:
## Game.flags.brig_up = [id].
##
##   interview   a prisoner handed to Intelligence gives up one more world
##   tag         the admirals you've ransomed (Game.flags.brig_tags = [admiral id])
##               show on the galaxy map
##   floor       cells 8 to 15 (BrigUpper). Vale draws it up first (Research,
##               "brig_floor"), then whoever shows you round has the plans for you
##               (BrigTour.weave, Game.flags.brig_plans)
const UPGRADES := {
	"interview": {"name": "Interview room", "icon": "eye", "credits": 300, "about": "Prisoner handed to Intelligence: +1 world"},
	"tag": {"name": "Tracking tag", "icon": "target", "credits": 250, "about": "Ransomed admirals: shown on the galaxy map"},
	"floor": {"name": "Second floor", "icon": "up", "credits": 600, "about": "Cells: 15 instead of 7"},
}
const WORLDS := 3


static func has(id: String) -> bool:
	return id in Game.flags.get("brig_up", [])


## Can you buy any? From the tour on, or while the Coruscant Guard stand in.
static func up_open() -> bool:
	return built() and BrigTour.done() or not (Game.flags.get("brig_up", []) as Array).is_empty()


## Is the second floor drawn up?
static func plans() -> bool:
	return Game.lab != null and Game.lab.has_perk("brig_floor")


## Do they still wait for your word on it? (The two who stand in just do it.)
static func plans_due() -> bool:
	return Game.phase == "campaign" and built() and plans() and not has("floor") and not lent() and BrigTour.done() and not bool(Game.flags.get("brig_plans", false))


## You've told them to go ahead.
static func go_ahead() -> void:
	Game.flags["brig_plans"] = true
	Game._log("Brig: second floor, %d credits at your console" % UPGRADES.floor.credits)
	Game.queue_save()
	Game.changed.emit()


## What has to happen before it's for sale at all ("" = nothing).
static func up_first(id: String) -> String:
	if id != "floor" or has(id):
		return ""
	if not plans():
		return "Research: %s" % Research.perk_project("brig_floor")
	if not BrigTour.done():
		return "Guided tour: not done"
	if plans_due():
		return "Plans: %s" % Cast.short_of(BrigTour.guide()) if BrigTour.open() else problem()
	return ""


## Why it can't be bought now ("" = it can).
static func up_problem(id: String) -> String:
	if has(id):
		return "Installed"
	if not up_open():
		return "Guided tour: not done"
	var first := up_first(id)
	if first != "":
		return first
	if int(Game.credits[Game.REPUBLIC]) < int(UPGRADES[id].credits):
		return "Credits: %d/%d" % [Game.credits[Game.REPUBLIC], UPGRADES[id].credits]
	return ""


static func buy(id: String) -> String:
	var why := up_problem(id)
	if why != "":
		return why
	Game.credits[Game.REPUBLIC] -= int(UPGRADES[id].credits)
	Game.flags["brig_up"] = Game.flags.get("brig_up", []) + [id]
	Game._log("Brig: %s installed" % String(UPGRADES[id].name).to_lower())
	Game.queue_save()
	Game.changed.emit()
	return ""


## How many worlds a prisoner knows something about.
static func worlds(droid := false) -> int:
	return WORLDS + (1 if has("interview") and not droid else 0)


## He leaves with the Hutts.
static func ransomed(id: String) -> void:
	var on: Array = Game.flags.get("brig_tags", [])
	if not id in on:
		Game.flags["brig_tags"] = on + [id]


## Those of them who are still at large, once you have the tags: admiral id -> the
## world he leads the fleet over ("" = none just now).
static func tracked() -> Dictionary:
	var out := {}
	if has("tag"):
		for pid in Game.planets:
			Game.admiral_at(pid)      # (a fleet that has lost its admiral gets the next one: he may be it)
		for id in Game.flags.get("brig_tags", []):
			if not Game.admirals.has(id):
				out[id] = Game.post_of(id)
	return out


## And the other way round, for the map: planet id -> admiral.
static func tagged() -> Dictionary:
	var out := {}
	var on := tracked()
	for id in on:
		if on[id] != "":
			out[on[id]] = Admirals.by_id(id)
	return out


# ================================================================ what waits for it

## Somebody to be taken alive aboard this ship adrift?
static func catch_on(d: Dictionary) -> bool:
	return d.has("leader") and not d.get("leader_gone", false) and not bool(d.leader.get("droid", false)) \
		and (String(d.get("admiral", "")) != "" or d.has("story"))


## Something you could do now, if you had a brig for it.
static func wanted() -> bool:
	return not working() and (Cold.open() and Cold.step() == "" or Game.derelicts().any(catch_on))


## The way there, for the goal list: [{text, done, act}].
static func objectives() -> Array:
	if not wanted() or Game.phase != "campaign":
		return []
	var out := []
	if not built():
		out.append(Works.goal(DUTY))
	var all := police({"troopers": _ours()}).size()
	if not Handbooks.known("mp"):
		out.append({"text": "Military Police: your memories", "done": false, "act": ""})
	elif all < LEAST:
		out.append({"text": "Military Police: %d/%d trained" % [all, LEAST], "done": false, "act": "lockers"})
	elif _aboard() < LEAST:
		out.append({"text": "Military Police aboard Mixoo-1: %d/%d" % [_aboard(), LEAST], "done": false, "act": "teams"})
	elif built():
		out.append({"text": "Brig: put a detachment on guard, Military Police %d/%d" % [watch(), LEAST], "done": false, "act": "brig"})
	return out


## Police aboard the Mixoo-1, in whatever detachment.
static func _aboard() -> int:
	var n := 0
	for sq in Game.mixoo_ship().get("squads", []):
		n += police(sq).size()
	return n
