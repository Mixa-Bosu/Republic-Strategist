class_name Fittings
extends RefCounted
## What a ship is fitted with (Casper, v0.64: "Three fittings, bought on the
## spot"): Game.fittings.
##
## Every ship has ONE weapon, ONE defence and ONE special. Each comes in up to
## three levels. You pick by what it does, pay credits and it's on the ship:
## no reactor power, no fleet stores, no couriers. What a ship has bought she
## keeps, so changing back is free. Level 1 of everything is there from the
## start; Pte Vale's research (or plans from a dark market, a trader, pirates
## or a wreck) opens the higher levels for every ship.
##
## On the army: a.modules = the fittings in use (ids from Galaxy.MODULES, which
## the space battles read), a.parts = {family: level bought}.

const SLOTS := ["off", "def", "util"]
const SLOT_TITLES := {"off": "Weapons", "def": "Defence", "util": "Special"}
const SLOT_ICONS := {"off": "aim", "def": "shield", "util": "star"}

## One line of a slot's list: does = why you'd want it, levels = its ids, now =
## what each level gives, in a few words (none = the same as does).
## carrier = needs a flight deck, dark = hidden until you hold the plans.
const FAMILIES := {
	"turbolaser": {"slot": "off", "name": "Turbolasers", "does": "Hits harder", "icon": "aim", "levels": ["turbolaser_1", "turbolaser_2", "turbolaser_3"], "now": ["15% more firepower", "27% more firepower", "42% more firepower"]},
	"ion": {"slot": "off", "name": "Ion cannons", "does": "Breaks shields", "icon": "bolt", "levels": ["ion_1", "ion_2"], "now": ["Shields drop 60% faster", "Shields drop twice as fast"]},
	"torpedo": {"slot": "off", "name": "Torpedoes", "does": "Sinks big ships", "icon": "target", "levels": ["torpedo_1", "torpedo_2"], "now": ["30% more against big ships", "50% more against big ships"]},
	"flak": {"slot": "off", "name": "Flak guns", "does": "Clears fighters", "icon": "flak", "levels": ["flak_1", "flak_2"], "now": ["2.5 times the damage to fighters", "4 times the damage to fighters"]},
	"bombers": {"slot": "off", "name": "Bomber bay", "does": "Flies Y-wing bombers", "icon": "bomb", "levels": ["bomber_bay"], "carrier": true, "now": ["Can fly Y-wings"]},
	"deck": {"slot": "off", "name": "Bigger flight deck", "does": "One more squadron", "icon": "fighter", "levels": ["flight_deck"], "carrier": true, "now": ["One more squadron out"]},
	"slicer": {"slot": "off", "name": "Slicer suite", "does": "Cracks weak spots", "icon": "comm", "levels": ["slicer_suite"], "dark": true, "now": ["60% more on a weak spot"]},
	"overcharger": {"slot": "off", "name": "Overcharger", "does": "Raw power, thin shields", "icon": "fire", "levels": ["overcharger"], "dark": true, "now": ["55% more firepower"]},
	"plating": {"slot": "def", "name": "Hull plating", "does": "Tougher hull", "icon": "hull", "levels": ["plating_1", "plating_2", "plating_3"], "now": ["15% tougher", "30% tougher", "48% tougher"]},
	"shield": {"slot": "def", "name": "Shields", "does": "Stronger shields", "icon": "shield", "levels": ["shield_1", "shield_2", "shield_3"], "now": ["25% stronger", "45% stronger", "70% stronger"]},
	"regen": {"slot": "def", "name": "Shield chargers", "does": "Recharges shields", "icon": "charge", "levels": ["regen_1", "regen_2"], "now": ["Recharge 70% faster", "Recharge 2.5 times as fast"]},
	"dc": {"slot": "def", "name": "Repair crews", "does": "Mends her in battle", "icon": "wrench", "levels": ["dc_1", "dc_2"], "now": ["Mends her in battle", "Mends her nearly twice as fast"]},
	"pd": {"slot": "def", "name": "Point defence", "does": "Stops bombers", "icon": "flak", "levels": ["pd_1", "pd_2"], "now": ["35% less from bombers", "55% less from bombers"]},
	"ecm": {"slot": "def", "name": "Jammer", "does": "Harder to hit", "icon": "jam", "levels": ["ecm"], "dark": true, "now": ["Takes 18% less damage"]},
	"medbay": {"slot": "util", "name": "Med bay", "does": "Heals the wounded", "icon": "med", "levels": ["medbay"]},
	"troop_bay": {"slot": "util", "name": "Troop bay", "does": "8 more berths", "icon": "bed", "levels": ["troop_bay"]},
	"recovery": {"slot": "util", "name": "Recovery bay", "does": "Picks up escape pods", "icon": "lift", "levels": ["recovery"]},
	"hyperdrive": {"slot": "util", "name": "Hyperdrive", "does": "Travels 25% faster", "icon": "ff", "levels": ["hyperdrive"]},
	"sensors": {"slot": "util", "name": "Long-range sensors", "does": "Fewer pirates find her", "icon": "eye", "levels": ["sensors"]},
	"deflectors": {"slot": "util", "name": "Rock deflectors", "does": "Safe in asteroid fields", "icon": "rock", "levels": ["deflectors"]},
	"nebsensors": {"slot": "util", "name": "Nebula sensors", "does": "Sees through nebulae", "icon": "cloud", "levels": ["nebsensors"]},
	"hardening": {"slot": "util", "name": "Ion shielding", "does": "Shrugs off ion fire", "icon": "bolt", "levels": ["hardening"]},
	"baffles": {"slot": "util", "name": "Sensor baffles", "does": "Harder to spot", "icon": "eye", "levels": ["baffles"], "dark": true},
	"ghost": {"slot": "util", "name": "Ghost cloak", "does": "Invisible 1 hour a day", "icon": "ghost", "levels": ["ghost"], "dark": true},
	"smuggler_hold": {"slot": "util", "name": "Smuggler's hold", "does": "Searches find nothing", "icon": "lock", "levels": ["smuggler_hold"], "dark": true},
}

