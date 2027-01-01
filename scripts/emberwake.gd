class_name Emberwake
extends RefCounted
## Sergeant Hunker's story and the ship in it, the Venator Emberwake. He talks
## about his days the more you get to know him and eventually tells you the name
## of the ship that burnt his hair. He was a corporal at her side guns when her
## shields failed; he pulled a man out of the fire, who flew with him from then
## on (Wick, the empty seat). Her shields had been faulty since the yards rushed
## her out, and he was told to mind his own business.
## Then the Separatists take her, to pass her off as a friendly before opening
## fire. Minks won't have her shot to pieces: he gets her back for the 77th
## instead, and mends the shields himself.
##
## What he tells you up in the cockpit is in Talks.PLOT.hunker, a chapter at a
## time as he trusts you more. One of them ends in a scene of its own (FIRE):
## the gun deck, years ago.
##
## Game.sides.ember = {"step": ..., "v": 2, ...}
##   ""        he hasn't told you her name yet, or nobody has heard of her since
##   news      the broadcast in the war room (emberwake_news.txt)
##   carida    a freighter captain on CARIDA waved at her: any ship of yours there
##   carida_call   ... and he's on the holotable (emberwake_carida.txt)
##   relay     a droid relay on CHANDRILA feeds her Republic codes: a detachment
##             lands and shuts it down (row, battle.start_relief)
##   relay_won what was on it (emberwake_relay.txt)
##   kuat      she's booked in at KUAT, where she was built. You bring warships
##             and say when: `seen` = she has been found out already
##   yards     three Venators in a queue, and which one is she? (emberwake_kuat.txt)
##   fight     the battle over Kuat. Lost: back to "kuat"
##   adrift    out of the fight: board her (the prize panel, as any ship adrift)
##   won       taken (emberwake_won.txt)
##   refit     she flies for the 77th, and Hunker is at her shields
##   done      they hold
## fire: "due" when he has begun to tell it, "seen" after that.

const CARIDA := "carida"
const CHANDRILA := "chandrila"
const KUAT := "kuat"
const NAMED := "hunker_ship"   # the chapter in which he says her name
const FIRE := "hunker_fire"    # ... and the one that ends on the gun deck
const NEWS_AFTER := 3          # turns from her name to the broadcast
const TRACKER_TURNS := 10      # a tracker campaign has no long-range array: this far into the hunt instead
const REFIT_TURNS := 8         # what her shields take him
const HULL := 0.3              # what's left of her when she joins
const WORN := 0.75             # she isn't in that queue only to fool them: she has been hit over Umbara
const GARRISON := 0.8          # her droid crew, for the boarding
const CAPTAIN := "Captain Varo Teske"
const NAME := "Emberwake"
const STORIES := {"ember_fire": "res://story/side/hunker_fire.txt", "ember_news": "res://story/side/emberwake_news.txt",
	"ember_carida": "res://story/side/emberwake_carida.txt", "ember_relay": "res://story/side/emberwake_relay.txt",
	"ember_kuat": "res://story/side/emberwake_kuat.txt", "ember_won": "res://story/side/emberwake_won.txt"}

## Her port shields, in battle: every so often they go out, for so long. Game
## seconds: 40 of them are one of yours at normal speed.
const BLINK_EVERY := 2400.0
const BLINK_FOR := 480.0
const CAUGHT_FOR := 840.0      # you had the right one: that's how long they're out to begin with
const OPEN_HIT := 2.6          # with her port side open, every hit goes in as deep as the one that burned number four gun
const HER_VOLLEY := 0.10       # you had the wrong one: what her first shots cost each big ship of yours
const MENDED := 0.25           # what Hunker's shields are worth over a Venator's own

## The droids' relay: the row battle.start_relief wants, with nobody beside you.
const RELAY := {"world": CHANDRILA, "mission": "power", "title": "Relay raid: Chandrila", "men": [], "along": "ember_relay",
	"known": "", "edge": {}, "ember": true,
	"card": "Target: droid relay. Generators: 3. Droids: not alerted.",
	"down": "Landed: Chandrila. Hunker: \"Three generators, sir. If they get a call out, she'll know we're coming.\"",
	"own": {"title": "Relay raid", "brief": "Objective: Shut down 3 generators. Unseen: Emberwake not warned",
		"won": "Relay down", "lost": "Relay still on", "pay": {"credits": 90}}}


