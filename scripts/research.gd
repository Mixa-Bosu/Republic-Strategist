class_name Research
extends RefCounted
## The research tree (Casper, part 3): Pte Vale runs it from the hub.
##
## Each project takes time, credits and supplies, one at a time. What it gives
## is either a better level of a ship fitting (every ship can then buy it on
## her own screen) or a fleet-wide PERK. Level 1 fittings need no research.
## Research Stations on your worlds make it faster and unlock the higher
## tiers: level 2 needs one working station, level 3 needs two.
##
## Static data only (no Game autoload here, so --script tests can load it).
## What is done, known and in progress lives in Game.lab_state; the rules are
## in workshop.gd (Game.lab).

const BRANCHES := {
	"weapons": {"name": "Weapons", "icon": "guns", "about": "Better levels of every weapon."},
	"defence": {"name": "Defence", "icon": "shields", "about": "Better levels of every defence."},
	"flight": {"name": "Flight ops", "icon": "launch", "about": "The fighters your carriers can fly, bigger flight decks and better deck crews."},
	"systems": {"name": "Systems", "icon": "scan", "about": "Things that help every ship, and salvage."},
	"orbital": {"name": "Orbital", "icon": "orbit", "about": "Defence platforms for your worlds, and ion shielding for your ships."},
}
const BRANCH_ORDER := ["weapons", "defence", "flight", "systems", "orbital"]

## Working Research Stations needed before a tier can be researched.
const STATIONS_FOR_TIER := [0, 0, 1, 2]
## Each working station speeds research up by this much (up to four count).
const STATION_SPEED := 0.25
const STATION_MAX := 4

