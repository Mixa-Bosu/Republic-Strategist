class_name SideStories
extends RefCounted
## The two side stories (v0.52). Casper (Dec 21):
##   "SGT Hunker: a stolen Republic ship that burnt his hair (he couldn't hit
##   back, she was Republic). News comes over the long-range comms on the ship
##   (only after that's built): the Seps took her and secretly use her against
##   the Republic. He wants to go behind enemy lines, take the ship's commander
##   and reclaim her for the 77th." (She's a Venator; the name was ours:
##   the Emberwake.)
##   "CPL Soi: ex-212th, transferred to the 77th after his platoon was
##   disbanded. His brothers who went to the 496th are in trouble on the
##   ground. Helping them opens links with the 496th." (Where was ours:
##   Mygeeto.)
## Both wait until the chip story's hunt has begun (ChipStory step "hunt" or
## later), so the opening and the scan aren't crowded.
##
## Game.sides = {"ember": {...}, "soi": {...}, "hunt_turn": n}
## Emberwake steps (sides.ember.step):
##   ""          not yet. Due once Chime's long-range array is online (or, in
##               a tracker campaign, which never builds it, EMBER_TRACKER_TURNS
##               turns into the hunt: Chime patches a receiver in instead)
##   news        story/side/emberwake_news.txt plays (the news, Hunker's story)
##   hunt        she's at a Separatist world behind the lines (an army of
##               theirs with {"story": "emberwake"}). Cripple her in orbit,
##               then board her (the prize panel, as any ship adrift)
##   won         she's taken (finish_prize): story/side/emberwake_won.txt
##   done        the Venator Emberwake flies for the 77th
## Soi steps (sides.soi.step):
##   ""          not yet. Due SOI_TURNS turns into the hunt
##   ask         Soi wants a word (talk to him: "!side_soi")
##   call        story/side/soi_call.txt plays (the 496th's call)
##   relief      fly a ship with a detachment to Mygeeto and pick RELIEVE in
##               its orders: a ground fight beside the 496th (battle.start_relief)
##   won         story/side/soi_won.txt
##   done        the 496th share what they see (every LINK_TURNS turns)

const EMBER_TRACKER_TURNS := 10
const SOI_TURNS := 6
const SOI_WORLD := "mygeeto"
const LINK_TURNS := 8          # the 496th send intel this often
const LINK_INTEL := 25         # ... this much on one Separatist world
const EMBER_HULL := 0.3        # what's left of her when she joins
const EMBER_GARRISON := 0.8    # her droid crew, for the boarding
const EMBER_CAPTAIN := "Captain Varo Teske"
const STORIES := {"ember_news": "res://story/side/emberwake_news.txt", "ember_won": "res://story/side/emberwake_won.txt",
	"soi_call": "res://story/side/soi_call.txt", "soi_won": "res://story/side/soi_won.txt"}
## Soi's brothers on Mygeeto (our names; the 496th's officers are Casper's).
## In the 496th's own paint since Dec 22 (Casper): the corporal has his
## macrobinoculars up and a backpack, the privates are the plain trooper.
const BROTHERS := [
	{"name": "Piton", "rank": "corporal", "cls": "infantry", "body": {"binos": "up", "back": "pack"}},
	{"name": "Drift", "rank": "private", "cls": "sniper"},
	{"name": "Ash", "rank": "private", "cls": "medic"},
]
const BROTHERS_KIT := "496_brothers"
## What holds them down: droids dug in round their ridge.
const SIEGERS := [["B1-%03d", 5], ["B2-%02d", 2], ["OOM-%03d", 1]]   # (8: a full field)


static func state() -> Dictionary:
	if not Game.sides.has("ember"):
		Game.sides.ember = {"step": ""}
	if not Game.sides.has("soi"):
		Game.sides.soi = {"step": ""}
	return Game.sides


static func ember() -> Dictionary:
	return state().ember


static func soi() -> Dictionary:
	return state().soi


static func ember_step() -> String:
	return String(ember().get("step", ""))


static func soi_step() -> String:
	return String(soi().get("step", ""))


## The chip story's hunt has begun (side stories wait for it).
static func _open() -> bool:
	return ChipStory.step() in ["hunt", "lead_scene", "lead"] and Game.phase == "campaign" and Game.game_over == ""


