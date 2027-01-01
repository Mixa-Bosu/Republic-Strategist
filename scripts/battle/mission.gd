class_name Mission
extends RefCounted
## What a ground battle is about: a reason to fight, not only clearing droids.
## battle.gd makes one for every fight on a planet and asks it, step by step:
##   spec()          the map it wants (FieldMap)
##   set_up()        the people and machines it adds
##   new_round()     before your turn: charges go off, the clock runs
##   droids_done()   after theirs: who holds the zone, who walks in
##   options(u)      what a man next to its things can do (Interact)
##   act(u)          what a unit on its own does about it (droids, and your
##                   men in auto-resolve); pull(u) and taste(u, c) steer the rest
##   result()        who has won, or "" while it goes on
##   goal_state()    what the goal pane shows
## A mission with several detachments (operation.gd) is a row of these, one
## for each detachment, and `edge` is what the last one did to this one.
## Aboard ships, in the tutorial, against boarders and in the relief of the
## 496th there is no mission: battle.mission is null and nothing here runs.
## A fight beside another regiment (beside.gd) is one of these with words of
## its own: battle.gd merges its "own" into info.

const REP := "republic"      # Game.REPUBLIC and Game.CIS (checked in _init)
const CIS := "cis"

## attack / defend: whose world it is fought on. "guards": the droids stand
## at their posts until they see, hear or are shot at. pay: what winning adds.
## world: it only ever comes up there.
const KINDS := {
	"clear": {"title": "Area clearance", "on": ["attack", "defend"], "odds": 2,
		"cols": 18, "rows": 12, "sites": [{"x": [0.35, 1.0]}, {"x": [0.25, 0.8]}], "hills": 2, "posts": 4,
		"brief": "Objective: Neutralise all hostiles",
		"won": "Area clear", "lost": "Attack failed", "pay": {}},
	"cannon": {"title": "Cannon demolition", "on": ["attack"], "odds": 3, "guards": true,
		"cols": 22, "rows": 14, "sites": [{"x": [0.55, 1.0], "plans": ["guard_post", "depot", "command_post", "holding_block"]}, {"x": [0.2, 0.6]}],
		"hills": 3, "posts": 5, "guns": 2, "guard": "guns",
		"brief": "Objective: Destroy both cannons with charges",
		"won": "Cannons destroyed", "lost": "Cannons still firing. Fall back.",
		"pay": {"credits": 120}},
	"rescue": {"title": "Prisoner rescue", "on": ["attack"], "odds": 4, "guards": true,
		"cols": 21, "rows": 13, "sites": [{"x": [0.6, 1.0], "plans": ["holding_block", "command_post", "strongroom", "depot"]}, {"x": [0.2, 0.6]}],
		"hills": 3, "posts": 5, "guard": "site", "zone": "left",
		"brief": "Objective: Free prisoner, extract detachment", "optional": "Neutralise all hostiles",
		"won": "Prisoner extracted", "lost": "Prisoner lost. Fall back.", "pay": {"credits": 60}},
	"hold": {"title": "Landing zone defence", "on": ["attack"], "odds": 3,
		"cols": 19, "rows": 14, "sites": [{"x": [0.6, 1.0]}, {"x": [0.5, 0.9]}], "hills": 2, "posts": 4, "zone": "start", "start": "zone",
		"brief": "Objective: Hold landing zone until reinforcements land",
		"won": "Landing zone secured", "lost": "Landing zone lost. Fall back.",
		"pay": {"supplies": 40}},
	"general": {"title": "Eliminate general", "on": ["attack"], "odds": 0, "guards": true,
		"cols": 20, "rows": 13, "sites": [{"x": [0.62, 1.0], "plans": ["command_post", "barracks", "strongroom", "relay_L"]}, {"x": [0.2, 0.62]}],
		"hills": 2, "posts": 4, "guard": "site",
		"brief": "Objective: Eliminate general. Result: all droids shut down",
		"won": "General eliminated. Droids shutting down.", "lost": "General still active. Fall back.", "pay": {}},
	"relay": {"title": "Relay defence", "on": ["defend"], "odds": 3,
		"cols": 18, "rows": 13, "sites": [{"x": [0.45, 0.95]}, {"x": [0.4, 1.0]}], "hills": 2, "posts": 3, "relay": true,
		"brief": "Objective: Protect relay, neutralise all hostiles",
		"won": "Relay secured", "lost": "Relay destroyed. Fall back.", "pay": {"credits": 80}},
	"escort": {"title": "Scientist escort", "on": ["defend"], "odds": 3, "guards": true,
		"cols": 21, "rows": 12, "sites": [{"x": [0.3, 0.65]}, {"x": [0.5, 0.9]}], "hills": 2, "posts": 4, "zone": "right", "guard": "zone",
		"brief": "Objective: Extract scientist (unarmed)",
		"won": "Scientist extracted", "lost": "Scientist lost. Fall back.", "pay": {"credits": 80, "supplies": 20}},
	# (Mimban. Their odds: about every other fight there is one of these.)
	"trench": {"title": "Trench assault", "on": ["attack"], "world": "mimban", "odds": 11,
		"cols": 24, "rows": 14, "sites": [], "hills": 0, "posts": 5, "trench": "assault",
		"brief": "Objective: Take the droid trench",
		"won": "Droid trench taken", "lost": "Droid trench not taken. Fall back.", "pay": {"credits": 120}},
	"line": {"title": "Hold the line", "on": ["defend"], "world": "mimban", "odds": 7, "rounds": 8,
		"cols": 23, "rows": 14, "sites": [], "hills": 0, "posts": 4, "trench": "line",
		"brief": "Objective: Hold the trench until gunships arrive",
		"won": "Trench held", "lost": "Trench lost. Fall back.", "pay": {"credits": 60, "supplies": 20}},
	# The jobs of a mission with several detachments (operation.gd). They never
	# come up by themselves.
	"slice": {"title": "Gate breach", "on": [], "odds": 0, "guards": true, "quiet": true,
		"cols": 20, "rows": 12, "sites": [{"x": [0.3, 0.78], "plans": ["guard_post", "depot", "signal_station"]}],
		"hills": 2, "posts": 4, "wall": "gate", "guard": "gate",
		"brief": "Objective: Slice gate lock unseen",
		"won": "Gate open", "lost": "Gate sealed", "pay": {}},
	"secure": {"title": "Base assault", "on": [], "odds": 0, "guards": true,
		"cols": 22, "rows": 14, "sites": [{"x": [0.62, 1.0], "plans": ["command_post"]}, {"x": [0.25, 0.7], "plans": ["barracks", "signal_station", "relay_L"]},
			{"x": [0.25, 0.95], "plans": ["depot", "guard_post", "holding_block"]}],
		"hills": 0, "posts": 4, "wall": "north", "guard": "sites",
		"brief": "Objective: Capture all buildings",
		"won": "Base captured", "lost": "Base assault failed", "pay": {"credits": 60, "supplies": 30}},
	"docks": {"title": "Dock capture", "on": [], "odds": 0, "guards": true,
		"cols": 20, "rows": 14, "sites": [{"x": [0.25, 0.7], "plans": ["guard_post", "depot", "signal_station", "relay_L"]}],
		"hills": 2, "posts": 4, "zone": "docks", "guard": "zone",
		"brief": "Objective: Eliminate commander before lift-off",
		"won": "Commander eliminated", "lost": "Commander escaped", "pay": {"credits": 60}},
	# (The prison break. Its last job is a "hold" with words of its own.)
	"power": {"title": "Power cut", "on": [], "odds": 0, "guards": true, "quiet": true, "alert": 4, "shut": 5,
		"cols": 21, "rows": 13, "sites": [{"x": [0.25, 0.75], "plans": ["signal_station", "depot", "guard_post"]}],
		"hills": 2, "posts": 5, "gens": 3, "guard": "gens",
		"brief": "Objective: Shut down 3 generators",
		"won": "Power out", "lost": "Backup power online", "pay": {}},
	"cells": {"title": "Cell block", "on": [], "odds": 0, "guards": true,
		"cols": 22, "rows": 14, "sites": [{"x": [0.55, 1.0], "plans": ["prison"]}, {"x": [0.25, 0.75], "plans": ["guard_post", "barracks", "signal_station"]}],
		"hills": 0, "posts": 5, "wall": "north", "guard": "site", "zone": "left",
		"brief": "Objective: Free and extract prisoners", "optional": "Neutralise all hostiles",
		"won": "Prisoners freed", "lost": "Prisoners lost", "pay": {"credits": 60}},
	# (The siege gun. Its last job is a "hold" too.)
	"shield": {"title": "Shield assault", "on": [], "odds": 0, "guards": true,
		"cols": 23, "rows": 13, "sites": [{"x": [0.2, 0.62], "plans": ["guard_post", "depot", "signal_station", "relay_L"]}],
		"hills": 2, "posts": 5, "core": true, "guard": "core",
		"brief": "Objective: Destroy shield projector",
		"won": "Shield down", "lost": "Shield still up", "pay": {}},
	"gun": {"title": "Gun demolition", "on": [], "odds": 0, "guards": true,
		"cols": 23, "rows": 15, "sites": [{"x": [0.2, 0.6], "plans": ["guard_post", "depot", "barracks", "signal_station"]}],
		"hills": 2, "posts": 5, "big": true, "guard": "gens",
		"brief": "Objective: Plant 3 charges",
		"won": "Gun destroyed", "lost": "Gun still standing", "pay": {"credits": 80}},
	# (The city.)
	"bridge": {"title": "Bridge capture", "on": [], "odds": 0, "guards": true, "quiet": true, "alert": 4, "shut": 4,
		"cols": 24, "rows": 13, "sites": [{"x": [0.62, 1.0], "plans": ["guard_post", "depot", "holding_block", "signal_station"]}],
		"hills": 0, "posts": 5, "city": "canal", "guard": "gens",
		"brief": "Objective: Disarm 3 charges",
		"won": "Bridge secured", "lost": "Bridge destroyed", "pay": {}},
	"streets": {"title": "Street fight", "on": [], "odds": 0, "guards": true,
		"cols": 25, "rows": 15, "sites": [], "hills": 0, "posts": 6, "city": "streets", "tanks": 2, "guard": "tanks",
		"brief": "Objective: Destroy droid tanks",
		"won": "Streets clear", "lost": "Streets lost", "pay": {"supplies": 30}},
	"post": {"title": "Command post", "on": [], "odds": 0, "guards": true,
		"cols": 23, "rows": 17, "sites": [], "hills": 0, "posts": 4, "city": "square", "guard": "zone",
		"brief": "Objective: Capture command post",
		"won": "City captured", "lost": "Command post lost", "pay": {"credits": 80}},
}
const CHARGES := ["Turntable", "Ammo lift", "Power feed"]     # where they go on the siege gun
const WIRED := ["Near end", "Middle", "Far end"]              # ... and where theirs are on the bridge
const WIRES := 2              # what one of those takes: one for an action, Ordnance does it in one
const PRISON := ["rescue", "cells"]                # these are about getting somebody out of a cell
const SWEEP_PAY := 60         # ... and pay this on top if every droid went down as well (optional)
const TIPPED := ["clear", "cannon", "general"]     # word can get out about these
const TIP_ODDS := 0.34
const KNOWN_BY := {"hold": "large landing", "trench": "trench lookouts", "relay_ours": "relay is their target", "clear_ours": "droid attack", "line_ours": "droid attack"}
## Wrecks a fight can be about (beside.gd), as FieldProps.SETS has them: how
## many tiles they fill.
const LANDMARKS := {"dead_tank": Vector2i(4, 3), "siege_gun": FieldMap.SIEGE_GUN}
const FROM := {"right": "east", "left": "west", "top": "north", "bottom": "south", "saps": "communication trench", "flank": "flank trench"}
const HOLD_ROUNDS := 7        # how long the landing zone has to be held (info.rounds)
const SLIP := 2               # rounds in a row the droids may have more men in it (the trench too)
# The two trench fights. All of these are for eight clones (TeamSize makes them less), n = the droids the world has here.
const TAKE_WITH := 2          # this many of yours in their trench, and none of theirs, and it is taken
const DUG_IN := 0.8           # how many of n are there as you land. More: a harder way over
const DUG_IN_MOST := 9        # ... and no more than this (the rest come first in the lots below)
const OUTPOSTS := 2           # of those, how many lie out in the shell holes. More: harder at first, easier in the trench
const OUT_UNTIL := 4          # the round they run back to the trench, unless you are close by then
const SAP_ROUNDS := [3, 5]    # when more come up the communication trenches. Later: easier (they are too late)
const SAP_LOT := 0.16         # ... and how many of n each time. The knob for how long it lasts
const LINE_FIRST := 0.4       # of n: already half way over as you get there
const LINE_FIRST_MOST := 6
const LINE_MORE := 1.6        # ... and how many times n come after them. The knob for how hard it is to hold
const LINE_LAST := 0.36       # the part of those that comes in the last lot, all at once
const LINE_LAST_AT := 3       # rounds before the end that lot sets off: they need two to three to get to you
const FLANK_ROUNDS := [2, 4]  # these lots come along the old trench on the flank, no more than fit in there
const BLAST := 2              # tiles round a cannon the charge reaches
const BLAST_DMG := 4
const BIG_BLAST := 3          # ... and round the siege gun with all three on it
const BIG_BLAST_DMG := 6
const CORE_HP := 24           # the shield projector (less for a smaller detachment: _part)
const RELAY_HP := 28
const BRIDGE_DMG := 8         # for whoever is on the bridge when it goes
const TANK_HP := 20           # one of theirs (less for a smaller detachment: _part)
const PLATE := 1              # what its armour takes off every blaster bolt
const TANK_FAR := 14.0        # how far its gun reaches (not at whoever stands against its hull)
const STICKY := 8             # a charge stuck on its hull, one for every man (two if the supply truck got through)
const ARMOUR := {"name": "TX-130", "hp": 16, "aim": 70, "range": 13, "dmg": 4}     # the 38th Armoured's, who come with you
const CAPTURE := 3            # rounds with more of yours than theirs at the command post
const VIP_HP := 9
const LOUD_BY := 5            # the round their alarm goes off by itself
const LOCK := 4               # what the gate's lock takes: one for an action, a Signaller does two
const ALERT := 3              # rounds they can have you in sight before the alarm goes (a mission's own: info.alert)
const SHUT := 5               # rounds after the alarm until the gate is locked down for good (info.shut)
const QUICK := 8              # a base taken in this many rounds is taken before anyone gets away
const HEAD := 4               # the round their commander comes out of the base, unless the last job changes it
const ENGINES := 2            # rounds he needs on the pad, with none of ours there, to lift off
const CHIEF_HP := 15
const CREW := 2               # droids that go to switch a generator back on
const CELL_HP := 6           # a freed prisoner has at least this much health
const RELIEF := 4             # rounds until more droids come, once the field is empty and one of ours is still in there
const RELIEF_MOST := 6        # ... and never more of them than this at once (for eight clones: _few)
const SCIENTISTS := ["Dr. Orrin Vell", "Dr. Soren Marsk", "Dr. Halo Prenn", "Dr. Tavi Korr", "Dr. Ivo Doran"]

