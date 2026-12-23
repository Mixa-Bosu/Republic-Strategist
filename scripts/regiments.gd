class_name Regiments
extends RefCounted
## Whose armour is in the lockers (Casper, Dec 22: "in the armoury you have
## only unlocked the regular 77th armour or plain armour, and nothing else
## yet, when you meet the other regiments you can unlock other armour").
##
## START is there from the first day: plain armour and the 77th's, every
## class of both. Any other regiment's comes the day you meet it: the story
## calls Regiments.meet("496"). Which ones are open lives in Game.armour_open
## (saved: regiment -> the turn you met it).
##
## A clone who should wear a locked regiment (picked by hand in an older save,
## his company's setting, a tracker unit with its number in the name) wears
## the 77th's version of the same kit instead: an ARC stays an ARC. What was
## picked for him stays saved, so he has it back the day you meet them.
##
## A new regiment: its line in Bodygroups.REGS and REGIMENTS, its sheets, and
## a Regiments.meet() where the story introduces it. STORY is for campaigns
## saved after that point in the story, from before the lock. The 9th GICC,
## the Sharpshooter and the 341st are skins you find aboard instead (Finds).

const START := ["", "unassigned", "77"]
const STAND_IN := "77"
const STORY := {"496": "496th", "38": "38th", "91": "91st", "100": "100th", "50": "50th"}   # regiment -> the Game.flags key its story sets


static func unlocked(reg: String) -> bool:
	return reg in START or Game.armour_open.has(reg)


## You've met them: their armour is in the lockers from now on.
static func meet(reg: String, quiet := false) -> void:
	if unlocked(reg) or not Bodygroups.REGS.has(reg):
		return
	Game.armour_open[reg] = Game.turn
	if not quiet:
		var short := String(Bodygroups.REGS[reg].short)
		Game._log("Armour unlocked: %s" % short, "armour_open", {"reg": short})
	Game.queue_save()
	Game.changed.emit()


## The regiment he wears: his own once it's unlocked, else the 77th.
static func worn(reg: String) -> String:
	return reg if unlocked(reg) else STAND_IN


## A kit he may wear: this one, or the 77th's of the same class.
static func kit(id: String) -> String:
	if unlocked(Bodygroups.reg_of(id)):
		return id
	var same := "%s_%s" % [STAND_IN, Bodygroups.base_kit(id)]
	return same if Bodygroups.kits().has(same) else STAND_IN + "_trooper"


## Is there armour you haven't unlocked yet? (A secret isn't let on about.)
static func any_locked() -> bool:
	return Bodygroups.REGS.keys().any(func(r): return not unlocked(r) and not Bodygroups.REGS[r].has("find"))


## A campaign was loaded: open what its story has already earned, and move
## Kamino's clones out of the 5th Fleet's blue (they were ordered for
## Dawnbreaker Company, which is the 77th's since Dec 20).
static func sync() -> void:
	for reg in STORY:
		# (Four of them have a commander now who sends it when he trusts you.)
		if Game.flags.get(STORY[reg], false) and not Contacts.holds_armour(reg):
			meet(reg, true)
	for t in _kamino_clones():
		if String(t.get("reg", "")) == "5":
			t.reg = "77"


static func _kamino_clones() -> Array:
	var out := Game.fallen.filter(func(t): return t.get("kamino", false))
	for a in Game.armies:
		for sq in a.get("squads", []):
			out.append_array(sq.troopers.filter(func(t): return t.get("kamino", false)))
	return out
