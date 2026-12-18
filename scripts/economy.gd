extends RefCounted
## Supplies, upkeep, branded parts, loans and world reputation (Casper, Dec 17).
##
##  * Supplies: a second currency next to credits. Your worlds send some every
##    30 minutes. Buildings, ship modules and repairs need them, and every
##    building eats a little each day (upkeep).
##  * Branded parts: bought with credits from made-up suppliers. Some buildings
##    and modules need one (a Ship Factory needs a reactor core, a hyperdrive
##    upgrade needs a hyperdrive module MK1, ...).
##  * Unpaid upkeep: buildings wear down (condition) and finally break, which
##    costs a rebuild, and the world's people like you less.
##  * Loans from the Hutt Cartels: quick supplies and credits, paid back with
##    interest. Miss the deadline and their collectors come for you.
##  * World reputation (-100..100) on each world you hold: talk to the people
##    with Commander Minks. High = cheaper and sometimes bonus income; low =
##    higher prices, random trouble and, at worst, rebels hiring droids.
##
## State is saved in Game.eco (a plain Dictionary). Planets carry `rep`,
## `talk_cd`; building slots carry `cond` (0..100) and `broken`.

var g   # the Game autoload

const START_SUPPLIES := 120
const UPKEEP := {"dock": 4, "infirmary": 3, "factory": 6, "lab": 5, "ioncannon": 6}    # supplies per day
const WORLD_UPKEEP := 1                                         # per world with buildings
const BUILD_SUPPLIES := {"dock": 20, "infirmary": 15, "factory": 35, "lab": 30, "ioncannon": 60}
const WEAR_PER_DAY := 34.0          # condition lost on a day the upkeep isn't paid
const REPAIR_SHARE := 0.6           # rebuilding a broken building: 60% of its price
const REQUISITION := [25, 90]       # 25 supplies for 90 credits

## Made-up suppliers (no real or canon brands).
const PARTS := {
	"hyperdrive_mk1": {"name": "Hyperdrive module MK1", "brand": "Kessar Drive Yards", "cost": 180,
		"about": "Class-1 hyperdrive core. Needed for the Hyperdrive upgrade."},
	"reactor_core": {"name": "Novaline reactor core", "brand": "Tessaro Dynamics", "cost": 220,
		"about": "Power plant for a Ship Factory."},
	"turbolaser_coils": {"name": "Turbolaser coil set MK1", "brand": "Orrin-Vey Armaments", "cost": 140,
		"about": "Needed to build a Turbolaser battery (any mark)."},
	"durasteel_plates": {"name": "Durasteel plate bundle", "brand": "Hallik Foundries", "cost": 120,
		"about": "Needed to build Hull plating (any mark)."},
	"sensor_array": {"name": "LR-7 sensor array", "brand": "Sienar-Pell Optics", "cost": 110,
		"about": "Needed for Long-range sensors."},
	"medical_suite": {"name": "Celdra bacta suite", "brand": "Celdra Medical", "cost": 160,
		"about": "Needed to build a Med bay or upgrade an Infirmary."},
}
## What needs which part.
const BUILDING_PARTS := {"factory": "reactor_core"}
## (The workshop needs these to build the module; every mark of a family
## needs the same part.)
const MODULE_PARTS := {"turbolaser": "turbolaser_coils", "plating": "durasteel_plates", "sensors": "sensor_array",
	"medbay": "medical_suite", "hyperdrive": "hyperdrive_mk1"}

const LOAN := {"supplies": 80, "credits": 300, "interest": 0.25, "days": 3.0}
const LENDER := "the Hutt Cartels"

const REP_NAMES := [[-100, "Rebellious"], [-50, "Hostile"], [-20, "Uneasy"], [10, "Calm"], [40, "Friendly"], [70, "Loyal"]]

