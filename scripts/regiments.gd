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
## the Sharpshooter, the 341st and the 83rd Contagion Company are skins you
## find aboard instead (Finds).

const START := ["", "unassigned", "77"]
const STAND_IN := "77"
const HOME := "77"          ## the regiment your own men join (RankRules.join_up)
const STORY := {"496": "496th", "38": "38th", "91": "91st", "100": "100th", "50": "50th"}   # regiment -> the Game.flags key its story sets


## Nothing in the story opens these yet: the 83rd's part is Casper's to write.
## Until then only the dev menu does.
const TO_COME := ["83"]


## A regiment's name as every screen shows it, in full (Casper, Dec 23).
static func title(reg: String) -> String:
	return String({"": "Auto", "unassigned": "Plain armour"}.get(reg, Bodygroups.REGS.get(reg, {}).get("name", reg)))


## The same the way a man says it out loud: "the 38th". For spoken lines only.
static func said(reg: String) -> String:
	return String(Bodygroups.REGS[reg].said)


## The regiment he's in, whatever armour he wears: "Unassigned" until he
## joins the 77th, his old one's name if he came over from it.
static func his(t: Dictionary) -> String:
	return "Unassigned" if RankRules.unassigned(t) else title(String(t.get("from", HOME)))


static func unlocked(reg: String) -> bool:
	return reg in START or Game.armour_open.has(reg)


## You've met them: their armour is in the lockers from now on.
static func meet(reg: String, quiet := false) -> void:
	if unlocked(reg) or not Bodygroups.REGS.has(reg):
		return
	Game.armour_open[reg] = Game.turn
	if not quiet:
		Game._log("Armour unlocked: %s" % title(reg), "armour_open", {"reg": said(reg)})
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


# ================================================================ a man's first armour

## What he can choose from when he joins the regiment: the 77th's, plain, and
## every other regiment's you have unlocked, as long as it comes in his class.
static func choices(t: Dictionary) -> Array:
	var out := [HOME, "unassigned"]
	for reg in Bodygroups.REGIMENTS:
		if reg != "" and not reg in out and unlocked(reg):
			out.append(reg)
	return out.filter(func(reg): return reg == "unassigned" or Bodygroups.reg_of(Bodygroups.kit_of(dressed(t, reg))) == reg)


## The same man in this regiment's armour, to look at.
static func dressed(t: Dictionary, reg: String) -> Dictionary:
	var then := t.duplicate()
	_put_on(then, reg)
	return then


## He wears this regiment's armour, his class's of it from now on. Attachments
## stay what they were.
static func dress(t: Dictionary, reg: String) -> void:
	GearShop.issue(t)
	_put_on(t, reg)
	t.erase("new_armour")
	Game.queue_save()


static func _put_on(t: Dictionary, reg: String) -> void:
	var body: Dictionary = t.get("body", {}).duplicate()
	body.erase("armour")
	body.erase("marks")
	t.body = body
	t.reg = reg
	if Bodygroups.regiment_of(t) != reg:      # (his company is set to another one: this is for him alone)
		var base := String(Bodygroups.CLASS_KIT.get(Classes.look(t), "trooper"))
		body.armour = base if reg == "unassigned" else "%s_%s" % [reg, base]


## Is there armour you haven't unlocked yet? (A secret isn't let on about.)
static func any_locked() -> bool:
	return Bodygroups.REGS.keys().any(func(r): return not unlocked(r) and not r in TO_COME and not Bodygroups.REGS[r].has("find"))


## A campaign was loaded: open what its story has already earned.
static func sync() -> void:
	for reg in STORY:
		# (Four of them have a commander now who sends it when he trusts you.)
		if Game.flags.get(STORY[reg], false) and not Contacts.holds_armour(reg):
			meet(reg, true)


# ================================================================ armour that left the game

