class_name Research
extends RefCounted
## The research tree (Casper, part 3): Pte Vale runs it from the hub. Ship
## modules only for now.
##
## Each project takes real time, credits and supplies, one at a time. What it
## gives is either the SCHEMATIC for one module (then the workshop can build
## it) or a fleet-wide PERK. Research Stations on your worlds make it faster
## and unlock the higher tiers: Mk II projects need one working station,
## Mk III projects need two.
##
## Static data only (no Game autoload here, so --script tests can load it).
## What is done, known and in progress lives in Game.lab_state; the rules are
## in workshop.gd (Game.lab).

const BRANCHES := {
	"weapons": {"name": "Weapons", "icon": "guns", "about": "Offence modules: turbolasers, ion cannons, torpedoes and flak."},
	"defence": {"name": "Defence", "icon": "shields", "about": "Defence modules: plating, shields, repair teams and point defence."},
	"flight": {"name": "Flight ops", "icon": "launch", "about": "Carrier modules and better deck crews."},
	"systems": {"name": "Systems", "icon": "scan", "about": "Reactors, the workshop and salvage."},
	"orbital": {"name": "Orbital", "icon": "orbit", "about": "Defence platforms for your worlds, and gear for asteroid fields, nebulae and ion fire."},
}
const BRANCH_ORDER := ["weapons", "defence", "flight", "systems", "orbital"]

## Working Research Stations needed before a tier can be researched.
const STATIONS_FOR_TIER := [0, 0, 1, 2]
## Each working station speeds research up by this much (up to four count).
const STATION_SPEED := 0.25
const STATION_MAX := 4

