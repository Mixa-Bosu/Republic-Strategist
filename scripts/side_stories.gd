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
## Soi's story is the first of the fights beside another regiment: its steps,
## and everyone else's, are in beside.gd (Beside, v0.89). This script is still
## the front door for all of them: what is due, what is said, what plays. What
## is Soi's alone is the 496th's link: they share what they see every
## LINK_TURNS turns once they're relieved.

const EMBER_TRACKER_TURNS := 10
const LINK_TURNS := 8          # the 496th send intel this often
const LINK_INTEL := 25         # ... this much on one Separatist world
const EMBER_HULL := 0.3        # what's left of her when she joins
const EMBER_GARRISON := 0.8    # her droid crew, for the boarding
const EMBER_CAPTAIN := "Captain Varo Teske"
const STORIES := {"ember_news": "res://story/side/emberwake_news.txt", "ember_won": "res://story/side/emberwake_won.txt"}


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
		# (The array is up early since v0.164: the news still takes its time.)
		var heard := Kamino.online() if Kamino.used() and not Pods.used() else into >= EMBER_TRACKER_TURNS and (Kamino.online() or not Kamino.used())
		if heard:
			var pid := behind_the_lines()
			if pid != "":
				ember().pid = pid
				Game.flags["ember_world"] = String(Game.planets[pid].name)
				_set_step(ember(), "news", true)
	# Soi's 496th, and every other regiment's call for help.
	Beside.tick(into)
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
	var d := String(ember().get("due", ""))
	if d == "" and ember_step() in ["news", "won"]:
		d = ember_step()
	if d != "":
		ember().due = ""
		return {"news": "ember_news", "won": "ember_won"}.get(d, "")
	return Beside.take_due()


static func story_path(what: String) -> String:
	return Beside.story_path(what) if Beside.is_story(what) else String(STORIES.get(what, ""))


## A story has played: the step after it.
static func after_story(what: String) -> void:
	match what:
		"ember_news":
			ember().step = "hunt"
			_spawn_ember()
			Game._log("Side quest: recover the Emberwake over %s. 1: disable her in orbit. 2: board her." % Game.planets[ember().pid].name)
		"ember_won":
			ember().step = "done"
		_:
			Beside.after_story(what)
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
		if p.owner != Game.CIS or Game.is_station(pid) or pid in Galaxy.cis_core_ids() or pid in Galaxy.STRONGHOLDS or Veteran.shut(pid):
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
	Game._log("The Emberwake: adrift over %s. Board her, capture the captain." % Game.planets[d.pid].name)


## Nobody guarded her: the droids towed her back to their yards. She'll be
## on station again, patched up.
static func prize_lost(d: Dictionary) -> void:
	ember().erase("adrift")
	_spawn_ember()
	Game._report("The Emberwake was towed to the Separatist yards at %s. She returns repaired." % Game.planets[String(d.pid)].name, "ember_lost", {})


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
	var lines := ["Emberwake recovered. Hull: %d%%. Needs a dock." % int(EMBER_HULL * 100.0)]
	if who == "caught":
		lines.append("In the brig: %s. Hunker wants to talk to him." % EMBER_CAPTAIN)
	else:
		lines.append("Escaped: %s. Hunker: \"Next time.\"" % EMBER_CAPTAIN)
	return lines


# ================================================================ the 496th's link

## What the 496th see from Mygeeto: intel on a Separatist world.
static func _link_intel() -> void:
	var best := ""
	var bd := INF
	var at: Vector2 = Game.planets[Beside.FIGHTS["496"].world].pos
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
	Game._log("Intel from the 496th Special Environment Battalion: %s, %d%%" % [Game.planets[best].name, Game.intel_level(best)], "link_496", {"planet": Game.planets[best].name})


# ================================================================ the hub

## Lines for the hub checklist, under the chip story's.
static func objectives() -> Array:
	var out := []
	match ember_step():
		"hunt":
			var pname := String(Game.flags.get("ember_world", "their world"))
			if ember().get("adrift", false):
				out.append({"text": "Hunker: board the Emberwake over %s (capture the captain)" % pname, "done": false, "act": "prizes"})
			else:
				out.append({"text": "Hunker: find the Emberwake over %s (disable her, then board)" % pname, "done": false, "act": "ember_world"})
	out.append_array(Beside.objectives())
	out.append_array(Contacts.objectives())     # what you promised another regiment
	return out


static func urgent(id: String) -> bool:
	return Beside.asking("tessek" if id == "soi" else id) != ""


static func talk(id: String) -> Dictionary:
	return Beside.talk("tessek" if id == "soi" else id)


## "side_<regiment>" and "side_intro".
static func act(what: String) -> void:
	Beside.act(what.trim_prefix("side_"))