## Branded parts that only ship modules used (gone in v0.64): paid back.
const OLD_PARTS := {"hyperdrive_mk1": 180, "turbolaser_coils": 140, "durasteel_plates": 120, "sensor_array": 110}
## Research projects that are gone because level 1 of everything is free to
## buy now: what a save gets back if Vale was working on one.
const OLD_PROJECTS := ["w_ion1", "w_flak1", "w_torp1", "d_shield1", "d_regen1", "d_dc1", "d_pd1", "f_ordnance", "o_deflect", "o_nebula"]
## Off the price for each of the two workshop projects.
const CHEAPER := 0.15

var g   # the Game autoload


func _init(game) -> void:
	g = game


# ================================================================ names

static func family_of(mid: String) -> String:
	for f in FAMILIES:
		if mid in FAMILIES[f].levels:
			return f
	return ""


static func level_of(mid: String) -> int:
	var f := family_of(mid)
	return FAMILIES[f].levels.find(mid) + 1 if f != "" else 0


static func levels(fam: String) -> int:
	return FAMILIES[fam].levels.size()


## What a level of it gives, in a few words.
static func gives(fam: String, lvl: int) -> String:
	var d: Dictionary = FAMILIES[fam]
	return d.now[lvl - 1] if d.has("now") and lvl > 0 else d.does


## The line icon for a fitting's id.
static func icon_of(mid: String) -> String:
	var f := family_of(mid)
	return FAMILIES[f].icon if f != "" else "star"


# ================================================================ what a ship has

## Can this ship be fitted out at all?
func takes(a: Dictionary) -> bool:
	return g.space.SHIPS.has(a.get("ship", "")) and a.get("faction", "") == g.REPUBLIC


## The fitting in use in one slot ("" if it's empty).
func fitted(a: Dictionary, slot: String) -> String:
	for mid in a.get("modules", []):
		if Galaxy.module_slot(mid) == slot:
			return mid
	return ""


## The level she has bought of this kind of fitting (0 = none).
func level(a: Dictionary, fam: String) -> int:
	var n := int(a.get("parts", {}).get(fam, 0))
	for mid in a.get("modules", []):
		if mid in FAMILIES[fam].levels:
			n = maxi(n, level_of(mid))
	return n


## The best level you hold the plans for (0 = none yet).
func known(fam: String) -> int:
	var n := 0
	for i in levels(fam):
		if g.lab.knows(FAMILIES[fam].levels[i]):
			n = i + 1
	return n


