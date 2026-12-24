class_name CloneNames
extends RefCounted
## What the men from Kamino are called. Casper, Dec 24, on "new guys only have
## a number until that first battle, and then they earn a name": "yes but you
## are forced to name them or you can pick randomly generated". So a new man's
## name is his number (Kamino.fresh_clone), and when he joins the regiment
## (RankRules.join_up) you type him one or roll one: ArmourPick.

const MAX := 14               # letters in a name
const EXTRA := " -'."         # fine in a name, but not a name by themselves
const NOT := "[]{}<>()%\\/|\"`~^*_=+#@$&:;,!?"      # signs the talks, the radio and lists read as something else

const NICKNAMES := ["Brick", "Tally", "Flint", "Echo", "Rivet", "Patch", "Sparks", "Lucky", "Dice", "Ridge",
	"Mosk", "Kestrel", "Bolt", "Grit", "Static", "Tumble", "Quill", "Dex", "Hatch", "Rumble",
	"Vane", "Cinder", "Pebble", "Notch", "Drift", "Scrap", "Haze", "Comet", "Knuckles", "Sprocket",
	"Lantern", "Pilsner", "Gauge", "Burrow", "Swivel", "Moth", "Fable", "Ember", "Tinker",
	"Anvil", "Badger", "Biscuit", "Blinks", "Buckle", "Candle", "Chalk", "Clutch", "Cobble", "Copper",
	"Crank", "Creak", "Dash", "Digger", "Domino", "Dusty", "Early", "Fidget", "Fuse", "Gravel",
	"Gully", "Hinge", "Hobb", "Husky", "Jinx", "Jolt", "Kettle", "Kindle", "Ladder", "Lugs",
	"Magpie", "Marble", "Midge", "Mumbles", "Nettle", "Nickel", "Noodle", "Oakes", "Padlock", "Pepper",
	"Pinch", "Plank", "Pocket", "Pylon", "Ratchet", "Reed", "Riddle", "Rune", "Rusty", "Saddle",
	"Scruff", "Shingle", "Sketch", "Skid", "Slate", "Smudge", "Snare", "Socket", "Spade", "Splinter",
	"Stilts", "Stitch", "Stove", "Sundry", "Tack", "Tango", "Teller", "Thimble", "Thistle", "Ticket",
	"Toggle", "Trench", "Tripwire", "Twitch", "Umber", "Vector", "Waffle", "Walnut", "Whistle", "Wick",
	"Wrench", "Yarrow", "Zipper"]


## A number nobody of yours has.
static func number() -> String:
	var used := {}
	for t in RankRules.men() + RankRules.away() + Game.fallen:
		used[String(t.get("num", ""))] = true
	var num := ""
	while num == "" or used.has(num):
		num = "CT-%04d" % (1000 + randi() % 9000)
	return num


## Still just a number?
static func has_name(t: Dictionary) -> bool:
	return String(t.get("name", "")) != "" and String(t.get("name", "")) != String(t.get("num", ""))


## Everybody whose name you hear aboard, in small letters. but = the man you're
## naming.
static func taken(but := {}) -> Dictionary:
	var out := {}
	for t in RankRules.men() + RankRules.away() + Contacts.waiting() + Game.officers.get("pool", []):
		if not is_same(t, but):
			out[String(t.get("name", "")).to_lower()] = true
	for list in [Cast.CAST, Cast.GUESTS, Cast.BUNK, Cast.STAFF, Cast.ALLIES, Cast.COMMANDERS]:
		for id in list:
			out[Cast.surname(id).to_lower()] = true
	return out


## One off the list that nobody has, alive or dead. not_this = the one you
## have just been offered.
static func roll(not_this := "") -> String:
	var used := taken()
	var pool := NICKNAMES.filter(func(n): return not used.has(n.to_lower()) and n != not_this)
	var fell := Game.fallen.map(func(t): return String(t.get("name", "")))
	var fresh := pool.filter(func(n): return not n in fell)
	if not fresh.is_empty():
		pool = fresh
	if not pool.is_empty():
		return pool.pick_random()
	# (Everybody on the list is aboard: a second Brick is "Brick II".)
	for tail in ["II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X"]:
		pool = NICKNAMES.map(func(n): return "%s %s" % [n, tail]).filter(func(n): return not used.has(n.to_lower()) and n != not_this)
		if not pool.is_empty():
			return pool.pick_random()
	return "Trooper %d" % (100 + randi() % 900)


## What you typed, without what can't stand in a name (the talks and the radio
## read some signs as orders of their own) and no longer than one can be.
static func clean(text: String) -> String:
	var out := ""
	for c in text:
		var u := c.unicode_at(0)
		if u == 0xA0 or u >= 0x2000 and u <= 0x200A or u in [0x202F, 0x205F, 0x3000]:
			c = " "             # (every kind of blank there is, a Japanese keyboard's too)
		if c in NOT or u < 32 or u == 0x7F or u >= 0x200B and u <= 0x200F or u >= 0x2028 and u <= 0x202E or u in [0x2060, 0xFEFF]:
			continue            # (... and the ones nobody can see)
		if c == " " and (out == "" or out.ends_with(" ")):
			continue
		out += c
	return out.left(MAX)


## Why he can't be called that ("" = he can).
static func problem(t: Dictionary, text: String) -> String:
	var n := clean(text).strip_edges()
	if n == "":
		return "Type one or roll one"
	if n.to_lower() == String(t.get("num", "")).to_lower():
		return "That's his number"
	if not Array(n.split("")).any(func(c): return not c in EXTRA):
		return "Type one or roll one"
	return "Taken" if taken(t).has(n.to_lower()) else ""


## From now on he's called that.
static func give(t: Dictionary, text: String) -> void:
	var n := clean(text).strip_edges()
	if n == "" or n == String(t.name):
		return
	for p in Game.promotions:
		if String(p.get("num", "")) == String(t.get("num", "-")) and String(p.name) == String(t.name):
			p.name = n
	if not has_name(t):
		t.hums_as = String(t.name)      # (Voice.of: he still sounds like himself)
	t.name = n
	Game.queue_save()
