class_name Trophies
extends RefCounted
## What you've won in the war and hung up on the tool board in the hangar
## (TrophyWall shows it, TrophyDesk is you in front of it).
##
## Most of it goes by what the campaign knows anyway. What kinds of droid your men
## have destroyed is counted here, in the fights you command and win (fought).
##
## Game.story.trophies = {got {piece: the turn it came, 0 if nobody wrote it down},
##   n {kind of droid: how many, "ground": fights won down there}, fresh [pieces nobody has said a word about]}

## Everything there is. line: what its tag says ("%d" is a number it's won with).
const LIST := {
	"nameplate": {"title": "Emberwake's old name plate", "line": "Ship recovered over Kuat"},
	"photo": {"title": "Photo from Cold Store Nine", "line": "General Renn captured"},
	"form": {"title": "Cold store form", "line": "Signed: General Renn"},
	"badge_77": {"line": "Home regiment"},
	"badge_496": {"line": "Met on %s"},
	"badge_38": {"line": "Met on %s"},
	"badge_91": {"line": "Met on %s"},
	"badge_100": {"line": "Met on %s"},
	"badge_50": {"line": "Met on %s"},
	"badge_83": {"line": "Met on Christophsis"},
	"e5s": {"title": "E-5s sniper rifle", "line": "First sharpshooter droid destroyed"},
	"b2": {"title": "Super battle droid chest plate", "line": "First one destroyed"},
	"commander": {"title": "Droid commander's head", "line": "First one destroyed"},
	"b1": {"title": "Battle droid head", "line": "First boarding"},
	"e5": {"title": "E-5 blaster", "line": "First ground fight"},
	"key": {"title": "Shutdown key", "line": "On loan from the 496th"},
	"b1_arm": {"title": "Battle droid arm", "line": "Droids destroyed: 100"},
	"droideka": {"title": "Droideka head", "line": "Droidekas destroyed: 3"},
	"commando": {"title": "Commando droid head", "line": "First one destroyed"},
	"tactical": {"title": "Tactical droid head", "line": "First one destroyed"},
	"droideka_leg": {"title": "Droideka leg", "line": "First one destroyed"},
	"blade": {"title": "Vibrosword", "line": "First commando droid with a sword destroyed"},
	"mug": {"title": "Enamel mug", "line": "Owner: unknown"},
	"dice": {"title": "Dice", "line": "Card games won: 5"},
	"tin": {"title": "Tin of washers", "line": "First card game won"},
	"note": {"title": "Score slip", "line": "First round at the firing range"},
}
const DROIDS := 100               ## for the arm
const LATER := 8                  ## with so many up there somebody has left his tools on the shelf
const TOOLS := ["thermos", "toolbox", "rag", "spanner"]
const FROM_START := ["badge_77", "mug"]


static func state() -> Dictionary:
	if not Game.story.get("trophies") is Dictionary:
		Game.story.trophies = {}
	var s: Dictionary = Game.story.trophies
	for k in {"got": {}, "n": {}, "fresh": []}:
		if not s.has(k):
			s[k] = [] if k == "fresh" else {}
	return s


static func has(id: String) -> bool:
	return id in FROM_START or (state().got as Dictionary).has(id)


## The turn it came, 0 when nobody wrote it down.
static func turn(id: String) -> int:
	return int((state().got as Dictionary).get(id, 0))


## All that's up there, the figures you've found ("fig_9th") and the tools among it.
static func all() -> Array:
	var out := FROM_START + (state().got as Dictionary).keys()
	if out.size() >= LATER:
		out += TOOLS
	return out


## Its tag: [what it is, the one thing to know about it]. Nothing for the tools.
static func words(id: String) -> Array:
	var title := ""
	var line := ""
	if id.begins_with("fig_"):
		var f: Dictionary = Finds.LIST.get(id.trim_prefix("fig_"), {})
		title = "%s figure" % String(f.get("name", "")).trim_suffix(" Skin")
		line = "Found aboard"
	elif LIST.has(id):
		title = String(LIST[id].get("title", ""))
		line = LIST[id].line
		if id.begins_with("badge_"):
			var reg := id.trim_prefix("badge_")
			title = Regiments.title(reg)
			if line.contains("%s"):
				line = line % (Beside.world_name(reg) if reg != "496" else String(Game.planets.get(Soi.WORLD, {}).get("name", "Mygeeto")))
	if title == "":
		return []
	var n := turn(id)
	return [title, "%s, turn %d" % [line, n] if n > 0 else line]


# ================================================================ what's been won

## Hang up what has been won since. quiet: a campaign has just been loaded, nobody
## is surprised by any of it. One from before there was a board gets all it has
## anything on record for.
static func sync(quiet := false) -> void:
	if not Game.phase in ["tutorial", "travel", "campaign"]:
		return
	var old := quiet and not Game.story.get("trophies") is Dictionary
	var s := state()
	for id: String in LIST:
		if has(id) or not _won(id, old):
			continue
		_hang(s, id, _when(id, quiet), quiet)
	for id: String in Game.finds:
		if not (s.got as Dictionary).has("fig_" + id) and Finds.LIST.has(id):
			s.got["fig_" + id] = int(Game.finds[id].get("turn", 0))      # (your own business: nobody remarks on it)