static var force := ""       # the dev menu and tests: always this kind (test battles only)
static var force_side := ""  # the same: "attack" or "defend", whoever holds the world

var kind := "clear"
var info := {}
var b: Node                  # battle.gd
var attacking := true
var guards := false          # droids stand at posts until something wakes them
var known := ""              # why they knew you were coming ("" = they didn't)
var map := {}                # FieldMap.make()
var zone := Rect2i()
var line := {}               # the tiles of the trench it is about: tile -> true (zone is the box round them)
var struck: Array = []       # the droids those gunships caught as it ended
var guns: Array = []         # [{rect, name, set (the round the charge was set, or -1), blown}]
var vip := {}                # the prisoner (once free) or the scientist
var relay := {}              # the relay (a unit that never acts)
var boss := {}
var held := 0
var slip := 0
var loud := false
var edge := {}               # what the job before this one did to it (Operation.edge): {known, rush, alert, head, escort, chief,
                             # open (cells unlocked), dark (their power is out), held and freed (prisoners in the cells, and beside you),
                             # dome (the gun still has its shield), standing (their gun is in one piece),
                             # armour (the 38th's tank is here), truck (or their supplies: _unload, stickies), tank (one of theirs at the command post)}
var gate := {}               # the base's gate: {cell, i (its door), cut}
var alert := 0               # rounds they have had you in sight (slice, power)
var shut_at := 0             # the round the gate is locked down for good (0 = it isn't)
var gens: Array = []         # the generators: [{rect, name, off, dead (nobody gets it going again)}]. The places for the charges
                             # on the siege gun work the same way: off = there is one on it
var fuse := -1               # the round all three of those were set (-1 = not yet)
var core := {}               # the shield projector (a unit that never acts)
var dome := {}               # the shield itself: {mid, r} in tiles, {} = none, or down
var tanks: Array = []        # their tanks (units that never act: they pick a spot, and the shell lands a turn later)
var shells: Array = []       # [{cell, tank}]: where, when your turn ends
var armour := {}             # our own tank (a gun turret, yours to fire)
var taken := 0               # how far the command post is yours, up to CAPTURE
var free: Array = []         # the prisoners who are out of their cells (units)
var rooms: Array = []        # the base's buildings: [{rect, name, cells, ours}]
var engines := 0             # rounds the commander has had the pad to himself
var away := false            # he got away
var waves: Array = []        # [{at (round), n, side}]
var waiting: Array = []      # real droids that didn't fit on the field: they come first
var strength := 8            # how many droids the world has here
var over := ""               # set when the mission is decided
var after := false           # the job is done, but one of ours is still in a cell: they stay for him
var leaving := false         # they give up on him: the mission is lost
var swept := false           # every droid has been down at once (PRISON: the optional objective)
var inmate := {}             # the man out of a cell on a mission that has a job of its own as well
var calls := 0               # how often more droids were sent for because the field was empty
var _was_clean := false      # how it went up to then (clean)
var _quiet := false          # ... and the field is empty (_relief)
var _made := 0
static var MORE := 0.3        # how many B1s there are on top of what the world has
var _start_foes := 0
var _came := 0               # droids that have walked in since


# ================================================================ which one

## The mission for a fight at pid, picked once and remembered until the
## fight is over (the landing screen shows it before you go down).
static func for_world(pid: String) -> String:
	if not Game.planets.has(pid):
		return "clear"
	var p: Dictionary = Game.planets[pid]
	var side := "defend" if p.owner == Game.REPUBLIC else "attack"
	var has_boss := false
	# The Hutts send enforcers, not an army with a plan: that one is a brawl.
	if not Game.enemies_at(pid).is_empty() and Game.enemies_at(pid).all(func(a): return a.faction == Game.HUTT):
		p.mission = "clear"
		return "clear"
	for a in Game.enemies_at(pid):
		for sq in a.squads:
			for t in sq.troopers:
				has_boss = has_boss or t.get("boss", false)
	var was := String(p.get("mission", ""))
	if KINDS.has(was) and side in KINDS[was].on and fits(was, pid) and (was == "general") == (has_boss and side == "attack"):
		return was
	var last: Array = Game.flags.get("missions", [])
	var kind := own(pid, side)
	if kind == "" or has_boss and side == "attack" or last.is_empty():
		kind = pick(side, has_boss, last, pid)
	p.mission = kind
	p.erase("tipped")
	if kind in TIPPED and side == "attack" and int(Game.flags.get("fights", last.size())) >= DroidKinds.QUIET and randf() < TIP_ODDS:
		p.tipped = true
	p.radio = DroidRadio.roll(pid, kind)
	return kind


## The next fight at pid is about this (Directives: High Command wants a
## prisoner freed, so there has to be one).
static func make(pid: String, kind: String) -> void:
	var p: Dictionary = Game.planets[pid]
	p.mission = kind
	p.erase("tipped")
	p.radio = DroidRadio.roll(pid, kind)


## Do they know you're coming, and how? "" = they don't.
## Always: when it is their attack, or a landing nobody could miss, under their
## own ships, or where they have beaten you before. Now and then: word got out.
## Never: a prisoner's rescue and the scientist's walk, unless one of those is so.
static func expected(pid: String) -> String:
	if not Game.planets.has(pid):
		return ""
	var p: Dictionary = Game.planets[pid]
	var k := for_world(pid)
	if p.owner == Game.REPUBLIC:
		return KNOWN_BY.get(k + "_ours", "")
	if p.get("beat_us", false):
		return "lost here before"
	if String(Game.orbit_state(pid).get("state", "")) == "theirs":
		return "enemy ships in orbit"
	if p.get("tipped", false):
		return "listening post"
	return KNOWN_BY.get(k, "")


## Worlds with a kind of ground, and fights, that no other has: the line in the
## planet panel, and what it says when you point at it.
const LANDS := {"mimban": ["Ground: trenches, mud, fog", "Missions only here: Trench assault (attack), Hold the line (defence)"]}


## Can there be a fight of this kind on that world? (Trenches: only on Mimban.)
static func fits(k: String, pid: String) -> bool:
	return String(KINDS.get(k, {}).get("world", pid)) == pid


## The fight that only this world has (Trench assault, Hold the line), as long
## as you haven't been in one: it comes first, for you may never be back there.
static func own(pid: String, side: String) -> String:
	for k in KINDS:
		if String(KINDS[k].get("world", "")) == pid and side in KINDS[k].on and not k in Game.flags.get("own_fights", []):
			return k
	return ""


static func pick(side: String, has_boss: bool, last: Array, pid := "") -> String:
	if has_boss and side == "attack":
		return "general"
	# The very first one is the plain fight.
	if last.is_empty():
		return "clear"
	var pool := []
	for k in KINDS:
		if not side in KINDS[k].on or not fits(k, pid):
			continue
		# Not the same as last time, and seldom the one before that.
		var n := int(KINDS[k].odds) * 2
		if k == String(last[-1]):
			n = 0
		elif last.size() > 1 and k == String(last[-2]):
			n = 1
		for i in n:
			pool.append(k)
	return pool[randi() % pool.size()] if not pool.is_empty() else "clear"


## The fight at pid is over: remember what it was, and pick anew next time.
static func done_at(pid: String) -> void:
	if not Game.planets.has(pid) or not Game.planets[pid].has("mission"):
		return
	var last: Array = Game.flags.get("missions", [])
	var fights := maxi(int(Game.flags.get("fights", 0)), last.size())
	if DroidRadio.at(pid):
		Game.flags["radio_last"] = fights
	Game.planets[pid].erase("radio")
	Game.flags["fights"] = fights + 1
	last.append(String(Game.planets[pid].mission))
	if KINDS.get(last[-1], {}).has("world") and not last[-1] in Game.flags.get("own_fights", []):
		Game.flags["own_fights"] = Game.flags.get("own_fights", []) + [last[-1]]
	Game.flags["missions"] = last.slice(-3)
	Game.planets[pid].erase("mission")
	if Game.planets[pid].has("op_after"):   # (High Command's prisoner took the big mission's place: Directives)
		Game.planets[pid].erase("op_after")
		Game.planets[pid].erase("op")


func _init(k: String, battle: Node, attack: bool) -> void:
	kind = k if KINDS.has(k) else "clear"
	info = KINDS[kind].duplicate(true)
	b = battle
	attacking = attack
	guards = bool(info.get("guards", false)) or (kind == "clear" and attack)


func spec() -> Dictionary:
	var s: Dictionary = info.duplicate(true)
	var land := Terrain.biome_key(b.planet_id)
	s.paved = MapLand.paved(land)
	s.mire = float((Terrain.GROUND.get(land, {}) as Dictionary).get("mire", 0.0)) > 0.0
	s.armour = bool(edge.get("armour", false))
	if edge.get("tank", false):
		s.tanks = 1
	s.landmark = LANDMARKS.get(String(info.get("landmark", "")), Vector2i.ZERO)
	# Now and then a field with one building instead of two.
	if kind == "clear" and randf() < 0.35:
		s.sites = [s.sites[0]]
	return s


# ================================================================ setting up

## How many of n droids stand on the field when it starts.
func first(n: int) -> int:
	strength = n
	var top: int = b.MAX_DEPLOY
	if info.has("first"):
		return mini(n, _few(int(info.first)))   # (a fight beside another regiment says so itself)
	match kind:
		"hold":
			return clampi(ceili(n * 0.5), mini(n, 2), _few(top - 1))
		"clear", "general", "secure":
			return mini(n, _few(top + 4))
		"trench":
			return clampi(ceili(n * DUG_IN), mini(n, 2), _few(DUG_IN_MOST))
		"line":
			return clampi(ceili(n * LINE_FIRST), mini(n, 2), _few(LINE_FIRST_MOST))
	return mini(n, _few(top + 2))


## The numbers in here are for eight clones. This many it is for a smaller
## detachment (TeamSize).
func _few(n: int, least := 1) -> int:
	return TeamSize.few(n, int(b.heads), least)


## ... and for something they all have to shoot at, or carry charges to, it is
## just as much as there are fewer of them.
func _part(n: int) -> int:
	return roundi(n * int(b.heads) / float(TeamSize.MOST))