## tier 1-3 = the column it sits in; row = its line in the branch's picture.
## needs = projects that must be finished first. gives = module schematics.
## perk = a fleet-wide bonus (see PERKS).
const NODES := {
	# ---- weapons
	"w_turbo2": {"name": "Turbolaser batteries Mk II", "branch": "weapons", "tier": 2, "row": 0, "hours": 4.0, "credits": 300, "supplies": 30,
		"needs": [], "gives": ["turbolaser_2"], "about": "Better coils and cooling for the standard batteries."},
	"w_turbo3": {"name": "Turbolaser batteries Mk III", "branch": "weapons", "tier": 3, "row": 0, "hours": 10.0, "credits": 720, "supplies": 70,
		"needs": ["w_turbo2"], "gives": ["turbolaser_3"], "about": "Capital-grade batteries. They eat most of a reactor."},
	"w_ion1": {"name": "Ion cannon arrays", "branch": "weapons", "tier": 1, "row": 1, "hours": 2.0, "credits": 180, "supplies": 15,
		"needs": [], "gives": ["ion_1"], "about": "Shield-stripping guns: open them up for everyone else."},
	"w_ion2": {"name": "Ion cannon arrays Mk II", "branch": "weapons", "tier": 2, "row": 1, "hours": 5.0, "credits": 380, "supplies": 35,
		"needs": ["w_ion1"], "gives": ["ion_2"], "about": "Tighter focus, twice the bite on shields."},
	"w_flak1": {"name": "Flak batteries", "branch": "weapons", "tier": 1, "row": 2, "hours": 1.5, "credits": 150, "supplies": 12,
		"needs": [], "gives": ["flak_1"], "about": "Fast-tracking guns for swatting droid fighters."},
	"w_flak2": {"name": "Flak batteries Mk II", "branch": "weapons", "tier": 2, "row": 2, "hours": 4.0, "credits": 320, "supplies": 30,
		"needs": ["w_flak1"], "gives": ["flak_2"], "about": "Proximity fuses. Swarms hate them."},
	"w_torp1": {"name": "Proton torpedo tubes", "branch": "weapons", "tier": 2, "row": 3, "hours": 4.5, "credits": 340, "supplies": 30,
		"needs": [], "gives": ["torpedo_1"], "about": "Ship-killers: part of every salvo goes through shields."},
	"w_torp2": {"name": "Proton torpedo tubes Mk II", "branch": "weapons", "tier": 3, "row": 3, "hours": 9.0, "credits": 640, "supplies": 60,
		"needs": ["w_torp1"], "gives": ["torpedo_2"], "about": "Heavier warheads and faster loaders."},
	# ---- defence
	"d_plate2": {"name": "Hull plating Mk II", "branch": "defence", "tier": 2, "row": 0, "hours": 4.0, "credits": 280, "supplies": 30,
		"needs": [], "gives": ["plating_2"], "about": "Layered durasteel over the standard plates."},
	"d_plate3": {"name": "Hull plating Mk III", "branch": "defence", "tier": 3, "row": 0, "hours": 10.0, "credits": 660, "supplies": 70,
		"needs": ["d_plate2"], "gives": ["plating_3"], "about": "Almost half a hull again. Heavy on the reactor."},
	"d_shield1": {"name": "Shield boosters", "branch": "defence", "tier": 1, "row": 1, "hours": 1.5, "credits": 160, "supplies": 12,
		"needs": [], "gives": ["shield_1"], "about": "Extra projectors for a thicker shield."},
	"d_shield2": {"name": "Shield boosters Mk II", "branch": "defence", "tier": 2, "row": 1, "hours": 4.5, "credits": 340, "supplies": 32,
		"needs": ["d_shield1"], "gives": ["shield_2"], "about": "Overlapping shield arcs."},
	"d_shield3": {"name": "Shield boosters Mk III", "branch": "defence", "tier": 3, "row": 1, "hours": 10.0, "credits": 740, "supplies": 75,
		"needs": ["d_shield2"], "gives": ["shield_3"], "about": "A fortress shield for the ship that holds the line."},
	"d_regen1": {"name": "Shield regenerators", "branch": "defence", "tier": 2, "row": 2, "hours": 4.0, "credits": 300, "supplies": 28,
		"needs": ["d_shield1"], "gives": ["regen_1"], "about": "Shields come back much faster between volleys."},
	"d_regen2": {"name": "Shield regenerators Mk II", "branch": "defence", "tier": 3, "row": 2, "hours": 8.0, "credits": 580, "supplies": 55,
		"needs": ["d_regen1"], "gives": ["regen_2"], "about": "Shields that barely stay down."},
	"d_dc1": {"name": "Damage control teams", "branch": "defence", "tier": 1, "row": 3, "hours": 1.5, "credits": 150, "supplies": 12,
		"needs": [], "gives": ["dc_1"], "about": "Crews that patch the hull and guard the hardpoints mid-fight."},
	"d_dc2": {"name": "Damage control teams Mk II", "branch": "defence", "tier": 2, "row": 3, "hours": 5.0, "credits": 360, "supplies": 34,
		"needs": ["d_dc1"], "gives": ["dc_2"], "about": "Repair droids on every deck."},
	"d_pd1": {"name": "Point-defence screens", "branch": "defence", "tier": 1, "row": 4, "hours": 1.5, "credits": 150, "supplies": 12,
		"needs": [], "gives": ["pd_1"], "about": "Close-in guns that keep bombers off the hull."},
	"d_pd2": {"name": "Point-defence screens Mk II", "branch": "defence", "tier": 2, "row": 4, "hours": 4.0, "credits": 320, "supplies": 30,
		"needs": ["d_pd1"], "gives": ["pd_2"], "about": "Linked fire control across every point-defence gun."},
	# ---- flight ops
	"f_ordnance": {"name": "Ordnance bays", "branch": "flight", "tier": 1, "row": 0, "hours": 2.0, "credits": 200, "supplies": 18,
		"needs": [], "gives": ["bomber_bay"], "about": "Torpedo magazines for a carrier: lets her ready Y-wing bombers."},
	"f_deck": {"name": "Expanded flight decks", "branch": "flight", "tier": 2, "row": 0, "hours": 5.0, "credits": 400, "supplies": 36,
		"needs": ["f_ordnance"], "gives": ["flight_deck"], "about": "One more squadron in space, and faster deck crews."},
	"f_crews": {"name": "Deck crew drills", "branch": "flight", "tier": 1, "row": 1, "hours": 2.0, "credits": 180, "supplies": 15,
		"needs": [], "gives": [], "perk": "deck_crews", "about": "Every carrier readies squadrons 15% faster."},
	"f_sar": {"name": "Search and rescue flights", "branch": "flight", "tier": 2, "row": 1, "hours": 4.5, "credits": 340, "supplies": 30,
		"needs": ["f_crews"], "gives": [], "perk": "sar", "about": "Downed pilots are picked up: replacement craft cost half the supplies."},
	"f_aces": {"name": "Ace instructors", "branch": "flight", "tier": 3, "row": 1, "hours": 8.0, "credits": 560, "supplies": 50,
		"needs": ["f_sar"], "gives": [], "perk": "aces", "about": "Dedicated squadrons earn experience half as fast again."},
	# ---- systems
	"s_power": {"name": "Power routing", "branch": "systems", "tier": 1, "row": 0, "hours": 2.0, "credits": 180, "supplies": 15,
		"needs": [], "gives": [], "perk": "power_routing", "about": "Reactor power a ship doesn't use feeds her shields: +5% recharge for every spare point."},
	"s_reactor1": {"name": "Reactor tuning", "branch": "systems", "tier": 2, "row": 0, "hours": 6.0, "credits": 500, "supplies": 45,
		"needs": ["s_power"], "gives": [], "perk": "reactor_1", "about": "+1 reactor power on every ship."},
	"s_reactor2": {"name": "Reactor overhaul", "branch": "systems", "tier": 3, "row": 0, "hours": 12.0, "credits": 900, "supplies": 80,
		"needs": ["s_reactor1"], "gives": [], "perk": "reactor_2", "about": "Another +1 reactor power on every ship."},
	"s_fab1": {"name": "Workshop tooling", "branch": "systems", "tier": 1, "row": 1, "hours": 2.0, "credits": 200, "supplies": 18,
		"needs": [], "gives": [], "perk": "fab_1", "about": "The workshop builds modules 30% faster."},
	"s_fab2": {"name": "Second build line", "branch": "systems", "tier": 2, "row": 1, "hours": 5.0, "credits": 380, "supplies": 34,
		"needs": ["s_fab1"], "gives": [], "perk": "fab_2", "about": "The workshop builds two modules at once."},
	"s_salvage": {"name": "Salvage analysis", "branch": "systems", "tier": 2, "row": 2, "hours": 4.0, "credits": 320, "supplies": 28,
		"needs": [], "gives": [], "perk": "salvage", "about": "Wrecks you salvage after a won battle sometimes give up a schematic you don't have."},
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
	"o_deflect": {"name": "Particle deflectors", "branch": "orbital", "tier": 1, "row": 2, "hours": 1.5, "credits": 150, "supplies": 12,
		"needs": [], "gives": ["deflectors"], "about": "A utility module: big ships can cross asteroid fields without tearing their hulls open."},
	"o_nebula": {"name": "Hardened sensors", "branch": "orbital", "tier": 1, "row": 3, "hours": 1.5, "credits": 150, "supplies": 12,
		"needs": [], "gives": ["nebsensors"], "about": "A utility module: sensors and shield projectors that keep working inside a nebula."},
	"o_harden": {"name": "Ion-hardened circuits", "branch": "orbital", "tier": 2, "row": 3, "hours": 4.0, "credits": 300, "supplies": 28,
		"needs": ["o_nebula"], "gives": ["hardening"], "about": "A utility module: ion mines and planetary ion cannons do half as much to this ship."},
}

