extends RefCounted
## Pte Vale's research desk and workshop (Casper, part 3): Game.lab.
##
##  * Research: one project at a time from the tree in research.gd. It costs
##    credits and supplies and takes real time (it carries on while you are
##    away). Research Stations on your worlds make it faster and unlock the
##    Mk II and Mk III tiers.
##  * Schematics: a finished project gives the schematic for a module. The
##    dark markets sell schematics too, no questions and no research needed.
##  * Workshop: builds any module you hold the schematic for (credits,
##    supplies, sometimes a branded part, and time). One build line; a second
##    with research.
##  * Fleet stores: the modules you OWN but haven't fitted. Station traders,
##    dark markets and pirates sell finished modules straight into the stores.
##    Fitting takes a module out of the stores; stripping one puts it back.
##
## State is saved in Game.lab_state (a plain Dictionary):
##   done{project: true}  bought{project: true}  known{module: true}
##   active{id, started, ends, credits, supplies}
##   stores{module: count}  jobs[{id, start, ready_at}]  lines[free_at, ...]

var g   # the Game autoload

const DARK_STOCK := ["baffles", "ghost", "smuggler_hold", "slicer_suite", "overcharger", "ecm"]
const MAX_JOBS := 6


func _init(game) -> void:
	g = game


static func fresh() -> Dictionary:
	return {"done": {}, "bought": {}, "known": {}, "active": {}, "stores": {}, "jobs": [], "lines": [0.0]}


func _s() -> Dictionary:
	var s: Dictionary = g.lab_state
	for k in ["done", "bought", "known", "active", "stores"]:
		if not s.has(k):
			s[k] = {}
	if not s.has("jobs"):
		s.jobs = []
	if not s.has("lines"):
		s.lines = [0.0]
	return s


# ================================================================ what you know

## Is this module's schematic in your hands?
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


## Reactor power on one of your ships (research adds to every hull).
func reactor(a: Dictionary) -> int:
	var n: int = Galaxy.REACTOR.get(a.get("ship", ""), 0)
	if n > 0:
		n += (1 if has_perk("reactor_1") else 0) + (1 if has_perk("reactor_2") else 0)
	return n


func power_used(a: Dictionary) -> int:
	return Galaxy.power_used(a.get("modules", []))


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