## Everything is placed: add what the mission brings, and plan who comes later.
func set_up() -> void:
	zone = map.get("zone", Rect2i())
	line = map.get("line", {})
	for r in map.get("guns", []):
		guns.append({"rect": r, "name": "Siege gun" if kind == "gun" else "Cannon %d" % (guns.size() + 1), "set": -1, "blown": false})
	_start_foes = b.fighters(CIS).size()
	var w := clampi(roundi(strength / 4.0), 1, 3)
	match kind:
		"hold":
			# Nearly as many again as the world holds, a few every round.
			# (Four can't be everywhere at once: a few less again.)
			var left := clampi(roundi(strength * (0.38 + 0.37 * _part(TeamSize.MOST) / TeamSize.MOST)), _few(4), _few(12))
			for r in range(1, hold_for() - 1):
				var n := ceili(left / float(hold_for() - 1 - r))
				left -= n
				waves.append({"at": r, "n": n, "side": ["right", "top", "bottom"][randi() % 3] if r > 2 else "right"})
			_add_freed()
		"trench":
			_man_outposts()
			for r in SAP_ROUNDS:
				waves.append({"at": r, "n": maxi(1, roundi(strength * SAP_LOT)), "side": "saps"})
		"line":
			_plan_line()
		"relay":
			waves.append({"at": 2, "n": w, "side": "right"})
			waves.append({"at": 4, "n": w, "side": ["top", "bottom"][randi() % 2]})
			var at: Vector2i = map.relay
			relay = b._make_unit({"name": "Relay", "rank": "private", "role": "", "droid": true, "turret": true, "relay": true, "uid": -6001}, -1, REP, at)
			relay.merge({"thing": true, "hp": RELAY_HP, "max_hp": RELAY_HP, "ap": 0, "label": "Relay", "color": Color("6fd0ff"), "range": 0}, true)
			b.units.append(relay)
		"escort":
			w = clampi(roundi(strength / 5.0), 1, 3)
			waves.append({"at": 3, "n": w, "side": "left"})
			waves.append({"at": 5, "n": w, "side": ["top", "bottom"][randi() % 2]})
			_add_scientist()
		"general":
			for u in b.alive(CIS):
				if u.t.get("boss", false):
					boss = u
			if boss.is_empty():
				# A test battle, or he was dealt with some other way: their
				# highest rank leads.
				var men: Array = b.fighters(CIS)
				if not men.is_empty():
					boss = men[0]
					boss.label = "★"
					boss.hp += 4
					boss.max_hp = boss.hp
			if not boss.is_empty():
				boss.home = boss.cell
		"slice":
			gate = {"cell": map.gate, "i": b._doors.get(map.gate, -1), "cut": 0}
			alert = int(edge.get("alert", 0))
		"power":
			for r in map.gens:
				gens.append({"rect": r, "name": "Generator %d" % (gens.size() + 1), "off": false, "dead": false})
			alert = int(edge.get("alert", 0))
		"shield":
			dome = map.dome
			core = b._make_unit({"name": "Shield projector", "rank": "private", "role": "", "droid": true, "turret": true, "projector": true, "uid": -6004}, -1, CIS, (map.core as Rect2i).get_center())
			core.merge({"thing": true, "hp": _part(CORE_HP), "max_hp": _part(CORE_HP), "ap": 0, "label": "Projector", "range": 0, "shown": 9999, "awake": false, "idle": false}, true)
			b.units.append(core)
			if known != "":
				_send_for_more(2)
		"gun":
			for r in map.gens:
				gens.append({"rect": r, "name": CHARGES[gens.size()], "off": false, "dead": false})
			if edge.get("dome", false):
				dome = map.dome
			if known != "":
				_send_for_more(2)
		"bridge":
			for r in map.gens:
				gens.append({"rect": r, "name": WIRED[gens.size()], "off": false, "dead": false, "cut": 0})
			alert = int(edge.get("alert", 0))
		"streets":
			if known != "":
				_send_for_more(3, 1)
		"post":
			# (They don't give it up: a few more every other round.)
			for r in [2, 4, 6]:
				waves.append({"at": r, "n": maxi(1, w - 1) if r > 2 else w, "side": ["right", "top", "bottom"][randi() % 3]})
		"cells":
			if edge.get("open", false):
				for d in b.doors:
					if d.vault:
						d.state = "open"
			if known != "":
				_send_for_more(2)
		"secure":
			for s in map.sites:
				rooms.append({"rect": s.rect, "name": String(ROOMS.get(s.name, "Building")), "ours": false,
					"cells": (s.cells as Dictionary).keys().filter(func(c): return s.cells[c] != "#" and s.cells[c] != "T")})
			if known != "":
				_send_for_more(2)
	_add_tanks()
	_unload()
	# What the job before this one left them (see Operation): more of them on
	# the way in from the first round.
	if int(edge.get("rush", 0)) > 0:
		var first := waves.filter(func(w): return int(w.at) == 1)
		if first.is_empty():
			waves.push_front({"at": 1, "n": int(edge.rush), "side": ["top", "bottom", "right"][randi() % 3]})
		else:
			first[0].n += int(edge.rush)      # (one lot a round walks in: they come with it)


## Trench assault: a few plain droids lie in the shell holes in front, and a
## droideka stands behind the trench: it can't use one.
func _man_outposts() -> void:
	var men: Array = b.fighters(CIS)
	var holes := {}            # the number of a hole -> its tile nearest to the trench
	for c in b.trench.dents:
		var off := int(line.keys().map(func(q): return b._cheb(q, c)).min())
		if off >= 2 and off <= 6 and b.walkable(c) and map.start.all(func(q): return b._cheb(q, c) >= 6):
			var k: int = b.trench.dents[c]
			if not holes.has(k) or c.x > holes[k].x:
				holes[k] = c
	var spots := holes.values()
	spots.shuffle()
	var plain := men.filter(func(u): return not u.has("kind") and String(u.t.get("rank", "private")) == "private")
	for i in mini(_few(OUTPOSTS), mini(spots.size(), mini(plain.size(), men.size() / 2))):
		plain[i].cell = spots[i]
		plain[i].outpost = spots[i]
	for u in men.filter(func(o): return o.has("bubble_max") and b.trench.has(o.cell)):
		var back := range(zone.end.x, int(b.cols)).map(func(x): return Vector2i(x, u.cell.y)).filter(func(c): return b.walkable(c) and not b.trench.has(c))
		if not back.is_empty():
			u.cell = back[0]


## Hold the line: who comes when. A few every round, now and then along the
## flank, and the last lot is the heaviest.
func _plan_line() -> void:
	var left := maxi(roundi(strength * LINE_MORE), _few(6))
	var end := hold_for() - LINE_LAST_AT
	var last := maxi(2, roundi(left * LINE_LAST))
	left -= last
	for r in range(1, end):
		var n := ceili(left / float(end - r))
		var flank: bool = r in FLANK_ROUNDS and not (map.edges.get("flank", []) as Array).is_empty()
		if flank:
			n = mini(n, map.edges.flank.size())
		left -= n
		waves.append({"at": r, "n": n, "side": "flank" if flank else "right"})
	waves.append({"at": end, "n": last, "side": "right"})


const ROOMS := {"command_post": "Command post", "barracks": "Barracks", "signal_station": "Signal station", "relay_L": "Relay station",
	"depot": "Depot", "guard_post": "Guard post", "holding_block": "Cell block", "strongroom": "Strongroom"}


## Two more groups (or n), the first in `soon` rounds.
func _send_for_more(soon: int, n := 2) -> void:
	var w := clampi(roundi(strength / 4.0), 1, 3)
	for k in range(soon, soon + 2 * n, 2):
		waves.append({"at": int(b.round_no) + k, "n": w, "side": ["right", "bottom"][randi() % 2]})


## Where a tank stands on the map (FieldMap: rect, mid, way).
func tank_spot(u: Dictionary) -> Dictionary:
	for t in map.tanks + [map.armour]:
		if (t as Dictionary).get("mid", Vector2i(-1, -1)) == u.cell:
			return t
	return {"rect": Rect2i(u.cell - Vector2i.ONE, FieldMap.TANK), "mid": u.cell, "way": Vector2i.LEFT}


## Theirs stand where they are and shell the street. Ours is a gun of yours.
func _add_tanks() -> void:
	for t in map.get("tanks", []):
		var u: Dictionary = b._make_unit({"name": "Tank %d" % (tanks.size() + 1), "rank": "private", "role": "", "droid": true, "turret": true, "tank": true, "uid": -6010 - tanks.size()}, -1, CIS, t.mid)
		u.merge({"thing": true, "tank": true, "hp": _part(TANK_HP), "max_hp": _part(TANK_HP), "ap": 0, "label": "TANK", "range": 0, "shown": 9999, "awake": known != "", "idle": known == "",
			"rect": t.rect, "way": t.way}, true)
		b.units.append(u)
		tanks.append(u)
	if not (map.get("armour", {}) as Dictionary).is_empty():
		armour = b._make_unit({"name": ARMOUR.name, "rank": "private", "role": "", "droid": true, "turret": true, "tank": true, "uid": -6020}, -1, REP, map.armour.mid)
		armour.merge({"tank": true, "hp": ARMOUR.hp, "max_hp": ARMOUR.hp, "aim": ARMOUR.aim, "range": ARMOUR.range, "dmg": ARMOUR.dmg, "label": "TANK",
			"color": Color("6fd0ff"), "rect": map.armour.rect, "way": map.armour.way}, true)
		b.units.append(armour)


## The supply truck that came over the bridge instead of a tank: one more of
## everything they carry, like a supply crate.
func _unload() -> void:
	if not edge.get("truck", false):
		return
	for u in b.alive(REP):
		var left: Dictionary = u.get("left", {})
		for k in left:
			if k in BattlePerks.CARRIED:
				left[k] = int(left[k]) + 1


## The charges for a tank's hull every man has on him.
func stickies() -> int:
	return 2 if edge.get("truck", false) else 1


## How many rounds the zone has to be held.
func hold_for() -> int:
	return int(info.get("rounds", HOLD_ROUNDS))


## The prisoners the last team got out are here already, with a borrowed
## blaster and half their health.
func _add_freed() -> void:
	var men: Array = b.alive(REP)
	for t in edge.get("freed", []):
		for c in map.start:
			if not b.walkable(c):
				continue
			var m: Dictionary = b._make_unit(t, int(men[0].army) if not men.is_empty() else -1, REP, c)
			m.max_hp = maxi(CELL_HP, int(m.max_hp))
			m.hp = maxi(CELL_HP - 1, int(m.max_hp) / 2)
			m.aground = true          # (he doesn't jump out of the gunship: DropOff)
			m.color = Color("7dff9a")
			b.units.append(m)
			free.append(m)
			break


func _add_scientist() -> void:
	var t := {"name": SCIENTISTS[randi() % SCIENTISTS.size()], "rank": "private", "role": "", "cls": "medic", "uid": -6002,
		"ally": true, "scientist": true, "body": {"helmet": false, "back": "none"}}
	var at := Vector2i(-1, -1)
	for c in map.start:
		if b.walkable(c):
			at = c
			break
	if at.x < 0:
		return
	vip = b._make_unit(t, -1, REP, at)
	vip.merge({"vip": true, "unarmed": true, "hp": VIP_HP, "max_hp": VIP_HP, "util": "", "uses": 0, "range": 0, "move": 4, "label": "VIP",
		"color": Color("7dff9a"), "perks": [], "slicer": false}, true)
	b.units.append(vip)


## The prisoner is loose: from here on it is about him.
func freed(m: Dictionary) -> void:
	if kind == "cells":
		free.append(m)
		m.vip = true
		m.label = "VIP"
		m.color = Color("7dff9a")
		m.hp = maxi(int(m.hp), CELL_HP)
		m.max_hp = maxi(int(m.max_hp), int(m.hp))
		return
	if kind != "rescue":
		inmate = m
		return
	vip = m
	m.vip = true
	m.label = "VIP"
	m.color = Color("7dff9a")
	m.hp = maxi(int(m.hp), 5)
	m.max_hp = maxi(int(m.max_hp), int(m.hp))
	alarm("Empty cell found.")


# ================================================================ alarms and more droids

## The whole field wakes up, and more are on the way.
func alarm(why := "") -> void:
	if loud:
		return
	loud = true
	if _stays() and b.fighters(CIS).is_empty():
		return      # (nobody left to hear it, and more are on the way as it is: _relief)
	if b.animate:
		Sfx.play("alert_red")
	var w := clampi(roundi(strength / 4.0), 1, 3)
	var now: int = b.round_no
	match kind:
		"cannon":
			for k in [1, 3, 5].slice(0, int(b.heads) / 2 - 1):      # (one, two or three for detachments of 4, 6 and 8)
				waves.append({"at": now + k, "n": w, "side": ["right", "top", "bottom"][randi() % 3]})
		"rescue", "cells":
			# Between him and the way home, not behind him.
			for k in [0, 2, 4]:
				waves.append({"at": now + k, "n": w, "side": ["top", "bottom"][randi() % 2]})
		"general":
			waves.append({"at": now + 2, "n": w, "side": "right"})
		"secure", "shield", "gun":
			_send_for_more(2)
		"streets":
			_send_for_more(3, 1)
		"slice", "power", "bridge":
			shut_at = now + int(info.get("shut", SHUT))
			for k in [1, 3]:
				waves.append({"at": now + k, "n": w, "side": ["top", "bottom"][randi() % 2]})
	var woken := []
	for u in b.alive(CIS):
		if not u.get("awake", true):
			woken.append(u)
		u.awake = true
		u.idle = false
	b.wits.alarmed(woken)
	b._log_msg("[color=#ff6060]Alarm![/color] %s Droids alerted." % why)


## Who still has to come (the field may be empty for a moment).
func more_coming() -> bool:
	return waves.any(func(w): return int(w.n) > 0)


func _pending() -> int:
	var n := 0
	for w in waves:
		n += int(w.n)
	return n


func _next_wave() -> Dictionary:
	for w in waves:
		if int(w.at) <= int(b.round_no) and int(w.n) > 0:
			return w
	return {}


## Droids walk in from the edge. They act from their next turn.
func _arrive(w: Dictionary) -> float:
	var side := way_in(String(w.side), int(w.n))
	var spots := _entry(side, mini(int(w.n), _open_edge(side).size()))
	var t := 0.0
	var got := 0
	var lot := []
	for e in spots:
		var p := _recruit()
		var u: Dictionary = b._make_unit(p.t, int(p.army), CIS, e[0])
		u.awake = true
		u.idle = false
		b.units.append(u)
		lot.append(u)
		got += 1
		if b.animate and b.view:
			t = maxf(t, b.view.arrive(u, e[1], got * 0.35))
		if b.sight != null and not b.in_sight(u):
			b.sight.moved_unseen(u)
	b.wits.band(lot)
	if kind == "relay":
		b.wits.sappers(lot)
	for u in lot:
		b.wits.look(u)
	# (No room for all of them: the rest come next round.)
	w.n = int(w.n) - got if got > 0 else 0
	w.at = int(b.round_no) + 1
	_came += got
	_quiet = false
	if got > 0:
		b._log_msg("[color=#ff8a6a]Enemy reinforcements: %d (%s)[/color]" % [got, FROM[side]])
	return t


## The next droid to come: a real one held back, or a made-up B1.
func _recruit() -> Dictionary:
	if not waiting.is_empty():
		var p: Dictionary = waiting.pop_front()
		if b.reserves.has(p.army):
			(b.reserves[p.army] as Array).erase(p.t)
		return p
	return _another()


## A B1 the world's garrison knows nothing of.
func _another() -> Dictionary:
	_made += 1
	return {"t": {"name": "B1-%03d" % (500 + randi() % 400), "rank": "private", "role": "", "droid": true, "uid": -6100 - _made}, "army": -1}