static func _hang(s: Dictionary, id: String, when: int, quiet: bool) -> void:
	s.got[id] = when
	if not quiet:
		(s.fresh as Array).append(id)
		Game.queue_save()


static func _won(id: String, old: bool) -> bool:
	var f := Game.flags
	match id:
		"badge_83":
			return Cast.miasma_met()
		"nameplate":
			return Emberwake.ours()
		"photo":
			return Cold.over()
		"form":
			return Cold.told()
		"key":
			return String((Game.sides.get("soi", {}) as Dictionary).get("step", "")) == "done"
		"b1":
			return int(f.get("boardings", 0)) > 0
		"e5":
			return count(["ground"]) > 0 or old and int(f.get("fights", 0)) > 0
		"b1_arm":
			return old and kills() >= DROIDS        # (only a fight adds to them: fought)
		"commander":
			return count(["oom"]) > 0
		"tactical":
			return count(["tactical"]) > 0 or Game.generals_down.has("tx94") \
				or _step("50") == "done" and not (Game.contacts.get("50", {}) as Dictionary).get("next_door", false)
		"b2":
			return count(["b2", "rocket"]) > 0
		"commando":
			return count(["commando", "blade"]) > 0
		"blade":
			return count(["blade"]) > 0
		"droideka_leg":
			return count(["droideka"]) > 0
		"droideka":
			return count(["droideka"]) >= 3
		"e5s":
			return count(["sharp"]) > 0
		"tin":
			return int((Game.story.get("cards", {}) as Dictionary).get("won", 0)) > 0
		"dice":
			return int((Game.story.get("cards", {}) as Dictionary).get("won", 0)) >= 5
		"note":
			return int((Game.story.get("range", {}) as Dictionary).get("rounds", 0)) > 0
	return id.begins_with("badge_") and bool(f.get(Regiments.STORY.get(id.trim_prefix("badge_"), ""), false))


static func _side(reg: String) -> Dictionary:
	return Game.sides.get(String((Beside.FIGHTS.get(reg, {}) as Dictionary).get("key", "beside_" + reg)), {})


static func _step(reg: String) -> String:
	return String(_side(reg).get("step", ""))


## When that was: what the campaign knows, else now. In one that was won before
## anybody counted there's only what it knows.
static func _when(id: String, quiet: bool) -> int:
	var t := 0
	match id:
		"photo", "form":
			t = int((Game.sides.get("cold", {}) as Dictionary).get("home_turn", 0))
		"key", "badge_496":
			t = int((Game.sides.get("soi", {}) as Dictionary).get("home_turn", 0))
		"badge_83":
			t = int(Game.flags.get("lift_turn", 0))
		_:
			if id.begins_with("badge_"):
				t = int(_side(id.trim_prefix("badge_")).get("home_turn", 0))
	return t if t > 0 or quiet else Game.turn


## How many of these kinds your men have destroyed.
static func count(kinds: Array) -> int:
	var n: Dictionary = state().n
	return kinds.reduce(func(a: int, k: String) -> int: return a + int(n.get(k, 0)), 0)


## All the droids on everybody's service record, the fallen too.
static func kills() -> int:
	var n := 0
	for t: Dictionary in Game.fallen:
		n += int(Game.record_of(t).kills)
	for a: Dictionary in Game.armies:
		if a.get("faction") == Game.REPUBLIC:
			for sq: Dictionary in a.get("squads", []):
				for t: Dictionary in sq.get("troopers", []):
					n += int(Game.record_of(t).kills)
	return n


## A fight you commanded is over and on everybody's record. What lies there when
## you hold the field is yours to take home.
static func fought(units: Array, won: bool, ground: bool) -> void:
	if not won:
		return
	var s := state()
	for k: String in units.map(kind_of) + (["ground"] if ground else []):
		if k != "":
			s.n[k] = int(s.n.get(k, 0)) + 1
	if not has("b1_arm") and kills() >= DROIDS:
		_hang(s, "b1_arm", Game.turn, false)
	sync()


## What a droid that's down counts as, "" when it doesn't.
static func kind_of(u: Dictionary) -> String:
	var t: Dictionary = u.get("t", {})
	if u.get("side") != Game.CIS or int(u.get("hp", 0)) > 0 or u.get("turret", false) or u.get("thing", false) or not t.get("droid", false) \
			or t.get("hutt", false) or t.get("pirate", false):
		return ""
	if t.get("boss", false):
		return "tactical" if t.get("general", "") == "tx94" else ""
	var k := DroidRig.kind_for(t)
	if k == "b1" and String(t.get("rank", "private")) != "private":
		return "oom"
	return "b1" if k == "radio" else k


# ================================================================ trying it out

## The developer menu: "all", "none", or "more": the next one.
static func try_out(what: String) -> void:
	var s := state()
	var every: Array = LIST.keys().filter(func(id: String) -> bool: return not id in FROM_START)
	match what:
		"all":
			for id: String in every:
				if not has(id):
					s.got[id] = maxi(1, Game.turn - every.size() + every.find(id))
		"none":
			s.got = {}
			s.n = {}
			s.fresh = []
		"more":
			for id: String in every:
				if not has(id):
					_hang(s, id, Game.turn, false)
					break
	Game.queue_save()