# ================================================================ timing

## With the war's clock and after every war step.
static func tick() -> void:
	if not _open():
		return
	var s := state()
	if not s.has("hunt_turn"):
		s.hunt_turn = Game.turn
	var into := Game.turn - int(s.hunt_turn)
	# Hunker: the news, once there's an array to hear it on.
	if ember_step() == "":
		var heard := Kamino.online() or (not Kamino.used() and into >= EMBER_TRACKER_TURNS)
		if heard:
			var pid := behind_the_lines()
			if pid != "":
				ember().pid = pid
				Game.flags["ember_world"] = String(Game.planets[pid].name)
				_set_step(ember(), "news", true)
	# Soi: the 496th's trouble.
	if soi_step() == "" and into >= SOI_TURNS and Game.planets.has(SOI_WORLD):
		_set_step(soi(), "ask", false)
		Game._log("Cpl Soi has been listening to an old frequency all morning. He'd like a word, sir.", "soi_ask", {})
	# The 496th's link: intel now and then.
	if soi_step() == "done" and Game.turn >= int(soi().get("next_intel", 0)):
		soi().next_intel = Game.turn + LINK_TURNS
		_link_intel()


static func _set_step(s: Dictionary, what: String, due: bool) -> void:
	s.step = what
	if due:
		s.due = what
	Game.changed.emit()


## The story main.gd should play now ("" = none). A scene the game was
## closed in the middle of plays again.
static func take_due() -> String:
	if not _open():
		return ""
	for s in [ember(), soi()]:
		var d := String(s.get("due", ""))
		if d != "":
			s.due = ""
			return _story_of(s, d)
	return ""


static func _story_of(s: Dictionary, step: String) -> String:
	var who := "ember" if s == ember() else "soi"
	match [who, step]:
		["ember", "news"]:
			return "ember_news"
		["ember", "won"]:
			return "ember_won"
		["soi", "call"]:
			return "soi_call"
		["soi", "won"]:
			return "soi_won"
	return ""


static func story_path(what: String) -> String:
	return String(STORIES.get(what, ""))


## A story has played: the step after it.
static func after_story(what: String) -> void:
	match what:
		"ember_news":
			ember().step = "hunt"
			_spawn_ember()
			Game._log("Sgt Hunker wants the Emberwake back. She's over %s, behind their lines: cripple her in orbit, then board her." % Game.planets[ember().pid].name)
		"ember_won":
			ember().step = "done"
		"soi_call":
			soi().step = "relief"
			Game._log("The 496th are pinned down on Mygeeto. Fly a ship with a detachment there and choose Relieve in its orders.")
		"soi_won":
			soi().step = "done"
			soi().next_intel = Game.turn + 2
			Game.flags["496th"] = true
			Regiments.meet("496")
	Game.queue_save()
	Game.changed.emit()


# ================================================================ the Emberwake

## The Separatist world she hides over: behind the front (no world of yours
## next to it), as near your lines as that allows. Never a core world or a
## fortress.
static func behind_the_lines() -> String:
	var dist := {}
	var todo := []
	for pid in Game.planets:
		if Game.planets[pid].owner == Game.REPUBLIC or pid == Game.HOME:
			dist[pid] = 0
			todo.append(pid)
	while not todo.is_empty():
		var at: String = todo.pop_front()
		for l in Game.planets[at].links:
			if not Game.planets.has(l) or dist.has(l):
				continue
			dist[l] = int(dist[at]) + (0 if Game.is_station(l) else 1)
			todo.append(l)
	var best := ""
	var best_key := INF
	for pid in dist:
		var p: Dictionary = Game.planets[pid]
		if p.owner != Game.CIS or Game.is_station(pid) or pid in Galaxy.cis_core_ids() or pid in Galaxy.STRONGHOLDS:
			continue
		var d := int(dist[pid])
		if d < 2:
			continue
		var key := float(d) * 10000.0 + Vector2(p.pos).distance_to(Game.planets[Game.HOME].pos)
		if key < best_key:
			best_key = key
			best = pid
	if best == "":
		# Nothing that deep: any Separatist world will do.
		best = Game.nearest_cis_world(Game.HOME)
	return best


