class_name DefenceTiers
extends RefCounted
## Separatist world defences (Casper, v0.22 space overhaul): every droid world
## is Loose, Medium or Heavy, and its guard fleet is rolled from that.
##
##   Loose  - recently captured, or its fleet was drawn away to prepare an
##            offensive. Intel and scouting are how you find these.
##   Medium - the usual: worlds far from their core that need time to stock
##            up, or worlds still building up.
##   Heavy  - the Separatist core worlds and Dooku's fortresses. Up to six
##            capital ships; a fight there can run six hours.
##
## Static helpers only (no Game autoload here, so --script tests can load it).

const TIERS := {
	"loose": {"name": "Loose defences", "short": "Loose", "col": Color("6fd18b"),
		"about": "Thinly guarded: maybe a capital ship (1 in 4), often one frigate, and some small fry.",
		"hold": 2700.0, "length": "about 1-2 hours"},
	"medium": {"name": "Medium defences", "short": "Medium", "col": Color("e9b824"),
		"about": "At least one capital ship (up to three), usually frigates, and plenty of small fry.",
		"hold": 4500.0, "length": "about 2-3 hours"},
	"heavy": {"name": "Heavy defences", "short": "Heavy", "col": Color("ff5a4a"),
		"about": "A fortress fleet: up to six capital ships around a flagship, a planetary shield and reinforcements on call.",
		"hold": 7200.0, "length": "up to 6 hours"},
}

## Why a world is at its tier (shown once you have the intel).
const REASONS := {
	"captured": "Recently captured: they haven't dug in yet.",
	"drawn_away": "Their fleet was drawn away to prepare an offensive.",
	"thin": "Still being fortified: most of its fleet hasn't arrived.",
	"frontier": "A frontier post: the Separatists haven't dug in this close to your lines yet.",
	"far": "Far from the Separatist core: slow to stock up.",
	"building": "In the middle of building up its defences.",
	"core": "A Separatist core world: they will not give it up easily.",
	"fortress": "One of Count Dooku's fortress worlds.",
}

## Ship pools per class. Capitals: Providence carriers (and the big flagships
## at heavy worlds); frigates: Munificents and Recusants; small fry: droid
## gunboats and fighter wings.
const CAPITALS := ["providence"]
const MEDIUMS := ["munificent", "munificent", "recusant"]
const SMALL := ["vulture", "vulture", "trifighter", "hyena", "gunboat"]


static func info(tier: String) -> Dictionary:
	return TIERS.get(tier, TIERS.medium)


## Seconds the attacker must hold orbit alone to win it.
static func hold_seconds(tier: String) -> float:
	return float(TIERS.get(tier, {}).get("hold", 1800.0))


## A guard fleet for a world of this tier: [{kind, flag?}]. `core` picks the
## Lucrehulk as flagship (core worlds), `fortress` the Subjugator.
## `extra` (difficulty) adds or removes ships: -1 on Acolyte, +1 on Lord.
static func roll_fleet(tier: String, core: bool, fortress: bool, extra: int = 0) -> Array:
	var out := []
	var caps := 0
	var meds := 0
	var small := 0
	match tier:
		"loose":
			caps = 1 if randf() < 0.25 else 0
			meds = 1 if randf() < 0.6 else 0
			small = 2 + randi() % 3
			if caps == 0 and meds == 0:
				small += 1
		"heavy":
			caps = 4 + randi() % 3
			meds = 2 + randi() % 3
			small = 5 + randi() % 4
		_:
			var r := randf()
			caps = 1 if r < 0.4 else (2 if r < 0.8 else 3)
			meds = (1 + randi() % 2) if randf() < 0.75 else 0
			small = 3 + randi() % 3
	if extra != 0:
		small = maxi(1, small + extra)
		if tier == "heavy":
			caps = clampi(caps + extra, 3, 6)
		elif tier == "medium":
			caps = clampi(caps + (extra if extra > 0 else 0), 1, 3)
			meds = maxi(0, meds + extra)
	# The flagship: the biggest ship there.
	if tier == "heavy" and caps > 0:
		out.append({"kind": "lucrehulk" if core else ("subjugator" if fortress else "providence"), "flag": true})
		caps -= 1
	for i in caps:
		out.append({"kind": CAPITALS[randi() % CAPITALS.size()]})
	for i in meds:
		out.append({"kind": MEDIUMS[randi() % MEDIUMS.size()]})
	for i in small:
		out.append({"kind": SMALL[randi() % SMALL.size()]})
	if not out.is_empty() and not out.any(func(e): return e.get("flag", false)):
		# No heavy flagship: the biggest ship leads (if it's more than small fry).
		for e in out:
			if e.kind in CAPITALS or e.kind in MEDIUMS:
				e.flag = true
				break
	return out


## A planetary shield guards the landing zone: always on heavy worlds, half
## the time on medium ones, never on loose ones.
static func roll_shield(tier: String) -> bool:
	match tier:
		"heavy":
			return true
		"medium":
			return randf() < 0.5
	return false
