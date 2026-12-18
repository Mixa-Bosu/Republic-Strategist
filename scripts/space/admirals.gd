class_name Admirals
extends RefCounted
## Named Separatist admirals (Casper, v0.23): the flagship of every heavy
## world is led by one, and not all of them are droids. Each has a trait that
## changes how the fight goes. Made-up names, not canon.
##
## Static data only (no Game autoload here, so --script tests can load it).
## Who is alive, dead or captured lives in Game.admirals.

## home = the heavy world they guard. The ones without a home are sent out to
## take over a fleet that lost its admiral.
const LIST := [
	{"id": "vorrak", "name": "Admiral Seline Vorrak", "short": "Vorrak", "who": "Separatist navy, human", "droid": false,
		"home": "raxus", "trait": "veteran",
		"taunt": "You are a long way from Coruscant, Commander. Nobody is coming for you.",
		"down": "Vorrak to all ships... hold the line without me."},
	{"id": "abacus", "name": "Super Tactical Droid \"Abacus\"", "short": "Abacus", "who": "Super tactical droid", "droid": true,
		"home": "geonosis", "trait": "calculating",
		"taunt": "Probability of a Republic victory: three point seven percent. Proceed.",
		"down": "Recalculating. Recalc-"},
	{"id": "karn", "name": "Fleet Director Oru Karn", "short": "Karn", "who": "Banking Clan, Muun", "droid": false,
		"home": "muunilinst", "trait": "coward",
		"taunt": "Every ship here is an investment, Commander. I do not intend to lose my investment.",
		"down": "This was not in the projections!"},
	{"id": "kessin", "name": "Captain-General Mar Kessin", "short": "Kessin", "who": "Serennian noble, human", "droid": false,
		"home": "serenno", "trait": "iron",
		"taunt": "House Kessin has held this sky for nine hundred years. It will hold it one more day.",
		"down": "Tell the Count... I held as long as I could."},
	{"id": "cinder", "name": "Tactical Droid TX-21 \"Cinder\"", "short": "Cinder", "who": "Tactical droid", "droid": true,
		"home": "mustafar", "trait": "butcher",
		"taunt": "All batteries: fire until nothing moves.",
		"down": "Unacceptable. Unaccept-"},
	{"id": "uln", "name": "Admiral Trask Uln", "short": "Uln", "who": "Separatist navy, Quarren", "droid": false,
		"home": "", "trait": "swarm",
		"taunt": "Launch everything. Drown them.",
		"down": "Abandon ship. All hands, abandon ship!"},
	{"id": "ledger", "name": "Tactical Droid TV-88 \"Ledger\"", "short": "Ledger", "who": "Tactical droid", "droid": true,
		"home": "", "trait": "iron",
		"taunt": "Your losses will be recorded. Begin.",
		"down": "Entry ends."},
	{"id": "vessimo", "name": "Captain Dol Vessimo", "short": "Vessimo", "who": "Trade Federation, Neimoidian", "droid": false,
		"home": "", "trait": "coward",
		"taunt": "This is a private trade lane! You have no right to be here!",
		"down": "To the pods! Never mind the crew, to the pods!"},
]

## What each trait does in a space battle (see space_combat.gd).
const TRAITS := {
	"veteran": {"name": "Old hand", "about": "Every crew under this admiral fights one rank better."},
	"calculating": {"name": "Calculating", "about": "Escorts keep perfect station: each soaks 20% of the hits on the flagship (up to 80%)."},
	"coward": {"name": "Runs when it turns", "about": "Jumps out when the flagship drops under 35% hull. The fleet breaks, but the admiral gets away. Kill the engines first to trap them."},
	"iron": {"name": "Iron wall", "about": "The flagship has 25% more shields and hull, and every ship's shields recharge twice as fast."},
	"butcher": {"name": "Butcher", "about": "+15% firepower across the fleet, and the flagship comes at you instead of guarding the orbit."},
	"swarm": {"name": "Swarm doctrine", "about": "Carriers ready squadrons 40% faster and hold 3 more in reserve."},
}

## How an admiral who got away answers the way you beat them (Casper, v0.23.1).
const COUNTERS := {
	"fighters": {"name": "Flak screen", "about": "every ship carries extra flak, and two more gunboats fly escort."},
	"flagship": {"name": "Close escort", "about": "another frigate guards the flagship, and its escorts soak more of the hits."},
	"orbit": {"name": "Orbit denial", "about": "holding orbit takes half as long again."},
	"shield": {"name": "Hardened projector", "about": "the shield projector is twice as tough."},
	"guns": {"name": "Reinforced shields", "about": "every ship has 20% more shields."},
}
## What the Hutts pay for a prisoner (a droid's memory core is worth less).
const RANSOM := 800
const RANSOM_DROID := 450

const BOUNTY := 350          # credits for an admiral killed
const CAPTURE_BOUNTY := 600  # credits for one taken alive (or a droid's memory core)


static func by_id(id: String) -> Dictionary:
	for a in LIST:
		if a.id == id:
			return a
	return {}


static func home_of(pid: String) -> Dictionary:
	for a in LIST:
		if a.home == pid:
			return a
	return {}


static func spares() -> Array:
	return LIST.filter(func(a): return a.home == "")


static func trait_of(id: String) -> Dictionary:
	return TRAITS.get(String(by_id(id).get("trait", "")), {})