## Her ship, as an army entry: kept by space_combat.gd through every fight
## (she never runs, and she stays in one piece to be boarded).
static func ember_ship(hull := -1.0) -> Dictionary:
	var e := {"kind": "venator", "story": "emberwake", "ship_name": "Emberwake", "xp": 40}
	if hull > 0.0:
		e.hull = hull
	return e


static func _spawn_ember(hull := -1.0) -> void:
	var pid := String(ember().get("pid", ""))
	if not Game.planets.has(pid) or Game.planets[pid].owner != Game.CIS:
		pid = behind_the_lines()
		ember().pid = pid
		Game.flags["ember_world"] = String(Game.planets[pid].name)
	if pid == "" or not ember_army().is_empty():
		return
	Game.add_army({"name": "Emberwake", "squads": [], "story": "emberwake",
		"ships": [ember_ship(hull), {"kind": "vulture"}, {"kind": "vulture"}]}, Game.CIS, pid)


## Her Separatist army, or {} (taken, adrift, or not out yet).
static func ember_army() -> Dictionary:
	for a in Game.armies:
		if String(a.get("story", "")) == "emberwake" and a.faction != Game.REPUBLIC:
			return a
	return {}


## She was crippled and left adrift (Game.add_derelict).
static func dress_prize(d: Dictionary) -> void:
	d.name = "Emberwake"
	d.class = "Venator"
	d.story = "emberwake"
	d.garrison = EMBER_GARRISON
	d.leader = {"name": EMBER_CAPTAIN, "droid": false}
	ember().adrift = true
	Game._log("The Emberwake is adrift over %s. Hunker: \"Get a detachment aboard her before they tow her off, sir. And I want her captain.\"" % Game.planets[d.pid].name)


## Nobody guarded her: the droids towed her back to their yards. She'll be
## on station again, patched up.
static func prize_lost(d: Dictionary) -> void:
	ember().erase("adrift")
	_spawn_ember()
	Game._report("The Separatists towed the Emberwake back into their yards at %s. She'll be on station again, patched up. Hunker is not pleased." % Game.planets[String(d.pid)].name, "ember_lost", {})


## She's ours (Game.finish_prize). who: what became of her captain
## ("caught", "escaped", "aboard"). Returns lines for the result screen.
static func prize_taken(d: Dictionary, who: String) -> Array:
	var pid := String(d.pid)
	var a := Game.add_army({"name": "Venator Emberwake", "ship": "venator", "squads": []}, Game.REPUBLIC, pid)
	a.hull = SpaceStats.max_hull(a) * EMBER_HULL
	var e := ember()
	e.erase("adrift")
	e.ship_id = int(a.id)
	e.captain = "caught" if who == "caught" else "gone"
	Game.flags["ember_captain"] = "caught" if who == "caught" else "gone"
	_set_step(e, "won", true)
	var lines := ["The Emberwake flies for the 77th again. She's badly hurt (%d%% hull): get her to a dock of yours." % int(EMBER_HULL * 100.0)]
	if who == "caught":
		lines.append("%s is in your brig. Hunker wants five minutes with him." % EMBER_CAPTAIN)
	else:
		lines.append("%s got away. Hunker: \"Next time.\"" % EMBER_CAPTAIN)
	return lines


# ================================================================ Soi and the 496th

## Can this ship relieve the 496th? (OrdersMenu's RELIEVE card.)
static func relief_here(a: Dictionary) -> bool:
	return soi_step() == "relief" and String(a.get("planet", "")) == SOI_WORLD


## Why it can't go now ("" = it can).
static func relief_problem(a: Dictionary) -> String:
	if relief_party(a).is_empty():
		return "Nobody fit to fight aboard. The 496th need a detachment on the ground."
	return ""


## The detachment that goes down: the fittest one aboard this ship (or its
## fleet at Mygeeto). {army, squad}, or {}.
static func relief_party(a: Dictionary) -> Dictionary:
	var best := {}
	var best_n := 0
	for m in Game.fleet_members(a):
		if String(m.get("planet", "")) != SOI_WORLD or Game.in_transit(m):
			continue
		for sq in m.get("squads", []):
			var n := 0
			for t in sq.troopers:
				if not t.get("wounded", false):
					n += 1
			if n > best_n:
				best_n = n
				best = {"army": m, "squad": sq}
	return best