## Things to do with Commander Minks to win a world over.
const TALKS := {
	"propaganda": {"name": "Run a propaganda campaign", "credits": 60, "supplies": 0, "rep": 8, "cd": 12.0,
		"minks": "Holo-posters and a broadcast on every channel. Costs a bit, but it reaches everyone. We tell them what the lads are doing for them.",
		"you": "Do it. Keep it honest, though: what we've done, not what we promise.",
		"done": "Posters go up across %s. People stop to read them."},
	"citizens": {"name": "Talk to the citizens yourself", "credits": 0, "supplies": 0, "rep": 5, "cd": 6.0, "risky": true,
		"minks": "Go down and walk the markets, sir. People like seeing who's in charge. Might get heckled, mind. I'll send Tessek along.",
		"you": "Get me a shuttle. I'll hear them out.",
		"done": "You spend the afternoon in the markets of %s, listening."},
	"officials": {"name": "Meet the local officials", "credits": 0, "supplies": 15, "rep": 12, "cd": 24.0,
		"minks": "The governor's office wants a meeting. Bring a crate of supplies for their hospitals and they'll remember it.",
		"you": "Set it up. Bring a crate of supplies as a goodwill gift.",
		"done": "The governor of %s shakes your hand for the holonews."},
}


func _init(game) -> void:
	g = game


static func fresh() -> Dictionary:
	return {"supplies": START_SUPPLIES, "parts": {}, "loans": [], "next_upkeep_at": 0.0, "arrears": 0,
		"last_upkeep": 0, "collectors": 0}


# ================================================================ supplies

func supplies() -> int:
	return int(g.eco.get("supplies", 0))


func add_supplies(n: int) -> void:
	g.eco.supplies = supplies() + n


func spend(credits: int, sup: int) -> bool:
	if g.credits[g.REPUBLIC] < credits or supplies() < sup:
		return false
	g.credits[g.REPUBLIC] -= credits
	add_supplies(-sup)
	return true


## Supplies a world sends every 30 minutes.
func supply_of(p: Dictionary) -> int:
	if p.owner != g.REPUBLIC or p.get("kind", "") == "station":
		return 0
	var n := 1 + (1 if int(p.get("income", 0)) >= 40 else 0)
	var r := rep(p)
	if r >= 40:
		n += 1
	if r <= -20:
		n = maxi(0, n - 1)
	return n


func supply_income() -> int:
	var n := 0
	for p in g.planets.values():
		n += supply_of(p)
	return n


func upkeep_of(p: Dictionary) -> int:
	if p.owner != g.REPUBLIC:
		return 0
	var n := 0
	for s in p.get("slots", []):
		if UPKEEP.has(s.kind) and not s.get("broken", false):
			n += UPKEEP[s.kind]
	if n > 0:
		n += WORLD_UPKEEP
	return n + g.orbital_upkeep(p)   # platforms in orbit (part 4)


func daily_upkeep() -> int:
	var n := 0
	for p in g.planets.values():
		n += upkeep_of(p)
	return n


## Called with every income step (every 30 min, also while offline).
func income_step(offline: bool) -> void:
	var now: float = g._now()
	add_supplies(supply_income())
	if float(g.eco.get("next_upkeep_at", 0.0)) <= 0.0:
		g.eco.next_upkeep_at = now + 86400.0
	if now >= float(g.eco.next_upkeep_at):
		g.eco.next_upkeep_at = float(g.eco.next_upkeep_at) + 86400.0
		_pay_upkeep(offline)
	_rep_drift()
	_bonus_income(offline)
	_check_loans(now, offline)
	_rebels(offline)


