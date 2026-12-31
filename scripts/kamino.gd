class_name Kamino
extends RefCounted
## Reinforcements from Kamino, ordered over the Mixoo-1's long-range array and
## picked up by a ship of yours. One man costs nearly as much as an infirmary:
## keeping him alive is always cheaper than the next one.
##
## 1. Once the war is on and you hold a second world (or 12 hours in), Chime
##    has scrounged enough salvage for the array: his "!" in the hub. Building
##    it costs ARRAY_CREDITS and ARRAY_SUPPLIES and takes ARRAY_HOURS.
## 2. Online: the Kamino page in his holonet office orders clones, credits and
##    supplies each, MAX_ORDER of them in ORDER_TURNS turns. They have their
##    numbers from that moment (an order's `nums`, then `due` while they wait),
##    and they're ready on Kamino READY_HOURS later.
## 3. Any ship of yours at Kamino takes aboard as many as she has room for.
##    Each has a CT number and nothing else: a private without a regiment, in
##    plain armour, until he has two battles behind him and you name him
##    (RankRules.unassigned, CloneNames). They're all infantry: the crew trains
##    them (Training).
## The array is part of the main story: Vale's duty roster asks for more men as
## soon as Anaxes is free, Chime builds it from what you can pay (salvage is the
## rest), and the first two men are free (Pods). 1. is for campaigns from before
## v0.164.
## Tracker campaigns don't use it: their clones are your real ones, through
## the docks. State lives in Game.kamino (saved).

const WORLD := "kamino"
const ARRAY_CREDITS := 150
const ARRAY_SUPPLIES := 30
const ARRAY_HOURS := 2.0
const CLONE_CREDITS := 120        # each fresh trooper ...
const CLONE_SUPPLIES := 30        # ... and supplies (see price)
const MAX_ORDER := 3              # this many clones ...
const ORDER_TURNS := 6            # ... in this many turns
const READY_HOURS := 1.0
const OFFER_WORLDS := 2           # the array is offered once you hold this many worlds...
const OFFER_TURNS := 72           # ...or after 12 hours of war (10-minute war steps)


static func state() -> Dictionary:
	if Game.kamino.is_empty():
		Game.kamino = {"array": "", "ready_at": 0.0, "orders": [], "waiting": 0, "drafts": 0}
	return Game.kamino


## Is this campaign one that orders from Kamino? (Not a tracker one.)
static func used() -> bool:
	return not Game.json_led


static func array() -> String:
	return String(state().array)


static func online() -> bool:
	return array() == "online"


## Chime's Kamino page shows once he's offered to build the array.
static func page_open() -> bool:
	return used() and array() != ""


static func waiting() -> int:
	return int(state().get("waiting", 0))


static func on_order() -> int:
	var n := 0
	for o in state().orders:
		n += int(o.n)
	return n


## Every second (Game._process, once the opening on Anaxes is over).
static func tick(now: float) -> void:
	if not used() or Game.phase != "campaign" or Game.game_over != "":
		return
	var s := state()
	match array():
		"" when not Pods.used():
			if _worlds_held() >= OFFER_WORLDS or Game.turn >= OFFER_TURNS:
				s.array = "offered"
				Game._report("Parts found: long-range array (Pte. Chime)", "kamino_offer", {})
				Game.changed.emit()
		"building":
			if now >= float(s.ready_at):
				s.array = "online"
				if Pods.kam() == "array":
					# (Chime calls you to the table himself: story/pods/kamino.txt)
					Game._log("Long-range array online. Kamino orders: Chime's holonet office.")
					Pods.array_up()
				else:
					Game._report("Long-range array online. Kamino orders: Chime's holonet office.", "kamino_online", {})
				Game.changed.emit()
		"online":
			if Pods.kam() == "array":      # (put up by the dev menu)
				Pods.array_up()
	var done := 0
	for o in s.orders.duplicate():
		if now >= float(o.ready_at):
			s.orders.erase(o)
			done += int(o.n)
			s.due = s.get("due", []) + o.get("nums", [])
	if done > 0:
		s.waiting = waiting() + done
		Game._report("Ready on Kamino: %d clones. Send any ship." % done, "kamino_ready", _words(done).merged({"planet": "Kamino"}))
		Game.changed.emit()
	if waiting() > 0:
		_pick_up()


static func _worlds_held() -> int:
	var n := 0
	for p in Game.planets.values():
		if p.owner == Game.REPUBLIC and p.get("kind", "") != "station":
			n += 1
	return n