static func state() -> Dictionary:
	if not Game.sides.has("ember"):
		Game.sides.ember = {"step": "", "v": 2}
	return Game.sides.ember


static func step() -> String:
	return String(state().get("step", ""))


static func _to(what: String) -> void:
	state().step = what
	Game.changed.emit()


## Has he told you her name?
static func named() -> bool:
	return Game.story.get("done", {}).has(NAMED)


## On her trail, or in the middle of taking her.
static func hunting() -> bool:
	return step() in ["carida", "carida_call", "relay", "relay_won", "kuat", "yards", "fight", "adrift"]


## ... and there's no time for anything else. (While a ship of yours is on its
## way to the next place there is.)
static func pressing() -> bool:
	return hunting() and not step() in ["carida", "relay", "kuat"]


## She flies for you.
static func ours() -> bool:
	return step() in ["won", "refit", "done"]


# ================================================================ timing

## With the war's clock (SideStories.tick, once the chip's hunt has begun).
## into: turns since then.
static func tick(into: int) -> void:
	var s := state()
	match step():
		"":
			if named() and waits(into) == "" and SideStories.queue() == 0:
				SideStories.called()
				_to("news")
		"carida":
			if not ship_at(CARIDA).is_empty():
				_to("carida_call")
		"refit":
			if Game.turn >= int(s.get("refit_at", 0)):
				_mended()


## A chapter of his is over (Game.finish_talk).
static func told(talk: String) -> void:
	match talk:
		FIRE:
			if String(state().get("fire", "")) != "seen":
				state().fire = "due"
		NAMED:
			state().named_turn = Game.turn


## Why nobody has heard of her yet ("" = they have, or will any moment).
static func waits(into: int) -> String:
	if not named():
		return "Friendship"
	if needs() != "":
		return needs()
	return "Opens in %s" % _turns(left(into)) if left(into) > 0 else ""


## What you haven't got yet to hear the broadcast with ("" = nothing).
static func needs() -> String:
	return "Needs: long-range array (%s)" % Cast.short_of("chime") if Kamino.used() and not Kamino.online() else ""


## Turns from now to the broadcast, once he has told you her name.
static func left(into: int) -> int:
	var n := int(state().get("named_turn", 0)) + NEWS_AFTER - Game.turn
	return maxi(0, n if Kamino.used() else maxi(n, TRACKER_TURNS - into))


static func _turns(n: int) -> String:
	return "1 turn" if n == 1 else "%d turns" % n


## The scene main.gd should play now ("" = none). One the game was closed in
## the middle of plays again. open: the chip's hunt has begun.
static func due(open: bool) -> String:
	if String(state().get("fire", "")) == "due":
		return "ember_fire"
	if not open:
		return ""
	return {"news": "ember_news", "carida_call": "ember_carida", "relay_won": "ember_relay", "yards": "ember_kuat", "won": "ember_won"}.get(step(), "")


## One of ours has played: what comes of it.
static func after(what: String) -> void:
	var s := state()
	match what:
		"ember_fire":
			s.fire = "seen"
			Game.add_rel("hunker", 6)
		"ember_news":
			_to("carida")
			Game._log("Side quest: find the Emberwake. 1: ask on Carida. Needed: any ship.")
		"ember_carida":
			_to("relay")
			Game._log("Droid relay on Chandrila. Needed: a ship with a detachment.")
		"ember_relay":
			_to("kuat")
			Game._log("The Emberwake: repair booking at Kuat. Needed: warships, a boarding party.")
		"ember_kuat":
			s.seen = true
			engage()
		"ember_won":
			_to("refit")
			s.refit_at = Game.turn + REFIT_TURNS
			Game._log("Emberwake: %s is repairing the shields. Time: %s." % [Cast.short_of("hunker"), _turns(REFIT_TURNS)])


