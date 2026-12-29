class_name Research
extends RefCounted
## The research tree: Pte Vale runs it from the hub.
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
	"weapons": {"name": "Weapons", "icon": "guns", "about": "Weapon upgrades"},
	"defence": {"name": "Defence", "icon": "shields", "about": "Defence upgrades"},
	"flight": {"name": "Flight ops", "icon": "launch", "about": "Fighters, flight decks, deck crews"},
	"systems": {"name": "Systems", "icon": "scan", "about": "Fleet bonuses, salvage, the brig"},
	"orbital": {"name": "Orbital", "icon": "orbit", "about": "Orbital platforms, ion shielding"},
	"ground": {"name": "Ground", "icon": "troop_bay", "about": "Bigger detachments, new blasters"},
}
const BRANCH_ORDER := ["weapons", "defence", "flight", "systems", "orbital", "ground"]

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
		"needs": [], "gives": ["turbolaser_2"], "about": "Better coils and cooling"},
	"w_turbo3": {"name": "Level 3 turbolasers", "branch": "weapons", "tier": 3, "row": 0, "hours": 10.0, "credits": 720, "supplies": 70,
		"needs": ["w_turbo2"], "gives": ["turbolaser_3"], "about": "Capital-grade batteries."},
	"w_ion2": {"name": "Level 2 ion cannons", "branch": "weapons", "tier": 2, "row": 1, "hours": 5.0, "credits": 380, "supplies": 35,
		"needs": [], "gives": ["ion_2"], "about": "Tighter focus"},
	"w_flak2": {"name": "Level 2 flak guns", "branch": "weapons", "tier": 2, "row": 2, "hours": 4.0, "credits": 320, "supplies": 30,
		"needs": [], "gives": ["flak_2"], "about": "Proximity fuses"},
	"w_torp2": {"name": "Level 2 torpedoes", "branch": "weapons", "tier": 2, "row": 3, "hours": 6.0, "credits": 480, "supplies": 45,
		"needs": [], "gives": ["torpedo_2"], "about": "Heavier warheads, faster loaders"},
	# ---- defence
	"d_plate2": {"name": "Level 2 hull plating", "branch": "defence", "tier": 2, "row": 0, "hours": 4.0, "credits": 280, "supplies": 30,
		"needs": [], "gives": ["plating_2"], "about": "Durasteel layers over standard plates"},
	"d_plate3": {"name": "Level 3 hull plating", "branch": "defence", "tier": 3, "row": 0, "hours": 10.0, "credits": 660, "supplies": 70,
		"needs": ["d_plate2"], "gives": ["plating_3"], "about": "Hull: almost +50%"},
	"d_shield2": {"name": "Level 2 shields", "branch": "defence", "tier": 2, "row": 1, "hours": 4.5, "credits": 340, "supplies": 32,
		"needs": [], "gives": ["shield_2"], "about": "Overlapping shield arcs."},
	"d_shield3": {"name": "Level 3 shields", "branch": "defence", "tier": 3, "row": 1, "hours": 10.0, "credits": 740, "supplies": 75,
		"needs": ["d_shield2"], "gives": ["shield_3"], "about": "Heaviest shield generator"},
	"d_regen2": {"name": "Level 2 shield chargers", "branch": "defence", "tier": 2, "row": 2, "hours": 5.5, "credits": 440, "supplies": 42,
		"needs": [], "gives": ["regen_2"], "about": "Fast-charging shields"},
	"d_dc2": {"name": "Level 2 repair crews", "branch": "defence", "tier": 2, "row": 3, "hours": 5.0, "credits": 360, "supplies": 34,
		"needs": [], "gives": ["dc_2"], "about": "Repair droids on every deck"},
	"d_pd2": {"name": "Level 2 point defence", "branch": "defence", "tier": 2, "row": 4, "hours": 4.0, "credits": 320, "supplies": 30,
		"needs": [], "gives": ["pd_2"], "about": "Linked fire control"},
	# ---- flight ops
	"f_deck": {"name": "Bigger flight decks", "branch": "flight", "tier": 2, "row": 0, "hours": 5.0, "credits": 400, "supplies": 36,
		"needs": [], "gives": ["flight_deck"], "about": "Squadrons: +1. Faster deck crews."},
	"f_crews": {"name": "Deck crew drills", "branch": "flight", "tier": 1, "row": 1, "hours": 2.0, "credits": 180, "supplies": 15,
		"needs": [], "gives": [], "perk": "deck_crews", "about": "Squadron prep time: -15%, all carriers"},
	"f_sar": {"name": "Search and Rescue", "branch": "flight", "tier": 2, "row": 1, "hours": 4.5, "credits": 340, "supplies": 30,
		"needs": ["f_crews"], "gives": [], "perk": "sar", "about": "Replacement craft: half the supplies"},
	"f_aces": {"name": "Ace instructors", "branch": "flight", "tier": 3, "row": 1, "hours": 8.0, "credits": 560, "supplies": 50,
		"needs": ["f_sar"], "gives": [], "perk": "aces", "about": "Dedicated squadrons: +50% XP"},
	# Which fighters a carrier can fly: she starts with none, every kind has to
	# be unlocked. Workshop.flies() reads the perk.
	"f_v19": {"name": "V-19 Torrents", "branch": "flight", "tier": 1, "row": 2, "hours": 1.0, "credits": 120, "supplies": 10,
		"needs": [], "gives": [], "perk": "fly_v19", "about": "V-19 Torrent: 6 interceptors, cheap, fast to ready"},
	"f_vwing": {"name": "V-wings", "branch": "flight", "tier": 2, "row": 2, "hours": 3.0, "credits": 260, "supplies": 24,
		"needs": ["f_v19"], "gives": [], "perk": "fly_vwing", "about": "V-wing: 8 dogfighters, very fast"},
	"f_arc": {"name": "ARC-170s", "branch": "flight", "tier": 1, "row": 3, "hours": 1.5, "credits": 200, "supplies": 16,
		"needs": [], "gives": [], "perk": "fly_arc170", "about": "ARC-170: all-round fighter. Also built in Ship Factories."},
	"f_ywing": {"name": "Y-wing bombers", "branch": "flight", "tier": 2, "row": 3, "hours": 4.0, "credits": 320, "supplies": 30,
		"needs": ["f_arc"], "gives": ["bomber_bay"], "perk": "fly_ywing", "about": "Y-wing: bomber, strong vs big ships. Needs a bomber bay."},
	# ---- systems
	"s_power": {"name": "Power routing", "branch": "systems", "tier": 1, "row": 0, "hours": 2.0, "credits": 180, "supplies": 15,
		"needs": [], "gives": [], "perk": "power_routing", "about": "Shield recharge: +15%, all ships"},
	"s_reactor1": {"name": "Reactor tuning", "branch": "systems", "tier": 2, "row": 0, "hours": 6.0, "credits": 500, "supplies": 45,
		"needs": ["s_power"], "gives": [], "perk": "reactor_1", "about": "Firepower: +5%, all ships"},
	"s_reactor2": {"name": "Reactor overhaul", "branch": "systems", "tier": 3, "row": 0, "hours": 12.0, "credits": 900, "supplies": 80,
		"needs": ["s_reactor1"], "gives": [], "perk": "reactor_2", "about": "Firepower and shields: +5%, all ships"},
	"s_fab1": {"name": "Workshop tooling", "branch": "systems", "tier": 1, "row": 1, "hours": 2.0, "credits": 200, "supplies": 18,
		"needs": [], "gives": [], "perk": "fab_1", "about": "Ship fittings: -15% cost"},
	"s_fab2": {"name": "Standard parts", "branch": "systems", "tier": 2, "row": 1, "hours": 5.0, "credits": 380, "supplies": 34,
		"needs": ["s_fab1"], "gives": [], "perk": "fab_2", "about": "Ship fittings: another -15% cost"},
	"s_salvage": {"name": "Salvage analysis", "branch": "systems", "tier": 2, "row": 2, "hours": 4.0, "credits": 320, "supplies": 28,
		"needs": [], "gives": [], "perk": "salvage", "about": "Salvage after a win: chance of new plans"},
	# (Built from the brig's console, once the Military Police have told you: Brig.up_first.)
	"s_brig": {"name": "Two-storey brig", "branch": "systems", "tier": 2, "row": 3, "hours": 5.0, "credits": 400, "supplies": 40,
		"needs": [], "gives": [], "perk": "brig_floor", "about": "Brig: second floor, +8 cells. Built from your console there."},
	# ---- orbital: platforms over your worlds, and gear for rough space
	"o_ion": {"name": "Ion minefields", "branch": "orbital", "tier": 1, "row": 0, "hours": 1.5, "credits": 160, "supplies": 12,
		"needs": [], "gives": [], "perk": "orb_ion", "about": "Unlocks: ion mines. Strip shields in orbit."},
	"o_platform": {"name": "Gun platforms", "branch": "orbital", "tier": 2, "row": 0, "hours": 4.5, "credits": 360, "supplies": 32,
		"needs": ["o_ion"], "gives": [], "perk": "orb_platform", "about": "Unlocks: gun platforms with shields"},
	"o_armour": {"name": "Reinforced platforms", "branch": "orbital", "tier": 3, "row": 0, "hours": 8.0, "credits": 600, "supplies": 55,
		"needs": ["o_platform"], "gives": [], "perk": "orb_armour", "about": "Orbital defences: +30% hull and shields"},
	"o_crews": {"name": "Orbital construction crews", "branch": "orbital", "tier": 1, "row": 1, "hours": 2.0, "credits": 180, "supplies": 15,
		"needs": [], "gives": [], "perk": "orb_crews", "about": "Orbital defences: half build time, x2 repair speed"},
	"o_relay": {"name": "Fire-control relays", "branch": "orbital", "tier": 2, "row": 1, "hours": 4.0, "credits": 320, "supplies": 28,
		"needs": ["o_crews"], "gives": [], "perk": "orb_relay", "about": "Unlocks: targeting satellite. +15% damage over that world."},
	"o_cannon": {"name": "Planetary ion cannon", "branch": "orbital", "tier": 3, "row": 1, "hours": 10.0, "credits": 760, "supplies": 70,
		"needs": ["o_relay"], "gives": [], "perk": "orb_cannon", "about": "Unlocks: Planetary Ion Cannon. Disables capital ships."},
	"o_harden": {"name": "Ion shielding", "branch": "orbital", "tier": 2, "row": 2, "hours": 4.0, "credits": 300, "supplies": 28,
		"needs": [], "gives": ["hardening"], "about": "Ship special: ion damage taken -50%"},
	# ---- ground (detachments start at 4 and grow in two steps). TeamSize reads
	# the perks.
	"g_team6": {"name": "Detachments of 6", "branch": "ground", "tier": 2, "row": 0, "hours": 5.0, "credits": 400, "supplies": 40,
		"needs": [], "gives": [], "perk": "team_6", "about": "Soldiers per detachment: 6 (from 4). Droids per fight: a few more."},
	"g_team8": {"name": "Detachments of 8", "branch": "ground", "tier": 3, "row": 0, "hours": 10.0, "credits": 800, "supplies": 80,
		"needs": ["g_team6"], "gives": [], "perk": "team_8", "about": "Soldiers per detachment: 8 (from 6). Droids per fight: a few more."},
	# (Blasters for the men: the DC-15A, the Z-6 for the Heavy class, the RPS-6
	# in place of the detonators. Guns.open reads the perks.)
	"g_dc15a": {"name": "DC-15A rifles", "branch": "ground", "tier": 1, "row": 1, "hours": 2.5, "credits": 220, "supplies": 20,
		"needs": [], "gives": [], "perk": "gun_dc15a", "about": "Unlocks: DC-15A rifle, in the lockers. +1 damage, +2 range."},
	"g_z6": {"name": "Z-6 rotary cannon", "branch": "ground", "tier": 2, "row": 1, "hours": 5.0, "credits": 420, "supplies": 40,
		"needs": ["g_dc15a"], "gives": [], "perk": "gun_z6", "about": "Unlocks: the Heavy class. Training: aboard ship."},
	"g_rps6": {"name": "RPS-6 launchers", "branch": "ground", "tier": 1, "row": 2, "hours": 3.0, "credits": 260, "supplies": 25,
		"needs": [], "gives": [], "perk": "gun_rps6", "about": "Unlocks: RPS-6 launcher, in the lockers. Ordnance only, replaces the detonators."},
}

