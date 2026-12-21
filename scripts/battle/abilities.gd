class_name Abilities
extends RefCounted
## The XCOM-style action bar of a ground battle (Casper, Dec 18):
##   1 Shoot      aim at a droid (or click it), swap targets, click again or FIRE
##   2 Overwatch  a cone: the first enemy who moves inside it gets shot
##   3 Interact   doors, terminals, lockers, captives, consoles
##   4 Utility    one per class (Casper: the grenade goes to infantry)
## Every number a player sees in the bar comes from here or battle.gd.

## cost: actions it takes (2 = the whole turn). uses: per battle (-1 = no limit).
## target: "zone" (a 3x3 you aim), "line" (a strafing run), "ally" (a clone
## you can see, or next to him for "near"), "enemy" (a droid in sight), "self".
const UTIL := {
	"grenade": {"name": "Thermal Detonator", "short": "Detonator", "icon": "grenade", "uses": 1, "cost": 2, "target": "zone", "range": 7.0,
		"dmg": 3, "edge": 2,
		"desc": "Thrown up to 7 tiles. A 3x3 blast: 3 damage in the middle, 2 around it, your own men included. Blows crates and rocks away."},
	"detonators": {"name": "Thermal Detonators", "short": "Detonators", "icon": "grenade", "uses": 2, "cost": 2, "target": "zone", "range": 8.0,
		"dmg": 4, "edge": 3,
		"desc": "Ordnance carries two, and packs them hot: 4 damage in the middle of the 3x3, 3 around it. Thrown up to 8 tiles. Blows cover away."},
	"medkit": {"name": "Medkit", "icon": "medkit", "uses": 3, "cost": 1, "target": "near", "range": 1.5, "heal": 3,
		"desc": "+3 HP to himself or a clone right next to him. Three per battle. Doesn't end his turn."},
	"mark": {"name": "Mark Target", "short": "Mark", "icon": "mark", "uses": -1, "cost": 1, "target": "enemy", "range": 14.0,
		"desc": "Macrobinoculars on a droid he can see: the squad gets +15 aim and +15 crit chance against it until your next turn. Doesn't end his turn."},
	"pistol": {"name": "Sidearm", "icon": "pistol", "uses": -1, "cost": 1, "target": "enemy", "range": 7.0, "dmg": 2,
		"desc": "A DC-17 hand blaster: 2 damage, deadly up close, poor past 5 tiles. Doesn't end his turn."},
	"rally": {"name": "Rally", "icon": "rally", "uses": 1, "cost": 1, "target": "ally", "range": 10.0,
		"desc": "Comms up: a clone he can see who has already acted gets one more action. Once per battle."},
	"stun": {"name": "Stun Shot", "short": "Stun", "icon": "stun", "uses": 2, "cost": 2, "target": "enemy", "range": 7.0,
		"desc": "A stun round. If it hits, the droid locks up and skips its next turn (and is easier to hit). Two per battle."},
	"shield": {"name": "Shield Up", "short": "Shield", "icon": "shield", "uses": -1, "cost": 2, "target": "self",
		"desc": "Riot shield planted: full cover from every side until his next turn. Ends his turn."},
	"sprint": {"name": "Sprint", "icon": "sprint", "uses": 1, "cost": 0, "target": "self",
		"desc": "+1 action this turn, free. Once per battle."},
	"strafe": {"name": "LAAT Strafing Run", "short": "LAAT Run", "icon": "strafe", "uses": 1, "cost": 2, "target": "line", "dmg": 3,
		"desc": "He talks a gunship onto a line of 5 tiles across the field: 3 damage to everyone on it. Once per battle, and not while they hold the sky."},
	"force": {"name": "Force Push", "short": "Push", "icon": "force", "uses": 2, "cost": 1, "target": "enemy", "range": 4.0, "dmg": 2,
		"desc": "2 damage to a droid within 4 tiles, and it skips its next turn. Never misses."},
}

## Each class's utility (Casper, Dec 18: infantry gets the grenade, the rest
## as proposed). Jedi (look "jedi") get the Force push.
const FOR_CLASS := {
	"infantry": "grenade", "ordnance": "detonators", "medic": "medkit", "spotter": "mark", "sniper": "pistol",
	"signaller": "rally", "mp": "stun", "riot": "shield", "recon": "sprint", "arf": "sprint", "barc": "sprint",
	"pilot": "strafe", "arc": "grenade", "commando": "grenade",
}

## Slicing locked doors and taking over turrets: Signallers, and anyone the
## tracker calls a slicer, engineer or tech.
static func can_slice(t: Dictionary) -> bool:
	if Classes.of(t) == "signaller":
		return true
	var role := String(t.get("role", "")).to_lower()
	return "slicer" in role or "engineer" in role or "tech" in role


static func for_trooper(t: Dictionary) -> String:
	if String(t.get("look", "")) == "jedi":
		return "force"
	return String(FOR_CLASS.get(Classes.of(t), "grenade"))


static func info(id: String) -> Dictionary:
	return UTIL.get(id, {})


## Overwatch cone by weapon: half-angle in degrees and reach (x his range).
const CONE := {"rifle": [20.0, 0.75], "sniper": [12.0, 1.0], "pistol": [22.0, 0.75]}
## Casper, Dec 21: "make the overwatch cones considerably smaller for those
## not recon or spotter or anything like that". The scouts keep the wide
## watch (80 degrees, their whole range); so does a gun turret, which can't
## move. Everyone else, droids too, watches a narrow lane.
const CONE_WIDE := [40.0, 1.0]
const SCOUTS := ["recon", "spotter", "arf", "barc"]


## The cone a unit watches: [half-angle in degrees, reach as a share of his range].
static func cone(u: Dictionary) -> Array:
	var t: Dictionary = u.get("t", {})
	if u.get("turret", false) or (not t.get("droid", false) and Classes.of(t) in SCOUTS):
		return CONE_WIDE
	return CONE.get(String(u.get("weapon", "rifle")), CONE.rifle)


## The 3x3 a grenade lands on.
static func blast_cells(c: Vector2i) -> Array:
	var out := []
	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			out.append(c + Vector2i(dx, dy))
	return out


## The 5 tiles a strafing run covers: across the field (the gunship comes in
## from the flank, along a row).
static func strafe_cells(c: Vector2i) -> Array:
	var out := []
	for dx in range(-2, 3):
		out.append(c + Vector2i(dx, 0))
	return out
