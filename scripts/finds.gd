class_name Finds
extends RefCounted
## Secrets hidden round the ship (Casper, Dec 23: "add it in the game as an
## easter egg you can find in the hub somewhere", and "a system where if you
## find that easter egg it will have the model spin around on your screen in
## the middle and show a little like 'item unlocked'").
##
##   hidden   a little thing stands somewhere aboard the Mixoo-1 (FindProp).
##            Nothing in the game points at it: it only glints now and then,
##            and it has no tag until you stand over it and look at it
##   take     E: it's yours for this campaign, and its armour is in the
##            lockers with everything else you've unlocked (Regiments)
##   reveal   each skin of it turns on its own in the middle of the screen
##            (UnlockReveal). A skin for a class you haven't unlocked waits,
##            locked in the Armoury too, and gets its own reveal the day you do
##            (Casper: "you can't unlock the skin for a class without
##            unlocking the class first")
##
## Another secret needs a line in LIST and what it opens: armour is a line in
## Bodygroups.REGS with "find" set to its id. State: Game.finds {id: {turn,
## shown: [kits whose reveal you've seen], held: true once you've seen that
## all of it still waits for its class}} (saved).
##
## name, full: the two lines under the model. art: whose design it is after.
## tint: its own colour on the reveal and in its glint. kits: [kit, short name].
## deck, room, at, yaw: where the little figure stands, in that deck's space
## ("hub" is the main deck, its rooms are RoomDressing's: annex, med, mess).
## spot: the same in words, for the developer menu. reach: how near you have to
## be to take it, for one that somebody may stand in front of (else REACH).
const LIST := {
	"9th": {"name": "9th GICC Skin", "full": "General Infantry Combat Corps", "reg": "9", "art": "inksans_fan2166", "tint": "f0607a",
		"kits": [["9_trooper", "Trooper"], ["9_arf", "ARF"]],
		"deck": "hangar", "room": "reactor", "layer": ReactorRoom.LAYER, "at": Vector3(-10.55, 0.152, ReactorRoom.Z.x + 10.6), "yaw": 3.6, "tag": "Clone figure",
		"spot": "reactor room, on the foot of the generator in the far left corner"},
	"sharp": {"name": "Sharpshooter Skin", "full": "Clone sniper", "reg": "sharp", "art": "@SmacksArt", "tint": "d9a6d6",
		"kits": [["sharp_trooper", "Sniper"]],
		"deck": "hub", "room": "annex", "layer": RoomDressing.ANNEX_LAYER, "at": Vector3(6.6, 2.11, 14.38), "yaw": 3.93, "reach": 3.2, "tag": "Clone figure",
		"spot": "locker room, up on the lockers in the far corner"},
	"341st": {"name": "341st Skin", "full": "Motorised Vehicle Battalion", "reg": "341", "art": "@SmacksArt", "tint": "45c4b8",
		"kits": [["341_trooper", "Trooper"]],
		"deck": "hub", "room": "med", "layer": RoomDressing.ANNEX_LAYER, "at": Vector3(5.105, 0.91, 19.79), "yaw": -1.75, "tag": "Clone figure",
		"spot": "medbay, at the end of the row of jars on the counter"},
	"contagion": {"name": "83rd Contagion Company Skin", "full": "Chemical warfare trooper", "reg": "contagion", "tint": "c4505c",
		"kits": [["contagion_trooper", "Trooper"]],
		"deck": "hangar", "room": "root", "layer": 1, "at": Vector3(15.99, 1.094, -22.94), "yaw": -1.75, "tag": "Clone figure",
		"spot": "hangar, on top of the fuel drums aft on the starboard side"},
}

const REACH := 2.1

## The developer menu's "Highlight the hiding spots": a beam and a name on every
## spot, through the walls, found or not (command_room._mark_spots).
static var marked := false


static func found(id: String) -> bool:
	return Game.finds.has(id)


## Still waiting to be found: for the command room to put out.
static func hidden() -> Array:
	return LIST.keys().filter(func(id): return not found(id))


## Picked up.
static func take(id: String) -> void:
	if found(id) or not LIST.has(id):
		return
	Game.finds[id] = {"turn": Game.turn, "shown": []}
	Regiments.meet(String(LIST[id].get("reg", "")), true)
	Game._log("Item found: %s" % LIST[id].name)
	Game.queue_save()
	Game.changed.emit()


## Is the class this skin is for unlocked? The trooper's always is.
static func open(kit: String) -> bool:
	var need := classes(kit)
	return need.is_empty() or need.any(func(c): return Handbooks.known(c))


## The classes any one of which opens it.
static func classes(kit: String) -> Array:
	return Handbooks.kit_classes(kit)


## The skins you have but haven't been shown yet: [[find, kit], ...]. One
## that is all for a class you don't have yet is shown once as it is, locked,
## so that you know what you've picked up, and again when it opens.
static func waiting() -> Array:
	var out := []
	for id in Game.finds:
		var kits: Array = LIST.get(id, {}).get("kits", [])
		for k in kits:
			if not k[0] in Game.finds[id].shown and open(String(k[0])):
				out.append([id, String(k[0])])
		if not kits.is_empty() and not Game.finds[id].get("held", false) and not kits.any(func(k): return open(String(k[0]))):
			out.append([id, String(kits[0][0])])
	return out


static func seen(id: String, kit: String) -> void:
	if not found(id):
		return
	if not open(kit):
		Game.finds[id].held = true
	elif not kit in Game.finds[id].shown:
		Game.finds[id].shown.append(kit)
	Game.queue_save()


## The room it's in, off its spot: "Reactor room".
static func room_of(id: String) -> String:
	var r := String(LIST[id].spot).get_slice(",", 0)
	return r.left(1).to_upper() + r.substr(1)


## Hidden again, as if you'd never picked it up (the developer menu).
static func hide_again(id: String) -> void:
	Game.finds.erase(id)
	Game.armour_open.erase(String(LIST[id].get("reg", "")))
	Game.changed.emit()


## The look of a skin on a clone with nothing of his own.
static func look(kit: String) -> String:
	return "clone_unassigned:" + Bodygroups.encode(Bodygroups.defaults_for({}, kit))


## A campaign was loaded: what you'd found is open.
static func sync() -> void:
	for id in Game.finds:
		Regiments.meet(String(LIST.get(id, {}).get("reg", "")), true)