## tier 1-3 = the column it sits in; row = its line in the branch's picture.
## needs = projects that must be finished first. gives = ship fittings.
## perk = a fleet-wide bonus (see PERKS).
const NODES := {
	# ---- weapons
	"w_turbo2": {"name": "Level 2 turbolasers", "branch": "weapons", "tier": 2, "row": 0, "hours": 4.0, "credits": 300, "supplies": 30,
		"needs": [], "gives": ["turbolaser_2"], "about": "Better coils and cooling for the standard batteries."},
	"w_turbo3": {"name": "Level 3 turbolasers", "branch": "weapons", "tier": 3, "row": 0, "hours": 10.0, "credits": 720, "supplies": 70,
		"needs": ["w_turbo2"], "gives": ["turbolaser_3"], "about": "Capital-grade batteries."},
	"w_ion2": {"name": "Level 2 ion cannons", "branch": "weapons", "tier": 2, "row": 1, "hours": 5.0, "credits": 380, "supplies": 35,
		"needs": [], "gives": ["ion_2"], "about": "Tighter focus, twice the bite on shields."},
	"w_flak2": {"name": "Level 2 flak guns", "branch": "weapons", "tier": 2, "row": 2, "hours": 4.0, "credits": 320, "supplies": 30,
		"needs": [], "gives": ["flak_2"], "about": "Proximity fuses. Swarms hate them."},
	"w_torp2": {"name": "Level 2 torpedoes", "branch": "weapons", "tier": 2, "row": 3, "hours": 6.0, "credits": 480, "supplies": 45,
		"needs": [], "gives": ["torpedo_2"], "about": "Heavier warheads and faster loaders."},
	# ---- defence
	"d_plate2": {"name": "Level 2 hull plating", "branch": "defence", "tier": 2, "row": 0, "hours": 4.0, "credits": 280, "supplies": 30,
		"needs": [], "gives": ["plating_2"], "about": "Layered durasteel over the standard plates."},
	"d_plate3": {"name": "Level 3 hull plating", "branch": "defence", "tier": 3, "row": 0, "hours": 10.0, "credits": 660, "supplies": 70,
		"needs": ["d_plate2"], "gives": ["plating_3"], "about": "Almost half a hull again."},
	"d_shield2": {"name": "Level 2 shields", "branch": "defence", "tier": 2, "row": 1, "hours": 4.5, "credits": 340, "supplies": 32,
		"needs": [], "gives": ["shield_2"], "about": "Overlapping shield arcs."},
	"d_shield3": {"name": "Level 3 shields", "branch": "defence", "tier": 3, "row": 1, "hours": 10.0, "credits": 740, "supplies": 75,
		"needs": ["d_shield2"], "gives": ["shield_3"], "about": "A fortress shield for the ship that holds the line."},
	"d_regen2": {"name": "Level 2 shield chargers", "branch": "defence", "tier": 2, "row": 2, "hours": 5.5, "credits": 440, "supplies": 42,
		"needs": [], "gives": ["regen_2"], "about": "Shields that barely stay down."},
	"d_dc2": {"name": "Level 2 repair crews", "branch": "defence", "tier": 2, "row": 3, "hours": 5.0, "credits": 360, "supplies": 34,
		"needs": [], "gives": ["dc_2"], "about": "Repair droids on every deck."},
	"d_pd2": {"name": "Level 2 point defence", "branch": "defence", "tier": 2, "row": 4, "hours": 4.0, "credits": 320, "supplies": 30,
		"needs": [], "gives": ["pd_2"], "about": "Linked fire control across every point-defence gun."},
	# ---- flight ops
	"f_deck": {"name": "Bigger flight decks", "branch": "flight", "tier": 2, "row": 0, "hours": 5.0, "credits": 400, "supplies": 36,
		"needs": [], "gives": ["flight_deck"], "about": "One more squadron in space, and faster deck crews."},
	"f_crews": {"name": "Deck crew drills", "branch": "flight", "tier": 1, "row": 1, "hours": 2.0, "credits": 180, "supplies": 15,
		"needs": [], "gives": [], "perk": "deck_crews", "about": "Every carrier readies squadrons 15% faster."},
	"f_sar": {"name": "Search and rescue flights", "branch": "flight", "tier": 2, "row": 1, "hours": 4.5, "credits": 340, "supplies": 30,
		"needs": ["f_crews"], "gives": [], "perk": "sar", "about": "Downed pilots are picked up: replacement craft cost half the supplies."},
	"f_aces": {"name": "Ace instructors", "branch": "flight", "tier": 3, "row": 1, "hours": 8.0, "credits": 560, "supplies": 50,
		"needs": ["f_sar"], "gives": [], "perk": "aces", "about": "Dedicated squadrons earn experience half as fast again."},
	# Which fighters a carrier can fly (Casper, Dec 22: "you have to unlock the
	# other ships, including the arc-170 ... so the ship starts off with
	# nothing"). Workshop.flies() reads the perk.
	"f_v19": {"name": "V-19 Torrents", "branch": "flight", "tier": 1, "row": 2, "hours": 1.0, "credits": 120, "supplies": 10,
		"needs": [], "gives": [], "perk": "fly_v19", "about": "Your carriers can fly V-19 Torrents: six cheap interceptors, quick to ready."},
	"f_vwing": {"name": "V-wings", "branch": "flight", "tier": 2, "row": 2, "hours": 3.0, "credits": 260, "supplies": 24,
		"needs": ["f_v19"], "gives": [], "perk": "fly_vwing", "about": "Your carriers can fly V-wings: eight very fast dogfighters."},
	"f_arc": {"name": "ARC-170s", "branch": "flight", "tier": 1, "row": 3, "hours": 1.5, "credits": 200, "supplies": 16,
		"needs": [], "gives": [], "perk": "fly_arc170", "about": "Your carriers can fly ARC-170s, tough all-rounders, and your Ship Factories build them."},
	"f_ywing": {"name": "Y-wing bombers", "branch": "flight", "tier": 2, "row": 3, "hours": 4.0, "credits": 320, "supplies": 30,
		"needs": ["f_arc"], "gives": ["bomber_bay"], "perk": "fly_ywing", "about": "Opens the bomber bay: a carrier that has one can fly Y-wings, and they wreck big ships."},
	# ---- systems
	"s_power": {"name": "Power routing", "branch": "systems", "tier": 1, "row": 0, "hours": 2.0, "credits": 180, "supplies": 15,
		"needs": [], "gives": [], "perk": "power_routing", "about": "Every ship's shields recharge 15% faster."},
	"s_reactor1": {"name": "Reactor tuning", "branch": "systems", "tier": 2, "row": 0, "hours": 6.0, "credits": 500, "supplies": 45,
		"needs": ["s_power"], "gives": [], "perk": "reactor_1", "about": "+5% firepower on every ship."},
	"s_reactor2": {"name": "Reactor overhaul", "branch": "systems", "tier": 3, "row": 0, "hours": 12.0, "credits": 900, "supplies": 80,
		"needs": ["s_reactor1"], "gives": [], "perk": "reactor_2", "about": "Another +5% firepower and +5% shields on every ship."},
	"s_fab1": {"name": "Workshop tooling", "branch": "systems", "tier": 1, "row": 1, "hours": 2.0, "credits": 200, "supplies": 18,
		"needs": [], "gives": [], "perk": "fab_1", "about": "Ship fittings cost 15% less."},
	"s_fab2": {"name": "Standard parts", "branch": "systems", "tier": 2, "row": 1, "hours": 5.0, "credits": 380, "supplies": 34,
		"needs": ["s_fab1"], "gives": [], "perk": "fab_2", "about": "Ship fittings cost another 15% less."},
	"s_salvage": {"name": "Salvage analysis", "branch": "systems", "tier": 2, "row": 2, "hours": 4.0, "credits": 320, "supplies": 28,
		"needs": [], "gives": [], "perk": "salvage", "about": "Wrecks you salvage after a won battle sometimes give up plans you don't have."},
	# ---- orbital (part 4): platforms over your worlds, and gear for rough space
	"o_ion": {"name": "Ion minefields", "branch": "orbital", "tier": 1, "row": 0, "hours": 1.5, "credits": 160, "supplies": 12,
		"needs": [], "gives": [], "perk": "orb_ion", "about": "Lets you sow ion mines over your worlds: they strip the shields off whatever comes close."},
	"o_platform": {"name": "Gun platforms", "branch": "orbital", "tier": 2, "row": 0, "hours": 4.5, "credits": 360, "supplies": 32,
		"needs": ["o_ion"], "gives": [], "perk": "orb_platform", "about": "Lets you build shielded gun platforms: the heavy guns of a world's defence."},
	"o_armour": {"name": "Reinforced platforms", "branch": "orbital", "tier": 3, "row": 0, "hours": 8.0, "credits": 600, "supplies": 55,
		"needs": ["o_platform"], "gives": [], "perk": "orb_armour", "about": "Everything you have in orbit gets 30% more hull and shields."},
	"o_crews": {"name": "Orbital construction crews", "branch": "orbital", "tier": 1, "row": 1, "hours": 2.0, "credits": 180, "supplies": 15,
		"needs": [], "gives": [], "perk": "orb_crews", "about": "Orbital defences are assembled in half the time and repaired twice as fast."},
	"o_relay": {"name": "Fire-control relays", "branch": "orbital", "tier": 2, "row": 1, "hours": 4.0, "credits": 320, "supplies": 28,
		"needs": ["o_crews"], "gives": [], "perk": "orb_relay", "about": "Lets you build a targeting satellite: +15% damage for everything of yours over that world."},
	"o_cannon": {"name": "Planetary ion cannon", "branch": "orbital", "tier": 3, "row": 1, "hours": 10.0, "credits": 760, "supplies": 70,
		"needs": ["o_relay"], "gives": [], "perk": "orb_cannon", "about": "Lets you build a Planetary Ion Cannon on a world's surface: it leaves attacking capital ships dead in space."},
	"o_harden": {"name": "Ion shielding", "branch": "orbital", "tier": 2, "row": 2, "hours": 4.0, "credits": 300, "supplies": 28,
		"needs": [], "gives": ["hardening"], "about": "A special for your ships: ion mines and planetary ion cannons do half as much to them."},
}