const PERKS := {
	"fly_v19": "V-19 Torrents: all carriers",
	"fly_vwing": "V-wings: all carriers",
	"fly_arc170": "ARC-170s: all carriers",
	"fly_ywing": "Y-wings: carriers with a bomber bay",
	"deck_crews": "Squadrons readied 15% faster",
	"sar": "Replacement craft: half cost",
	"aces": "Dedicated squadrons: +50% XP",
	"power_routing": "Shield recharge: +15%, all ships",
	"reactor_1": "Firepower: +5%, all ships",
	"reactor_2": "Firepower and shields: +5%, all ships",
	"fab_1": "Ship fittings: -15% cost",
	"fab_2": "Ship fittings: another -15% cost",
	"salvage": "Salvage: chance of new plans",
	"brig_floor": "Second floor of the brig: plans ready",
	"orb_ion": "Ion mines: unlocked",
	"orb_platform": "Gun platforms: unlocked",
	"orb_armour": "Orbital defences: +30% hull and shields",
	"orb_crews": "Orbital defences: half build time, x2 repair speed",
	"orb_relay": "Targeting satellites: unlocked",
	"orb_cannon": "Planetary Ion Cannons: unlocked",
	"team_6": "Detachments: up to 6 soldiers",
	"team_8": "Detachments: up to 8 soldiers",
	"gun_dc15a": "DC-15A rifles: unlocked",
	"gun_z6": "Heavy class: unlocked",
	"gun_rps6": "RPS-6 launchers: unlocked",
}

## Plans from a trader or a dark market: this many times the project's credits.
const PLANS_MARKUP := 2.2


## The name of the project that gives a perk ("Gun platforms").
static func perk_project(perk: String) -> String:
	for id in NODES:
		if NODES[id].get("perk", "") == perk:
			return NODES[id].name
	return perk


## ... and its id.
static func perk_node(perk: String) -> String:
	for id in NODES:
		if NODES[id].get("perk", "") == perk:
			return id
	return ""


## The project that lets your carriers fly this kind of squadron.
static func fighter_project(kind: String) -> String:
	return perk_node("fly_" + kind)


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