## Any ship of yours sitting at Kamino takes aboard what she has room for.
static func _pick_up() -> void:
	var s := state()
	for a in Game.armies_at(WORLD, Game.REPUBLIC):
		if waiting() <= 0:
			return
		if String(a.get("ship", "")) == "" or Game.in_transit(a):
			continue
		var room: int = Game.ship_capacity(a) - Game.army_size(a)
		var n := mini(room, waiting())
		if n <= 0:
			continue
		var squad := {}
		var came := []
		for i in n:
			if squad.is_empty() or TeamSize.room(squad) <= 0:
				s.drafts = int(s.get("drafts", 0)) + 1
				squad = {"name": "Kamino Draft %d" % int(s.drafts), "troopers": []}
				a.squads.append(squad)   # (first, so no two of them get the same name)
			came.append(fresh_clone(String(s.due.pop_front()) if not s.get("due", []).is_empty() else ""))
			squad.troopers.append(came[-1])
			Game._tag(squad)
		Game._reserves_last(a)
		s.waiting = waiting() - n
		var news := "%s: picked up %d clone%s at Kamino.%s" % [a.name, n, "" if n == 1 else "s", " Training: from %s." % Ranks.info(Handbooks.FIRST_STRIPE).n if Training.any_open() else ""]
		if Pods.picked_up(came):
			Game._log(news)      # (the first of them walk down the ramp to you: story/pods/plain_white.txt)
		else:
			shuttle_in(a, came)
			Game._report(news, "kamino_aboard", _words(n).merged({"ship": a.name, "planet": "Kamino"}))
		Game.changed.emit()
	if waiting() > 0 and not Game.armies_at(WORLD, Game.REPUBLIC).filter(func(a): return a.get("ship", "") != "" and not Game.in_transit(a)).is_empty():
		pass   # (full ships: the rest wait for the next one)


## The men a ship has taken aboard and nobody has watched arrive yet, for the
## scene of their shuttle setting them down in her hangar (CineDeboard):
## [{"ship": her name, "men": [troopers], "of": this campaign's state}, ...].
## Not saved: after a load they are simply aboard.
static var _landed: Array = []
## That scene is on screen, from take_landed() until seen().
static var _showing := false


## A ship has new men aboard: their shuttle will be seen coming in.
static func shuttle_in(ship: Dictionary, men: Array) -> void:
	if not men.is_empty():
		_landed.append({"ship": String(ship.get("name", "")), "men": men.duplicate(), "of": state()})


## Is such a scene waiting? (One left over from another campaign is not.)
static func landed() -> bool:
	_landed = _landed.filter(func(e): return is_same(e.of, Game.kamino))
	return not _landed.is_empty()


## Is one waiting, or on screen now? Nobody tells you they are aboard before
## you have seen them come (the hub's comm waits for this).
static func landing() -> bool:
	return Game.phase == "campaign" and (landed() or _showing)


## The scenes that wait, handed over once to whoever shows them. He says
## seen() when it is over.
static func take_landed() -> Array:
	var out := _landed if landed() else []
	_landed = []
	_showing = not out.is_empty()
	return out


static func showing() -> bool:
	return _showing


static func seen() -> void:
	_showing = false


## For the crew's lines about them: one man or several.
static func _words(n: int) -> Dictionary:
	return {"n": n, "men": "%d new troopers" % n, "Men": "%d new troopers" % n, "are": "are", "them": "them"} if n != 1 \
		else {"n": n, "men": "one new trooper", "Men": "One new trooper", "are": "is", "them": "him"}


## The numbers of the men you've ordered and don't have aboard yet.
static func numbers() -> Array:
	var out: Array = state().get("due", []).duplicate()
	for o in state().orders:
		out.append_array(o.get("nums", []))
	return out


## A new trooper off the Kamino line. Infantry, until somebody trains him, and
## a number until he has earned a name. num: the one he was ordered under.
static func fresh_clone(num := "") -> Dictionary:
	if num == "":
		num = CloneNames.number()
	return {"name": num, "num": num, "rank": "private", "role": "", "cls": "infantry", "reg": "unassigned", "unassigned": true, "kamino": true}


# ================================================================ actions

## Why the array can't be built right now ("" = it can).
static func build_problem() -> String:
	if array() != "offered":
		return "Already built." if array() != "" else "Parts: not found yet"
	if Game.credits[Game.REPUBLIC] < ARRAY_CREDITS:
		return "Needs %d credits." % ARRAY_CREDITS
	if Game.econ.supplies() < ARRAY_SUPPLIES:
		return "Needs %d supplies." % ARRAY_SUPPLIES
	return ""


static func build_array() -> String:
	var why := build_problem()
	if why != "":
		return "We're short, sir. %s Ask me again when we have it." % why if array() == "offered" else why
	Game.credits[Game.REPUBLIC] -= ARRAY_CREDITS
	Game.econ.add_supplies(-ARRAY_SUPPLIES)
	var s := state()
	s.array = "building"
	s.ready_at = Game._now() + ARRAY_HOURS * 3600.0
	Game._log("Long-range array: construction started (%d credits, %d supplies)" % [ARRAY_CREDITS, ARRAY_SUPPLIES])
	Game.queue_save()
	Game.changed.emit()
	return "On it, sir! Give me %s and we can talk to Kamino. I'll put a Kamino page in my office." % Game.duration_text(ARRAY_HOURS * 3600.0)


