class_name Classes
extends RefCounted
## Clone classes. A clone's class comes from his role in the tracker (no role =
## Infantry). Clones the tracker doesn't know can be given a class in the
## Armoury. Every class has a perk tree of its own: Perks (scripts/perks.gd).
##
## MERGED says where three older classes have gone (riot into Military Police,
## spotter into ARF, recon into sniper); a save, a tracker role or a man who
## still says "riot" is read as Military Police everywhere. Classes.was() knows
## what he was, so he keeps the look he had.

## short, job, icon: how the class menu shows it (Armoury, Classes). base: what
## he has on top of a plain trooper (PLAIN), read by the fights and the menu.
const CLASSES := {
	"infantry": {"name": "Infantry", "role": "", "col": "9fb4d0",
		"about": "Role: frontline\nBonus: fighting side by side",
		"short": "Infantry", "job": "Holds the front line", "icon": "battle/shoot", "base": {}},
	"mp": {"name": "Military Police", "role": "Military Police", "col": "5aa0ff",
		"about": "Role: shield and rear guard\nBonus: stuns droids, holds ground",
		"short": "MP", "job": "Shields and stuns", "icon": "battle/baton", "base": {}},
	"medic": {"name": "Medic", "role": "Medic", "col": "ff7070",
		"about": "Role: healer\nBonus: revives and medkits\nTeam: time to stabilise anyone who goes down, every time",
		"short": "Medic", "job": "Heals, keeps the wounded alive", "icon": "battle/medkit", "base": {}},
	"sniper": {"name": "Sniper", "role": "Sniper", "col": "c8a0ff",
		"about": "Role: marksman and scout\nAim: +12\nRange: 13 tiles\nMove: +1\nOverwatch: moves and shots set it off", "watch": true,
		"short": "Sniper", "job": "Long shots and scouting", "icon": "battle/headshot", "base": {"aim": 12, "range": 4, "move": 1, "weapon": "sniper"}},
	"signaller": {"name": "Signaller", "role": "Signaller", "col": "e9b824", "about": "Role: comms and slicing\nBonus: extra actions for the squad",
		"short": "Signaller", "job": "Gives out actions", "icon": "comm", "base": {}},
	"pilot": {"name": "Pilot", "role": "Pilot", "col": "4f9ae8", "about": "Role: gunship support\nBonus: air strikes",
		"short": "Pilot", "job": "Calls air strikes", "icon": "battle/strafe", "base": {}},
	"ordnance": {"name": "Ordnance Specialist", "role": "Ordnance Specialist", "col": "e0772e", "about": "Role: explosives\nDamage: +1\nBonus: anti-armour",
		"short": "Ordnance", "job": "Blows things up", "icon": "battle/rocket", "base": {"dmg": 1}},
	"heavy": {"name": "Heavy", "role": "Heavy Trooper", "col": "8f9a6a", "about": "Role: rapid fire\nHealth: +2\nDamage: +1\nMove: -1\nBonus: pins droids down",
		"short": "Heavy", "job": "Carries the Z-6", "icon": "battle/z6", "base": {"hp": 2, "dmg": 1, "move": -1}},
	"arc": {"name": "ARC", "role": "ARC Trooper", "col": "d64545", "about": "Role: dual pistols\nHealth: +2\nAim: +5",
		"short": "ARC", "job": "Fights with two pistols", "icon": "battle/pistol", "base": {"hp": 2, "aim": 5}},
	"arf": {"name": "ARF", "role": "ARF Trooper", "col": "b8d36a", "about": "Role: eyes of the squad\nBonus: spots and marks droids\nOverwatch: moves and shots set it off", "watch": true,
		"short": "ARF", "job": "Finds and marks droids", "icon": "eye", "base": {}},
	"barc": {"name": "BARC", "role": "BARC Trooper", "col": "c8643c", "about": "Role: speeder trooper\nMove: +2\nBonus: attacks after moving",
		"short": "BARC", "job": "Hits and runs", "icon": "battle/rungun", "base": {"move": 2}},
	"commando": {"name": "Commando", "role": "Commando", "col": "a58bdc", "about": "Role: special forces\nHealth: +2\nAim: +5",
		"short": "Commando", "job": "Special forces", "icon": "battle/charge", "base": {"hp": 2, "aim": 5}},
}

const ORDER := ["infantry", "mp", "medic", "sniper", "signaller", "pilot", "ordnance", "heavy", "arc", "arf", "barc", "commando"]

## The class that took it in, and what the LEGO tracker calls it.
const MERGED := {
	"riot": {"into": "mp", "role": "Riot Control"},
	"spotter": {"into": "arf", "role": "Spotter"},
	"recon": {"into": "sniper", "role": "Recon"},
}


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
	return CLASSES.get(now(id), CLASSES.infantry)


## The class this one is today ("riot" -> "mp"; the others stay as they are).
static func now(id: String) -> String:
	return String(MERGED[id].into) if MERGED.has(id) else id


## His class: picked in the Armoury (non-tracker clones), else from his role.
static func of(t: Dictionary) -> String:
	return now(named(t))


## The class he had before the merge if it's one of those that went, or "".
static func was(t: Dictionary) -> String:
	var id := named(t)
	return id if MERGED.has(id) else ""


## Which class he looks like: the one he had, for whoever was in one of those
## that went (a riot man keeps his heavy armour, a spotter his binoculars).
static func look(t: Dictionary) -> String:
	var old := was(t)
	return old if old != "" else of(t)


## His trade as the screens show it ("" = infantry): what the tracker calls it,
## or the class that took it in.
static func trade(t: Dictionary) -> String:
	return String(info(of(t)).role) if was(t) != "" else String(t.get("role", ""))


## What his papers say: his role in the tracker or what he was trained as,
## under the name it had then.
static func named(t: Dictionary) -> String:
	var role := String(t.get("role", "")).to_lower()
	if role == "":
		var cls := String(t.get("cls", ""))
		return cls if CLASSES.has(cls) or MERGED.has(cls) else "infantry"
	for list in [CLASSES, MERGED]:
		for id in list:
			if String(list[id].role).to_lower() == role:
				return id
	return "infantry"


## Can the player choose his class? Only if the tracker hasn't given him a role.
static func can_pick(t: Dictionary) -> bool:
	return String(t.get("role", "")) == "" and not t.get("hero", false) and not t.has("fell")
