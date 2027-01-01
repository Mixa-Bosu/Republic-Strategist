class_name Works
extends RefCounted
## Rooms of the Mixoo-1 you have to put right first. A new campaign starts with
## the firing range, the brig and the memorial hall not there yet, and the mess
## hall is wrecked when the Bastion goes down (whole until then: Prologue).
##
## Each of them is a job: it costs credits and supplies, and turns with troopers
## at it. One man does one turn's worth in a turn, so more men are quicker. They
## work in the room itself (CrewWalk) and can't go on missions meanwhile.
##
## State in Game.flags.works (saved): {shut: [ids], wrecks: n, seen: "turn/place",
## job: {id, done: men x turns, since}, rooms: [ids the campaign has heard of]}. A
## campaign without it has every room. A trooper at work has `works`, the id of
## the job.

## `work`: men x turns. `wrecks`: ground missions won before it can start.
const JOBS := {
	"mess": {"name": "Mess hall", "do": "Repair", "icon": "mess", "credits": 60, "supplies": 20, "work": 4, "about": "Meals and card games with the crew"},
	"range": {"name": "Firing range", "do": "Build", "icon": "target", "credits": 200, "supplies": 30, "work": 8, "wrecks": 2, "about": "Target practice: 3 lanes, 20 droids a round"},
	"brig": {"name": "Brig", "do": "Build", "icon": "lock", "credits": 300, "supplies": 40, "work": 12, "about": "Prisoners taken alive. Needs 2 Military Police"},
	"memorial": {"name": "Memorial hall", "do": "Build", "icon": "memorial", "credits": 150, "supplies": 30, "work": 8, "about": "A place for every trooper you've lost"},
}
const MOST := 4                 # men at one job
## While the Mixoo-1 still stands in the Bastion's hangar nothing is broken.
const BEFORE := ["rescue", "setup", "sabotage"]
## Scenes set in the mess hall: nobody waits for a repair with them.
const AT_TABLE := ["veteran/ink2", "soi/home"]


static func state() -> Dictionary:
	return Game.flags.get("works", {})


## A new campaign: nothing is there yet.
static func setup() -> void:
	Game.flags.works = {"shut": JOBS.keys(), "wrecks": 0, "rooms": JOBS.keys()}


## A campaign from before one of the rooms was thought of: that one is still to be
## built, whatever else is there. (Not behind the story: FreeRoam has everything.)
static func sync() -> void:
	if Game.phase != "campaign" or Game.test_campaign():
		return
	if state().is_empty():
		Game.flags.works = {"shut": [], "wrecks": int(JOBS.range.wrecks), "rooms": ["mess", "range", "brig"]}
	var knows: Array = state().get("rooms", ["mess", "range", "brig"])
	for id in JOBS:
		if not id in knows:
			(state().shut as Array).append(id)
	state().rooms = JOBS.keys()


## Can this room be used?
static func open(id: String) -> bool:
	return not id in state().get("shut", []) or id == "mess" and Prologue.step() in BEFORE


static func closed(id: String) -> bool:
	return not open(id)


## The job that's on ({} = none).
static func job() -> Dictionary:
	return state().get("job", {})


static func on(id: String) -> bool:
	return String(job().get("id", "")) == id


# ================================================================ the men

## Is he at work on one of the rooms?
static func busy(t: Dictionary) -> bool:
	return t.has("works")


## On his feet, and nothing else to do.
static func fit(t: Dictionary) -> bool:
	return not t.get("wounded", false) and not busy(t)


## "At work: mess hall"
static func words(t: Dictionary) -> String:
	return "At work: %s" % String(JOBS[t.works].name).to_lower() if busy(t) else ""


## The first man of a detachment who is at it, for whatever the whole of it
## would have to do: "Bell: at work, mess hall" ("" = nobody).
static func holds(sq: Dictionary) -> String:
	for t in sq.get("troopers", []):
		if busy(t):
			return "%s: at work, %s" % [t.name, String(JOBS[t.works].name).to_lower()]
	return ""


## Everybody at work, whether he can lift a hand or not.
static func crew() -> Array:
	var out := []
	for a in Game.armies:
		if a.faction == Game.REPUBLIC:
			for sq in a.get("squads", []):
				out.append_array(sq.troopers.filter(busy))
	return out