## The B1s that come on top of a garrison of n: a group of droids loses the turn
## it is found on, and some never leave their posts (DroidWits).
func more(n: int) -> Array:
	var out := []
	if DroidWits.off or info.has("first") or info.get("quiet", false) or SoiFight.on(b) or RidgeFight.on(b):
		return out
	# (Fewer to hold out against: they come all the same, and nowhere else to go.)
	for i in roundi(n * MORE * (0.5 if kind == "hold" else 1.0)):
		out.append(_another())
	return out


## The side n droids can come in from as things stand: the one they mean to use,
## or another if your men are standing too close to it. With room for them all
## nowhere: where most of them fit.
func way_in(side: String, n: int) -> String:
	var order := [side]
	for s in ["right", "top", "bottom", "left"]:
		if s != side and (s != "left" or kind == "escort"):
			order.append(s)
	for s in order:
		if _open_edge(s).size() >= n:
			return s
	order.sort_custom(func(x, y): return _open_edge(x).size() > _open_edge(y).size())
	return order[0]


## The tiles along one side with nobody on them and none of your men near.
func _open_edge(side: String) -> Array:
	var mine: Array = b.alive(REP)
	return (map.edges.get(side, []) as Array).filter(func(c): return b.walkable(c) and not mine.any(func(m): return Vector2(m.cell).distance_to(Vector2(c)) < 5.0))


## n tiles next to each other on one side: [[tile, the tile off the field he
## comes from]].
func _entry(side: String, n: int) -> Array:
	var way: Vector2i = OUT.get(side, Vector2i.RIGHT)
	if side == "flank":
		way = Vector2i.UP if map.edges.flank[0].y == 0 else Vector2i.DOWN
	var free := _open_edge(side)
	if free.is_empty() or free.size() < n:
		return []
	var c0: Vector2i = free[randi() % free.size()]
	free.sort_custom(func(x, y): return Vector2(x).distance_squared_to(Vector2(c0)) < Vector2(y).distance_squared_to(Vector2(c0)))
	return range(n).map(func(i): return [free[i], free[i] + way * 2])


# ================================================================ the clock

## Your turn is about to start. Returns how long it takes to show.
func new_round() -> float:
	var t := 0.0
	for i in guns.size():
		if int(guns[i].set) >= 0 and not guns[i].blown:
			t = maxf(t, _blow(i))
	if fuse >= 0 and over == "":
		t = _blow(0)
	if kind in ["hold", "line"] and not after:
		held += 1
		if held >= hold_for():
			over = REP
			if kind == "line":
				_break_them()
	if guards and not loud and kind in ["cannon"] and int(b.round_no) >= LOUD_BY:
		alarm("Patrol missing.")
	return t


## Help is here: what droids are left on the field don't get away from the
## gunships. (MissionView._gunships shows it.)
func _break_them() -> void:
	b._log_msg("[color=#7dff9a]Gunships overhead. Droid attack broken.[/color]")
	struck = b.fighters(CIS)
	for u in struck:
		u.hp = 0
		u.ow = {}


## The droids have all moved: who holds the zone, and who walks in now.
func droids_done() -> float:
	var shown := 0.0
	match kind if not after else "":
		"slice", "power":
			_watch_gate()
		"bridge":
			_watch_gate()
			if over == CIS:
				shown = _blow_bridge()
		"post":
			_watch_post()
		"cells", "shield", "gun", "streets":
			if not loud and known == "" and b.fighters(CIS).any(func(u): return u.get("awake", true)):
				alarm("Alarm raised.")
		"secure":
			_watch_rooms()
		"docks":
			shown = _watch_pad()
		"trench":
			_watch_trench()
	if kind in ["hold", "line"] and not after:
		if _inside(CIS) > _inside(REP):
			slip += 1
			b._log_msg("[color=#ff6060]Enemy holds the %s.[/color] %s" % [String(info.get("zone_name", "landing zone" if kind == "hold" else "trench")).to_lower(), "Lost next round unless cleared." if slip < SLIP else ""])
			if slip >= SLIP:
				over = CIS
		else:
			slip = 0
	var t := 0.0
	var w := _next_wave()
	# With nobody left on the field the next lot comes at once. (With a prisoner
	# to get out you have the time until they were due.)
	if w.is_empty() and b.fighters(CIS).is_empty() and not _stays():
		for x in waves:
			if int(x.n) > 0:
				w = x
				break
	if not w.is_empty() and (over == "" or after):
		t = _arrive(w)
	if over == "" or after:
		_take_aim()
	return maxf(t, shown)


## How many of them stand in the zone, or in the trench it is about.
func _inside(side: String) -> int:
	return b.fighters(side).filter(func(u): return line.has(u.cell) if not line.is_empty() else zone.has_point(u.cell)).size()


## Their trench is yours once the droids' turn is over with enough of yours in
## it and none of theirs.
func _watch_trench() -> void:
	var ours := _inside(REP)
	var theirs := _inside(CIS)
	if ours == 0:
		return
	if theirs > 0:
		b._log_msg("[color=#ffd166]Droid trench contested. Hostiles inside: %d[/color]" % theirs)
	elif ours < takers():
		b._log_msg("[color=#ffd166]Droid trench clear. Soldiers inside: %d/%d[/color]" % [ours, takers()])
	else:
		over = REP


## How many of yours that takes: never more than are still standing.
func takers() -> int:
	return mini(TAKE_WITH, maxi(1, b.fighters(REP).size()))


# ================================================================ the city: bridge, tanks, command post

## Time's up: they blow it, with everyone who is still on it.
func _blow_bridge() -> float:
	var hits := []
	for u in b.units:
		if u.hp > 0 and (map.bridge as Rect2i).has_point(u.cell):
			var got: int = b.perks.hurt(u, BRIDGE_DMG, true)
			hits.append({"u": u, "dmg": got, "killed": u.hp <= 0})
	b._log_msg("[color=#ff6060]Bridge destroyed[/color]%s" % (". Units hit: %d" % hits.size() if not hits.is_empty() else ""))
	return b.view.goals.blow_bridge(hits) if b.animate and b.view else 0.0


## Every tank of theirs picks the spot its next shell comes down on: where it
## gets most of the men they know about, with a clear line to one of them. You
## see it, and have a turn to get out of there (or to finish the tank first).
func _take_aim() -> void:
	shells.clear()
	var guns_up: Array = tanks.filter(func(t): return int(t.hp) > 0)
	if not loud and known == "" and tanks.any(func(t): return int(t.hp) < int(t.max_hp)):
		alarm("Tank under fire.")
	elif not loud and known == "" and guns_up.any(func(t): return not t.awake and b._awake(t)):
		alarm("Droid tank alerted.")
	guns_up = guns_up.filter(func(t): return t.awake and int(t.get("stunned", 0)) == 0)
	if guns_up.is_empty():
		return
	var men: Array = b.alive(REP)
	if b.sight != null:
		b.sight.droids_look()
		men = b.sight.foes()
	for t in guns_up:
		var best := Vector2i(-1, -1)
		var top := 0.0
		for m in men:
			var d := Vector2(m.cell).distance_to(Vector2(t.cell))
			if d > TANK_FAR or (t.rect as Rect2i).grow(1).has_point(m.cell) or not b.sight_line(t.cell, m.cell).ok:
				continue
			for c in b.strike_cells(m.cell):
				if (t.rect as Rect2i).grow(2).has_point(c) or shells.any(func(o): return b._cheb(o.cell, c) <= 2):
					continue
				var score := 0.0
				for x in b.strike_cells(c):
					for o in men:
						if o.cell == x:
							score += 2.1 if x == c else 1.0
				if score > top:
					top = score
					best = c
		if best.x >= 0:
			shells.append({"cell": best, "tank": t})
			if b.animate and b.view:
				b.view.goals.tank_aims(t, best)
	if not shells.is_empty():
		if b.animate:
			Sfx.play("alert_red")
		b._log_msg("[color=#ff6060]Tank shell%s incoming.[/color] Impact: end of your turn, red zone" % (" x%d" % shells.size() if shells.size() > 1 else ""))


## Your turn is over: they come down. A tank that is a wreck by now doesn't fire.
func shells_land() -> float:
	var t := 0.0
	for s in incoming():
		t = maxf(t, b._strike(s.cell, CIS, s.tank))
	shells.clear()
	return t


## The ones that will come down: not from a tank that is a wreck by now, or
## that somebody has stunned.
func incoming() -> Array:
	return shells.filter(func(s): return int(s.tank.hp) > 0 and int(s.tank.get("stunned", 0)) == 0)


# (What only the ridge does: RidgeFight.)

## A side's turn begins, everybody has his actions.
func turn_began(_side: String) -> void:
	pass


## Is there still something to decide this turn? Then it doesn't end by itself.
func asks() -> bool:
	return false


## Does somebody hear a droid on this tile, so that it shows?
func hears(_c: Vector2i) -> bool:
	return false


## Tiles the first picture takes in ([]: your own men and what's in front of them).
func first_look() -> Array:
	return []


## Does this man of yours keep still this turn, whatever anybody tells him?
func quiet(_u: Dictionary) -> bool:
	return false


## Is this man of yours lying low, and this droid too far off to find him?
func hidden(_m: Dictionary, _d: Dictionary) -> bool:
	return false


## How far this one sees from there (-1: as far as anybody).
func eyes(_u: Dictionary, _c: Vector2i) -> float:
	return -1.0


func in_shell(c: Vector2i) -> bool:
	return incoming().any(func(s): return b._cheb(s.cell, c) <= 1)


## A step of the job is done, or lost: you hear which.
func _tell(done: bool, wait := 0.0) -> void:
	if b.animate and b.view:
		b.view.after(wait, func(): Sfx.play("goal_done" if done else "goal_lost"))


## A tank that has just been knocked out: still something to kneel behind.
func _wrecks() -> void:
	for t in tanks + ([armour] if not armour.is_empty() else []):
		if int(t.hp) <= 0 and not t.get("wrecked", false):
			t.wrecked = true
			b.grid[t.cell.x][t.cell.y] = b.CRATE
			_tell(t.side == CIS, 1.2)
			if t.side == CIS:
				b._log_msg("[color=#7dff9a]Droid tank destroyed: %d/%d[/color]" % [tanks.filter(func(o): return int(o.hp) <= 0).size(), tanks.size()])
			else:
				b._log_msg("[color=#ff8a6a]%s lost.[/color] Crew: safe" % t.t.name)


## The command post goes to whoever has more men beside it when the droids'
## turn ends, a step at a time.
func _watch_post() -> void:
	# (The ones who walk in are up and about, but they haven't seen anybody yet.)
	if not loud and known == "" and b.fighters(CIS).any(func(u): return u.get("awake", true)) and (b.sight == null or not b.sight.known.is_empty()):
		alarm("Alarm raised.")
	var n := _at_post()
	if n[0] > n[1]:
		taken += 1
		b._log_msg("[color=#7dff9a]Command post: %d/%d[/color]" % [taken, CAPTURE])
		if taken >= CAPTURE:
			over = REP
	elif n[1] > n[0] and taken > 0:
		taken -= 1
		b._log_msg("[color=#ff6060]Command post slipping: %d/%d[/color]" % [taken, CAPTURE])
		_tell(false)
	elif n[0] > 0:
		b._log_msg("[color=#ffd166]Command post contested[/color]")
	if b.animate and b.view:
		b.view.goals.post_state(taken, CAPTURE)


## [yours, theirs] in the zone.
func _at_post() -> Array:
	return [REP, CIS].map(func(side): return b.fighters(side).filter(func(u): return zone.has_point(u.cell)).size())


## Any droid that has seen you and is still standing calls it in, and three
## rounds of that is an alarm. After it the gate is locked down for good.
func _watch_gate() -> void:
	if loud:
		if int(b.round_no) >= shut_at:
			over = CIS
		return
	# (Awake is not enough: one of them has to have had a man in sight this round,
	# and longer than a moment ago.)
	var up: Array = b.fighters(CIS).filter(func(u): return u.get("awake", true) and not b.wits.caught(u))
	if up.is_empty() or b.sight != null and not b.sight.known.values().any(func(k): return int(k.round) == int(b.round_no)):
		return
	alert += 1
	if alert >= alert_at():
		alarm("Alarm raised.")
	else:
		b._log_msg("[color=#ff8a6a]Alarm: %d/%d[/color] (%s)" % [alert, alert_at(), up[0].t.name])


func alert_at() -> int:
	return int(info.get("alert", ALERT))


## A generator goes off, or on again. Whoever stands guard nearest comes to
## see what's wrong with it; with all of them off at once it's done.
func _switch(i: int, off: bool, dead := false, wrecked := false) -> void:
	var g: Dictionary = gens[i]
	g.off = off
	g.dead = dead
	if b.animate and b.view:
		b.view.goals.gen_state(i, off, wrecked)
	if gens.all(func(x): return x.off):
		if kind != "gun":
			over = REP
			return
		fuse = int(b.round_no)
		b._log_msg("[color=#ffd166]All charges set.[/color] Detonation: next turn. Safe distance: %d tiles" % (BIG_BLAST + 1))
		alarm("Charges spotted.")
		return
	if off and not dead:
		var near := _crew_of(i)
		if not near.is_empty():
			b._wake_post(near[0])


## The droids that see to generator i: the nearest few that can walk.
func _crew_of(i: int) -> Array:
	var mid := Vector2((gens[i].rect as Rect2i).get_center())
	var all: Array = b.fighters(CIS)
	all.sort_custom(func(x, y): return Vector2(x.cell).distance_to(mid) < Vector2(y.cell).distance_to(mid))
	return all.slice(0, CREW)


## Is one of yours standing by it? Then no droid gets at the switch.
func _watched(g: Dictionary) -> bool:
	return b.fighters(REP).any(func(u): return _by_gun(u.cell, g))


