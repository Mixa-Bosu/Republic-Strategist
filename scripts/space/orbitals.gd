class_name Orbitals
extends RefCounted
## Orbital defences (Casper, space overhaul part 4): "for defence platforms
## make it something you build like how you can add structures to planets...
## the same kind of vibe for the defence side of the house, but it costs
## supplies and credits."
##
## Every world of yours has ORBIT SLOTS next to its surface slots. What you
## build there fights in the space battle when the world is attacked, with or
## without ships of yours in orbit. Separatist worlds roll theirs from their
## defence tier. Models: "Star Wars: Package 1" by Daniel (CC BY).
##
## Static helpers only (no Game autoload here).

const SLOTS := 4

## What you can build. unit = its kind in the battle (space_combat.SHIPS).
## needs = the research perk that unlocks it ("" = from the start).
## minutes = assembly time: it can't fight until the crews are done.
const TYPES := {
	"sat": {"name": "Defence satellites", "unit": "sat", "cost": 160, "supplies": 15, "upkeep": 1, "minutes": 20, "needs": "",
		"role": "Anti-fighter screen",
		"about": "Three LD-12 laser satellites. Quick guns that track fighters, bombers and gunboats. Light against big ships."},
	"mines": {"name": "Laser minefield", "unit": "mines", "cost": 140, "supplies": 15, "upkeep": 1, "minutes": 20, "needs": "",
		"role": "Forward mines",
		"about": "Six cannon mines sown across the approach. Whatever closes with them gets chewed up, but they don't last under fire."},
	"ionmines": {"name": "Ion minefield", "unit": "ionmines", "cost": 200, "supplies": 20, "upkeep": 1, "minutes": 30, "needs": "orb_ion",
		"role": "Shield strippers",
		"about": "Four ion mines. They can't scratch a hull, but they strip shields three times as fast as guns, so everything behind them hits bare metal."},
	"platform": {"name": "Gun platform", "unit": "platform", "cost": 380, "supplies": 40, "upkeep": 3, "minutes": 60, "needs": "orb_platform",
		"role": "Heavy guns",
		"about": "A shielded gun emplacement with twin heavy cannon towers. It holds your orbit against frigates and capital ships."},
	"comsat": {"name": "Fire-control relay", "unit": "comsat", "cost": 220, "supplies": 20, "upkeep": 2, "minutes": 30, "needs": "orb_relay", "one": true,
		"role": "Targeting satellite",
		"about": "Every ship and platform of yours over this world does 15% more damage while it lives. Unarmed and fragile. One per world."},
}
const ORDER := ["sat", "mines", "ionmines", "platform", "comsat"]
## The ones that can kill a ship on their own (a world with any of these
## ready fights back even with no fleet of yours in orbit).
const ARMED := ["sat", "mines", "platform"]
## Things a world can have that you don't build in an orbit slot.
const OTHER_NAMES := {"ioncannon": "Planetary ion cannon"}

const SCRAP_BACK := 0.5         # supplies back when you take one down
const REPAIR_PER_STEP := 0.1    # hull a damaged one gets back every war step
const ARMOUR := 0.3             # research (reinforced platforms): hull and shields
const RELAY_BONUS := 0.15       # the fire-control relay
const ION_EVERY := 240.0        # seconds between a planetary ion cannon's shots
const ION_FIRST := 150.0        # ... and before its first
const ION_STUN := 60.0          # seconds the ship it hits is dead in space
const ION_HARD := 0.5           # ion-hardened circuits: half the stun, keeps half her shields

## Where each kind sits in the battle (the defender holds the bottom of the
## map, the orbit zone is around 1500, 1660). The n-th of a kind takes the
## n-th spot. Mines go out front, guns ring the orbit, the relay hides behind.
const SPOTS := {
	"platform": [Vector2(1050, 1470), Vector2(1950, 1470), Vector2(1500, 1290), Vector2(1500, 1800)],
	"sat": [Vector2(1260, 1300), Vector2(1740, 1300), Vector2(960, 1680), Vector2(2040, 1680)],
	"mines": [Vector2(1500, 1040), Vector2(1080, 1120), Vector2(1920, 1120), Vector2(1500, 1220)],
	"ionmines": [Vector2(1290, 1150), Vector2(1710, 1150), Vector2(880, 1280), Vector2(2120, 1280)],
	"comsat": [Vector2(1500, 1890), Vector2(1250, 1900), Vector2(1750, 1900), Vector2(1500, 1820)],
	"ioncannon": [Vector2(1040, 1950), Vector2(1960, 1950)],
	"battery": [Vector2(700, 1750), Vector2(1100, 1750), Vector2(1900, 1750), Vector2(2300, 1750)],
}


static func info(kind: String) -> Dictionary:
	return TYPES.get(kind, {})


static func spot(kind: String, n: int) -> Vector2:
	var list: Array = SPOTS.get(kind, SPOTS.platform)
	return list[n % list.size()] + Vector2(0, 46.0 * (n / list.size()))


## An empty set of slots.
static func fresh() -> Array:
	var out := []
	for i in SLOTS:
		out.append({})
	return out


## What a Separatist world of this tier has in orbit: [{kind}] (their own
## builds of the same things). Loose worlds have nothing (v0.30 balance: the
## first worlds you can take must stay takeable), medium ones a satellite
## ring or a minefield and now and then a platform, heavy ones a ring of
## platforms. Core and fortress worlds also get a planetary ion cannon.
static func roll_enemy(tier: String, core: bool, fortress: bool, extra: int = 0) -> Array:
	var out := []
	match tier:
		"loose":
			pass
		"heavy":
			out.append({"kind": "platform"})
			out.append({"kind": "platform"})
			if core:
				out.append({"kind": "platform"})
			out.append({"kind": "sat"})
			out.append({"kind": "mines"})
			if core or randf() < 0.5:
				out.append({"kind": "ionmines"})
			if core or fortress:
				out.append({"kind": "comsat"})
				out.append({"kind": "ioncannon"})
		_:
			if randf() < 0.55:
				out.append({"kind": "sat"})
			if randf() < 0.35:
				out.append({"kind": "mines"})
			if randf() < 0.2:
				out.append({"kind": "platform"})
			if randf() < 0.15:
				out.append({"kind": "ionmines"})
	if extra > 0 and tier != "loose":
		out.append({"kind": "mines" if tier == "medium" else "platform"})
	elif extra < 0 and out.size() > 1:
		out.pop_back()
	return out


## "2 gun platforms, defence satellites, laser minefield" for a planet panel.
static func describe(list: Array, names: Dictionary) -> String:
	var counts := {}
	var order := []
	for o in list:
		var k: String = o.get("kind", "")
		if k == "":
			continue
		if not counts.has(k):
			order.append(k)
		counts[k] = int(counts.get(k, 0)) + 1
	var parts := []
	for k in order:
		var nm: String = String(names.get(k, TYPES.get(k, {}).get("name", OTHER_NAMES.get(k, k)))).to_lower()
		parts.append(nm if counts[k] == 1 else "%d × %s" % [counts[k], nm])
	return ", ".join(parts)
