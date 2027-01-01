class_name Wings
extends RefCounted
## Your own fighter in the campaign: Hunker gives her to you after the first
## world you take after Anaxes and teaches you to fly her, once. From then on
## you go up on Commander Minks's orders, with a clone pilot of yours on your
## wing or alone, and spend credits on her at the terminal on the catwalk. All
## of it is there to be left alone: nothing in the campaign waits for it.
##
## Game.sides.wings = {
##   gift       "" | "ready" he has something to show you | "told"
##   lesson     he has taught you
##   had        the worlds that were yours when this began
##   mate       uid of who flies with you (0 = nobody)
##   up         {guns, engine, shields, hull, racks}: 0 to 3
##   coat       which paint (COATS)
##   hurt       the turn she flies again, after she was shot down
##   soot       [turn, 0 to 1]: how she looked when you brought her home
##   order      {kind, level, turn, seed}: what Minks wants, or {}
##   next, last the turn he asks again, and what he asked for last
##   flown, won, kills, downs, best (the ring course, seconds)
## }

const LESSON := "lesson"
const LATER := 2                       ## turns to mend her
const LASTS := 8                       ## turns an order stands
const KINDS := {
	"scouts": {"name": "Droid scouts", "goal": "Neutralise all hostiles", "todo": "Intercept droid scouts", "pay": 70, "icon": "target"},
	"posts": {"name": "Listening posts", "goal": "Destroy listening posts: 3", "todo": "Destroy listening posts", "pay": 90, "icon": "comm"},
	"courier": {"name": "Droid courier", "goal": "Shoot out engines: 2", "todo": "Stop droid courier", "pay": 80, "icon": "ship"},
	"course": {"name": "Ring course", "goal": "Fly through rings", "pay": 0, "icon": "flag"},
	"lesson": {"name": "Flying lesson", "goal": "Fly with Hunker", "pay": 0, "icon": "person"},
}
const RAISE := 15                      ## more for each step harder
const INTEL := 25                      ## what a courier or the posts tell you about one Separatist world

const PARTS := ["guns", "engine", "shields", "hull", "racks"]
const UPGRADES := {
	"guns": {"name": "Guns", "icon": "target", "cost": [120, 220, 360], "rows": [["Damage", "damage", "%"], ["Cooling", "cooling", "%"]]},
	"engine": {"name": "Engines", "icon": "ff", "cost": [110, 210, 340], "rows": [["Speed", "speed", "%"], ["Boost", "boost", "%"]]},
	"shields": {"name": "Shields", "icon": "shield", "cost": [130, 240, 380], "rows": [["Shields", "shield", ""]]},
	"hull": {"name": "Hull", "icon": "wrench", "cost": [100, 190, 310], "rows": [["Hull", "hull", ""]]},
	"racks": {"name": "Torpedo racks", "icon": "bomb", "cost": [140, 250, 390], "rows": [["Torpedoes", "torpedoes", ""]]},
}
const LEVELS := {
	"damage": [1.0, 1.35, 1.7, 2.0], "cooling": [1.0, 1.15, 1.3, 1.5],
	"speed": [1.0, 1.06, 1.12, 1.18], "boost": [1.0, 1.2, 1.45, 1.75],
	"shield": [100, 130, 165, 205], "hull": [100, 125, 155, 190], "torpedoes": [4, 5, 6, 8],
}
const OF := {"damage": "guns", "cooling": "guns", "speed": "engine", "boost": "engine", "shield": "shields", "hull": "hull", "torpedoes": "racks"}
## Her painted panels.
const COATS := {
	"": {"name": "Red", "col": null, "cost": 0},
	"gold": {"name": "Gold", "col": Color("b98a22"), "cost": 40},
	"blue": {"name": "Blue", "col": Color("23508f"), "cost": 40},
	"green": {"name": "Green", "col": Color("4a5d2c"), "cost": 40},
	"white": {"name": "Bare white", "col": Color("b9bcbd"), "cost": 40},
	"black": {"name": "Black", "col": Color("17181b"), "cost": 40},
}
const SPOKEN := "77_pilot"


static func state() -> Dictionary:
	if not Game.sides.has("wings"):
		Game.sides.wings = {"gift": "", "lesson": false, "mate": 0, "up": {}, "coat": "", "hurt": 0, "order": {}, "next": 0, "last": "", "flown": 0, "won": 0, "kills": 0, "downs": 0, "best": 0.0}
	return Game.sides.wings


## He has her ready and hasn't shown you yet.
static func offered() -> bool:
	return String(state().get("gift", "")) == "ready"