## Those of them who get something done.
static func hands() -> int:
	return crew().filter(func(t): return not t.get("wounded", false)).size()


## Everybody on the ship who could be put on a job: [{t, sq, why}], `why` being
## what keeps him from it ("" = nothing).
static func men() -> Array:
	var out := []
	for a in Game.armies:
		if a.faction != Game.REPUBLIC or not Aboard.with_you(a):
			continue
		for sq in a.get("squads", []):
			for t in sq.troopers:
				if not (t.get("droid", false) or t.get("hero", false) or Cast.stays(t)):
					out.append({"t": t, "sq": sq, "why": _why_not(a, sq, t)})
	return out


static func _why_not(a: Dictionary, sq: Dictionary, t: Dictionary) -> String:
	if busy(t):
		return ""
	if t.get("wounded", false):
		return "Wounded"
	if Brig.guards(sq):
		return "On guard"
	if t.has("learn"):
		return "In training"
	if int(t.get("uid", 0)) in a.get("wing", {}).get("pilots", []):
		return "Squadron"
	return ""


# ================================================================ the job

## Can it be started at all? The mess from the first mission on, the others
## when that's over.
static func offered(id: String) -> bool:
	return closed(id) and Game.phase == "campaign" and (id == "mess" or not Prologue.active())


## Why it can't begin now ("" = it can).
static func problem(id: String) -> String:
	if open(id):
		return "Done"
	if on(id):
		return "In progress"
	if not offered(id):
		return "Locked: outpost not taken" if id == "mess" else "Locked: Anaxes not free"
	if not job().is_empty():
		return "Troopers busy: %s" % String(JOBS[job().id].name).to_lower()
	var j: Dictionary = JOBS[id]
	if wrecks(id) < int(j.get("wrecks", 0)):
		return "Droid wrecks: %d/%d" % [wrecks(id), j.wrecks]
	if int(Game.credits[Game.REPUBLIC]) < int(j.credits):
		return "Credits: %d/%d" % [Game.credits[Game.REPUBLIC], j.credits]
	if Game.econ.supplies() < int(j.supplies):
		return "Supplies: %d/%d" % [Game.econ.supplies(), j.supplies]
	return ""


## Droid wrecks brought home for it, no more than it takes.
static func wrecks(id: String) -> int:
	return mini(int(state().get("wrecks", 0)), int(JOBS[id].get("wrecks", 0)))


## "" = these men have begun.
static func start(id: String, who: Array) -> String:
	var why := problem(id)
	if why == "" and who.is_empty():
		why = "Troopers: none picked"
	if why != "":
		return why
	Game.econ.spend(int(JOBS[id].credits), int(JOBS[id].supplies))
	state().job = {"id": id, "done": 0.0, "since": Game._now()}
	for t in who.slice(0, MOST):
		_take(t, id)
	Game._log("%s: work started, %d %s" % [JOBS[id].name, hands(), "trooper" if hands() == 1 else "troopers"])
	Game.queue_save()
	Game.changed.emit()
	return ""


## Other men on the job that's on, as many as you like up to MOST (none = it waits).
static func assign(who: Array) -> void:
	_settle(Game._now())
	for t in crew():
		t.erase("works")
	for t in who.slice(0, MOST):
		_take(t, String(job().id))
	Game.queue_save()
	Game.changed.emit()


static func _take(t: Dictionary, id: String) -> void:
	t.works = id


## They put their tools down, all of them: they're needed elsewhere.
static func call_off() -> void:
	if not crew().is_empty():
		assign([])


## What they've done so far goes on the account.
static func _settle(now: float) -> void:
	var j := job()
	if j.is_empty():
		return
	j.done = float(j.done) + maxf(0.0, now - float(j.since)) / Game.TICK_SECONDS * hands()
	j.since = now


## Time goes by that doesn't count (the opening).
static func put_off(secs: float) -> void:
	if not job().is_empty():
		job().since = float(job().since) + secs


static func _left_over() -> float:
	var j := job()
	return float(JOBS[j.id].work) - float(j.done) - maxf(0.0, Game._now() - float(j.since)) / Game.TICK_SECONDS * hands()


## Turns it would take so many men from here on.
static func turns(id: String, n: int) -> int:
	var rest: float = _left_over() if on(id) else float(JOBS[id].work)
	return maxi(1, ceili(rest / n - 0.001)) if n > 0 else 0