## Chime starts on it right away, with whatever you can pay: the story waits
## for this one, so nobody can be too poor for it.
static func start_array() -> void:
	var s := state()
	if String(s.array) in ["building", "online"]:
		return
	var money := mini(ARRAY_CREDITS, maxi(0, int(Game.credits[Game.REPUBLIC])))
	var goods := mini(ARRAY_SUPPLIES, maxi(0, int(Game.econ.supplies())))
	Game.credits[Game.REPUBLIC] -= money
	Game.econ.add_supplies(-goods)
	s.array = "building"
	s.ready_at = Game._now() + ARRAY_HOURS * 3600.0
	Game._log("Long-range array: construction started (%d credits, %d supplies%s)" % [money, goods, ", the rest from salvage" if money < ARRAY_CREDITS or goods < ARRAY_SUPPLIES else ""])


## What went to Kamino in the last few turns, the oldest first: [turn, how many].
## (The first two men are free and nobody ordered them: they don't count.)
static func _lately() -> Array:
	return (state().get("sent", []) as Array).filter(func(o): return Game.turn - int(o[0]) < ORDER_TURNS)


## How many clones you can still order this turn.
static func orders_left() -> int:
	return maxi(0, MAX_ORDER - _lately().reduce(func(n, o): return n + int(o[1]), 0))


## In how many turns you can order more (0 = nothing to wait for).
static func orders_back_in() -> int:
	var out := _lately()
	return 0 if out.is_empty() else maxi(1, int(out[0][0]) + ORDER_TURNS - Game.turn)


static func order_problem(n: int) -> String:
	if not online():
		return "Needs the long-range array"
	if n < 1 or n > MAX_ORDER:
		return "1 to %d at a time." % MAX_ORDER
	if n > orders_left():
		return "Orders left: %d. More in: %s" % [orders_left(), "1 turn" if orders_back_in() == 1 else "%d turns" % orders_back_in()]
	if Game.credits[Game.REPUBLIC] < n * CLONE_CREDITS:
		return "Needs %d credits." % (n * CLONE_CREDITS)
	if Game.econ.supplies() < n * price():
		return "Needs %d supplies." % (n * price())
	return ""


## Supplies for one trooper, on top of CLONE_CREDITS. A thrifty officer gets them for less (Officers).
static func price() -> int:
	return maxi(1, CLONE_SUPPLIES - Officers.cheaper())


static func order(n: int) -> String:
	var why := order_problem(n)
	if why != "":
		return why
	Game.econ.spend(n * CLONE_CREDITS, n * price())
	var o := {"n": n, "nums": [], "ready_at": Game._now() + READY_HOURS * 3600.0}
	state().orders.append(o)
	for i in n:
		o.nums.append(CloneNames.number())
	state().sent = _lately() + [[Game.turn, n]]
	var wait := Game.turns_text(READY_HOURS * 3600.0)
	Game._log("Ordered from Kamino: %s (%d credits, %d supplies). Ready in %s." % [", ".join(o.nums), n * CLONE_CREDITS, n * price(), wait])
	Game.queue_save()
	Game.changed.emit()
	return "Sent, sir. %s. %s in %s, and then somebody has to go and fetch %s." % [
		o.nums[0] if n == 1 else ", ".join(o.nums.slice(0, -1)) + " and " + o.nums[-1], "He's ready" if n == 1 else "They're ready", wait, "him" if n == 1 else "them"]


# ================================================================ Chime's talk

static func urgent(id: String) -> bool:
	return id == Holonet.WHO and used() and array() == "offered" and not Prologue.active()


static func talk(_id: String) -> Dictionary:
	var n := {}
	n.start = {"say": ["Sir! Remember that long-range array I promised? I've scrounged enough salvage off the outpost and the wrecks.",
		"The rest is %d credits and %d supplies, and about %s of me up a ladder with a hydrospanner." % [ARRAY_CREDITS, ARRAY_SUPPLIES, Game.duration_text(ARRAY_HOURS * 3600.0)],
		"Then we can call Kamino. Fresh troopers for supplies, whenever we need them. We'd just have to send a ship to fetch them.",
		"vale|Any ship. He's checked. Twice."],
		"opts": [["\"Build it.\"", "!kam_build>result", 1], ["\"Not yet.\"", "", 0]]}
	return {"id": "chat", "title": "The long-range array", "nodes": n}


static func act(what: String) -> String:
	if what == "kam_build":
		return build_array()
	return ""