func in_use(a: Dictionary, fam: String) -> bool:
	return family_of(fitted(a, FAMILIES[fam].slot)) == fam


## What she could carry in this slot, in the order the screen lists it. Dark
## market gear only shows once you hold the plans (or she has it).
func choices(a: Dictionary, slot: String) -> Array:
	var out := []
	for f in FAMILIES:
		var d: Dictionary = FAMILIES[f]
		if d.slot != slot:
			continue
		if d.get("carrier", false) and not g.space.is_carrier(a.get("ship", "")):
			continue
		if d.get("dark", false) and known(f) == 0 and level(a, f) == 0:
			continue
		out.append(f)
	return out


## What the button beside one of them does:
##   {act: "buy" | "use" | "upgrade" | "ask" | "done", level, price}
## "ask" = the next level needs research. "done" = in use, nothing above it.
func offer(a: Dictionary, fam: String) -> Dictionary:
	var have := level(a, fam)
	if have > 0 and not in_use(a, fam):
		return {"act": "use", "level": have, "price": 0}
	if have >= levels(fam):
		return {"act": "done", "level": have, "price": 0}
	var next := have + 1
	if known(fam) < next:
		return {"act": "ask", "level": next, "price": price(fam, next)}
	return {"act": "upgrade" if have > 0 else "buy", "level": next, "price": price(fam, next)}


func price(fam: String, lvl: int) -> int:
	var cost := float(Galaxy.MODULES[FAMILIES[fam].levels[lvl - 1]].cost)
	for p in ["fab_1", "fab_2"]:
		if g.lab.has_perk(p):
			cost *= 1.0 - CHEAPER
	return int(round(cost / 10.0)) * 10


## The research project that opens the level she'd need next ("" if none).
func project(a: Dictionary, fam: String) -> String:
	return Research.node_for(FAMILIES[fam].levels[clampi(level(a, fam), 0, levels(fam) - 1)])


# ================================================================ buying

## Why that button can't be pressed right now ("" = it can).
func problem(a: Dictionary, fam: String) -> String:
	if not takes(a) or not FAMILIES.has(fam):
		return "She can't take that."
	if FAMILIES[fam].get("carrier", false) and not g.space.is_carrier(a.get("ship", "")):
		return "Only ships with a flight deck can fit that."
	if g.ship_fighting(a):
		return "Not in the middle of a battle."
	var o := offer(a, fam)
	if o.act == "done":
		return "Nothing left to improve."
	if o.act == "ask":
		return "Level %d needs research." % int(o.level)
	if g.credits[g.REPUBLIC] < int(o.price):
		return "Costs %d credits. You have %d." % [int(o.price), g.credits[g.REPUBLIC]]
	var out := fitted(a, FAMILIES[fam].slot)
	if out == "troop_bay" and fam != "troop_bay" and g.army_size(a) > g.ship_capacity(a) - 8:
		return "Her berths are full. Move %d men off first." % (g.army_size(a) - g.ship_capacity(a) + 8)
	return ""


## Buy it, upgrade it, or change back to it: whatever offer() says.
func press(a: Dictionary, fam: String) -> String:
	var why := problem(a, fam)
	if why != "":
		return why
	var o := offer(a, fam)
	g.credits[g.REPUBLIC] -= int(o.price)
	_put(a, fam, int(o.level))
	g.changed.emit()
	var nm: String = FAMILIES[fam].name
	match o.act:
		"use":
			return "%s back on %s." % [nm, a.name]
		"upgrade":
			return "%s on %s: now level %d." % [nm, a.name, int(o.level)]
	return "%s fitted to %s." % [nm, a.name]


## The fitting goes on, whatever sat in its slot comes off (she keeps it). The
## hull keeps the same share of its strength when plating changes.
func _put(a: Dictionary, fam: String, lvl: int) -> void:
	var frac: float = 1.0 - g.hull_missing(a)
	var parts := _parts(a)
	var slot: String = FAMILIES[fam].slot
	var keep: Array = a.get("modules", []).filter(func(m): return Galaxy.module_slot(m) != slot)
	parts[fam] = maxi(lvl, int(parts.get(fam, 0)))
	keep.append(FAMILIES[fam].levels[lvl - 1])
	a.modules = keep
	if a.has("hull"):
		a.hull = SpaceStats.max_hull(a) * frac