## Why this project can't be started right now ("" = it can).
func research_problem(node_id: String) -> String:
	var n: Dictionary = Research.NODES.get(node_id, {})
	if n.is_empty():
		return "Unknown project."
	if is_done(node_id):
		return "Already researched."
	var a := active()
	if not a.is_empty():
		return "Pte Vale is busy with %s." % Research.NODES[a.id].name if a.id != node_id else "In progress."
	for need in n.needs:
		if not is_done(need):
			return "Needs %s first." % Research.NODES[need].name
	var want: int = Research.STATIONS_FOR_TIER[int(n.tier)]
	if stations() < want:
		return "%s projects need %d working Research Station%s (you have %d). Build one on a world you hold." % [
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
	return "Research started: %s. Ready in %s." % [n.name, g.duration_text(research_seconds(node_id))]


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
	return "%s shelved. Half the cost came back." % nm


func _finish_research() -> void:
	var s := _s()
	var id: String = s.active.id
	var n: Dictionary = Research.NODES[id]
	s.active = {}
	s.done[id] = true
	for mid in n.gives:
		s.known[mid] = true
	var got := ""
	if not n.gives.is_empty():
		got = "The workshop can now build the %s." % Galaxy.module_name(n.gives[0])
	else:
		got = "%s." % Research.PERKS.get(n.get("perk", ""), n.about)
	g._report("Research complete: %s. %s" % [n.name, got], "research_done", {"project": n.name, "what": got})


## Learn a schematic some other way (dark market, salvage). The project that
## would have given it counts as done.
func learn(mid: String, how := "bought") -> void:
	var s := _s()
	s.known[mid] = true
	var node := Research.node_for(mid)
	if node != "" and not s.done.has(node):
		var all := true
		for other in Research.NODES[node].gives:
			if not s.known.has(other):
				all = false
		if all:
			s.done[node] = true
			s.bought[node] = how
			if s.active.get("id", "") == node:
				# Vale was working on exactly this: he gets his budget back.
				g.credits[g.REPUBLIC] += int(s.active.get("credits", 0))
				g.econ.add_supplies(int(s.active.get("supplies", 0)))
				s.active = {}


## Schematics you could still pick up (not known, not starting gear).
## max_tier limits how advanced; dark gear only if dark is true.
func unknown_schematics(max_tier := 3, dark := false) -> Array:
	var out := []
	for mid in Galaxy.MODULES:
		var m: Dictionary = Galaxy.MODULES[mid]
		if knows(mid) or int(m.get("tier", 1)) > max_tier or m.get("dark", false) != dark:
			continue
		if not dark and Research.node_for(mid) == "":
			continue
		out.append(mid)
	return out


# ================================================================ fleet stores

func owned(mid: String) -> int:
	return int(_s().stores.get(mid, 0))


func add_to_stores(mid: String, n := 1) -> void:
	var s := _s()
	s.stores[mid] = owned(mid) + n
	if int(s.stores[mid]) <= 0:
		s.stores.erase(mid)


func take_from_stores(mid: String) -> bool:
	if owned(mid) <= 0:
		return false
	add_to_stores(mid, -1)
	return true


## Every module in the stores, as [{id, n}], offence first, then by name.
func stores_list(slot := "") -> Array:
	var out := []
	for mid in _s().stores:
		if Galaxy.MODULES.has(mid) and owned(mid) > 0 and (slot == "" or Galaxy.module_slot(mid) == slot):
			out.append({"id": mid, "n": owned(mid)})
	var order := {"off": 0, "def": 1, "util": 2}
	out.sort_custom(func(x, y):
		var sx: int = order[Galaxy.module_slot(x.id)]
		var sy: int = order[Galaxy.module_slot(y.id)]
		if sx != sy:
			return sx < sy
		return String(Galaxy.MODULES[x.id].name) < String(Galaxy.MODULES[y.id].name))
	return out


## Supplies you get back for breaking a module down.
func scrap_value(mid: String) -> int:
	return maxi(3, int(g.module_needs(mid).supplies))


## Break one module from the stores down for supplies.
func scrap(mid: String) -> String:
	if not take_from_stores(mid):
		return "None of those in the stores, sir."
	var back := scrap_value(mid)
	g.econ.add_supplies(back)
	g.changed.emit()
	return "%s broken down, sir. %d supplies recovered." % [Galaxy.module_name(mid), back]


## How many of a module are fitted across the fleet (for the workshop).
func fitted(mid: String) -> int:
	var n := 0
	for a in g.armies:
		if a.faction == g.REPUBLIC and mid in a.get("modules", []):
			n += 1
	return n


# ================================================================ the workshop

func lines() -> int:
	return 2 if has_perk("fab_2") else 1


func build_seconds(mid: String) -> float:
	var m: Dictionary = Galaxy.MODULES[mid]
	var t: float = Research.BUILD_SECONDS[0] if m.slot == "util" else Research.BUILD_SECONDS[clampi(int(m.get("tier", 1)), 1, 3)]
	return t * (0.7 if has_perk("fab_1") else 1.0)


## What building one costs: {credits, supplies, part}.
func build_cost(mid: String) -> Dictionary:
	var need: Dictionary = g.module_needs(mid)
	return {"credits": int(Galaxy.MODULES[mid].cost), "supplies": int(need.supplies), "part": String(need.part)}


func build_problem(mid: String) -> String:
	var m: Dictionary = Galaxy.MODULES.get(mid, {})
	if m.is_empty():
		return "Unknown module."
	if not knows(mid):
		if m.get("dark", false):
			return "No schematic. The dark markets sell these finished, and sometimes the schematic."
		return "No schematic yet: research it with Pte Vale, or buy it on the dark market."
	if _s().jobs.size() >= MAX_JOBS:
		return "The workshop's order book is full."
	var c := build_cost(mid)
	if g.credits[g.REPUBLIC] < c.credits:
		return "Needs %d credits." % c.credits
	if g.econ.supplies() < c.supplies:
		return "Needs %d supplies." % c.supplies
	if c.part != "" and g.econ.parts_of(c.part) <= 0:
		return "Needs a %s from %s. Buy one in Logistics." % [g.econ.PARTS[c.part].name, g.econ.PARTS[c.part].brand]
	return ""


func build(mid: String) -> String:
	var why := build_problem(mid)
	if why != "":
		return why
	var c := build_cost(mid)
	g.econ.spend(c.credits, c.supplies)
	if c.part != "":
		g.econ.use_part(c.part)
	var s := _s()
	var now: float = g._now()
	while s.lines.size() < lines():
		s.lines.append(0.0)
	# The build line that frees up first takes the job.
	var li := 0
	for i in lines():
		if float(s.lines[i]) < float(s.lines[li]):
			li = i
	var start: float = maxf(now, float(s.lines[li]))
	var ready: float = start + build_seconds(mid)
	s.lines[li] = ready
	s.jobs.append({"id": mid, "start": start, "ready_at": ready, "credits": c.credits, "supplies": c.supplies, "part": c.part})
	g.changed.emit()
	return "%s on the bench. Ready in %s." % [Galaxy.module_name(mid), g.duration_text(ready - now)]


## Take a job off the bench: everything it cost comes back.
func cancel_build(i: int) -> String:
	var s := _s()
	if i < 0 or i >= s.jobs.size():
		return ""
	var j: Dictionary = s.jobs[i]
	s.jobs.remove_at(i)
	g.credits[g.REPUBLIC] += int(j.get("credits", 0))
	g.econ.add_supplies(int(j.get("supplies", 0)))
	if String(j.get("part", "")) != "":
		g.eco.parts[j.part] = g.econ.parts_of(j.part) + 1
	_replan()
	g.changed.emit()
	return "%s taken off the bench. Costs refunded." % Galaxy.module_name(j.id)


## After a cancel: the jobs still waiting move up.
func _replan() -> void:
	var s := _s()
	var now: float = g._now()
	s.lines = []
	for i in lines():
		s.lines.append(0.0)
	for j in s.jobs:
		var li := 0
		for i in lines():
			if float(s.lines[i]) < float(s.lines[li]):
				li = i
		if float(j.start) <= now:
			s.lines[li] = float(j.ready_at)   # already being built: leave it
			continue
		var span: float = float(j.ready_at) - float(j.start)
		j.start = maxf(now, float(s.lines[li]))
		j.ready_at = float(j.start) + span
		s.lines[li] = j.ready_at


func jobs() -> Array:
	return _s().jobs


## Research finishing and modules coming off the bench. True if anything did.
func tick(now: float) -> bool:
	var s := _s()
	var did := false
	if not s.active.is_empty() and now >= float(s.active.ends):
		_finish_research()
		did = true
	for j in s.jobs.duplicate():
		if now >= float(j.ready_at):
			s.jobs.erase(j)
			add_to_stores(j.id)
			g._log("The workshop finished a %s. It's in fleet stores." % Galaxy.module_name(j.id), "module_built", {"module": Galaxy.module_name(j.id)})
			did = true
	return did


# ================================================================ traders, dark markets, pirates

## What a station has on its shelves today: [{id, price}] finished modules
## and, at the dark markets, [{schematic: module id, price}] too. The stock
## changes once a day.
func station_stock(sid: String) -> Array:
	var day: int = int(floor(g._now() / 86400.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s|%d" % [sid, day])
	var out := []
	if sid in Galaxy.DARK_MARKETS:
		for mid in DARK_STOCK:
			out.append({"id": mid, "price": int(Galaxy.MODULES[mid].cost)})
		var pool := unknown_schematics(3, false)
		pool.sort()
		for i in 2:
			if pool.is_empty():
				break
			var mid: String = pool[rng.randi() % pool.size()]
			pool.erase(mid)
			out.append({"schematic": mid, "price": schematic_price(mid)})
		return out
	var goods := []
	for mid in Galaxy.MODULES:
		var m: Dictionary = Galaxy.MODULES[mid]
		if not m.get("dark", false) and int(m.get("tier", 1)) <= 2:
			goods.append(mid)
	goods.sort()
	for i in 3:
		var mid: String = goods[rng.randi() % goods.size()]
		goods.erase(mid)
		out.append({"id": mid, "price": trader_price(mid)})
	return out


func trader_price(mid: String) -> int:
	return int(round(float(Galaxy.MODULES[mid].cost) * Research.TRADER_MARKUP / 10.0)) * 10


func schematic_price(mid: String) -> int:
	var node := Research.node_for(mid)
	var base: float = float(Research.NODES[node].credits) if node != "" else float(Galaxy.MODULES[mid].cost)
	return int(round(base * Research.SCHEMATIC_MARKUP / 10.0)) * 10


## Buy a finished module (or a schematic) at a station. A ship of yours must
## be docked there. item = one entry of station_stock().
func buy_from_station(sid: String, item: Dictionary) -> String:
	if g.docked_ship(sid).is_empty():
		return "Dock a small ship here first."
	var price: int = int(item.price)
	if g.credits[g.REPUBLIC] < price:
		return "Not enough credits."
	if item.has("schematic"):
		var mid: String = item.schematic
		if knows(mid):
			return "You already have that schematic."
		g.credits[g.REPUBLIC] -= price
		learn(mid, "dark market")
		g.changed.emit()
		return "Schematic bought: the workshop can now build the %s." % Galaxy.module_name(mid)
	g.credits[g.REPUBLIC] -= price
	add_to_stores(String(item.id))
	g.changed.emit()
	return "%s bought. It's in fleet stores." % Galaxy.module_name(String(item.id))


## What a pirate crew has in the hold when you ask (kept on the encounter).
func pirate_offer(e: Dictionary) -> Dictionary:
	if e.has("offer"):
		return e.offer
	var pool := []
	for mid in Galaxy.MODULES:
		var m: Dictionary = Galaxy.MODULES[mid]
		if m.get("dark", false) or (m.slot != "util" and int(m.get("tier", 1)) <= 2):
			pool.append(mid)
	var mid: String = pool[randi() % pool.size()]
	e.offer = {"id": mid, "price": int(round(float(Galaxy.MODULES[mid].cost) * 0.8 / 10.0)) * 10}
	return e.offer


func buy_from_pirates(e: Dictionary) -> String:
	var o := pirate_offer(e)
	if o.get("sold", false):
		return "\"That's all we had. Fly safe.\""
	if g.credits[g.REPUBLIC] < int(o.price):
		return "\"No credits, no cargo.\""
	g.credits[g.REPUBLIC] -= int(o.price)
	add_to_stores(String(o.id))
	o.sold = true
	g.changed.emit()
	return "\"Pleasure doing business.\" The %s is in fleet stores." % Galaxy.module_name(String(o.id))


## Salvage analysis (research): a wreck gives up a schematic you don't have.
func salvage_schematic() -> String:
	var pool := unknown_schematics(2, false)
	if pool.is_empty():
		pool = unknown_schematics(3, false)
	if pool.is_empty():
		return ""
	var mid: String = pool[randi() % pool.size()]
	learn(mid, "salvage")
	return mid