## A building is ours once the droids' turn is over with a man of ours in it
## and none of theirs. It stays ours.
func _watch_rooms() -> void:
	if not loud and known == "" and b.fighters(CIS).any(func(u): return u.get("awake", true)):
		alarm("Alarm raised.")
	for r in rooms:
		if r.ours:
			continue
		var there := func(side: String) -> bool: return b.fighters(side).any(func(u): return r.cells.has(u.cell))
		if there.call(REP) and not there.call(CIS):
			r.ours = true
			b._log_msg("[color=#7dff9a]%s captured[/color]" % r.name)
			_tell(true)
	if rooms.all(func(r): return r.ours):
		over = REP


## The commander: when he comes, and whether he gets off.
func _watch_pad() -> float:
	if boss.is_empty():
		# With nobody left to wait for he comes at once.
		if int(b.round_no) >= int(edge.get("head", HEAD)) or b.fighters(CIS).is_empty():
			return _chief_comes()
		return 0.0
	if int(boss.hp) <= 0 or not zone.has_point(boss.cell):
		return 0.0
	if b.fighters(REP).any(func(u): return zone.has_point(u.cell)):
		b._log_msg("[color=#ffd166]Lift-off blocked: pad occupied[/color]")
		return 0.0
	engines += 1
	if engines < ENGINES:
		b._log_msg("[color=#ff6060]%s at the shuttle. Lift-off: next round[/color]" % boss.t.name)
		return b.view.goals.shuttle_warm() if b.animate and b.view else 0.0
	over = CIS
	away = true
	b._log_msg("[color=#ff6060]%s escaped[/color]" % boss.t.name)
	return b.view.goals.shuttle_off(boss) if b.animate and b.view else 0.0


## Out of the base he comes, from the side that is furthest from his shuttle.
func _chief_comes() -> float:
	var t: Dictionary = edge.get("chief", {})
	if t.is_empty():
		t = {"name": "Tactical Droid TX-41", "rank": "lieutenant", "role": "", "droid": true, "boss": true}
	var best := ""
	var far := -1.0
	for side in ["top", "bottom"]:
		var open := _open_edge(side)
		if open.size() < 2:
			continue
		for c in open:
			var d := Vector2(c).distance_to(Vector2(zone.get_center()))
			if d > far:
				far = d
				best = side
	if best == "":
		best = way_in("right", 2)
	if best == "":
		return 0.0
	var out: Vector2i = OUT[best]
	var open := _open_edge(best)
	open.sort_custom(func(p, q): return Vector2(p).distance_squared_to(Vector2(zone.get_center())) > Vector2(q).distance_squared_to(Vector2(zone.get_center())))
	var shown := 0.0
	for i in mini(open.size(), 1 + int(edge.get("escort", 2))):
		var p := {"t": t, "army": -1}
		if i > 0:
			p = _recruit()
		elif not t.has("uid"):
			t.uid = -6003
		var u: Dictionary = b._make_unit(p.t, int(p.army), CIS, open[i])
		u.awake = true
		u.idle = false
		if i == 0:
			u.hp = CHIEF_HP - (TeamSize.MOST - int(b.heads)) + 2 * int(t.get("fled", 0))      # (each time he gets away he comes back tougher)
			u.max_hp = u.hp
			u.label = "★"
			u.shown = 9999        # (the gunship has him on its scanner)
			boss = u
		else:
			_came += 1
		b.units.append(u)
		if b.animate and b.view:
			shown = maxf(shown, b.view.arrive(u, open[i] + out * 2, i * 0.35))
	b._log_msg("[color=#ff8a6a]%s spotted, heading for the shuttle[/color]" % t.name)
	return shown


const OUT := {"right": Vector2i.RIGHT, "left": Vector2i.LEFT, "top": Vector2i.UP, "bottom": Vector2i.DOWN}


## Went as it should? A job of an operation that is won "clean" gives the next
## team a better start (Operation).
func clean(winner: String) -> bool:
	if winner != REP:
		return false
	if after:
		return _was_clean      # (the time they took over the prisoner doesn't count)
	match kind:
		"slice", "power", "bridge":
			return not loud
		"streets":
			return int(b.round_no) <= QUICK
		"cells":
			# (Everyone out, and before the alarm, or fast.)
			return free.size() == _cells() and free.all(func(m): return int(m.hp) > 0) and (not loud or int(b.round_no) <= QUICK + 1)
		"secure", "shield":
			return int(b.round_no) <= QUICK
		"gun":
			return int(b.round_no) <= QUICK + 1
		"cannon", "rescue":
			return int(b.round_no) <= QUICK + 1
		"hold":
			# (With prisoners to look after it's about them.)
			return free.all(func(m): return int(m.hp) > 0) if not (edge.get("held", []) as Array).is_empty() else slip == 0
	return b.fighters(REP).size() * 2 > b.units.filter(func(u): return u.side == REP and not u.get("turret", false) and not u.get("holding", false)).size()


## A charge goes off: the cannon is a wreck, and anyone near it is hit.
func _blow(i: int) -> float:
	var g: Dictionary = guns[i]
	g.blown = true
	g.set = -1
	var r: Rect2i = g.rect
	var far := BIG_BLAST if kind == "gun" else BLAST
	var dmg := BIG_BLAST_DMG if kind == "gun" else BLAST_DMG
	for c in FieldMap._cells(r):
		b.grid[c.x][c.y] = b.CRATE     # what is left of it is still something to kneel behind
	var hits := []
	for u in b.units:
		if u.hp <= 0 or not r.grow(far).has_point(u.cell):
			continue
		var got: int = b.perks.hurt(u, dmg, true)
		hits.append({"u": u, "dmg": got, "killed": u.hp <= 0})
	b._log_msg("[color=#7dff9a]Destroyed: %s[/color]%s" % [g.name, ". Units hit: %d" % hits.size() if not hits.is_empty() else ""])
	_tell(true, 2.6)
	if guns.all(func(x): return x.blown):
		over = REP
	return b.view.blow_gun(i, hits) if b.animate and b.view else 0.0


# ================================================================ who has won

func result() -> String:
	_wrecks()
	if leaving or _inmate_dead():
		return CIS
	if not after:
		var r := _outcome()
		if r != REP or kind in PRISON or not _locked_up():
			if r == "":
				_relief()
			return r
		# The job is done, and one of ours is still in a cell.
		_was_clean = clean(REP)
		after = true
		b.power_down(kind == "general")
		b._log_msg("[color=#7dff9a]%s[/color] [color=#ffd166]Prisoner: still locked up[/color]" % (String(info.won).trim_suffix(".") + "."))
		_tell(true)
	if b.fighters(REP).filter(func(u): return not u.get("unarmed", false)).is_empty():
		return CIS
	if not _locked_up():
		return REP
	_relief()
	return ""


## Freed, and then he bled out: that isn't getting him out.
func _inmate_dead() -> bool:
	return inmate.has("down") and String(inmate.down.out) == "dead"


## Can they give it up? Once there is nothing but the cell left to fight for,
## and more droids on their way for as long as they stay.
func can_leave() -> bool:
	return _locked_up() and (after or kind in PRISON and calls > 0)


## The button for that: [what it says, when it asks again, its tooltip].
func leave_words() -> Array:
	return ["Fall back", "Mission lost. Sure?", "Leave the prisoner behind. Mission: lost."]


## Is it about somebody who has to be got out, whoever else is still standing?
func _stays() -> bool:
	return after or kind in PRISON


## With the last droid down the prisoner still has to be got out, and there is a
## timer until more of them arrive.
func _relief() -> void:
	if not _stays() or not b.fighters(CIS).is_empty() or tanks.any(func(t): return int(t.hp) > 0):
		return
	if not _quiet:
		_quiet = true
		b.power_down(false)
		if more_coming():
			_say_relief()
	if more_coming():
		return
	if kind in PRISON and not swept:
		swept = true
		b._log_msg("[color=#7dff9a]All hostiles neutralised. Bonus: +%d credits[/color]" % SWEEP_PAY)
	calls += 1
	waves.append({"at": int(b.round_no) + RELIEF, "n": mini(clampi(roundi(strength / 4.0), 1, 3) + calls, _few(RELIEF_MOST)), "side": ["right", "top", "bottom"].pick_random(), "called": true})
	_say_relief()


## None left for the moment, and he still has to be got out.
func area_clear() -> bool:
	return _quiet and b.fighters(CIS).is_empty()


func _say_relief() -> void:
	b._log_msg(("" if after else "[color=#7dff9a]Area clear.[/color] ") + "[color=#ffd166]Enemy reinforcements: %s[/color]" % _rounds(relief_in()))
	if b.animate:
		Sfx.play("alert_red")


## Rounds until the next of them walk in (0 = when this turn ends), or -1:
## there are droids here to worry about, or nobody comes.
func relief_in() -> int:
	if not _stays() or not b.fighters(CIS).is_empty() or not more_coming():
		return -1
	var at: Array = waves.filter(func(w): return int(w.n) > 0).map(func(w): return int(w.at))
	return maxi(0, int(at.min()) - int(b.round_no))


static func _rounds(n: int) -> String:
	return "end of this turn" if n <= 0 else "%d round%s" % [n, "" if n == 1 else "s"]


func _outcome() -> String:
	if over != "":
		return over
	if b.fighters(REP).filter(func(u): return not u.get("unarmed", false)).is_empty():
		return CIS if fuse < 0 else REP      # (with all the charges on it the gun goes up without them)
	if kind == "cells" and not _locked_up():
		var up := free.filter(func(m): return int(m.hp) > 0)
		if up.is_empty():
			return CIS
		if up.all(func(m): return zone.has_point(m.cell)):
			return REP
	if not vip.is_empty():
		if int(vip.hp) <= 0:
			return CIS
		if zone.has_point(vip.cell):
			return REP
	if not relay.is_empty() and int(relay.hp) <= 0:
		return CIS
	if not core.is_empty() and int(core.hp) <= 0:
		return REP
	if not boss.is_empty() and int(boss.hp) <= 0:
		return REP
	var rolling := tanks.any(func(t): return int(t.hp) > 0)
	if kind == "streets" and not rolling:
		return REP
	if b.fighters(CIS).is_empty() and not more_coming() and not rolling and not kind in PRISON and (kind != "docks" or not boss.is_empty()):
		# (With nobody left to stop them, somebody just walks up to the gate.)
		return REP
	return ""


func last_word(winner: String) -> String:
	if leaving:
		return "Prisoner left behind"
	if _inmate_dead():
		return "Prisoner lost"
	if after and winner != REP:
		return "Detachment lost"
	return String(info.won if winner == REP else info.lost)


## Is there somebody besides a class who does a medic's work (Downed)?
func aid_post() -> bool:
	return false


## Winning pays something on top of the ground you take.
func pay(spoils: Dictionary) -> void:
	for k in info.pay:
		spoils[k] = int(spoils.get(k, 0)) + int(info.pay[k])
	if swept:
		spoils.credits = int(spoils.get("credits", 0)) + SWEEP_PAY


## The prisoners who are still in their cells.
func _locked_up() -> bool:
	return b.props.any(func(p): return p.kind == "captive" and not p.used)


func _cells() -> int:
	return b.props.filter(func(p): return p.kind == "captive").size()


# ================================================================ the shield

## Is this tile under it?
func under(c: Vector2i) -> bool:
	return not dome.is_empty() and Vector2(c).distance_to(dome.mid) <= float(dome.r)


## A bolt stops at the shield, whichever side it comes from. Men walk through
## it, and whatever is thrown slowly enough goes in too.
func shielded(a: Vector2i, c: Vector2i) -> bool:
	if dome.is_empty():
		return false
	if under(a) != under(c):
		return true
	if under(a):
		return false
	return Geometry2D.get_closest_point_to_segment(dome.mid, Vector2(a), Vector2(c)).distance_to(dome.mid) <= float(dome.r)


# ================================================================ what your men can do

func _by_gun(c: Vector2i, g: Dictionary) -> bool:
	return (g.rect as Rect2i).grow(1).has_point(c)


