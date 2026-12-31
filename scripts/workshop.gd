extends RefCounted
## Pte Vale's research desk: Game.lab.
##
##  * Research: one project at a time from the tree in research.gd. It costs
##    credits and supplies and takes time (it carries on while you are away).
##    Research Stations on your worlds make it faster and open the level 2 and
##    level 3 projects.
##  * Plans: a finished project gives the plans for a better ship fitting, and
##    every ship can then buy it on her own screen (fittings.gd). Traders, dark
##    markets, pirates and wrecks give plans too, with no research.
##
## State is saved in Game.lab_state (a plain Dictionary):
##   done{project: true}  bought{project: how}  known{fitting id: true}
##   active{id, started, ends, credits, supplies}
##   fittings = true once the save is on the v0.64 rules (Fittings.migrate)
##   fighters = true once it is on the v0.101 rules (sync_fighters)

var g   # the Game autoload



func _init(game) -> void:
	g = game


static func fresh() -> Dictionary:
	return {"done": {}, "bought": {}, "known": {}, "active": {}, "fittings": true, "fighters": true}


func _s() -> Dictionary:
	var s: Dictionary = g.lab_state
	for k in ["done", "bought", "known", "active"]:
		if not s.has(k):
			s[k] = {}
	return s


# ================================================================ what you know

## Do you hold the plans for this fitting?
func knows(mid: String) -> bool:
	return Galaxy.MODULES.get(mid, {}).get("start", false) or _s().known.has(mid)


func is_done(node_id: String) -> bool:
	return _s().done.has(node_id)


func has_perk(perk: String) -> bool:
	var s := _s()
	for id in s.done:
		if Research.NODES.get(id, {}).get("perk", "") == perk:
			return true
	return false


## Can your carriers fly this kind of squadron yet? The hangars start empty:
## every type is a project of Pte Vale's.
func flies(kind: String) -> bool:
	return has_perk("fly_" + kind)


## A war from before the fighters had to be unlocked keeps the ones it had. One
## that is still in its opening starts with none, like a new one.
func sync_fighters() -> void:
	var s := _s()
	if s.get("fighters", false):
		return
	s.fighters = true
	if Prologue.active() or g.phase != "campaign":
		return
	for id in Research.NODES:
		if String(Research.NODES[id].get("perk", "")).begins_with("fly_"):
			s.done[id] = true
			for mid in Research.NODES[id].gives:
				s.known[mid] = true


## Working Research Stations on your worlds.
func stations() -> int:
	var n := 0
	for p in g.planets.values():
		if p.owner != g.REPUBLIC:
			continue
		for sl in p.get("slots", []):
			if sl.kind == "lab" and not sl.get("broken", false):
				n += 1
	return n


func speed() -> float:
	return 1.0 + Research.STATION_SPEED * mini(stations(), Research.STATION_MAX)


# ================================================================ research

func active() -> Dictionary:
	return _s().active


func research_seconds(node_id: String) -> float:
	return float(Research.NODES[node_id].hours) * 3600.0 / speed()


func research_left() -> float:
	var a := active()
	return maxf(0.0, float(a.get("ends", 0.0)) - g._now()) if not a.is_empty() else 0.0


func research_frac() -> float:
	var a := active()
	if a.is_empty():
		return 0.0
	var span: float = maxf(1.0, float(a.ends) - float(a.started))
	return clampf((g._now() - float(a.started)) / span, 0.0, 1.0)


## Time goes by that doesn't count (the opening).
func put_off(secs: float) -> void:
	var a := active()
	if not a.is_empty():
		a.started = float(a.started) + secs
		a.ends = float(a.ends) + secs


## Why this project can't be started right now ("" = it can).
func research_problem(node_id: String) -> String:
	var n: Dictionary = Research.NODES.get(node_id, {})
	if n.is_empty():
		return "Unknown project."
	if is_done(node_id):
		return "Already researched."
	if String(n.get("perk", "")).begins_with("team_") and g.json_led:
		return "Tracker campaign: %d already" % TeamSize.limit()
	var a := active()
	if not a.is_empty():
		return "Vale is busy: %s" % Research.NODES[a.id].name if a.id != node_id else "In progress."
	for need in n.needs:
		if not is_done(need):
			return "Needs %s first." % Research.NODES[need].name
	if String(n.get("perk", "")) == "brig_floor" and not Brig.built():
		return "Needs the brig first."
	var want: int = Research.STATIONS_FOR_TIER[int(n.tier)]
	if stations() < want:
		return "%s: needs %d Research Station%s (you have %d)" % [
			Research.tier_name(int(n.tier)), want, "" if want == 1 else "s", stations()]
	if g.credits[g.REPUBLIC] < int(n.credits):
		return "Needs %d credits." % int(n.credits)
	if g.econ.supplies() < int(n.supplies):
		return "Needs %d supplies." % int(n.supplies)
	return ""


func start_research(node_id: String) -> String:
	var why := research_problem(node_id)
	if why != "":
		return why
	var n: Dictionary = Research.NODES[node_id]
	g.econ.spend(int(n.credits), int(n.supplies))
	var now: float = g._now()
	_s().active = {"id": node_id, "started": now, "ends": now + research_seconds(node_id), "credits": int(n.credits), "supplies": int(n.supplies)}
	g.changed.emit()
	return "Research started: %s. Time: %s." % [n.name, g.turns_text(research_seconds(node_id))]


## Drop the current project: half of what it cost comes back.
func cancel_research() -> String:
	var a := active()
	if a.is_empty():
		return ""
	g.credits[g.REPUBLIC] += int(a.get("credits", 0)) / 2
	g.econ.add_supplies(int(a.get("supplies", 0)) / 2)
	var nm: String = Research.NODES[a.id].name
	_s().active = {}
	g.changed.emit()
	return "Research cancelled: %s. Refund: half." % nm


