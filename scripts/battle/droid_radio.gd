class_name DroidRadio
extends RefCounted
## A droid that calls for help (Casper, Dec 22, picked "Droids that call for
## help" as the last of three: a droid radios for more unless you stop it).
## Every battle has one of these (battle.radio); most of the time it is empty.
##
## One droid at most carries the radio, on some of the missions where nobody
## else is on the way (FITS). The landing screen says so beforehand. Once its
## side knows where you are it goes down on a knee and calls: it takes TURNS of
## your turns, it can do nothing else meanwhile, and its signal shows you where
## it is, wherever that is. Shoot it down and that was their radio. Any hit, a
## stun or a Blackout breaks the call off, and it has to start again. If it gets
## through, a few droids walk in from the edge a round later, once.

const REP := "republic"
const CIS := "cis"

const FITS := ["clear", "general"]   # the others have droids on the way already
const TURNS := 2                     # how many of your turns a call takes
const FIRST := 2                     # no call before this round
const REACH := 14.0                  # nor before one of your men is this near
const LEAST := 2                     # how many come
const MOST := 3
## How often there is one, by how hard the world is held (DroidKinds.level_for).
const ODDS := [0.25, 0.4, 0.5, 0.6]
const RED := "#ff8a6a"

const CALLS := ["Command? We have a clone problem!", "Hello? Anybody? We need help down here!", "Requesting backup. Lots of backup!",
	"They're shooting at us! Send more units!", "Command, come in! Clones! Real ones!", "Is this thing on? Send help!"]
const STILL := ["Yes, I'll hold.", "No, I said clones. Clones!", "Our coordinates? Uh... it's dusty?", "Please hurry. Please hurry.", "Can you hear me now?"]
const THROUGH := ["Roger, roger! Help is coming!", "They said yes? They said yes!", "Reinforcements inbound. Finally!"]
const LOST := ["Hello? Hello?", "I lost the signal!", "Oh no. I have to start again.", "Hey! I was on a call!"]

static var force := -1               # the dev menu and tests: 1 = always one, 0 = never

var b: Node                          # battle.gd
var who := {}                        # the droid with the radio ({} = there is none)
var state := ""                      # "", "ready", "calling", "through", "gone" (shot down or jammed)
var left := 0                        # turns of yours until the call is through
var says := ""                       # its last words, over its head (UnitTags)
var said := 0.0                      # how long ago (seconds; UnitTags counts)
var _hp := 0                         # its health when the call began


func _init(battle: Node) -> void:
	b = battle


# ================================================================ whether there is one

## Rolled once for a mission, together with it (Mission.for_world). Never two
## fights running, and the first one that can have it does.
static func roll(pid: String, kind: String) -> bool:
	if not kind in FITS:
		return false
	var fights := maxi(int(Game.flags.get("fights", 0)), (Game.flags.get("missions", []) as Array).size())
	if fights < DroidKinds.QUIET or fights <= int(Game.flags.get("radio_last", -9)) + 1:
		return false
	return not Game.flags.has("radio_last") or randf() < float(ODDS[clampi(DroidKinds.level_for(pid), 0, 3)])


## Is one of the droids at pid carrying it?
static func at(pid: String) -> bool:
	return Game.planets.has(pid) and bool(Game.planets[pid].get("radio", false)) and String(Game.planets[pid].get("mission", "")) in FITS


## The droids are on the field: one of the plain B1s carries it.
func pick(yes: bool) -> void:
	if not yes or force == 0 or b.mission == null or b.sight == null:
		return
	var line: Array = b.fighters(CIS).filter(func(u): return DroidRig.kind_for(u.t) == "b1" and String(u.t.get("rank", "private")) == "private" \
		and u.t.get("droid", false) and not u.t.get("hutt", false) and not u.t.get("pirate", false) and not u.has("beat"))
	if line.is_empty():
		return
	who = line.pick_random()
	who.kind = "radio"
	who.label = String(DroidKinds.KINDS.radio.label)
	state = "ready"


# ================================================================ asked by the rest

## Is this the droid, and can it still call?
func carries(u: Dictionary) -> bool:
	return state in ["ready", "calling"] and is_same(u, who) and int(u.hp) > 0


## It is calling this moment, and nothing has stopped it.
func on_air() -> bool:
	return state == "calling" and not _broken()


func _broken() -> bool:
	return int(who.hp) < _hp or int(who.get("stunned", 0)) > 0 or who.get("cut_off", false)


## "Calling for help, 2 turns".
func word() -> String:
	return "Reinforcements called: last turn" if left <= 1 else "Reinforcements called: %d turns" % left


## For the warning at the top of the screen ("" = nothing).
func warning() -> String:
	if not on_air():
		return ""
	return "Radio droid: calling reinforcements. %s" % ("Last turn to stop it" if left <= 1 else "Turns left: %d" % left)