func options(u: Dictionary) -> Array:
	var out := []
	for i in guns.size():
		var g: Dictionary = guns[i]
		if kind == "gun" or g.blown or int(g.set) >= 0 or not _by_gun(u.cell, g):
			continue
		out.append({"kind": "mission", "i": i, "act": "plant", "label": "Plant charge", "cost": 1, "ok": true, "cell": _nearest_cell(u.cell, g.rect),
			"desc": "Detonates: start of your next turn\nBlast radius: %d tiles\nRisk: droids can remove it" % BLAST})
	for i in gens.size():
		var g: Dictionary = gens[i]
		var here := _by_gun(u.cell, g)
		if g.dead or over != "" or not here and not (b._perk(u, "sig_remote") and _far(u.cell, g.rect) <= BattlePerks.REMOTE):
			continue
		var at := _nearest_cell(u.cell, g.rect)
		if kind == "bridge":
			if here:
				out.append({"kind": "mission", "i": i, "act": "disarm", "label": "Disarm charge: %s (%d/%d)" % [String(g.name).to_lower(), g.cut, WIRES], "cost": 1, "ok": true, "cell": at,
					"desc": "Noise: none\nProgress: +%s" % ("%d per action" % WIRES if _sapper(u) else "1 per action (Ordnance: +%d)" % WIRES)})
			continue
		if kind == "gun":
			if here and not g.off:
				out.append({"kind": "mission", "i": i, "act": "charge", "label": "Plant charge: %s" % String(g.name).to_lower(), "cost": 1, "ok": true, "cell": at,
					"desc": "Detonation: start of your next turn, once all %d are set\nBlast radius: %d tiles\nRemoval: %s" % [gens.size(), BIG_BLAST, "blocked (Ordnance)" if _sapper(u) else "any droid that reaches it"]})
			continue
		if not g.off:
			out.append({"kind": "mission", "i": i, "act": "off", "label": "Shut down %s" % String(g.name).to_lower(), "cost": 1, "ok": true, "cell": at,
				"desc": "Noise: none\nRestart: %s" % ("locked out (Signaller)" if u.get("slicer", false) else "any droid that reaches it")})
		if here:
			out.append({"kind": "mission", "i": i, "act": "wreck", "label": "Wreck %s" % String(g.name).to_lower(), "cost": 1, "ok": true, "cell": at,
				"desc": "Noise: %s\nRestart: impossible" % ("alarm already raised" if loud else "raises the alarm")})
	for i in tanks.size():
		var t: Dictionary = tanks[i]
		if int(t.hp) > 0 and int(u.get("stuck", 0)) < stickies() and (t.rect as Rect2i).grow(1).has_point(u.cell):
			out.append({"kind": "mission", "i": i, "act": "sticky", "label": "Stick charge on %s" % String(t.t.name).to_lower(), "cost": 1, "ok": true, "cell": _nearest_cell(u.cell, t.rect),
				"desc": "Damage: %d\nCharges: %d" % [_sticky(u), stickies() - int(u.get("stuck", 0))]})
	for g in _cell_goals():
		for i in b.doors.size():
			var d: Dictionary = b.doors[i]
			if d.cell == g and b._cheb(u.cell, d.cell) <= 1:
				out.append({"kind": "mission", "i": i, "act": "breach", "label": "Breach cell door", "cost": 1, "ok": true, "cell": d.cell,
					"desc": "Cost: 1 action" + ("" if b.fighters(CIS).is_empty() else "\nNoise: alerts all droids\nQuiet option: Signaller slices the lock")})
	if not gate.is_empty() and over == "" and b._cheb(u.cell, gate.cell) <= (BattlePerks.REMOTE if b._perk(u, "sig_remote") else 1):
		var by := 2 if u.get("slicer", false) else 1
		out.append({"kind": "mission", "i": gate.i, "act": "cut", "label": "Slice gate lock (%d/%d)" % [gate.cut, LOCK], "cost": 1, "ok": true, "cell": gate.cell,
			"desc": "Noise: none\nProgress: +%d per action%s" % [by, "" if by == 2 else " (Signaller: +2)"]})
		out.append({"kind": "mission", "i": gate.i, "act": "blow", "label": "Blow gate", "cost": 1, "ok": b._cheb(u.cell, gate.cell) <= 1, "cell": gate.cell,
			"desc": "Gate: opens now%s" % ("" if loud else "\nNoise: raises the alarm"), "why": "Range: 1 tile"})
	return out


func _far(c: Vector2i, r: Rect2i) -> int:
	return b._cheb(c, _nearest_cell(c, r))


func _nearest_cell(from: Vector2i, r: Rect2i) -> Vector2i:
	return Vector2i(clampi(from.x, r.position.x, r.end.x - 1), clampi(from.y, r.position.y, r.end.y - 1))


## A charge he has set stays set.
func _sapper(u: Dictionary) -> bool:
	return Classes.of(u.t) == "ordnance"


## What a charge on a tank does in his hands.
func _sticky(u: Dictionary) -> int:
	return STICKY + (4 if _sapper(u) else 0)


## Does one of options(u). Returns how long it takes to show.
func use(u: Dictionary, opt: Dictionary) -> float:
	match String(opt.act):
		"plant":
			var g: Dictionary = guns[opt.i]
			g.set = int(b.round_no)
			b._log_msg("[color=#ffd166]%s planted a charge: %s[/color] Detonates next turn. Get clear." % [u.t.name, String(g.name).to_lower()])
			if b.animate and b.view:
				b.view.set_charge(opt.i, true)
				b.view.grunt(u, "go")
			alarm("Charge spotted.")
		"breach":
			b.doors[opt.i].state = "open"
			b.doors[opt.i].blown = true
			b._log_msg("[color=#7dff9a]%s breached the cell door[/color] %s" % [u.t.name, b._vault_line()])
			if b.animate and b.view:
				b.view.breach(opt.i, u)
			alarm("Explosion heard.")
		"cut":
			gate.cut = int(gate.cut) + (2 if u.get("slicer", false) else 1)
			if int(gate.cut) < LOCK:
				b._log_msg("%s slices the gate lock: %d/%d" % [u.t.name, gate.cut, LOCK])
			else:
				b.doors[gate.i].state = "open"
				b._log_msg("[color=#7dff9a]%s slices the gate lock. Gate open.[/color]" % u.t.name)
				over = REP
		"charge":
			b._log_msg("[color=#7dff9a]%s planted a charge: %s.[/color]%s" % [u.t.name, String(gens[opt.i].name).to_lower(), " Tamper-proof." if _sapper(u) else ""])
			if b.animate and b.view:
				b.view.grunt(u, "go")
			_switch(opt.i, true, _sapper(u))
		"disarm":
			var g: Dictionary = gens[opt.i]
			g.cut = mini(WIRES, int(g.cut) + (WIRES if _sapper(u) else 1))
			if int(g.cut) < WIRES:
				b._log_msg("%s works on the charge: %s, %d/%d" % [u.t.name, String(g.name).to_lower(), g.cut, WIRES])
			else:
				b._log_msg("[color=#7dff9a]%s disarmed a charge: %s[/color]" % [u.t.name, String(g.name).to_lower()])
				_switch(opt.i, true, true)
		"sticky":
			var t: Dictionary = tanks[opt.i]
			u.stuck = int(u.get("stuck", 0)) + 1
			var h: Dictionary = b.perks._hit(u, t, _sticky(u), true)
			b._log_msg("[color=#7dff9a]%s stuck a charge on %s: %d damage[/color]" % [u.t.name, String(t.t.name).to_lower(), int(h.dmg)])
			if b.animate and b.view:
				return b.view.goals.sticky(u, t, h)
		"off":
			b._log_msg("[color=#7dff9a]%s shuts down %s.[/color]%s" % [u.t.name, String(gens[opt.i].name).to_lower(), " Locked out." if u.get("slicer", false) else ""])
			_switch(opt.i, true, u.get("slicer", false))
		"wreck":
			b._log_msg("[color=#7dff9a]%s wrecks %s.[/color]" % [u.t.name, String(gens[opt.i].name).to_lower()])
			_switch(opt.i, true, true, true)
			alarm("Alarm raised.")
		"blow":
			b.doors[gate.i].state = "open"
			b.doors[gate.i].blown = true
			b._log_msg("[color=#7dff9a]%s blows the gate.[/color]" % u.t.name)
			if b.animate and b.view:
				b.view.breach(gate.i, u)
			alarm("Alarm raised.")
			over = REP
	return 0.3 if b.animate else 0.0


# ================================================================ playing it without you

## What this unit does about the mission this turn, or -1.0 to fight on as
## usual. May take his whole turn, or leave him an action for ai_act.
func act(u: Dictionary) -> float:
	if u.get("thing", false):
		return 0.0
	if u.side == CIS:
		return await _droid_act(u) if not after else -1.0
	if is_vip(u):
		return await _vip_act(u)
	if after:
		return await _cell_act(u)
	if not tanks.is_empty() and not u.get("turret", false):
		var tt: float = await _tank_act(u)
		if tt >= 0.0:
			return tt
	match kind:
		"cannon":
			return await _gun_act(u)
		"rescue", "cells":
			return await _cell_act(u)
		"slice":
			return await _gate_act(u)
		"power", "gun", "bridge":
			return await _gen_act(u)
	return -1.0


## Out from under a shell first. Then a charge on the tank, if he can reach it.
func _tank_act(u: Dictionary) -> float:
	if in_shell(u.cell) and int(u.ap) > 0:
		var out := _out_of_shell(u)
		if out != u.cell:
			await b.pause(b.move_unit(u, out))
			if u.hp <= 0 or int(u.ap) <= 0:
				return 0.0
	if int(u.get("stuck", 0)) >= stickies():
		return -1.0
	var steps: Dictionary = b.reachable(u, int(u.move))
	steps[u.cell] = 0
	var best := Vector2i(-1, -1)
	for t in tanks:
		if int(t.hp) <= 0:
			continue
		for c in steps:
			if (t.rect as Rect2i).grow(1).has_point(c) and not in_shell(c) and (best.x < 0 or int(steps[c]) < int(steps[best])):
				best = c
	if best.x < 0 or int(u.ap) < (1 if best == u.cell else 2):
		return -1.0
	if best != u.cell:
		await b.pause(b.move_unit(u, best))
		if u.hp <= 0:
			return 0.0
	var pick: Array = options(u).filter(func(o): return o.act == "sticky")
	if pick.is_empty():
		return -1.0
	await b.pause(b.interact(u, pick[0]))
	return -1.0 if int(u.ap) > 0 else 0.0


## The best tile outside the red zones: in cover, and on his way.
func _out_of_shell(u: Dictionary) -> Vector2i:
	var best: Vector2i = u.cell
	var score := -INF
	var foes: Array = b.alive(CIS)
	var field: Dictionary = b._walk_field(pull(u))
	for c in b.reachable(u, int(u.move)):
		if in_shell(c):
			continue
		var s := 0.0
		for f in foes:
			s = maxf(s, float(b.cover(c, f.cell)) * 0.4)
		s -= float(field.get(c, 99)) * 2.0
		if s > score:
			score = s
			best = c
	return best


## Whoever can get to the gate works on it, with everything he has left. Once
## the alarm has gone there is nothing to be quiet for.
func _gate_act(u: Dictionary) -> float:
	var steps: Dictionary = b.reachable(u, int(u.move))
	steps[u.cell] = 0
	var best := Vector2i(-1, -1)
	for c in steps:
		if b._cheb(c, gate.cell) <= 1 and (best.x < 0 or int(steps[c]) < int(steps[best])):
			best = c
	if best.x < 0 or int(u.ap) < (1 if best == u.cell else 2):
		return -1.0
	if best != u.cell:
		var t: float = b.move_unit(u, best)
		await b.pause(t)
		if u.hp <= 0:
			return 0.0
	while int(u.ap) > 0 and over == "":
		var act := "blow" if loud else "cut"
		var pick: Array = options(u).filter(func(o): return o.act == act and o.ok)
		if pick.is_empty():
			break
		await b.pause(b.interact(u, pick[0]))
	return 0.0


## The nearest generator that is still running, or running again: off with it.
## With the alarm on there's no reason to be gentle.
func _gen_act(u: Dictionary) -> float:
	var how: String = {"gun": "charge", "bridge": "disarm"}.get(kind, "wreck" if loud and not u.get("slicer", false) else "off")
	if fuse >= 0:
		if not (guns[0].rect as Rect2i).grow(BIG_BLAST).has_point(u.cell):
			return -1.0
		var away := _step_clear(u, guns[0].rect, BIG_BLAST)
		if away == u.cell:
			return -1.0
		var tt: float = b.move_unit(u, away)
		await b.pause(tt)
		return -1.0 if u.hp > 0 and int(u.ap) > 0 else 0.0
	var steps: Dictionary = b.reachable(u, int(u.move))
	steps[u.cell] = 0
	var best := Vector2i(-1, -1)
	var at := -1
	for i in gens.size():
		if gens[i].off:
			continue
		for c in steps:
			if _by_gun(c, gens[i]) and (best.x < 0 or int(steps[c]) < int(steps[best])):
				best = c
				at = i
	if best.x < 0 or int(u.ap) < (1 if best == u.cell else 2):
		return -1.0
	if best != u.cell:
		var t: float = b.move_unit(u, best)
		await b.pause(t)
		if u.hp <= 0:
			return 0.0
	var pick: Array = options(u).filter(func(o): return o.kind == "mission" and int(o.i) == at and o.act == how)
	if pick.is_empty():
		return -1.0
	await b.pause(b.interact(u, pick[0]))
	return -1.0 if int(u.ap) > 0 and over == "" else 0.0


func is_vip(u: Dictionary) -> bool:
	return not vip.is_empty() and is_same(u, vip) or kind == "cells" and free.any(func(m): return is_same(m, u))


## Droids go for a charge that has been set and pull it off.
func _droid_act(u: Dictionary) -> float:
	if kind in ["power", "gun"] and fuse < 0 and not u.get("turret", false):
		return await _crew_act(u)
	if u.get("turret", false) or kind != "cannon":
		return -1.0
	for i in guns.size():
		var g: Dictionary = guns[i]
		if int(g.set) < 0 or g.blown:
			continue
		var steps: Dictionary = b.reachable(u, int(u.move))
		steps[u.cell] = 0
		var best := Vector2i(-1, -1)
		for c in steps:
			if _by_gun(c, g) and (best.x < 0 or int(steps[c]) < int(steps[best])):
				best = c
		if best.x < 0:
			continue
		var t := 0.0
		if best != u.cell:
			t = b.move_unit(u, best)
		if u.hp <= 0 or int(g.set) < 0 or not _by_gun(u.cell, g):
			return t             # (a mine or a watching MP stopped him on the way)
		await b.pause(t)
		g.set = -1
		u.ap = 0
		b._log_msg("[color=#ff6060]%s removed the charge: %s[/color]" % [u.t.name, String(g.name).to_lower()])
		if b.animate and b.view:
			var w: float = b.view.use_at(u, _nearest_cell(u.cell, g.rect), "plant")
			b.view.call_out(u, "Charge pulled", w * 0.6)
			b.view.after(w * 0.6, func(): b.view.set_charge(i, false))
			return w + 0.4
		return 0.0
	return -1.0