## Said in the scenes: {ember_...} and [jump_if ember_...].
static func set_flags(what: String) -> void:
	match what:
		"ember_relay":
			Game.flags["ember_warned"] = "yes" if state().get("warned", false) else "no"
		"ember_kuat":
			# Which of the three she is, and which of the other two blinks on
			# its wrong side. New every time the line-up is seen.
			var at := [1, 2, 3]
			at.shuffle()
			Game.flags["ember_berth"] = str(at[0])
			Game.flags["ember_decoy"] = str(at[1])
			Game.flags["ember_first"] = "ours"
			Game.flags["ember_seen_test"] = "no"
			Game.flags["ember_warned"] = "yes" if state().get("warned", false) else "no"


# ================================================================ your ships there

## A ship of yours that has arrived there ({} = none).
static func ship_at(pid: String) -> Dictionary:
	for a in Game.armies_at(pid, Game.REPUBLIC):
		if a.has("ship") and not Game.in_transit(a):
			return a
	return {}


## With men to land.
static func ship_there() -> Dictionary:
	if step() != "relay" or Game.battles.has(CHANDRILA):
		return {}
	for a in Game.armies_at(CHANDRILA, Game.REPUBLIC):
		if a.has("ship") and not Game.in_transit(a) and not Beside.party(a).is_empty():
			return a
	return {}


## Can this ship's men go for the relay? (Muster.relief_row, main._start_relief)
static func here(a: Dictionary) -> bool:
	return step() == "relay" and String(a.get("planet", "")) == CHANDRILA and a.has("ship") and not Game.in_transit(a)


static func problem(a: Dictionary) -> String:
	if Beside.party(a).is_empty():
		return "Fit soldiers aboard: 0"
	return "Not available: space battle" if Game.battles.has(a.planet) else ""


## The relay as battle.start_relief wants it: as many droids as the war has
## come to by now.
static func row() -> Dictionary:
	var out := RELAY.duplicate(true)
	out.droids = Contacts._droids({"foes": 0}, CHANDRILA)
	return out


## The fight at the relay is over (main.gd). loud: their alarm went.
static func relay_over(won: bool, loud: bool) -> void:
	if step() != "relay":
		return
	if not won:
		Game._log("Droid relay on Chandrila: still on. Can be tried again.")
		return
	state().warned = loud
	_to("relay_won")


# ================================================================ Kuat

## Warships of yours over the yards.
static func warships() -> Array:
	return Game.armies_at(KUAT, Game.REPUBLIC).filter(func(a): return a.has("ship") and not Game.in_transit(a) and String(a.ship) in ["venator", "frigate", "mixoo", "command"])


## Why you can't go looking for her now ("" = you can).
static func yards_problem() -> String:
	if Game.battles.has(KUAT):
		return "Space battle: Kuat"
	return "Needed at Kuat: a warship" if warships().is_empty() else ""


## You say when (the ship's own panel over Kuat, and the checklist). The first
## time it's the line-up; after a fight you lost she is known, and it's straight
## to the guns.
static func search() -> String:
	if step() != "kuat":
		return ""
	var no := yards_problem()
	if no != "":
		return no
	if state().get("seen", false):
		Game.flags["ember_first"] = "even"
		engage()
	else:
		_to("yards")
	return ""


## Her ship, as an army entry: kept by space_combat.gd through every fight (she
## never runs, and she stays in one piece to be boarded).
static func ship(hull := -1.0) -> Dictionary:
	var e := {"kind": "venator", "story": "emberwake", "ship_name": NAME, "xp": 40}
	if hull > 0.0:
		e.hull = hull
	return e


## Her Separatist army, or {} (taken, adrift, or not found yet).
static func army() -> Dictionary:
	for a in Game.armies:
		if String(a.get("story", "")) == "emberwake" and a.faction != Game.REPUBLIC:
			return a
	return {}


## The battle over Kuat.
static func engage() -> void:
	var s := state()
	if not warships().is_empty() and not Game.battles.has(KUAT):
		if army().is_empty():
			Game.add_army({"name": NAME, "squads": [], "story": "emberwake",
				"ships": [ship(float(s.get("hull", float(Game.space.stats("venator").hull) * WORN))), {"kind": "vulture"}, {"kind": "vulture"}]}, Game.CIS, KUAT)
		s.pid = KUAT
		_to("fight")
		Game._begin_space(KUAT, "defence")
		return
	_to("kuat")