static func given() -> void:
	state().gift = "told"
	Game.queue_save()
	Game.changed.emit()


## Is she yours?
static func yours() -> bool:
	return Game.sides.has("wings") and String(state().get("gift", "")) == "told"


static func taught() -> bool:
	return yours() and bool(state().get("lesson", false))


# ================================================================ the clock

## With the war's clock and after every war step (SideStories.tick).
static func tick() -> void:
	if Game.phase != "campaign" or Game.game_over != "" or Prologue.active():
		return
	var s := state()
	if not s.has("had"):
		s.had = _worlds()
	match String(s.gift):
		"":
			if not freed().is_empty() and _hunker_free():
				s.gift = "ready"
				Game._log("Sgt. Hunker wants you in the hangar, sir. He won't say why. He's humming.", "wings_gift", {})
				Game.changed.emit()
		"told":
			_orders()


static func _worlds() -> Array:
	return Game.planets.keys().filter(func(pid): return Game.planets[pid].owner == Game.REPUBLIC and not Game.is_station(pid))


## The worlds taken since then.
static func freed() -> Array:
	var had: Array = state().get("had", [])
	return _worlds().filter(func(pid): return not had.has(pid))


static func _hunker_free() -> bool:
	return not Cast.gone("hunker") and not Game.cast_wounded("hunker") and not Envoy.away("hunker") and Cast.known("hunker")


static func _orders() -> void:
	var s := state()
	if not bool(s.lesson):
		return
	var o: Dictionary = s.order
	if not o.is_empty():
		if Game.turn > int(o.turn) + LASTS:
			s.order = {}
			s.next = Game.turn + 2
		return
	if Game.turn < int(s.next) or problem() != "":
		return
	var can := ["scouts", "posts", "courier"].filter(func(k): return k != String(s.last))
	var kind: String = "scouts" if String(s.last) == "" else can[randi() % can.size()]
	s.order = {"kind": kind, "level": clampi((int(s.won) - int(s.downs)) / 2, 0, 4), "turn": Game.turn, "seed": randi() % 100000}
	s.last = kind
	Game._log({"scouts": "Droid scouts near the ship, sir. Your fighter's ready when you are.", "posts": "Listening posts in the rocks out there, sir. Your fighter's ready.",
		"courier": "A droid courier's passing close, sir. Your fighter's ready."}[kind], "wings_order", {})
	Game.changed.emit()


static func order() -> Dictionary:
	return state().get("order", {}) if taught() else {}


static func pay(o: Dictionary) -> int:
	var base := int(KINDS[o.kind].pay)
	return base + RAISE * int(o.get("level", 0)) if base > 0 else 0


# ================================================================ can she fly?

## Why the bay stays shut, or "".
static func flying_block() -> String:
	var a := Game.mixoo_ship()
	if a.is_empty():
		return "Mixoo-1: not here"
	if Game.in_transit(a):
		return "In hyperspace"
	if Game.battles.has(a.planet) and str(Game.battles[a.planet].get("over", "")) == "":
		return "Space battle"
	return ""


## Why you can't go up right now, or "".
static func problem() -> String:
	var left := int(state().get("hurt", 0)) - Game.turn
	if left > 0:
		return "Repairs: 1 turn" if left == 1 else "Repairs: %d turns" % left
	return flying_block()


## How black she still is from the last flight, 0 to 1: till the turn is over,
## or as long as they mend her.
static func soot() -> float:
	if int(state().get("hurt", 0)) > Game.turn:
		return 1.0
	var a: Array = state().get("soot", [])
	return float(a[1]) if a.size() == 2 and int(a[0]) == Game.turn else 0.0


## What there is to fly: Hunker's lesson first, then orders and the course.
static func sorties() -> Array:
	if not yours():
		return []
	if not taught():
		return [{"kind": LESSON, "level": 0}]
	var out := []
	if not order().is_empty():
		out.append(order())
	out.append({"kind": "course", "level": 0})
	return out


## What waits for you up there, for the tags in the hangar ("" = nothing).
static func wants() -> String:
	if not yours() or problem() != "":
		return ""
	if not taught():
		return "Flying lesson: Sgt. Hunker"
	return "" if order().is_empty() else String(KINDS[order().kind].name)


## The world she flies over.
static func world() -> String:
	return String(Game.mixoo_ship().get("planet", Game.HOME))


# ================================================================ who comes along

