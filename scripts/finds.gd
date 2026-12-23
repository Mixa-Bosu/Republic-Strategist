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
## shown: [kits whose reveal you've seen]}} (saved).
##
## name, full: the two lines under the model. art: whose design it is after.
## tint: its own colour on the reveal and in its glint. kits: [kit, short name].
## deck, room, at, yaw: where the little figure stands, in that deck's space.
const LIST := {
	"9th": {"name": "9th GICC Skin", "full": "General Infantry Combat Corps", "reg": "9", "art": "inksans_fan2166", "tint": "f0607a",
		"kits": [["9_trooper", "Trooper"], ["9_arf", "ARF"]],
		"deck": "hangar", "room": "reactor", "layer": ReactorRoom.LAYER, "at": Vector3(-10.55, 0.152, 20.0), "yaw": 3.6, "tag": "Clone figure"},
}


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
	Game._log("Item unlocked: %s" % LIST[id].name)
	Game.queue_save()
	Game.changed.emit()


## Is the class this skin is for unlocked? The trooper's always is.
static func open(kit: String) -> bool:
	var need := classes(kit)
	return need.is_empty() or need.any(func(c): return Handbooks.known(c))


## The classes any one of which opens it.
static func classes(kit: String) -> Array:
	return Handbooks.KIT_CLASS.get(Bodygroups.base_kit(kit), [])


## The skins you have but haven't been shown yet: [[find, kit], ...].
static func waiting() -> Array:
	var out := []
	for id in Game.finds:
		for k in LIST.get(id, {}).get("kits", []):
			if not k[0] in Game.finds[id].shown and open(String(k[0])):
				out.append([id, String(k[0])])
	return out


static func seen(id: String, kit: String) -> void:
	if found(id) and not kit in Game.finds[id].shown:
		Game.finds[id].shown.append(kit)
		Game.queue_save()


## The look of a skin on a clone with nothing of his own.
static func look(kit: String) -> String:
	return "clone_unassigned:" + Bodygroups.encode(Bodygroups.defaults_for({}, kit))


## A campaign was loaded: what you'd found is open.
static func sync() -> void:
	for id in Game.finds:
		Regiments.meet(String(LIST.get(id, {}).get("reg", "")), true)