## Droids switch a generator back on, or pull a charge off again, unless one
## of yours stands beside it.
func _crew_act(u: Dictionary) -> float:
	for i in gens.size():
		var g: Dictionary = gens[i]
		if not g.off or g.dead or _watched(g) or not _by_gun(u.cell, g) and not _crew_of(i).any(func(o): return is_same(o, u)):
			continue
		var steps: Dictionary = b.reachable(u, int(u.move))
		steps[u.cell] = 0
		var best := Vector2i(-1, -1)
		for c in steps:
			if _by_gun(c, g) and (best.x < 0 or int(steps[c]) < int(steps[best])):
				best = c
		if best.x < 0:
			continue
		var t := 0.0
		if best != u.cell:
			t = b.move_unit(u, best)
		if u.hp <= 0 or not _by_gun(u.cell, g):
			return t
		await b.pause(t)
		u.ap = 0
		b._log_msg(("[color=#ff6060]%s removed the charge: %s[/color]" if kind == "gun" else "[color=#ff6060]%s restarts %s[/color]") % [u.t.name, String(g.name).to_lower()])
		var w := 0.0
		if b.animate and b.view:
			w = b.view.use_at(u, _nearest_cell(u.cell, g.rect), "plant")
			b.view.call_out(u, "Charge pulled" if kind == "gun" else "Restarted", w * 0.6)
		_switch(i, false)
		return w + 0.4 if b.animate else 0.0
	return -1.0


## Your men on their own: whoever is nearest sets the charge, everyone else
## keeps clear of one that is burning.
func _gun_act(u: Dictionary) -> float:
	for g in guns:
		if int(g.set) >= 0 and (g.rect as Rect2i).grow(BLAST).has_point(u.cell):
			var away := _step_clear(u, g.rect)
			if away != u.cell:
				var t: float = b.move_unit(u, away)
				await b.pause(t)
				return -1.0 if u.hp > 0 and int(u.ap) > 0 else 0.0
	for i in guns.size():
		var g: Dictionary = guns[i]
		if int(g.set) >= 0 or g.blown:
			continue
		var steps: Dictionary = b.reachable(u, int(u.move))
		steps[u.cell] = 0
		var best := Vector2i(-1, -1)
		for c in steps:
			if _by_gun(c, g) and (best.x < 0 or int(steps[c]) < int(steps[best])):
				best = c
		if best.x < 0 or int(u.ap) < (1 if best == u.cell else 2):
			continue
		if best != u.cell:
			var t: float = b.move_unit(u, best)
			await b.pause(t)
			if u.hp <= 0:
				return 0.0
		for o in options(u):
			if o.act == "plant":
				var tt: float = b.interact(u, o)
				await b.pause(tt)
				break
		if int(u.ap) > 0:
			var c := _step_clear(u, g.rect)
			if c != u.cell:
				return b.move_unit(u, c)
		return 0.0
	return -1.0


func _step_clear(u: Dictionary, r: Rect2i, far := BLAST) -> Vector2i:
	var best: Vector2i = u.cell
	var score := -INF
	var foes: Array = b.alive(CIS)
	for c in b.reachable(u, int(u.move)):
		if r.grow(far).has_point(c):
			continue
		var s := 0.0
		for f in foes:
			s = maxf(s, float(b.cover(c, f.cell)))
		s -= Vector2(c).distance_to(Vector2(r.get_center()))
		if s > score:
			score = s
			best = c
	return best


## The prisoner: the door, then the binders.
func _cell_act(u: Dictionary) -> float:
	var goals := _cell_goals()
	if goals.is_empty():
		return -1.0
	var steps: Dictionary = b.reachable(u, int(u.move))
	steps[u.cell] = 0
	var best := Vector2i(-1, -1)
	for c in steps:
		if (best.x < 0 or int(steps[c]) < int(steps[best])) and goals.any(func(g): return b.in_reach(c, g)):
			best = c
	if best.x < 0 or int(u.ap) < (1 if best == u.cell else 2):
		return -1.0
	if best != u.cell:
		var t: float = b.move_unit(u, best)
		await b.pause(t)
		if u.hp <= 0:
			return 0.0
	for o in b.interactions(u):
		if o.act in ["free", "breach"] and o.ok:
			var tt: float = b.interact(u, o)
			await b.pause(tt)
			return -1.0 if int(u.ap) > 0 else 0.0
	return -1.0


## What has to be reached next to get them out: for everyone who is still in
## there his door while that is locked, else himself.
func _cell_goals() -> Array:
	var out := []
	var vaults: Array = b.doors.filter(func(d): return d.vault)
	for p in b.props:
		if p.kind != "captive" or p.used:
			continue
		# (His is the nearest one, whether it's a room or one cell of a row.)
		var his := {}
		for d in vaults:
			if his.is_empty() or Vector2(d.cell).distance_to(Vector2(p.cell)) < Vector2(his.cell).distance_to(Vector2(p.cell)):
				his = d
		out.append(his.cell if not his.is_empty() and String(his.state) == "locked" else p.cell)
	return out


## He runs for the gunship. The scientist lets the others go ahead.
func _vip_act(u: Dictionary) -> float:
	var field: Dictionary = b._walk_field(FieldMap._cells(zone))
	var foes: Array = b.alive(CIS).filter(func(f): return f.get("awake", true) and b.in_sight(f))
	var others: Array = b.fighters(REP).filter(func(m): return not is_vip(m))
	var here := int(field.get(u.cell, 999))
	var steps: Dictionary = b.reachable(u)
	steps[u.cell] = 0
	var best: Vector2i = u.cell
	var score := -INF
	for c in steps:
		var s := -float(field.get(c, 999)) * 2.0
		var seen := 0
		for f in foes:
			var near := Vector2(c).distance_to(Vector2(f.cell))
			if near <= 9.5 and b.line_of_sight(c, f.cell):
				seen += 1
				s -= 6.0 - b.cover(c, f.cell) * 0.12
				if near < 4.0:
					s -= 8.0
		if kind == "escort":
			# Not out in front of everybody.
			var ahead := others.filter(func(m): return int(field.get(m.cell, 999)) < int(field.get(c, 999))).size()
			if ahead < mini(2, others.size()) and int(field.get(c, 999)) > 5:
				s -= 14.0
		if s > score:
			score = s
			best = c
	if best == u.cell or here >= 999:
		u.ap = 0
		return 0.0
	var t: float = b.move_unit(u, best)
	u.ap = 0
	return t


## Which tiles this unit wants to get to, for ai_act ([] = the nearest foe).
func pull(u: Dictionary) -> Array:
	var ours: bool = u.side == REP
	if ours and b.radio.on_air() and kind == "clear" and Vector2(u.cell).distance_to(Vector2(b.radio.who.cell)) <= 13.0:
		return [b.radio.who.cell]
	if after:
		var out := []
		for g in _cell_goals() if ours else []:
			out.append_array(_beside(g))
		return out
	match kind:
		"cannon":
			if ours:
				var out := []
				for g in guns:
					if not g.blown and int(g.set) < 0:
						out.append_array(_round(g.rect))
				return out
		"rescue":
			if ours:
				if not vip.is_empty():
					# (With nobody left to cover him from they go ahead, out of his way.)
					return [vip.cell] if relief_in() < 0 else FieldMap._cells(zone)
				var goals := _cell_goals()
				return _beside(goals[0]) if not goals.is_empty() else []
			if not vip.is_empty():
				return _word_of(vip)
		"cells":
			if ours:
				var goals := _cell_goals()
				var out := []
				for g in goals:
					out.append_array(_beside(g))
				if not out.is_empty():
					return out
				return free.filter(func(m): return int(m.hp) > 0).map(func(m): return m.cell) if relief_in() < 0 else FieldMap._cells(zone)
			for m in free:
				if int(m.hp) > 0 and not _word_of(m).is_empty():
					return _word_of(m)
		"shield":
			if ours:
				return _round(map.core)
		"power", "gun", "bridge":
			var out := []
			if fuse >= 0:
				return out
			for i in gens.size():
				var g: Dictionary = gens[i]
				if ours and (not g.off or not g.dead and not _watched(g)) or not ours and g.off and not g.dead and _crew_of(i).any(func(o): return is_same(o, u)):
					out.append_array(_round(g.rect))
			return out
		"streets":
			if ours:
				var out := []
				for t in tanks:
					if int(t.hp) > 0:
						out.append_array(_round(t.rect))
				return out
		"post":
			return FieldMap._cells(zone).filter(func(c): return b.passable(c))
		"hold":
			return FieldMap._cells(zone) + (_round(zone) if ours else [])
		"trench", "line":
			return _to_trench(u, ours)
		"general":
			if ours and not boss.is_empty():
				return [boss_place()]
		"slice":
			if ours:
				return _round(Rect2i(gate.cell, Vector2i.ONE))
		"secure":
			if ours:
				var in_one: Array = rooms.filter(func(r): return not r.ours and r.cells.has(u.cell))
				if not in_one.is_empty():
					return in_one[0].cells
				var out := []
				for r in rooms:
					if not r.ours:
						out.append_array(r.cells.filter(func(c): return b.passable(c)))
				return out
		"docks":
			if is_same(u, boss):
				return FieldMap._cells(zone)
			if ours:
				return [boss.cell] if not boss.is_empty() else FieldMap._cells(zone)
		"relay":
			if ours:
				return _round(Rect2i(relay.cell, Vector2i.ONE).grow(1))
			# (Some go for the relay, the rest for your men, if they know of any.)
			return _round(Rect2i(relay.cell, Vector2i.ONE)) if u.get("sapper", false) or b.sight == null or b.sight.known.is_empty() else []
		"escort":
			return FieldMap._cells(zone) if ours else _word_of(vip)
	return []


## The trench it is about, and whoever of the other side has got into it. The
## ones out in the holes in front stay there for a while.
func _to_trench(u: Dictionary, ours: bool) -> Array:
	if u.has("outpost"):
		if int(b.round_no) < OUT_UNTIL and not b.alive(REP).any(func(m): return b._cheb(m.cell, u.cell) <= 3):
			return [u.outpost]
		u.erase("outpost")
	var foes: Array = b.fighters(CIS if ours else REP).filter(func(f): return line.has(f.cell)).map(func(f): return f.cell)
	return foes if not foes.is_empty() and (line.has(u.cell) or kind == "line" and ours) else line.keys()


## Do the droids run for a trench of yours here, once they are near enough?
func storming() -> bool:
	return kind == "line" and not line.is_empty()


## ... whoever is near then, for there isn't much time left.
func nearly() -> bool:
	return held >= hold_for() - 2


## Where the droids think that one is ([] = no idea: they fight and search).
func _word_of(m: Dictionary) -> Array:
	if b.sight == null:
		return [m.cell]
	return [b.sight.known[m.t.uid].cell] if b.sight.known.has(m.t.uid) else []


## Where their general is, as far as you know: where he was last seen, else
## at the post the briefing gave you.
func boss_place() -> Vector2i:
	return boss.cell if b.in_sight(boss) else Vector2i(boss.get("last_cell", boss.get("home", boss.cell)))


## The tiles a cell, or its door, can be opened from.
func _beside(c: Vector2i) -> Array:
	return _round(Rect2i(c, Vector2i.ONE)).filter(func(o): return b.in_reach(o, c))


func _round(r: Rect2i) -> Array:
	return FieldMap._cells(r.grow(1)).filter(func(c): return not r.has_point(c) and b.passable(c))


## What a tile is worth to this unit on top of the shot, the cover and the way.
func taste(u: Dictionary, c: Vector2i) -> float:
	if u.side == REP and in_shell(c):
		return -80.0
	if after:
		return 0.0
	match kind:
		"post":
			return 12.0 if zone.has_point(c) else 0.0
		"hold":
			if u.get("aground", false):
				# He has just come out of a cell: behind the others, out of their sight.
				return -5.0 * b.alive(CIS).filter(func(d): return b.in_sight(d) and Vector2(c).distance_to(Vector2(d.cell)) <= 9.5 and b.line_of_sight(d.cell, c)).size() + (3.0 if zone.has_point(c) else 0.0)
			return 10.0 if zone.has_point(c) else 0.0
		"trench", "line":
			if u.has("outpost"):
				return 14.0 if c == u.outpost else 0.0
			return 12.0 if line.has(c) else (4.0 if b.trench.has(c) or b.trench.dents.has(c) else 0.0)
		"general":
			# He stays by his post.
			if is_same(u, boss):
				return -6.0 * maxf(0.0, Vector2(c).distance_to(Vector2(u.home)) - 2.0)
		"docks":
			# He wants his shuttle, whatever is shot at him on the way.
			if is_same(u, boss):
				return 60.0 if zone.has_point(c) else -7.0 * Vector2(c).distance_to(Vector2(zone.get_center()))
			return 8.0 if u.side == REP and zone.has_point(c) else 0.0
		"secure":
			if u.side == REP and rooms.any(func(r): return not r.ours and r.cells.has(c)):
				return 14.0
		"shield":
			# (Nobody hits anything from the wrong side of it.)
			if u.side == REP and under(c):
				return 12.0
		"slice", "power", "gun", "bridge":
			if fuse >= 0:
				return -80.0 if u.side == REP and (guns[0].rect as Rect2i).grow(BIG_BLAST).has_point(c) else 0.0
			# Out of their sight, as long as they don't know.
			if u.side == REP and kind != "gun" and not loud and alert == 0:
				return -10.0 * b.alive(CIS).filter(func(d): return b.in_sight(d) and not d.get("awake", true) and b.notices(d, u, c)).size()
			# (And beside a generator they'd like to have back.)
			if u.side == REP and gens.any(func(g): return g.off and not g.dead and _by_gun(c, g) and not b.fighters(REP).any(func(o): return not is_same(o, u) and _by_gun(o.cell, g))):
				return 12.0
		"cannon":
			if u.side == REP:
				for g in guns:
					if int(g.set) >= 0 and (g.rect as Rect2i).grow(BLAST).has_point(c):
						return -80.0
	return 0.0