## The clone pilots who could: trained, fit, aboard or at the same world.
static func pilots() -> Array:
	var at := world()
	var out := []
	for a in Game.armies:
		if a.faction != Game.REPUBLIC or String(a.get("planet", "")) != at or Game.in_transit(a):
			continue
		for sq in a.squads:
			if Brig.guards(sq):
				continue
			for t in sq.troopers:
				if Classes.of(t) == "pilot" and String(t.get("cast", "")) == "" and not t.get("droid", false) and Works.fit(t):
					out.append(t)
	return out


static func mate() -> Dictionary:
	var uid := int(state().get("mate", 0))
	for t in pilots():
		if int(t.uid) == uid:
			return t
	return {}


static func pick_mate(t: Dictionary) -> void:
	state().mate = int(t.get("uid", 0))
	state().chose = true
	Game.queue_save()


## A pilot's look with his flight helmet on.
static func look_of(t: Dictionary) -> String:
	return TrooperRig.look_for(t)


## What FlightPart wants for him.
static func mate_args(t: Dictionary) -> Dictionary:
	if t.is_empty():
		return {}
	return {"look": look_of(t), "voice": Voice.of(t), "name": String(t.name), "face": t}


static func hunker_args() -> Dictionary:
	return {"look": VnBust.look_of("hunker"), "voice": "hunker", "name": "Hunker"}


# ================================================================ the workshop on the catwalk

static func level(part: String) -> int:
	return int(state().up.get(part, 0))


static func stats() -> Dictionary:
	var out := {}
	for k in LEVELS:
		out[k] = LEVELS[k][level(OF[k])]
	out["coat"] = coat()
	return out


## What the next one costs (0 = there is none).
static func price(part: String) -> int:
	var l := level(part)
	var cost: Array = UPGRADES[part].cost
	return int(cost[l]) if l < cost.size() else 0


static func buy(part: String) -> String:
	var p := price(part)
	if p <= 0:
		return "Fully upgraded"
	if int(Game.credits[Game.REPUBLIC]) < p:
		return "Credits: %d of %d" % [int(Game.credits[Game.REPUBLIC]), p]
	Game.credits[Game.REPUBLIC] -= p
	state().up[part] = level(part) + 1
	Game.queue_save()
	Game.changed.emit()
	return ""


static func coat() -> Variant:
	return COATS.get(String(state().get("coat", "")), COATS[""]).col


static func owns_coat(id: String) -> bool:
	return id == "" or (state().get("coats", []) as Array).has(id)


## Buys it if it isn't yours yet, and paints her in it.
static func paint(id: String) -> String:
	var s := state()
	if not owns_coat(id):
		var p := int(COATS[id].cost)
		if int(Game.credits[Game.REPUBLIC]) < p:
			return "Credits: %d of %d" % [int(Game.credits[Game.REPUBLIC]), p]
		Game.credits[Game.REPUBLIC] -= p
		if not s.has("coats"):
			s.coats = []
		s.coats.append(id)
	s.coat = id
	Game.queue_save()
	Game.changed.emit()
	return ""


# ================================================================ home again

