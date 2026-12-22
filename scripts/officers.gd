class_name Officers
extends RefCounted
## Officers you recruit (Casper, Dec 22): "I want you to be able to recruit
## officers, these guys follow the officer ranks, you can have 1 officer every
## 32 soldiers", and "Officers can fight on the ground if they wanted to."
##
## Every RankRules.MEN_PER_OFFICER soldiers open a post. High Command puts
## three men up for it, each with his own way of doing things (STYLES), and
## you take one (the Ranks page at the Squad management terminal). His style
## helps every man of the ship he is aboard, fighting or not, and gives him an
## order he can shout once a battle when he leads on the ground. A captain's
## help counts double.
##
## Officers who came with the story don't take a post. They have a style too
## (STORY), and so do the officers of an old save or the LEGO tracker (theirs
## goes by their number).
##
## State: Game.officers {pool: [three men], seen: posts you've been told of}.
## On the man himself: officer = true (recruited), style.

const COST := 200                    # credits

## ship = what his ship's men get from him, order = what he can shout
## (Abilities.UTIL), shout = that in a few words. The numbers are AIM, BLEED,
## CHEAPER and XP under here.
const STYLES := {
	"bold": {"name": "Bold", "icon": "battle/order_charge", "order": "order_charge",
		"about": "Hits first and hits hard.", "ship": "+%d aim for his ship's men when they attack",
		"shout": "One more move and +10 aim for everyone"},
	"careful": {"name": "Careful", "icon": "battle/order_dig", "order": "order_dig",
		"about": "Wants every man home for supper.", "ship": "His ship's men take %d turn longer to bleed out",
		"shout": "The enemy gets -15 aim for a turn"},
	"thrifty": {"name": "Thrifty", "icon": "battle/order_kit", "order": "order_kit",
		"about": "Knows a man in every supply depot.", "ship": "Clones from Kamino cost %d supplies less",
		"shout": "One more of everything they carry"},
	"teacher": {"name": "Teacher", "icon": "battle/order_watch", "order": "order_watch",
		"about": "Goes over every fight twice.", "ship": "+%d XP a fight for his ship's men",
		"shout": "Everyone goes on overwatch, even after firing"},
}
const AIM := 5
const BLEED := 1
const CHEAPER := 3
const XP := 1
const AMOUNT := {"bold": AIM, "careful": BLEED, "thrifty": CHEAPER, "teacher": XP}

## Officers of the story: placeholders, for Casper to pick.
const STORY := {"looker": "bold", "uro": "teacher", "minks": "careful", "rook": "bold"}

const NAMES := ["Strake", "Calder", "Vantage", "Rourke", "Brace", "Latch", "Warden", "Sable", "Keel", "Torrin", "Corvo", "Ledger",
	"Cutter", "Merit", "Harrow", "Stoic", "Pace", "Beacon", "Tenor", "Foley", "Mantle", "Osier", "Quarto", "Vigil"]


static func state() -> Dictionary:
	if not Game.officers.has("pool"):
		Game.officers = {"pool": [], "seen": 0}
	return Game.officers


## Tracker campaigns have their own officers: your real ones.
static func used() -> bool:
	return not Game.json_led


# ================================================================ posts

## The men who count towards a post: everyone of yours who isn't an officer.
static func soldiers() -> int:
	return (RankRules.men() + RankRules.away()).filter(func(t): return RankRules.limited(t) and not RankRules.is_officer(t)).size()


static func recruited() -> Array:
	return (RankRules.men() + RankRules.away()).filter(func(t): return t.get("officer", false))


static func posts() -> int:
	return soldiers() / RankRules.MEN_PER_OFFICER


static func open_posts() -> int:
	return maxi(0, posts() - recruited().size()) if used() else 0


## How many more soldiers until the next post opens.
static func short_of_next() -> int:
	return (maxi(posts(), recruited().size()) + 1) * RankRules.MEN_PER_OFFICER - soldiers()


## Every turn: High Command says so once when a post opens.
static func tick() -> void:
	if not used() or Game.phase != "campaign":
		return
	var s := state()
	if posts() > int(s.get("seen", 0)):
		s.seen = posts()
		if open_posts() > 0:
			Game._report("You have %d soldiers: High Command has an officer for you. Pick one at the Squad management terminal in the hangar." % soldiers(), "officer_post", {"n": soldiers()})