# ================================================================ its turn

## What it does instead of fighting, or -1.0 to fight like the others.
func act(u: Dictionary) -> float:
	if not carries(u):
		return -1.0
	check()
	if state == "calling":
		u.ap = 0
		left -= 1
		_show_up()
		if left <= 0:
			return _through()
		return _tell("still", STILL)
	if not _wants():
		return -1.0
	var t := 0.0
	var to := _spot()
	if to != u.cell:
		t = b.move_unit(u, to)
		await b.pause(t)
	if b._ending or int(u.hp) <= 0 or int(u.ap) <= 0:
		return 0.0
	state = "calling"
	left = TURNS
	_hp = int(u.hp)
	u.ap = 0
	u.ow = {}
	_show_up()
	b._log_msg("[color=%s]Radio droid: calling reinforcements.[/color] Hit or stun it within %d turns." % [RED, TURNS])
	return _tell("start", CALLS)


## Does it call now? Once they know where you are and you could still get to it.
func _wants() -> bool:
	if int(b.round_no) < FIRST or who.get("cut_off", false) or int(who.get("startled", -1)) == int(b.round_no) or not who.get("awake", true):
		return false
	var men: Array = b.fighters(REP)
	if men.all(func(m): return Vector2(m.cell).distance_to(Vector2(who.cell)) > REACH):
		return false
	b.sight.droids_look()
	return b.sight.known.values().any(func(k): return int(b.round_no) - int(k.round) <= 1)


## Where it goes down to call: behind something, and not right in front of you.
func _spot() -> Vector2i:
	var men: Array = b.sight.foes()
	if men.is_empty():
		return who.cell
	var steps: Dictionary = b.reachable(who, int(who.move))
	steps[who.cell] = 0
	var best: Vector2i = who.cell
	var top := -INF
	for c in steps:
		var near := INF
		var cov := 0 if b.trench == null else Trenches.COVER
		for m in men:
			var d := Vector2(c).distance_to(Vector2(m.cell))
			near = minf(near, d)
			if d > 10.0:
				continue
			# (Round trenches the worst of it counts, and only against who can see it there.)
			if b.trench == null:
				cov = maxi(cov, b.cover(c, m.cell))
			elif b.line_of_sight(c, m.cell):
				cov = mini(cov, b.cover(c, m.cell))
		var s := cov * 0.5 - absf(near - 9.0) * 2.0 - int(steps[c]) * 0.2
		if s > top:
			top = s
			best = c
	return best


## Everybody can see where the signal comes from, until its next turn.
func _show_up() -> void:
	who.shown = int(b.round_no) + 1
	who.last_cell = who.cell


## Has something stopped the call? (After everything your men do, and before
## the droids' turn.)
func check() -> void:
	if not state in ["ready", "calling"]:
		return
	if int(who.hp) <= 0:
		var was := state
		state = "gone"
		b._log_msg("[color=#7dff9a]Radio droid destroyed.[/color] %s" % ("Call stopped." if was == "calling" else "No more reinforcement calls."))
		return
	if state == "calling" and _broken():
		state = "ready"
		b._log_msg("[color=#7dff9a]Call interrupted.[/color] It starts over.")
		_tell("cut", LOST)


## Somebody is in their system: no call gets out any more.
func jam() -> void:
	if not state in ["ready", "calling"]:
		return
	var was := state
	state = "gone"
	who.erase("kind")
	_tell("jam" if was == "calling" else "off", LOST)


## Somebody has heard it.
func _through() -> float:
	state = "through"
	var least := TeamSize.few(LEAST, int(b.heads))
	var n := clampi(roundi(float(b.mission.strength) / 4.0), least, MOST)
	if Game.difficulty == "acolyte":
		n = least
	var side: String = ["right", "top", "bottom"].pick_random()
	var open: String = b.mission.way_in(side, n)
	if open != "":
		side = open
	b.mission.waves.append({"at": int(b.round_no) + 1, "n": n, "side": side, "called": true})
	b._log_msg("[color=%s]Enemy reinforcements incoming:[/color] %d, from the %s, end of next turn." % [RED, n, Mission.FROM[side]])
	return _tell("through", THROUGH)


## Shown and heard, if anybody is watching. Returns how long that takes.
func _tell(what: String, lines: Array) -> float:
	if not b.animate or b.view == null:
		return 0.0
	says = lines.pick_random() if what != "off" else ""
	said = 0.0
	if what == "start" and not b.test and not Game.flags.get("radio_told", false):
		Game.flags["radio_told"] = true
		b.hud.lesson("Radio droid: calls reinforcements in 2 turns. Stop it: any hit, stun round or Blackout.")
	return b.view.radio(who, what)