func _pay_upkeep(offline: bool) -> void:
	var due := daily_upkeep()
	g.eco.last_upkeep = due
	if due <= supplies():
		add_supplies(-due)
		g.eco.arrears = 0
		return
	# Not enough: pay what we can, the rest of the buildings wear down.
	var short := due - supplies()
	g.eco.supplies = 0
	g.eco.arrears = int(g.eco.get("arrears", 0)) + short
	var share := float(short) / maxf(1.0, float(due))
	for pid in g.planets:
		var p: Dictionary = g.planets[pid]
		if upkeep_of(p) == 0:
			continue
		add_rep(p, -4)
		for s in p.get("slots", []):
			if not UPKEEP.has(s.kind) or s.get("broken", false):
				continue
			s.cond = maxf(0.0, float(s.get("cond", 100.0)) - WEAR_PER_DAY * clampf(share * 1.5, 0.35, 1.0))
			if s.cond <= 0.0:
				s.broken = true
				g._report("⚠ The %s on %s broke down: no supplies for its upkeep." % [g.BUILDINGS[s.kind].name, p.name], "broke", {"building": g.BUILDINGS[s.kind].name, "planet": p.name})
		# Platforms in orbit go unserviced too (never below a fifth).
		if g.orbital_upkeep(p) > 0:
			for o in p.get("orbitals", []):
				if o.get("kind", "") != "":
					var h := float(o.get("hull", 1.0))
					o.hull = minf(h, maxf(0.2, h - 0.2 * clampf(share * 1.5, 0.35, 1.0)))
	g._report("⚠ Short %d supplies for upkeep. Buildings are wearing down." % short)


## A well-liked world sometimes chips in extra credits.
func _bonus_income(offline: bool) -> void:
	for p in g.planets.values():
		if p.owner == g.REPUBLIC and rep(p) >= 60 and randf() < 0.08:
			var gift := 20 + randi() % 40
			g.credits[g.REPUBLIC] += gift
			if not offline:
				g.message.emit("%s's merchants send a gift: +%d credits." % [p.name, gift])


# ================================================================ parts

func parts_of(id: String) -> int:
	return int(g.eco.parts.get(id, 0))


func buy_part(id: String) -> String:
	var pt: Dictionary = PARTS.get(id, {})
	if pt.is_empty():
		return ""
	var cost := price(pt.cost)
	if g.credits[g.REPUBLIC] < cost:
		return "Not enough credits (%d)." % cost
	g.credits[g.REPUBLIC] -= cost
	g.eco.parts[id] = parts_of(id) + 1
	g.changed.emit()
	return "Bought a %s from %s." % [pt.name, pt.brand]


## The branded part the workshop needs to build a module ("" if none).
func module_part(id: String) -> String:
	if MODULE_PARTS.has(id):
		return MODULE_PARTS[id]
	return MODULE_PARTS.get(id.rsplit("_", true, 1)[0], "")


func use_part(id: String) -> bool:
	if id == "":
		return true
	if parts_of(id) <= 0:
		return false
	g.eco.parts[id] = parts_of(id) - 1
	return true


func requisition() -> String:
	if g.credits[g.REPUBLIC] < REQUISITION[1]:
		return "Not enough credits."
	g.credits[g.REPUBLIC] -= REQUISITION[1]
	add_supplies(REQUISITION[0])
	g.changed.emit()
	return "Requisitioned %d supplies for %d credits." % REQUISITION


## Prices you pay across the war (worst-liked world sets the market mood).
func price(base: int, p: Dictionary = {}) -> int:
	if p.is_empty():
		return base
	return int(round(base * cost_mult(p)))


# ================================================================ repairs

func repair_cost(kind: String, p: Dictionary) -> Array:
	return [price(int(g.BUILDINGS[kind].cost * REPAIR_SHARE), p), int(BUILD_SUPPLIES.get(kind, 10) * REPAIR_SHARE)]


func repair(pid: String, slot: int) -> String:
	var p: Dictionary = g.planets[pid]
	var s: Dictionary = p.slots[slot]
	if not s.get("broken", false) and float(s.get("cond", 100.0)) >= 100.0:
		return "Nothing to fix."
	var c := repair_cost(s.kind, p) if s.get("broken", false) else [0, int(ceil((100.0 - float(s.get("cond", 100.0))) / 10.0))]
	if not spend(c[0], c[1]):
		return "Needs %d credits and %d supplies." % c
	s.cond = 100.0
	s.erase("broken")
	g.changed.emit()
	return "%s on %s back in working order." % [g.BUILDINGS[s.kind].name, p.name]


