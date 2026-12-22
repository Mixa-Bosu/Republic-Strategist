class_name Classes
extends RefCounted
## Clone classes (Casper, round 15). A clone's class comes from his role in
## the tracker (no role = Infantry). Clones the tracker doesn't know can be
## given a class in the Armoury. Every class has a perk tree of its own since
## Dec 22: Perks (scripts/perks.gd).

const CLASSES := {
	"infantry": {"name": "Infantry", "role": "", "col": "9fb4d0",
		"about": "The backbone of the army. Steady men who fight best side by side."},
	"mp": {"name": "Military Police", "role": "Military Police", "col": "5aa0ff",
		"about": "Keeps order behind the lines, and holds them when the droids come."},
	"medic": {"name": "Medic", "role": "Medic", "col": "ff7070",
		"about": "Patches clones up in the fight and keeps them alive after it."},
	"spotter": {"name": "Spotter", "role": "Spotter", "col": "6fd07a",
		"about": "Macrobinoculars up, calling targets for the whole squad."},
	"sniper": {"name": "Sniper", "role": "Sniper", "col": "c8a0ff",
		"about": "Long rifle, long range. +12 aim and 13 tiles of reach."},
	"signaller": {"name": "Signaller", "role": "Signaller", "col": "e9b824", "about": "Comms and slicing. Gets the best out of the others, and out of droid terminals."},
	"recon": {"name": "Recon", "role": "Recon", "col": "8fd0c8", "about": "Scouts ahead, quick and quiet. +2 move."},
	"pilot": {"name": "Pilot", "role": "Pilot", "col": "4f9ae8", "about": "Flies the gunships. On the ground he has one on call."},
	"riot": {"name": "Riot Control", "role": "Riot Control", "col": "7f8ea6", "about": "Shield up front. Draws the fire so nobody else has to take it."},
	"ordnance": {"name": "Ordnance Specialist", "role": "Ordnance Specialist", "col": "e0772e", "about": "Explosives. +1 damage, and answers to anything armoured."},
	"arc": {"name": "ARC", "role": "ARC Trooper", "col": "d64545", "about": "Two pistols and no patience. +2 health, +5 aim."},
	"arf": {"name": "ARF", "role": "ARF Trooper", "col": "b8d36a", "about": "Eyes in the field. Sees droids first and makes them easy to hit."},
	"barc": {"name": "BARC", "role": "BARC Trooper", "col": "c8643c", "about": "Speeder trooper. +2 move, and hits hardest on the run."},
	"commando": {"name": "Commando", "role": "Commando", "col": "a58bdc", "about": "Special forces. Works alone, breaks things. +2 health, +5 aim."},
}

const ORDER := ["infantry", "mp", "medic", "spotter", "sniper", "signaller", "recon", "pilot", "riot",
	"ordnance", "arc", "arf", "barc", "commando"]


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