## The guns are about to speak (SpaceCombat.start_at): who had the drop on whom.
static func opening(b: Dictionary) -> void:
	var u := her(b)
	if u.is_empty():
		return
	u.fault = {"in": BLINK_EVERY * 0.6, "out": 0.0, "kept": 0.0}
	u.name = NAME
	b.goals.erase("orbit")      # (nobody's landing at Kuat: it's her or you)
	match String(Game.flags.get("ember_first", "")):
		"ours":
			_out(u, CAUGHT_FOR)
			Game.space._log(b, "Emberwake found out. Port shields: down.")
		"hers":
			for m in b.units:
				if m.side == Game.REPUBLIC and Game.space.is_big(m.kind):
					m.hull = minf(m.hull, maxf(m.max_hull * 0.35, m.hull - m.max_hull * HER_VOLLEY))
					m.shield *= 0.3
			Game.space._log(b, "Emberwake fires first. Your shields: 30%.")
	Game.flags["ember_first"] = ""


static func her(b: Dictionary) -> Dictionary:
	for u in b.units:
		if String(u.get("story", "")) == "emberwake":
			return u
	return {}


## The fault: her port shields go out for a while, and what hits her then hits
## her hull. dt: seconds of the battle. True as she goes dark.
static func blink(u: Dictionary, dt: float) -> bool:
	var f: Dictionary = u.fault
	if u.get("no_shield", false):
		f.out = maxf(0.0, float(f.out) - dt)     # (no shields left to come back, but her side doesn't stay open)
		return false
	if float(f.out) > 0.0:
		f.out = float(f.out) - dt
		u.shield = 0.0
		if float(f.out) <= 0.0:
			u.shield = minf(float(f.kept), float(u.max_shield))
			f["in"] = BLINK_EVERY
		return false
	f["in"] = float(f["in"]) - dt
	if float(f["in"]) > 0.0 or float(u.shield) <= 0.0:
		return false
	_out(u, BLINK_FOR)
	return true


static func _out(u: Dictionary, secs: float) -> void:
	u.fault.out = secs
	u.fault.kept = float(u.shield)
	u.shield = 0.0


static func dark(u: Dictionary) -> bool:
	return u.has("fault") and float(u.fault.out) > 0.0


## What a hit is worth on her (SpaceCombat._hit). Once she's yours she still
## blinks till Hunker is done, but nobody else knows where to aim.
static func open_side(u: Dictionary) -> float:
	return OPEN_HIT if dark(u) and u.side != Game.REPUBLIC else 1.0


## The battle is over (Game.space_battle_over).
static func fought(b: Dictionary, won: bool) -> void:
	if step() != "fight" or String(b.get("pid", "")) != String(state().get("pid", KUAT)):
		return
	if won and state().get("adrift", false):
		_to("adrift")
		return
	# She holds the yards' orbit for as long as nobody comes back: patched up a
	# little, and nobody's fleet has to wait for orders over a world of ours.
	var a := army()
	if not a.is_empty():
		for e in a.get("ships", []):
			if e.has("story"):
				state().hull = maxf(float(e.get("hull", 0.0)), float(Game.space.stats("venator").hull) * 0.5)
		Game.armies.erase(a)
	state().pid = KUAT
	_to("kuat")
	Game._log("The Emberwake: still at Kuat. Can be tried again.")


# ================================================================ taking her

## She was crippled and left adrift (Game.add_derelict).
static func dress_prize(d: Dictionary) -> void:
	d.name = NAME
	d.class = "Venator"
	d.story = "emberwake"
	d.garrison = GARRISON
	d.leader = {"name": CAPTAIN, "droid": false}
	state().adrift = true
	Game._log("The Emberwake: adrift over %s. Board the ship, capture the captain." % Game.planets[d.pid].name)