# ================================================================ loans

func debt() -> int:
	var n := 0
	for l in g.eco.loans:
		n += int(l.owed)
	return n


func take_loan() -> String:
	if g.eco.loans.size() >= 2:
		return "%s won't lend more until you pay up." % LENDER.capitalize()
	var owed := int((LOAN.credits + LOAN.supplies * 4) * (1.0 + LOAN.interest))
	g.eco.loans.append({"owed": owed, "due": g._now() + LOAN.days * 86400.0, "late": 0})
	g.credits[g.REPUBLIC] += LOAN.credits
	add_supplies(LOAN.supplies)
	g.changed.emit()
	return "%s lend you %d credits and %d supplies. You owe %d credits in %d days." % [LENDER.capitalize(), LOAN.credits, LOAN.supplies, owed, int(LOAN.days)]


func repay() -> String:
	if g.eco.loans.is_empty():
		return "You don't owe anyone."
	var l: Dictionary = g.eco.loans[0]
	var pay := mini(int(l.owed), g.credits[g.REPUBLIC])
	if pay <= 0:
		return "No credits to pay with."
	g.credits[g.REPUBLIC] -= pay
	l.owed = int(l.owed) - pay
	if l.owed <= 0:
		g.eco.loans.remove_at(0)
		g.changed.emit()
		return "Debt paid off. %s nod and go back to their business." % LENDER.capitalize()
	g.changed.emit()
	return "Paid %d credits. Still owing %d." % [pay, l.owed]


## Late loans: interest grows and the Hutts send collectors (pirates who hail
## one of your ships, or thugs who steal from a world).
func _check_loans(now: float, offline: bool) -> void:
	for l in g.eco.loans:
		if now < float(l.due):
			continue
		l.late = int(l.get("late", 0)) + 1
		if int(l.late) % 12 == 1:          # every 6 hours late
			l.owed = int(int(l.owed) * 1.05)
			_collectors(offline)


func _collectors(offline: bool) -> void:
	g.eco.collectors = int(g.eco.get("collectors", 0)) + 1
	var ships: Array = g.armies.filter(func(a): return a.faction == g.REPUBLIC and a.has("ship") and not g.in_transit(a))
	if not ships.is_empty() and randf() < 0.6:
		var a: Dictionary = ships[randi() % ships.size()]
		g._new_encounter(a, "collect")
		g._report("Hutt debt collectors found %s. Mercenaries are hailing." % a.name)
		return
	# Or thieves hit one of your worlds.
	var worlds: Array = g.planets.values().filter(func(p): return p.owner == g.REPUBLIC and p.get("kind", "") != "station")
	if worlds.is_empty():
		return
	var p: Dictionary = worlds[randi() % worlds.size()]
	var took_c := mini(g.credits[g.REPUBLIC], 80 + randi() % 120)
	var took_s := mini(supplies(), 10 + randi() % 20)
	g.credits[g.REPUBLIC] -= took_c
	add_supplies(-took_s)
	g._report("Hutt thugs raided the depots on %s: -%d credits, -%d supplies. Pay your debts!" % [p.name, took_c, took_s])


# ================================================================ world reputation

func rep(p: Dictionary) -> int:
	if not p.has("rep"):
		return 30 if p.get("id", "") == g.HOME else 0
	return int(p.rep)


func add_rep(p: Dictionary, n: int) -> void:
	p.rep = clampi(rep(p) + n, -100, 100)


func rep_name(p: Dictionary) -> String:
	var r := rep(p)
	var out: String = REP_NAMES[0][1]
	for e in REP_NAMES:
		if r >= int(e[0]):
			out = e[1]
	return out