## Soi's brothers, as battle units (they're the 496th's, not yours: no XP,
## no records, they stay on Mygeeto).
static func brothers() -> Array:
	var out := []
	for i in BROTHERS.size():
		var b: Dictionary = BROTHERS[i]
		var body: Dictionary = (b.get("body", {}) as Dictionary).duplicate()
		body.armour = BROTHERS_KIT
		out.append({"name": String(b.name), "rank": String(b.rank), "role": "",
			"cls": String(b.cls), "body": body, "uid": -3000 - i, "ally": true, "unit": "496th"})
	return out


## The droids round their ridge.
static func siegers() -> Array:
	var out := []
	var n := 0
	for s in SIEGERS:
		for k in int(s[1]):
			var kind := String(s[0]).get_slice("-", 0)
			var t := {"name": String(s[0]) % ((10 + n) if kind == "B2" else (100 + n * 13)), "rank": "sergeant" if kind == "OOM" else "private",
				"role": "", "droid": true, "uid": -3100 - n}
			if kind == "B2":
				t.model = "b2"
			out.append(t)
			n += 1
	return out


## The relief fight is over (main.gd).
static func relief_over(won: bool) -> void:
	if soi_step() != "relief":
		return
	if won:
		_set_step(soi(), "won", true)
	else:
		soi().tries = int(soi().get("tries", 0)) + 1
		Game._log("The relief force pulled back to the ship. The 496th are still holding on Mygeeto. Try again when you're ready.")
	Game.changed.emit()


## What the 496th see from Mygeeto: intel on a Separatist world.
static func _link_intel() -> void:
	var best := ""
	var bd := INF
	var at: Vector2 = Game.planets[SOI_WORLD].pos
	for pid in Game.planets:
		var p: Dictionary = Game.planets[pid]
		if p.owner != Game.CIS or Game.is_station(pid) or Game.intel_level(pid) >= 100:
			continue
		var d: float = at.distance_to(p.pos)
		if d < bd:
			bd = d
			best = pid
	if best == "":
		return
	var before := Game.intel_level(best)
	Game.scouting[best] = mini(100, before + LINK_INTEL)
	Game._intel_reveals(best, before)
	Game._log("The 496th sent what they've seen of %s: intel %d%%." % [Game.planets[best].name, Game.intel_level(best)], "link_496", {"planet": Game.planets[best].name})


# ================================================================ the hub

## Lines for the hub checklist, under the chip story's.
static func objectives() -> Array:
	var out := []
	match ember_step():
		"hunt":
			var pname := String(Game.flags.get("ember_world", "their world"))
			if ember().get("adrift", false):
				out.append({"text": "Hunker: the Emberwake is adrift over %s. Board her and take her captain" % pname, "done": false, "act": "prizes"})
			else:
				out.append({"text": "Hunker: the Emberwake is over %s, behind their lines. Cripple her in orbit, then board her" % pname, "done": false, "act": "ember_world"})
	match soi_step():
		"ask":
			out.append({"text": "Soi: Cpl Soi wants a word", "done": false, "act": "talk_tessek"})
		"relief":
			out.append({"text": "Soi: the 496th are pinned down on Mygeeto. Fly a detachment there and choose Relieve", "done": false, "act": "soi_world"})
	return out


static func urgent(id: String) -> bool:
	return soi_step() == "ask" and (id == "tessek" or id == "soi")


static func talk(_id: String) -> Dictionary:
	var n := {}
	n.start = {"say": ["Sir. Sorry. I've had the old 212th frequency on all morning, and I've just heard my brothers on it.",
		"The lads who went to the 496th. They're on Mygeeto, and they're in trouble. Pinned down on a ridge, sir.",
		"Can I play you what they sent?"],
		"opts": [["\"Play it, Soi.\"", "!side_soi>", 2], ["\"In a moment, Corporal.\"", "wait", 0]]}
	n.wait = {"say": ["Yes, sir. They've held this long. They'll hold a bit longer."],
		"opts": [["\"I won't keep you waiting.\"", "", 0]]}
	return {"id": "chat", "title": "Soi's brothers", "nodes": n}


static func act(what: String) -> void:
	match what:
		"side_soi":
			_set_step(soi(), "call", true)