## Nobody guarded her: her droids got her going again.
static func prize_lost(_d: Dictionary) -> void:
	state().erase("adrift")
	state().hull = float(Game.space.stats("venator").hull) * 0.5
	state().seen = true
	_to("kuat")
	Game._report("Emberwake left unguarded: repaired by the droid crew. Location: Kuat.", "ember_lost", {})


## She's ours (Game.finish_prize). who: what became of her captain
## ("caught", "escaped", "aboard"). Returns lines for the result screen.
static func prize_taken(d: Dictionary, who: String) -> Array:
	if d.get("caught", false):
		who = "caught"      # (on an earlier try, before your men had to leave)
	var a := Game.add_army({"name": "Venator Emberwake", "ship": "venator", "squads": []}, Game.REPUBLIC, String(d.pid))
	a.hull = SpaceStats.max_hull(a) * HULL
	a.fault = true
	var s := state()
	s.erase("adrift")
	s.ship_id = int(a.id)
	s.captain = "caught" if who == "caught" else "gone"
	Game.flags["ember_captain"] = s.captain
	_to("won")
	var lines := ["Emberwake recovered. Hull: %d%%. Needs a dock." % int(HULL * 100.0)]
	if who == "caught":
		lines.append("In the brig: %s." % CAPTAIN)
	else:
		lines.append("Escaped: %s." % CAPTAIN)
	return lines


## The ship herself, once she's yours ({} = lost since).
static func flies() -> Dictionary:
	return Game.army_by_id(int(state().get("ship_id", -1))) if ours() else {}


## She was yours, and a battle took her.
static func lost() -> bool:
	return step() in ["refit", "done"] and flies().is_empty()


static func _mended() -> void:
	var a := flies()
	if not a.is_empty() and Game.battles.has(a.get("planet", "")):
		return      # (not in the middle of a fight)
	_to("done")
	if a.is_empty():
		return
	a.erase("fault")
	a.mended = true
	Game._report("Emberwake: shields repaired. Shields: +%d%%." % int(MENDED * 100.0), "ember_mended", {"ship": String(a.name)})


# ================================================================ an older save

## You'd found her before he told you her name (Talks.plot has other words for it).
static func old() -> bool:
	return bool(state().get("old", false))


## Saves with the short story of v0.52: she was hiding behind the lines, and
## her name came from a radio message. If she's adrift or taken, that stands:
## he tells you what he knows all the same, and mends her.
static func sync() -> void:
	var s := state()
	if int(s.get("v", 0)) >= 2:
		return
	s.v = 2
	s.erase("due")
	match step():
		"news":
			s.step = ""
		"hunt":
			if s.get("adrift", false):
				s.step = "adrift"
			elif Game.battles.has(String(s.get("pid", ""))):
				s.step = "fight"
			else:
				var a := army()
				if not a.is_empty():
					Game.armies.erase(a)
				s.step = ""
				s.erase("pid")
		"done":
			s.step = "refit"         # (she's yours: he still has her shields to do)
			s.refit_at = Game.turn + REFIT_TURNS
	if s.step != "" and not named():
		s.old = true


# ================================================================ the hub

## Lines for the hub checklist.
static func objectives() -> Array:
	var goal: Array = {
		"carida": ["Hunker: ask about the Emberwake on Carida (any ship)", "world_" + CARIDA],
		"relay": ["Hunker: shut down the droid relay on Chandrila (send a detachment)", "world_" + CHANDRILA if ship_there().is_empty() else "ember_relay"],
		"kuat": ["Hunker: find the Emberwake at Kuat (warships, boarding party)", "world_" + KUAT if warships().is_empty() else "ember_yards"],
		"fight": ["Hunker: disable the Emberwake over %s" % where(), "world_" + String(state().get("pid", KUAT))],
		"adrift": ["Hunker: board the Emberwake over %s (%s)" % [where(), "capture the captain" if Brig.working() else Brig.problem()], "prizes"],
	}.get(step(), [])
	return [] if goal.is_empty() else [{"text": goal[0], "done": false, "act": goal[1]}]


static func where() -> String:
	return String(Game.planets.get(String(state().get("pid", KUAT)), {}).get("name", "Kuat"))