const PERKS := {
	"fly_v19": "Every carrier can fly V-19 Torrents",
	"fly_vwing": "Every carrier can fly V-wings",
	"fly_arc170": "Every carrier can fly ARC-170s",
	"fly_ywing": "Every carrier with a bomber bay can fly Y-wings",
	"deck_crews": "Squadrons readied 15% faster",
	"sar": "Replacement craft cost half",
	"aces": "Dedicated squadrons learn 50% faster",
	"power_routing": "Every ship's shields recharge 15% faster",
	"reactor_1": "+5% firepower on every ship",
	"reactor_2": "+5% firepower and shields on every ship",
	"fab_1": "Ship fittings cost 15% less",
	"fab_2": "Ship fittings cost another 15% less",
	"salvage": "Plans from salvaged wrecks",
	"orb_ion": "Ion minefields can be built over your worlds",
	"orb_platform": "Gun platforms can be built over your worlds",
	"orb_armour": "Orbital defences: +30% hull and shields",
	"orb_crews": "Orbital defences assembled in half the time, repaired twice as fast",
	"orb_relay": "Fire-control relays can be built over your worlds",
	"orb_cannon": "Planetary Ion Cannons can be built on your worlds",
}

## Plans from a trader or a dark market: this many times the project's credits.
const PLANS_MARKUP := 2.2


## The name of the project that gives a perk ("Gun platforms").
static func perk_project(perk: String) -> String:
	for id in NODES:
		if NODES[id].get("perk", "") == perk:
			return NODES[id].name
	return perk


## The project that lets your carriers fly this kind of squadron.
static func fighter_project(kind: String) -> String:
	for id in NODES:
		if NODES[id].get("perk", "") == "fly_" + kind:
			return id
	return ""


static func node(id: String) -> Dictionary:
	return NODES.get(id, {})


## The project that opens a ship fitting ("" if none: level 1 and dark gear).
static func node_for(module_id: String) -> String:
	for id in NODES:
		if module_id in NODES[id].gives:
			return id
	return ""


static func branch_nodes(branch: String) -> Array:
	var out := []
	for id in NODES:
		if NODES[id].branch == branch:
			out.append(id)
	return out


static func tier_name(tier: int) -> String:
	return "Level %d" % clampi(tier, 1, 3)