## What she has bought, with anything she was launched with written in.
func _parts(a: Dictionary) -> Dictionary:
	if not a.has("parts"):
		a.parts = {}
	for mid in a.get("modules", []):
		var f := family_of(mid)
		if f != "":
			a.parts[f] = maxi(level_of(mid), int(a.parts.get(f, 0)))
	return a.parts


## Customs take one fitting off her: she drops a level, or loses it.
## Returns what went.
func confiscate(a: Dictionary) -> String:
	var mods: Array = a.get("modules", [])
	if mods.is_empty():
		return ""
	var gone: String = mods[randi() % mods.size()]
	var fam := family_of(gone)
	if fam == "":
		mods.erase(gone)
		return gone
	var frac: float = 1.0 - g.hull_missing(a)
	var parts := _parts(a)
	var lvl := level_of(gone) - 1
	mods.erase(gone)
	if lvl > 0:
		parts[fam] = lvl
		mods.append(FAMILIES[fam].levels[lvl - 1])
	else:
		parts.erase(fam)
	if a.has("hull"):
		a.hull = SpaceStats.max_hull(a) * frac
	return gone


# ================================================================ old saves

## Saves from before v0.64: every ship keeps the first weapon, defence and
## special she was fitted with, and still owns the others. Modules lying in
## the fleet stores (or with a courier) fill empty slots; the rest, whatever
## was on the workshop's bench and the branded parts are paid back.
func migrate() -> void:
	var s: Dictionary = g.lab_state
	if s.get("fittings", false):
		return
	s.fittings = true
	var ships: Array = g.armies.filter(func(a): return a.faction == g.REPUBLIC and a.has("ship"))
	var back := 0
	var sup := 0
	var pool := []
	for mid in s.get("stores", {}):
		if family_of(mid) != "":
			for i in int(s.stores[mid]):
				pool.append(mid)
	for j in s.get("jobs", []):
		back += int(j.get("credits", 0)) + int(OLD_PARTS.get(j.get("part", ""), 0))
		sup += int(j.get("supplies", 0))
	for id in OLD_PARTS:
		back += int(OLD_PARTS[id]) * int(g.eco.get("parts", {}).get(id, 0))
		g.eco.get("parts", {}).erase(id)
	var act: Dictionary = s.get("active", {})
	if act.get("id", "") in OLD_PROJECTS:
		back += int(act.get("credits", 0))
		sup += int(act.get("supplies", 0))
		s.active = {}
	for k in ["stores", "jobs", "lines"]:
		s.erase(k)
	for a in ships:
		for o in a.get("orders", []):
			if family_of(o.id) != "":
				pool.append(o.id)
		a.erase("orders")
		_parts(a)
		var frac: float = 1.0 - g.hull_missing(a)
		var keep := []
		# (a full ship keeps her extra berths)
		if "troop_bay" in a.get("modules", []) and g.army_size(a) > g.ship_capacity(a) - 8:
			keep.append("troop_bay")
		for mid in a.get("modules", []):
			if family_of(mid) != "" and not keep.any(func(k): return Galaxy.module_slot(k) == Galaxy.module_slot(mid)):
				keep.append(mid)
		a.modules = keep
		if a.has("hull"):
			a.hull = SpaceStats.max_hull(a) * frac
	pool.sort_custom(func(x, y): return int(Galaxy.MODULES[x].cost) > int(Galaxy.MODULES[y].cost))
	var given := 0
	for mid in pool:
		var fam := family_of(mid)
		var home := {}
		for a in ships:
			if takes(a) and fitted(a, FAMILIES[fam].slot) == "" and (not FAMILIES[fam].get("carrier", false) or g.space.is_carrier(a.ship)):
				home = a
				break
		if home.is_empty():
			back += int(Galaxy.MODULES[mid].cost)
		else:
			_put(home, fam, level_of(mid))
			given += 1
	g.credits[g.REPUBLIC] += back
	g.econ.add_supplies(sup)
	if back > 0 or given > 0:
		g._log("New refit rules: every ship has one weapon, one defence and one special now, bought right on her screen. The fleet stores are closed: %s%d credits paid back." % [
			"%d part%s fitted to ships that had room, " % [given, "" if given == 1 else "s"] if given > 0 else "", back])