## A sortie is over: what it was worth, and the card that tells it
## (BattleReport), or {"toast": one line} for the lesson and the course.
static func landed(o: Dictionary, res: Dictionary, with: Dictionary) -> Dictionary:
	var s := state()
	var kind := String(o.kind)
	var how := String(res.get("how", "home"))
	var won := how == "won"
	s.flown = int(s.flown) + 1
	s.kills = int(s.kills) + int(res.get("kills", 0))
	if how == "down":
		s.downs = int(s.downs) + 1
		s.hurt = Game.turn + LATER
		if not (s.order as Dictionary).is_empty():
			s.order.turn = Game.turn       # (it waits till she flies again)
	s.soot = [Game.turn, clampf(1.0 - float(res.get("hull", 1.0)), 0.0, 1.0)]
	if kind == LESSON:
		if how != "down" and not bool(s.lesson):
			s.lesson = true
			s.next = Game.turn
			_orders()
		return _done({"toast": ""})
	if kind == "course":
		var secs := float(res.get("time", 0.0))
		if not won or secs <= 0.0:
			return _done({"toast": ""})
		var was := float(s.get("best", 0.0))
		var better := was <= 0.0 or secs < was
		if better:
			s.best = secs
		return _done({"toast": "Time: %s. %s" % [FlightPatrol.time_text(secs), "New best time" if better and was > 0.0 else "Best time: %s" % FlightPatrol.time_text(float(s.best))]})
	var gains := []
	if won:
		s.won = int(s.won) + 1
		var p := pay(o)
		Game.credits[Game.REPUBLIC] += p
		gains.append(["credit", "%d credits" % p])
		if kind != "scouts":
			var w := _intel()
			if w != "":
				gains.append(["comm", "Intel: %s" % w])
	# (an order you came home from half done still stands; a courier that jumped is gone)
	if won or kind == "courier" and how == "home":
		s.order = {}
		s.next = Game.turn + 2
	if how == "down":
		gains.append(["wrench", "Repairs: %d turns" % LATER])
	var rows := []
	if not with.is_empty():
		var n := int(res.get("mate_kills", 0))
		var was_rank := RankRules.step(with)
		if won or how == "down" or n > 0:
			# (it goes in his record; the mess goes on talking about the last battle,
			# and only a battle brings the crew closer)
			var talk: Dictionary = Game.story.get("fight", {}).duplicate(true)
			var bond := int(Game.story.get("bond", -1))
			Game.story.bond = Game.turn
			Game.log_fight(with, world(), won, n, false)
			Game.story.bond = bond
			if talk.is_empty():
				Game.story.erase("fight")
			else:
				Game.story.fight = talk
			Game.award_xp(with, 2 if won else 1, true)
			RankRules.settle()
		rows = BattleReport._men([{"t": with, "kills": n, "rank": was_rank, "down": false}]).rows
		rows[0].best = n > int(res.get("kills", 0))
	var title: String = "Shot down" if how == "down" else ({"scouts": "Scouts destroyed", "posts": "Listening posts destroyed", "courier": "Courier stopped"}[kind] if won else ("Courier gone" if kind == "courier" else "Back aboard"))
	var stats := [[int(res.get("kills", 0)), "Your kills", UITheme.TEXT]]
	if how != "down":
		stats.append(["%d%%" % roundi(float(res.get("hull", 1.0)) * 100.0), "Hull left", UITheme.GREEN if float(res.get("hull", 1.0)) > 0.5 else UITheme.ACCENT])
	if int(res.get("saved", 0)) > 0:
		stats.append([int(res.saved), "Calls answered", UITheme.TEXT])
	return _done({"won": won, "title": title, "sub": "%s, %s" % [String(KINDS[kind].name), String(Game.planets[world()].name)], "stats": stats, "rows": rows, "gains": gains,
		"next": "" if (s.order as Dictionary).is_empty() else "Order still open", "say": _minks(kind, how) if not Cast.gone("minks") else ""})


static func _done(card: Dictionary) -> Dictionary:
	Game.queue_save()
	Game.changed.emit()
	return card


## Commander Minks at the end of it.
static func _minks(kind: String, how: String) -> String:
	match how:
		"down":
			return ["I'd rather have you back than the fighter, sir. The workshop would rather have the fighter.", "Good to see you, sir. The crew chief has asked what you did to her. I said I'd ask."].pick_random()
		"home":
			return "Gone, sir. They'll send another, and we'll know the way it goes." if kind == "courier" else "Still out there, sir. Whenever you're ready."
	return {"scouts": ["Clean sky, sir. The bridge thanks you.", "That's the last of them, sir. Nobody will know we were here."],
		"posts": ["They've gone deaf, sir. Good work.", "Not a word from the rocks, sir. That's how I like them."],
		"courier": ["We have the courier's memory, sir. It had a lot to say.", "Nice shooting, sir. The analysts are arguing over who gets it first."]}[kind].pick_random()


## What they carried: intel on the nearest Separatist world that you don't know all about.
static func _intel() -> String:
	var at: Vector2 = Game.planets[world()].pos
	var best := ""
	var bd := INF
	for pid in Game.planets:
		var p: Dictionary = Game.planets[pid]
		if p.owner != Game.CIS or Game.is_station(pid) or Game.intel_level(pid) >= 100:
			continue
		var d: float = at.distance_to(p.pos)
		if d < bd:
			bd = d
			best = pid
	if best == "":
		return ""
	var before: int = Game.intel_level(best)
	Game.scouting[best] = mini(100, before + INTEL)
	Game._intel_reveals(best, before)
	return "%s %d%%" % [Game.planets[best].name, Game.intel_level(best)]


## Lines for the checklist at the holotable. Always your own choice.
static func objectives() -> Array:
	if String(state().get("gift", "")) == "ready":
		return [{"text": "Optional: Meet Sgt. Hunker, hangar", "done": false, "act": "wings_gift"}]
	if not yours():
		return []
	if not taught():
		return [{"text": "Optional: Flying lesson, Sgt. Hunker", "done": false, "act": "wings"}]
	if not order().is_empty():
		return [{"text": "Optional: %s" % String(KINDS[order().kind].todo), "done": false, "act": "wings"}]
	return []