## How much rather a droid shoots at this one.
func prize(u: Dictionary, f: Dictionary) -> int:
	if u.side != CIS:
		if b.radio.on_air() and is_same(f, b.radio.who):
			return 30
		if f.get("tank", false):
			return 10 if kind == "streets" else -20      # (nobody has to break the one at the command post)
		if line.has(f.cell):
			return 15
		return 25 if not boss.is_empty() and is_same(f, boss) else (40 if not core.is_empty() and is_same(f, core) else 0)
	return 20 if f.get("thing", false) else (8 if f.get("vip", false) or f.get("aground", false) and not f.get("holding", false) else 0)


# ================================================================ what you are shown

## For the goal pane: {title, lines: [{text, done, now, of}], stats: ["Label: value"],
## rounds_left, warn}. A step is two or three words, verb first, more like a stat
## than a sentence ("Free Prisoner"). A line for each goal, a count when there are
## several of the same, what's optional after the main goals, and the way out
## last. How it's done is on the buttons and in the help.
func goal_state() -> Dictionary:
	var lines := []
	var stats := []
	var way_out := {}
	var left := -1
	var warn := ""
	match kind:
		"clear":
			lines.append(_all_foes())
		"cannon":
			lines.append(_line("Destroy cannons", guns.filter(func(g): return g.blown).size(), guns.size()))
			if guns.any(func(g): return int(g.set) >= 0):
				warn = "Charge detonates next turn. Get clear."
		"rescue":
			lines.append(_goal("Free %s" % info.get("prisoner_name", "prisoner"), not vip.is_empty()))
			way_out = _goal("Extract detachment", over == REP)
		"power":
			lines.append(_line("Shut down generators", gens.filter(func(g): return g.off).size(), gens.size()))
			if loud:
				left = maxi(0, shut_at - int(b.round_no) + 1)
				warn = "Backup power starting"
			elif alert > 0:
				warn = "Alarm: %d/%d" % [alert, alert_at()]
		"shield":
			lines.append(_goal("Destroy shield projector", int(core.hp) <= 0))
			stats.append("Projector health: %d/%d" % [maxi(0, int(core.hp)), int(core.max_hp)])
		"gun":
			lines.append(_line("Plant charges", gens.filter(func(g): return g.off).size(), gens.size()))
			if fuse >= 0 and over == "":
				warn = "Detonation: next turn. Safe distance: %d tiles" % (BIG_BLAST + 1)
		"bridge":
			lines.append(_line("Disarm charges", gens.filter(func(g): return g.off).size(), gens.size()))
			if loud:
				left = maxi(0, shut_at - int(b.round_no) + 1)
				warn = "Bridge detonation: %d round%s" % [left, "" if left == 1 else "s"]
			elif alert > 0:
				warn = "Alarm: %d/%d" % [alert, alert_at()]
		"streets":
			lines.append(_line("Destroy droid tanks", tanks.filter(func(t): return int(t.hp) <= 0).size(), tanks.size()))
			for t in tanks:
				if int(t.hp) > 0:
					stats.append("%s health: %d/%d" % [t.t.name, int(t.hp), int(t.max_hp)])
		"post":
			lines.append(_line("Capture command post", taken, CAPTURE))
			if _at_post()[0] > 0 and b.fighters(CIS).any(func(u): return zone.has_point(u.cell) and b.in_sight(u)):
				warn = "Command post contested"
		"cells":
			var all := _cells()
			var up := free.filter(func(m): return int(m.hp) > 0)
			lines.append(_line("Free prisoners", free.size(), all))
			way_out = _line("Extract prisoners", up.filter(func(m): return zone.has_point(m.cell)).size(), maxi(1, up.size()) if not _locked_up() else all)
			if free.size() > up.size():
				warn = "Prisoners lost: %d" % (free.size() - up.size())
		"hold":
			lines.append(_goal(String(info.get("goal", "Hold landing zone")), held >= hold_for()))
			if not free.is_empty():
				var men := _line("Protect prisoners", free.filter(func(m): return int(m.hp) > 0).size(), free.size())
				men.done = false
				lines.append(men)
			left = hold_for() - held
			if slip > 0:
				warn = "%s contested. Lost at end of turn." % String(info.get("zone_name", "Landing zone"))
		"trench":
			var won := _outcome() == REP
			lines.append(_goal("Take the droid trench", won))
			if not won:
				stats.append("Hostiles in trench: %s" % (str(_inside(CIS)) if b.foes_known() or _inside(REP) > 0 else "Unknown"))
				stats.append("Soldiers in trench: %d/%d" % [mini(_inside(REP), takers()), takers()])
		"line":
			lines.append(_goal("Hold the trench", held >= hold_for()))
			left = hold_for() - held
			stats.append("Soldiers in trench: %d" % _inside(REP))
			stats.append("Hostiles in trench: %d" % _inside(CIS))
			if slip > 0:
				warn = "Trench overrun. Lost at end of turn."
		"general":
			lines.append(_goal("Eliminate %s" % (_short(boss.t.name) if not boss.is_empty() else "general"), not boss.is_empty() and boss.hp <= 0))
		"relay":
			lines.append(_goal("Protect relay", false))
			lines.append(_all_foes())
			stats.append("Relay health: %d/%d" % [maxi(0, int(relay.get("hp", 0))), RELAY_HP])
		"escort":
			lines.append(_goal("Extract %s" % (vip.t.name if not vip.is_empty() else "scientist"), _outcome() == REP))
		"slice":
			lines.append(_line("Slice gate lock", LOCK if over == REP else int(gate.cut), LOCK))
			if loud:
				left = maxi(0, shut_at - int(b.round_no) + 1)
				warn = "Gate lockdown: %d round%s" % [left, "" if left == 1 else "s"]
			elif alert > 0:
				warn = "Alarm: %d/%d" % [alert, alert_at()]
		"secure":
			lines.append(_line("Capture buildings", rooms.filter(func(r): return r.ours).size(), rooms.size()))
		"docks":
			lines.append(_goal("Secure landing pad", b.fighters(REP).any(func(u): return zone.has_point(u.cell))))
			lines.append(_goal("Eliminate %s" % _short(boss.t.name if not boss.is_empty() else edge.get("chief", {}).get("name", "commander")), not boss.is_empty() and int(boss.hp) <= 0))
			if boss.is_empty():
				if known == "" or int(b.round_no) > 1:
					warn = "Commander arrives: round %d" % maxi(int(b.round_no), int(edge.get("head", HEAD)))
			elif zone.has_point(boss.cell) and int(boss.hp) > 0:
				warn = "Lift-off: end of this turn" if engines == ENGINES - 1 else "Commander on landing pad"
	if after:
		# The job itself is done: what's left is the man in the cell.
		for l in lines:
			l.done = true
		left = -1
		warn = ""
	if not kind in PRISON and (_locked_up() or not inmate.is_empty()):
		lines.append(_goal("Free prisoner", not _locked_up()))
		if not inmate.is_empty() and int(inmate.hp) <= 0 and not after:
			warn = "Prisoner down"
	if info.has("optional"):
		lines.append(optional(String(info.optional), swept))
	var held_out: Array = b.units.filter(func(u): return u.get("holding", false))
	if not held_out.is_empty():
		# The men from the pod (battle._place_pod): it counts at the end.
		var safe := _line("Optional: %s" % String(info.get("guard", "Protect them")), held_out.filter(func(u): return int(u.hp) > 0).size(), held_out.size())
		safe.done = safe.done and _outcome() == REP
		safe.extra = true
		lines.append(safe)
	if relief_in() >= 0:
		warn = "Enemy reinforcements: %s" % _rounds(relief_in())
	if not incoming().is_empty():
		warn = "Tank shell: end of your turn"
	if warn == "" or relief_in() >= 0 and incoming().is_empty():
		warn = b.rockets.warning() if b.rockets.warning() != "" else warn
	if warn == "" and known != "" and int(b.round_no) == 1:
		warn = "Droids alerted"
	if b.radio.on_air():
		lines.append(optional("Stop distress call", false))
		warn = b.radio.warning() if warn == "" else warn
	if warn == "" and waves.any(func(w): return int(w.n) > 0 and int(w.at) <= int(b.round_no)):
		warn = "Enemy reinforcements: end of this turn"
	if not way_out.is_empty():
		lines.append(way_out)
	return {"title": String(info.title), "lines": lines, "stats": stats, "rounds_left": left, "warn": warn}


## The same in one line, for the landing screen and the log.
static func brief(job: Dictionary, gap := ". ") -> String:
	return String(job.brief) + (gap + "Optional: " + String(job.optional) if job.has("optional") else "")


static func _short(name: String) -> String:
	return name.replace("Tactical droid ", "").replace("Tactical Droid ", "")


## No count on this one: how many are left is the pane's own line, and only if
## you have intel.
func _all_foes() -> Dictionary:
	return _goal("Neutralise all hostiles", b.fighters(CIS).is_empty() and _pending() == 0)


static func _goal(text: String, done: bool) -> Dictionary:
	return {"text": text, "done": done, "now": 0, "of": 0}


static func optional(text: String, done: bool) -> Dictionary:
	return {"text": "Optional: " + text, "done": done, "now": 0, "of": 0, "extra": true}


## Something that must not happen (somebody dies): it is ticked when the fight
## is won, and red from the moment it is lost.
static func must(text: String, done: bool, lost := false) -> Dictionary:
	return {"text": "Required: " + text, "done": done and not lost, "now": 0, "of": 0, "lost": lost}


static func _line(text: String, now: int, of: int) -> Dictionary:
	return {"text": text, "done": of > 0 and now >= of, "now": clampi(now, 0, of), "of": of}


## What is marked on the field: [{kind: "zone" | "spot" | "unit", ...}].
func marks() -> Array:
	var out := []
	if not kind in PRISON:
		for c in _cell_goals():
			out.append({"kind": "spot", "cell": c, "col": "gold", "text": "Prisoner"})
	match kind if not after else "":
		"hold":
			out.append({"kind": "zone", "rect": zone, "col": "red" if slip > 0 else "blue", "text": String(info.get("zone_name", "Landing zone"))})
		"trench":
			var theirs := _inside(CIS)
			var ours := _inside(REP)
			out.append({"kind": "trench", "cells": line.keys(), "col": "gold" if ours == 0 else ("red" if theirs > 0 else "blue"), "text": "Droid trench"})
		"line":
			out.append({"kind": "trench", "cells": line.keys(), "col": "red" if slip > 0 or _inside(CIS) > _inside(REP) else "blue", "text": "Your trench"})
		"rescue":
			if vip.is_empty():
				for c in _cell_goals():
					out.append({"kind": "spot", "cell": c, "col": "gold", "text": ""})
			else:
				out.append({"kind": "zone", "rect": zone, "col": "blue", "text": "Extraction"})
		"escort":
			out.append({"kind": "zone", "rect": zone, "col": "blue", "text": "Extraction"})
		"cannon":
			for g in guns:
				if not g.blown:
					out.append({"kind": "gun", "rect": g.rect, "col": "red" if int(g.set) >= 0 else "gold", "text": String(g.name)})
		"general":
			if not boss.is_empty() and boss.hp > 0:
				out.append({"kind": "spot", "cell": boss_place(), "col": "gold", "text": ""})
		"power":
			for g in gens:
				if not g.dead:
					out.append({"kind": "gun", "rect": g.rect, "col": "blue" if g.off else "gold", "text": String(g.name)})
		"shield":
			if int(core.hp) > 0:
				out.append({"kind": "spot", "cell": core.cell, "col": "gold", "text": "", "up": 1.6})
		"gun":
			for g in gens:
				if fuse < 0 and not g.dead:
					out.append({"kind": "spot", "cell": g.rect.position, "col": "blue" if g.off else "gold", "text": String(g.name), "up": -0.9})
			if fuse >= 0 and over == "":
				out.append({"kind": "zone", "rect": (guns[0].rect as Rect2i).grow(BIG_BLAST).intersection(Rect2i(0, 0, b.cols, b.rows)), "col": "red", "text": "Blast area"})
		"bridge":
			for g in gens:
				if not g.dead and over == "":
					out.append({"kind": "spot", "cell": g.rect.position, "col": "gold", "text": String(g.name), "up": -0.9})
		"post":
			var n := _at_post()
			out.append({"kind": "zone", "rect": zone, "col": "blue" if n[0] > n[1] else ("red" if n[1] > 0 and taken > 0 else "gold"), "text": "Command post"})
		"cells":
			for c in _cell_goals():
				out.append({"kind": "spot", "cell": c, "col": "gold", "text": ""})
			if not free.is_empty():
				out.append({"kind": "zone", "rect": zone, "col": "blue", "text": "Exit"})
		"slice":
			out.append({"kind": "spot", "cell": gate.cell, "col": "red" if loud else "gold", "text": "Gate"})
		"secure":
			for r in rooms:
				out.append({"kind": "spot", "cell": (r.rect as Rect2i).get_center(), "col": "blue" if r.ours else "gold", "text": String(r.name), "up": 0.8})
		"docks":
			out.append({"kind": "zone", "rect": zone, "col": "red" if engines > 0 else "blue", "text": "Landing pad"})
			if not boss.is_empty() and boss.hp > 0:
				out.append({"kind": "spot", "cell": boss.cell, "col": "gold", "text": ""})
	for t in tanks:
		if int(t.hp) > 0:
			out.append({"kind": "spot", "cell": t.cell, "col": "gold" if kind == "streets" else "red", "text": String(t.t.name), "up": 1.4})
	if b.radio.on_air():
		out.append({"kind": "spot", "cell": b.radio.who.cell, "col": "red", "text": "", "up": 1.5})
	for w in waves:
		if w.get("called", false) and int(w.n) > 0:
			var side := way_in(String(w.side), int(w.n))      # moves if your men stand in the way
			if side != "":
				out.append({"kind": "edge", "side": side, "col": "red", "text": "Droids: %d" % int(w.n)})
	return out
