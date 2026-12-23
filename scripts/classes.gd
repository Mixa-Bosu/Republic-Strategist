class_name Classes
extends RefCounted
## Clone classes (Casper, round 15). A clone's class comes from his role in
## the tracker (no role = Infantry). Clones the tracker doesn't know can be
## given a class in the Armoury. Every class has a perk tree of its own since
## Dec 22: Perks (scripts/perks.gd).

## short, job, icon: how the class menu shows it (Armoury, Classes). base: what
## he has on top of a plain trooper (PLAIN), read by the fights and the menu.
const CLASSES := {
	"infantry": {"name": "Infantry", "role": "", "col": "9fb4d0",
		"about": "Role: frontline\nBonus: fighting side by side",
		"short": "Infantry", "job": "Holds the front line", "icon": "battle/shoot", "base": {}},
	"mp": {"name": "Military Police", "role": "Military Police", "col": "5aa0ff",
		"about": "Role: rear guard\nBonus: holding ground",
		"short": "MP", "job": "Guards and stuns", "icon": "battle/baton", "base": {}},
	"medic": {"name": "Medic", "role": "Medic", "col": "ff7070",
		"about": "Role: healer\nBonus: revives and medkits",
		"short": "Medic", "job": "Heals and revives", "icon": "battle/medkit", "base": {}},
	"spotter": {"name": "Spotter", "role": "Spotter", "col": "6fd07a",
		"about": "Role: spotter\nBonus: marks targets for the squad",
		"short": "Spotter", "job": "Marks targets", "icon": "battle/mark", "base": {}},
	"sniper": {"name": "Sniper", "role": "Sniper", "col": "c8a0ff",
		"about": "Role: marksman\nAim: +12\nRange: 13 tiles",
		"short": "Sniper", "job": "Long shots", "icon": "battle/headshot", "base": {"aim": 12, "range": 4, "weapon": "sniper"}},
	"signaller": {"name": "Signaller", "role": "Signaller", "col": "e9b824", "about": "Role: comms and slicing\nBonus: extra actions for the squad",
		"short": "Signaller", "job": "Gives out actions", "icon": "comm", "base": {}},
	"recon": {"name": "Recon", "role": "Recon", "col": "8fd0c8", "about": "Role: scout\nMove: +2",
		"short": "Recon", "job": "Scouts ahead", "icon": "battle/sprint", "base": {"move": 2}},
	"pilot": {"name": "Pilot", "role": "Pilot", "col": "4f9ae8", "about": "Role: gunship support\nBonus: air strikes",
		"short": "Pilot", "job": "Calls air strikes", "icon": "battle/strafe", "base": {}},
	"riot": {"name": "Riot Control", "role": "Riot Control", "col": "7f8ea6", "about": "Role: shield\nBonus: draws fire",
		"short": "Riot", "job": "Shields the squad", "icon": "battle/shield", "base": {}},
	"ordnance": {"name": "Ordnance Specialist", "role": "Ordnance Specialist", "col": "e0772e", "about": "Role: explosives\nDamage: +1\nBonus: anti-armour",
		"short": "Ordnance", "job": "Blows things up", "icon": "battle/rocket", "base": {"dmg": 1}},
	"arc": {"name": "ARC", "role": "ARC Trooper", "col": "d64545", "about": "Role: dual pistols\nHealth: +2\nAim: +5",
		"short": "ARC", "job": "Fights with two pistols", "icon": "battle/pistol", "base": {"hp": 2, "aim": 5}},
	"arf": {"name": "ARF", "role": "ARF Trooper", "col": "b8d36a", "about": "Role: recon\nBonus: spots and marks droids",
		"short": "ARF", "job": "Finds and marks droids", "icon": "eye", "base": {}},
	"barc": {"name": "BARC", "role": "BARC Trooper", "col": "c8643c", "about": "Role: speeder trooper\nMove: +2\nBonus: attacks after moving",
		"short": "BARC", "job": "Hits and runs", "icon": "battle/rungun", "base": {"move": 2}},
	"commando": {"name": "Commando", "role": "Commando", "col": "a58bdc", "about": "Role: special forces\nHealth: +2\nAim: +5",
		"short": "Commando", "job": "Special forces", "icon": "battle/charge", "base": {"hp": 2, "aim": 5}},
}

const ORDER := ["infantry", "mp", "medic", "spotter", "sniper", "signaller", "recon", "pilot", "riot",
	"ordnance", "arc", "arf", "barc", "commando"]


const PLAIN := {"hp": 5, "aim": 0, "move": 5, "range": 9, "dmg": 2, "weapon": "rifle"}


## A private of this class in a fight: {hp, aim (on top of every clone's), move,
## range, dmg, weapon}.
static func stats(id: String) -> Dictionary:
	var out := PLAIN.duplicate()
	var base: Dictionary = info(id).base
	for k in base:
		out[k] = base[k] if k == "weapon" else out[k] + base[k]
	return out


static func info(id: String) -> Dictionary:
	return CLASSES.get(id, CLASSES.infantry)


## His class: picked in the Armoury (non-tracker clones), else from his role.
static func of(t: Dictionary) -> String:
	var role := String(t.get("role", ""))
	if role == "" and CLASSES.has(String(t.get("cls", ""))):
		return String(t.cls)
	for id in CLASSES:
		if role != "" and String(CLASSES[id].role).to_lower() == role.to_lower():
			return id
	return "infantry"


## Can the player choose his class? Only if the tracker hasn't given him a role.
static func can_pick(t: Dictionary) -> bool:
	return String(t.get("role", "")) == "" and not t.get("hero", false) and not t.has("fell")