const PERKS := {
	"deck_crews": "Squadrons readied 15% faster",
	"sar": "Replacement craft cost half",
	"aces": "Dedicated squadrons learn 50% faster",
	"power_routing": "Spare reactor power feeds the shields",
	"reactor_1": "+1 reactor power",
	"reactor_2": "+1 reactor power",
	"fab_1": "Workshop 30% faster",
	"fab_2": "Two workshop build lines",
	"salvage": "Schematics from salvaged wrecks",
	"orb_ion": "Ion minefields can be built over your worlds",
	"orb_platform": "Gun platforms can be built over your worlds",
	"orb_armour": "Orbital defences: +30% hull and shields",
	"orb_crews": "Orbital defences assembled in half the time, repaired twice as fast",
	"orb_relay": "Fire-control relays can be built over your worlds",
	"orb_cannon": "Planetary Ion Cannons can be built on your worlds",
}

## How long the workshop takes to build a module, by tier (seconds).
const BUILD_SECONDS := [1800.0, 2700.0, 5400.0, 10800.0]
## Finished modules cost this much more from a trader than from your workshop.
const TRADER_MARKUP := 1.5
## A schematic on the dark market: this many times the project's credits.
const SCHEMATIC_MARKUP := 2.2
## Fitting away from a shipyard: a courier brings the module (credits).
const COURIER_FEE := 40


## The name of the project that gives a perk ("Gun platforms").
static func perk_project(perk: String) -> String:
	for id in NODES:
		if NODES[id].get("perk", "") == perk:
			return NODES[id].name
	return perk


static func node(id: String) -> Dictionary:
	return NODES.get(id, {})


## The project that gives a module's schematic ("" if none: starting or dark gear).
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
	return ["", "Mk I", "Mk II", "Mk III"][clampi(tier, 0, 3)]