## 0 to 1
static func frac() -> float:
	return 0.0 if job().is_empty() else clampf(1.0 - _left_over() / float(JOBS[job().id].work), 0.0, 1.0)


## "Turns left: 2", or that nobody's at it.
static func left_words() -> String:
	return "Turns left: %d" % turns(job().id, hands()) if hands() > 0 else "Troopers: none"


## How a closed room is called on the map and at its door.
static func sub(id: String) -> String:
	if on(id):
		return left_words()
	return "Wrecked" if id == "mess" else "Not built"


static func tick(now: float) -> bool:
	if state().is_empty():
		return false
	var did := false
	# (Whoever has left the ship isn't at it any more.)
	for a in Game.armies:
		if a.faction == Game.REPUBLIC and not Aboard.with_you(a):
			for sq in a.get("squads", []):
				for t in sq.troopers.filter(busy):
					_settle(now)
					t.erase("works")
					did = true
	if job().is_empty():
		return did
	_settle(now)
	if float(job().done) < float(JOBS[job().id].work) - 0.001:
		return did
	finish(job().id)
	return true


## Who tells you that it's done: one of those who built it, on his feet if there
## is one. (Cast's id for him, "" = nobody is at it.)
static func reporter() -> String:
	var all := crew().filter(func(t): return not Cast.gone(Aboard.id_of(t)))
	var up := all.filter(func(t): return not t.get("wounded", false))
	var from := up if not up.is_empty() else all
	return "" if from.is_empty() else Aboard.id_of(from.pick_random())


## The room is there.
static func finish(id: String, quiet := false) -> void:
	if state().is_empty() or not id in state().shut:
		return
	var names := crew().map(func(t): return String(t.name))
	var says := reporter()
	(state().shut as Array).erase(id)
	if on(id):
		state().erase("job")
		for t in crew():
			t.erase("works")
	if not quiet:
		Game._report("%s: %s" % [JOBS[id].name, "repaired" if id == "mess" else "built"], "room_ready",
			{"who": says, "room": String(JOBS[id].name).to_lower(), "men": " and ".join([", ".join(names.slice(0, -1)), names[-1]]) if names.size() > 1 else (names[0] if not names.is_empty() else "the crew")})
	Game.queue_save()
	Game.changed.emit()


## A story scene at the mess tables is next: the crew have seen to it by then.
static func before_scene(path: String) -> void:
	if closed("mess") and AT_TABLE.any(func(p): return p in path):
		finish("mess", true)
		Game._log("Mess hall: repaired by the crew")


## You've beaten droids on the ground there: what's left of them comes home.
## Once for each mission, however many fights it was made of.
static func salvage(place: String) -> void:
	var key := "%d/%s" % [Game.turn, place]
	if state().is_empty() or Prologue.active() or String(state().get("seen", "")) == key:
		return
	state().seen = key
	state().wrecks = int(state().get("wrecks", 0)) + 1
	var need := int(JOBS.range.wrecks)
	if closed("range") and not on("range") and int(state().wrecks) <= need:
		Game._log("Droid wrecks for the firing range: %d/%d" % [state().wrecks, need])


# ================================================================ the goal list

## The next room, or the one they're at: [{text, done, act, wait}]. The memorial
## hall comes first once you've lost somebody.
## (The brig is on the list already while somebody waits for a cell: Brig.)
static func objectives() -> Array:
	if Game.phase != "campaign" or state().is_empty():
		return []
	var next := String(job().get("id", ""))
	for id in (["memorial"] if not Game.fallen.is_empty() else []) + JOBS.keys():
		if next == "" and offered(id):
			next = id
	return [] if next == "" or next == "brig" and Brig.wanted() else [goal(next)]


static func goal(id: String) -> Dictionary:
	var j: Dictionary = JOBS[id]
	if on(id):
		var out := {"text": "%s, %s" % [j.name, left_words().to_lower()], "done": false, "act": id}
		if hands() > 0:
			var n := turns(id, hands())
			out.act = "next_turn" if Game.can_next_turn() else ""
			out.wait = "1 turn" if n == 1 else "%d turns" % n
		return out
	var why := problem(id)
	return {"text": "%s the %s (%s)" % [j.do, String(j.name).to_lower(), why if why != "" else "%d credits, %d supplies" % [j.credits, j.supplies]], "done": false, "act": id}