# ================================================================ recruiting

## The three who are up for it, each with another style. They wait until you
## have picked one; the next post brings three new ones.
static func pool() -> Array:
	var s := state()
	if s.pool.is_empty():
		var styles := STYLES.keys()
		styles.shuffle()
		var used_names := {}
		for t in RankRules.men() + RankRules.away() + Game.fallen:
			used_names[String(t.get("name", ""))] = true
		var names := NAMES.filter(func(n): return not used_names.has(n))
		names.shuffle()
		for i in 3:
			var num := "CC-%04d" % (1000 + randi() % 9000)
			s.pool.append({"name": names[i] if i < names.size() else num, "num": num, "rank": String(RankRules.OFFICERS[0]), "role": "",
				"cls": "infantry", "reg": "77", "officer": true, "style": styles[i], "uid": -5001 - i})
	return s.pool


## Why he can't come aboard this ship now ("" = he can).
static func problem(a: Dictionary) -> String:
	if not used():
		return "Your officers come from the tracker."
	if open_posts() <= 0:
		return "One officer for every %d soldiers. You need %d more." % [RankRules.MEN_PER_OFFICER, short_of_next()]
	if a.is_empty() or not Game.armies.any(func(o): return is_same(o, a)):
		return "There's no ship for him to come to."
	if a.has("ship") and Game.army_size(a) + 1 > Game.ship_capacity(a):
		return "%s is full." % a.name
	if int(Game.credits[Game.REPUBLIC]) < COST:
		return "It costs %d credits. You have %d." % [COST, int(Game.credits[Game.REPUBLIC])]
	return ""


## The ship he'd come aboard: this one, or the first of yours with a berth.
static func ship_for(a: Dictionary, all: Array) -> Dictionary:
	for o in [a] + all:
		if not o.is_empty() and o.has("ship") and Game.army_size(o) < Game.ship_capacity(o):
			return o
	return a


## He's yours, and waits in the ship's reserves. "" = done.
static func recruit(t: Dictionary, a: Dictionary) -> String:
	var why := problem(a)
	if why != "":
		return why
	if not pool().any(func(o): return is_same(o, t)):
		return "He's been posted somewhere else."
	Game.econ.spend(COST, 0)
	state().pool = []
	t.erase("uid")
	var sq: Dictionary = Game.reserves_of(a)
	sq.troopers.append(t)
	Game._tag(sq)
	Game._reserves_last(a)
	Game._log("2nd Lt %s reports aboard %s." % [t.name, a.name])
	Game.queue_save()
	Game.changed.emit()
	return ""


# ================================================================ style

static func style(t: Dictionary) -> String:
	if not RankRules.is_officer(t) or t.get("droid", false):
		return ""
	var s := String(t.get("style", STORY.get(String(t.get("cast", "")), "")))
	return s if STYLES.has(s) else String(STYLES.keys()[absi(int(t.get("uid", 0))) % STYLES.size()])


static func info(id: String) -> Dictionary:
	return STYLES.get(id, {})


## How much his help counts: a captain's double.
static func weight(t: Dictionary) -> int:
	return 2 if Ranks.order(String(t.rank)) <= Ranks.order("captain") else 1


## "+5 aim for his ship's men when they attack", with a captain's numbers for a captain.
static func ship_words(t: Dictionary) -> String:
	var id := style(t)
	if id == "":
		return ""
	var n: int = AMOUNT[id] * weight(t)
	var out: String = STYLES[id].ship % n
	return out.replace("%d turn longer" % n, "%d turns longer" % n) if n != 1 else out


## The officers aboard who can do their job.
static func aboard(a: Dictionary) -> Array:
	var out := []
	for sq in a.get("squads", []):
		for t in sq.troopers:
			if style(t) != "" and not t.get("wounded", false) and not t.get("hero", false):
				out.append(t)
	return out


## What this ship's men get from her officers of one style. Two of a kind
## don't add up: the better one counts.
static func bonus(a: Dictionary, id: String) -> int:
	var n := 0
	for t in aboard(a):
		if style(t) == id:
			n = maxi(n, int(AMOUNT[id]) * weight(t))
	return n


## Supplies off every clone you order, wherever he serves.
static func cheaper() -> int:
	var n := 0
	for a in Game.armies:
		if a.faction == Game.REPUBLIC:
			n = maxi(n, bonus(a, "thrifty"))
	return n