func _finish_research() -> void:
	var s := _s()
	var id: String = s.active.id
	var n: Dictionary = Research.NODES[id]
	s.active = {}
	s.done[id] = true
	for mid in n.gives:
		s.known[mid] = true
	var got := ""
	if not n.gives.is_empty() and not n.has("perk"):
		got = "Available for every ship."
	else:
		got = "%s." % Research.PERKS.get(n.get("perk", ""), n.about)
	Handbooks.project_done(id)
	g._report("Research complete: %s. %s" % [n.name, got], "research_done", {"project": n.name, "what": got})


## Get plans some other way (dark market, salvage). The project that would have
## given them counts as done, and so do the levels below.
func learn(mid: String, how := "bought") -> void:
	var fam := Fittings.family_of(mid)
	if fam == "":
		_learn_one(mid, how)
		return
	for id in Fittings.FAMILIES[fam].levels:
		if not knows(id):
			_learn_one(id, how)
		if id == mid:
			return


func _learn_one(mid: String, how: String) -> void:
	var s := _s()
	s.known[mid] = true
	var node := Research.node_for(mid)
	if node == "" or s.done.has(node):
		return
	s.done[node] = true
	s.bought[node] = how
	if s.active.get("id", "") == node:
		# Vale was working on exactly this: he gets his budget back.
		g.credits[g.REPUBLIC] += int(s.active.get("credits", 0))
		g.econ.add_supplies(int(s.active.get("supplies", 0)))
		s.active = {}


## Plans you could still pick up: the next level of each fitting.
## max_tier limits how advanced; dark gear only if dark is true.
func unknown_plans(max_tier := 3, dark := false) -> Array:
	var out := []
	for f in Fittings.FAMILIES:
		var d: Dictionary = Fittings.FAMILIES[f]
		if d.get("dark", false) != dark:
			continue
		for mid in d.levels:
			if not knows(mid):
				if int(Galaxy.MODULES[mid].tier) <= max_tier:
					out.append(mid)
				break
	return out


## Research finishing. True if anything did.
func tick(now: float) -> bool:
	var s := _s()
	if not s.active.is_empty() and now >= float(s.active.ends):
		_finish_research()
		return true
	return false


# ================================================================ traders, dark markets, pirates

## The plans a station has on its shelves today: [{plans: fitting id, price}].
## A trader has one set, the dark markets two and all the illegal gear. The
## stock changes once a day.
func station_stock(sid: String) -> Array:
	var day: int = int(floor(g._now() / 86400.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s|%d" % [sid, day])
	var out := []
	var dark: bool = sid in Galaxy.DARK_MARKETS
	if dark:
		for mid in unknown_plans(3, true):
			out.append({"plans": mid, "price": plans_price(mid)})
	var pool := unknown_plans(3 if dark else 2, false)
	pool.sort()
	for i in (2 if dark else 1):
		if pool.is_empty():
			break
		var mid: String = pool[rng.randi() % pool.size()]
		pool.erase(mid)
		out.append({"plans": mid, "price": plans_price(mid)})
	return out


## What plans cost: a mark-up on the project that would give them, and half a
## fitting's price for the gear nobody researches.
func plans_price(mid: String) -> int:
	var node := Research.node_for(mid)
	var base: float = float(Research.NODES[node].credits) * Research.PLANS_MARKUP if node != "" else float(Galaxy.MODULES[mid].cost) * 0.5
	return int(round(base / 10.0)) * 10


## Buy plans at a station. A ship of yours must be docked there. item = one
## entry of station_stock().
func buy_from_station(sid: String, item: Dictionary) -> String:
	if g.docked_ship(sid).is_empty():
		return "Dock a small ship first"
	var mid: String = item.plans
	if knows(mid):
		return "Plans already owned"
	if g.credits[g.REPUBLIC] < int(item.price):
		return "Not enough credits."
	g.credits[g.REPUBLIC] -= int(item.price)
	learn(mid, "dark market" if sid in Galaxy.DARK_MARKETS else "a trader")
	g.changed.emit()
	return "Plans bought: %s. Available for every ship." % Galaxy.module_name(mid)


## The plans a pirate crew has in the hold when you ask (kept on the
## encounter). "sold" = nothing (left) you'd want.
func pirate_offer(e: Dictionary) -> Dictionary:
	if e.has("offer") and (e.offer.get("sold", false) or not knows(String(e.offer.id))):
		return e.offer
	var pool := unknown_plans(3, true) + unknown_plans(2, false)
	if pool.is_empty():
		e.offer = {"id": "", "price": 0, "sold": true}
		return e.offer
	var mid: String = pool[randi() % pool.size()]
	e.offer = {"id": mid, "price": int(round(plans_price(mid) * 0.7 / 10.0)) * 10}
	return e.offer


func buy_from_pirates(e: Dictionary) -> String:
	var o := pirate_offer(e)
	if o.get("sold", false):
		return "\"That's all we had. Fly safe.\""
	if g.credits[g.REPUBLIC] < int(o.price):
		return "\"No credits, no cargo.\""
	g.credits[g.REPUBLIC] -= int(o.price)
	learn(String(o.id), "pirates")
	o.sold = true
	g.changed.emit()
	return "\"Pleasure doing business.\" Plans: %s. Available for every ship." % Galaxy.module_name(String(o.id))


## Salvage analysis (research): a wreck gives up plans you don't have.
func salvage_plans() -> String:
	var pool := unknown_plans(2, false)
	if pool.is_empty():
		pool = unknown_plans(3, false)
	if pool.is_empty():
		return ""
	var mid: String = pool[randi() % pool.size()]
	learn(mid, "salvage")
	return mid