## Prices on a world: liked = cheaper, hated = dearer.
func cost_mult(p: Dictionary) -> float:
	var r := rep(p)
	if r >= 70:
		return 0.8
	if r >= 40:
		return 0.9
	if r <= -50:
		return 1.35
	if r <= -20:
		return 1.15
	return 1.0


## Income from a world with its reputation applied.
func income_mult(p: Dictionary) -> float:
	var r := rep(p)
	if r >= 70:
		return 1.25
	if r >= 40:
		return 1.1
	if r <= -50:
		return 0.6
	if r <= -20:
		return 0.85
	return 1.0


## Slowly back toward calm (twice a day's worth per 48 steps).
func _rep_drift() -> void:
	for p in g.planets.values():
		if p.owner != g.REPUBLIC or not p.has("rep") or randf() > 0.08:
			continue
		var r := int(p.rep)
		if r > 10:
			p.rep = r - 1
		elif r < 0:
			p.rep = r + 1


## Hated worlds: random trouble, and rebels who secretly hire droids.
func _rebels(offline: bool) -> void:
	for pid in g.planets:
		var p: Dictionary = g.planets[pid]
		if p.owner != g.REPUBLIC or p.get("kind", "") == "station":
			continue
		var r := rep(p)
		if r > -20:
			continue
		if randf() < 0.05:
			_trouble(p)
		if r <= -50 and randf() < 0.04 and g.enemies_at(pid).is_empty() and pid != g.HOME:
			var droids: Dictionary = g.add_army(g.make_droid_army(2 + randi() % 2), g.CIS, pid)
			droids.name = "Rebel-hired droids"
			g._report("⚠ Rebels on %s hired droid mercenaries! They're attacking your garrison." % p.name)


func _trouble(p: Dictionary) -> void:
	match randi() % 3:
		0:
			var s := _random_building(p)
			if not s.is_empty():
				s.cond = maxf(0.0, float(s.get("cond", 100.0)) - 30.0)
				g._report("Sabotage on %s: the %s was damaged." % [p.name, g.BUILDINGS[s.kind].name])
		1:
			var took := mini(supplies(), 5 + randi() % 10)
			add_supplies(-took)
			g._report("A supply convoy on %s went missing: -%d supplies." % [p.name, took])
		2:
			g._report("Protesters block the spaceport on %s. Prices there are going up." % p.name)
			add_rep(p, -2)


func _random_building(p: Dictionary) -> Dictionary:
	var list: Array = p.get("slots", []).filter(func(s): return UPKEEP.has(s.kind) and not s.get("broken", false))
	return list[randi() % list.size()] if not list.is_empty() else {}


func talk_wait(p: Dictionary, id: String) -> float:
	return maxf(0.0, float(p.get("talk_cd", {}).get(id, 0.0)) - g._now())


## One of Commander Minks's options. Returns the result line.
func talk(pid: String, id: String) -> String:
	var p: Dictionary = g.planets[pid]
	var t: Dictionary = TALKS[id]
	if p.owner != g.REPUBLIC:
		return "Only worlds under your command."
	if talk_wait(p, id) > 0.0:
		return "Too soon. Try again in %s." % g.duration_text(talk_wait(p, id))
	if id == "citizens" and g.republic_ships_at(pid).is_empty():
		return "You need a ship in orbit to go down there."
	if not spend(price(int(t.credits), p), int(t.supplies)):
		return "Not enough credits or supplies."
	if not p.has("talk_cd"):
		p.talk_cd = {}
	p.talk_cd[id] = g._now() + float(t.cd) * 3600.0
	var gain := int(t.rep)
	var line: String = t.done % p.name
	if t.get("risky", false):
		var roll := randf()
		if roll < 0.2:
			gain = -2
			line += " Someone throws a ration bar at you. Not everyone's convinced."
		elif roll > 0.8:
			gain = 12
			line += " A crowd gathers and cheers. Word spreads fast."
	add_rep(p, gain)
	g.changed.emit()
	return "%s Reputation %s%d (%s)." % [line, "+" if gain >= 0 else "", gain, rep_name(p)]