## The 327th's, the 212th's and the 5th Fleet's armour left the game (Casper,
## Dec 23: "I don't want the other packs in the game"). Whoever wore it in an
## older save wears the 77th's of the same class, which is what he looked like
## anyway while they were locked. Works on the save before anything reads it.
const GONE := ["327", "212", "5"]
const GONE_KITS := {"kco": "trooper", "bly": "trooper", "commander": "trooper"}


## Which pieces a save knows. 2 (v0.146): the strap across the chest is one of
## its own. Before that the bandolier was all there was: who has it gets the
## strap with it (Casper: "the strap going across them should also be present
## as well as the single strap"). 3 (v0.178): a rider goes with only the strap
## across (Casper, Dec 25: "The BARC only needs the strap that goes across"),
## and Bell with only the bandolier his launcher hangs on. (What a man had in
## his locker stays there.)
const PIECES := 3


static func carry_over(data: Dictionary) -> void:
	for company in data.get("regiments", {}):
		if String(data.regiments[company]) in GONE:
			data.regiments[company] = STAND_IN
	for reg in GONE:
		data.get("armour_open", {}).erase(reg)
	var knows := int(data.get("pieces", 1))
	_redress(data, knows < 2)
	if knows < 3:
		_one_strap(data)


## One strap for the riders and for Bell, wherever they are in the save.
static func _one_strap(what: Variant) -> void:
	for w in (what if what is Array else what.values()):
		if w is Array or w is Dictionary:
			_one_strap(w)
	if not (what is Dictionary and what.has("rank") and what.get("body") is Dictionary):
		return
	var body: Dictionary = what.body
	if String(what.get("cast", "")) == "torque":
		body.erase("cross")
	elif body.get("straps", false) and body.get("cross", "cross" in what.get("locker", ["cross"])) and _rides(what):
		body.erase("straps")


static func _rides(t: Dictionary) -> bool:
	var kit := String(t.body.get("armour", ""))
	return kit.ends_with("barc") if kit != "" else Classes.look(t) == "barc"


## Every trooper in the save, wherever he is kept (armies, the dock, the
## fallen, a battle that was left running): he is what has a rank and a body
## or a regiment.
static func _redress(what: Variant, strap := false) -> void:
	if what is Array:
		for w in what:
			if w is Array or w is Dictionary:
				_redress(w, strap)
	elif what is Dictionary:
		if what.has("rank"):
			if String(what.get("reg", "")) in GONE:
				what.reg = STAND_IN
			if what.get("look", "") is String and String(what.get("look", "")).begins_with("clone_"):
				what.look = ""      # (the 327th's own specialist models, before v0.25)
			if what.get("body") is Dictionary:
				_new_body(what.body, String(what.get("cast", "")) != "")
			if what.get("owned") is Array and "sash" in what.owned:
				what.owned.erase("sash")          # (what he had bought, GearShop)
				if not "straps" in what.owned:
					what.owned.append("straps")
			if strap:
				for his in [what.get("owned"), what.get("locker")]:
					if his is Array and "straps" in his and not "cross" in his:
						his.append("cross")
				if what.get("body") is Dictionary and what.body.has("straps"):
					what.body.cross = what.body.straps      # (off too, if he took the bandolier off)
		for k in what:
			if what[k] is Array or what[k] is Dictionary:
				_redress(what[k], strap)


static func _new_body(body: Dictionary, story: bool) -> void:
	if body.has("sash"):                  # the 327th's bandolier is the standard one now, our own
		if body.sash:
			body.straps = true
		body.erase("sash")
	var kit := String(body.get("armour", ""))
	if not kit.get_slice("_", 0) in GONE or not "_" in kit:
		return
	var base := kit.get_slice("_", 1)
	if story:                             # a story clone goes back to his own, paint and all
		body.erase("armour")
		body.erase("marks")
		return
	body.armour = "%s_%s" % [STAND_IN, GONE_KITS.get(base, base)]
	if not String(body.get("marks", "none")) in ["none", "medic", "arc"]:
		body.erase("marks")               # a paint of theirs the 77th doesn't have
