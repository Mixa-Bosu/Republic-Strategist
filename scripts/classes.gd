class_name Classes
extends RefCounted
## Clone classes and their perk trees (Casper, round 15).
## A clone's class comes from his role in the tracker (no role = Infantry).
## Clones the tracker doesn't know can be given a class in the Armoury.
## Every rank from Lance Corporal up earns one perk point; perks in a tree
## unlock in order (1 -> 2 -> 3). Three perks per class for now.
##
## Only five classes have perk trees so far. The others are listed (and the
## Classes tab shows them) but their trees come later: Signaller, Recon,
## Pilot, Riot Control, Ordnance Specialist, ARC, ARF, BARC, Commando.

const READY := ["infantry", "mp", "medic", "spotter", "sniper"]

const CLASSES := {
	"infantry": {"name": "Infantry", "role": "", "col": "9fb4d0",
		"about": "The backbone of the GAR. A rifle, a squad, and a job to do.",
		"perks": [
			{"id": "inf_drilled", "name": "Drilled", "desc": "+1 HP. Kamino's training sticks."},
			{"id": "inf_shoulder", "name": "Shoulder to Shoulder", "desc": "+10% aim while another clone stands right next to him."},
			{"id": "inf_hold", "name": "Hold the Line", "desc": "The first time he'd go down in a battle, he stays up with 1 HP instead."},
		]},
	"mp": {"name": "Military Police", "role": "Military Police", "col": "5aa0ff",
		"about": "Keeps order behind the lines, and holds them when the droids come.",
		"perks": [
			{"id": "mp_steadfast", "name": "Steadfast", "desc": "+50% HP when defending one of your worlds instead of going on siege."},
			{"id": "mp_cq", "name": "Close Quarters", "desc": "+25% damage against droids within 4 tiles. (Urban maps will count too, once we have them.)"},
			{"id": "mp_home", "name": "Home Territory", "desc": "On defence: +3 tiles of range. He knows the lay of the land. (Bigger detection range once fog of war arrives.)"},
		]},
	"medic": {"name": "Medic", "role": "Medic", "col": "ff7070",
		"about": "Patches clones up mid-fight with the Heal button. Keeps the death odds down.",
		"perks": [
			{"id": "medic_stim", "name": "Field Stim", "desc": "Carries one stim per battle: his first heal gives 3 extra HP, even past full health."},
			{"id": "medic_guardian", "name": "Not on My Watch", "desc": "The first clone of his squad who would die after a battle is only wounded instead."},
			{"id": "medic_prep", "name": "Pre-Battle Check-Up", "desc": "Everyone deployed with him goes into battle with +1 HP, and takes 1 turn longer to bleed out."},
		]},
	"spotter": {"name": "Spotter", "role": "Spotter", "col": "6fd07a",
		"about": "Macrobinoculars up, calling targets for the squad.",
		"perks": [
			{"id": "spot_mark", "name": "Target Marked", "desc": "Clones get +10% aim against any droid the spotter can see."},
			{"id": "spot_range", "name": "Range Finder", "desc": "While he's standing, the squad loses no aim to distance."},
			{"id": "spot_barrage", "name": "Forward Observer", "desc": "On a siege landing he calls in your ships first: 3 orbital hits on the droids before the fight starts."},
		]},
	"sniper": {"name": "Sniper", "role": "Sniper", "col": "c8a0ff",
		"about": "Long rifle, long range. +12% aim and 13 tiles of reach.",
		"perks": [
			{"id": "snip_steady", "name": "Steady Aim", "desc": "+15% aim if he hasn't moved this turn."},
			{"id": "snip_deadeye", "name": "Deadeye", "desc": "Every hit has a 25% chance to do double damage."},
			{"id": "snip_ghost", "name": "Ghost", "desc": "Droids 8 or more tiles away get -20% aim against him."},
		]},
	# Trees coming later (Casper: "we will support all those ones later").
	"signaller": {"name": "Signaller", "role": "Signaller", "col": "e9b824", "about": "Comms and coordination.", "perks": []},
	"recon": {"name": "Recon", "role": "Recon", "col": "8fd0c8", "about": "Scouts ahead. +2 move.", "perks": []},
	"pilot": {"name": "Pilot", "role": "Pilot", "col": "4f9ae8", "about": "Flies the gunships and fighters.", "perks": []},
	"riot": {"name": "Riot Control", "role": "Riot Control", "col": "7f8ea6", "about": "Shields up, batons out.", "perks": []},
	"ordnance": {"name": "Ordnance Specialist", "role": "Ordnance Specialist", "col": "e0772e", "about": "Explosives. +1 damage.", "perks": []},
	"arc": {"name": "ARC", "role": "ARC Trooper", "col": "d64545", "about": "Advanced Recon Commandos. +2 HP, +5% aim.", "perks": []},
	"arf": {"name": "ARF", "role": "ARF Trooper", "col": "b8d36a", "about": "Advanced Recon Force. Eyes in the field.", "perks": []},
	"barc": {"name": "BARC", "role": "BARC Trooper", "col": "c8643c", "about": "Speeder bike troopers. +2 move.", "perks": []},
	"commando": {"name": "Commando", "role": "Commando", "col": "a58bdc", "about": "Special forces. +2 HP, +5% aim.", "perks": []},
}

const ORDER := ["infantry", "mp", "medic", "spotter", "sniper", "signaller", "recon", "pilot", "riot",
	"ordnance", "arc", "arf", "barc", "commando"]

## The rank each perk slot needs (one perk per rank).
const PERK_RANKS := ["lance", "corporal", "sergeant"]


static func info(id: String) -> Dictionary:
	return CLASSES.get(id, CLASSES.infantry)


static func is_ready(id: String) -> bool:
	return READY.has(id)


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


## Perk points: one for each rank from Lance Corporal up (max 3 for now).
static func points(t: Dictionary) -> int:
	var order := Ranks.order(String(t.get("rank", "private")))
	var n := 0
	for r in PERK_RANKS:
		if order <= Ranks.order(r):
			n += 1
	return n


## Perks he has unlocked (ids). Cleared if his class changes.
static func owned(t: Dictionary) -> Array:
	var cls := of(t)
	var out := []
	for p in t.get("perks", []):
		if String(p).begins_with(_prefix(cls)):
			out.append(p)
	return out


static func _prefix(cls: String) -> String:
	var perks: Array = info(cls).perks
	return "" if perks.is_empty() else String(perks[0].id).get_slice("_", 0) + "_"


static func has(t: Dictionary, perk_id: String) -> bool:
	return t.get("perks", []).has(perk_id) and owned(t).has(perk_id)


## Slot i: "owned", "open" (can unlock now), "rank" (needs a higher rank),
## "locked" (unlock the one before first) or "none" (no tree yet).
static func state(t: Dictionary, i: int) -> String:
	var perks: Array = info(of(t)).perks
	if i >= perks.size():
		return "none"
	var have := owned(t)
	if have.has(perks[i].id):
		return "owned"
	if i > have.size():
		return "locked"
	if points(t) <= have.size():
		return "rank"
	return "open"


static func unlock(t: Dictionary, i: int) -> bool:
	if state(t, i) != "open":
		return false
	if not t.has("perks"):
		t.perks = []
	t.perks.append(info(of(t)).perks[i].id)
	return true


## Perks waiting to be picked (for the "!" on Armoury cards).
static func unspent(t: Dictionary) -> int:
	if not is_ready(of(t)) or t.has("fell"):
		return 0
	return maxi(0, mini(points(t), info(of(t)).perks.size()) - owned(t).size())
