class_name Senate
extends RefCounted
## Senate support (Casper, Dec 18): how much the Republic's politicians back
## your command. The Senate decides what Coruscant and Kamino release to you,
## so it's what your envoy spends on new ships and troops (see envoy.gd).
## You earn it the way a war is won in the holonews: claim unclaimed worlds,
## take Separatist ones, build, keep your worlds happy, free prisoners, finish
## High Command's directives, and spread the word with holonet broadcasts.
## Losing worlds and ships costs it. Above 60 it slowly cools off: the Senate
## has a short memory.
## State lives in Game.senate (saved): {support, log, next_at, cd, sympathy_until}.

const START := 20.0
const MAX := 100.0

## Radio events (Game._log kinds) that move support: [points, why].
const EVENTS := {
	"captured": [8, "Took {planet} from the Separatists"],
	"captured_core": [20, "Took {planet}, a Separatist core world"],
	"lost": [-8, "Lost {planet}"],
	"built": [1, "Built on {planet}"],
	"freed": [3, "Freed prisoners on {planet}"],
	"space_won": [2, "Won the orbit over {planet}"],
	"general": [6, "Brought down {general}"],
	"admiral_taken": [5, "Captured {admiral}"],
	"directive_done": [4, "Finished a High Command directive"],
	"directive_commend": [8, "High Command commendation"],
	"directive_failed": [-3, "Failed a High Command directive"],
}
## Claiming an unclaimed world (no fight) counts less than taking one.
const CLAIM := 5

## Every 6 hours your worlds' mood reaches the Senate.
const MOOD_EVERY := 6.0 * 3600.0
const MOOD := {"Loyal": 1.0, "Friendly": 0.5, "Hostile": -0.5, "Rebellious": -1.0}
const COOL_ABOVE := 60.0

## Holonet broadcasts, run by L/Cpl Chime once he's back from his first trip.
const BROADCASTS := {
	"heroes": {"name": "Heroes of the Republic", "credits": 120, "supplies": 0, "support": 6, "rep_all": 3, "cd": 12.0,
		"about": "A holonet special on your troops. +6 Senate support, +3 reputation on every world you hold.",
		"chime": "A whole special on the lads. Rook said no cameras. I'll point them at Hunker instead, he'll love it."},
	"liberation": {"name": "Liberation reels", "credits": 80, "supplies": 10, "support": 3, "rep_new": 10, "cd": 12.0,
		"about": "Footage from the worlds you freed in the last 3 days: +10 reputation on each of them, +3 Senate support.",
		"chime": "Real footage from the worlds we freed. Families, open markets, no droids. Doesn't need much editing."},
	"outer_rim": {"name": "Call to the Outer Rim", "credits": 100, "supplies": 0, "support": 2, "cd": 24.0,
		"about": "Tells every unclaimed world the Republic is coming. For 24 hours they're all sympathetic: claiming one takes half the time and starts it Friendly.",
		"chime": "We tell the unclaimed worlds we're coming, and that we're the good guys. Then we'd better turn up."},
}
const SYMPATHY_SECS := 24.0 * 3600.0

## Where you stand with the Senate: [from, name, requisition discount, what it means].
const STANDING := [
	[0, "Unknown", 0.0, "Nobody on Coruscant knows your name yet."],
	[20, "Noticed", 0.0, "A few senators have heard of Dawnbreaker Company."],
	[40, "Trusted", 0.10, "The Admiralty takes your requests seriously: requisitions cost 10% fewer credits."],
	[60, "Favoured", 0.15, "Senators quote you in speeches: requisitions cost 15% fewer credits, and the command ship is on offer."],
	[80, "Hero of the Republic", 0.25, "Your face is on recruitment posters: requisitions cost 25% fewer credits."],
]


static func _standing_row() -> Array:
	var out: Array = STANDING[0]
	for e in STANDING:
		if support() >= int(e[0]):
			out = e
	return out


static func standing() -> String:
	return String(_standing_row()[1])


static func standing_about() -> String:
	return String(_standing_row()[3])


## Credits off every requisition at your standing.
static func discount() -> float:
	return float(_standing_row()[2])


## The next step up: [from, name] or [] at the top.
static func next_standing() -> Array:
	for e in STANDING:
		if support() < int(e[0]):
			return e
	return []


static func state() -> Dictionary:
	if Game.senate.is_empty():
		Game.senate = {"support": START, "log": [], "next_at": Game._now() + MOOD_EVERY, "cd": {}}
	return Game.senate


static func support() -> int:
	return int(floor(float(state().support)))


## Change support, with a reason for the hover list.
static func add(n: float, why: String) -> void:
	if n == 0.0:
		return
	var s := state()
	s.support = clampf(float(s.support) + n, 0.0, MAX)
	var log: Array = s.get("log", [])
	log.push_front({"n": n, "why": why, "at": Game._now()})
	if log.size() > 8:
		log.resize(8)
	s.log = log


static func spend(n: int) -> bool:
	if support() < n:
		return false
	add(-n, "Spent on requisitions")
	return true


## A radio event happened (called from Game._log).
static func on_event(kind: String, info: Dictionary) -> void:
	if not EVENTS.has(kind) or Game.phase != "campaign":
		return
	var e: Array = EVENTS[kind]
	var n := float(e[0])
	var why := String(e[1])
	if kind == "captured" and String(info.get("was", "cis")) in [Game.NEUTRAL, "neutral"]:
		n = CLAIM
		why = "Claimed {planet} for the Republic"
		_sympathetic_claim(String(info.get("planet", "")))
	for k in info:
		why = why.replace("{%s}" % k, str(info[k]))
	add(n, why)


## A claim during "Call to the Outer Rim": the world starts Friendly.
static func _sympathetic_claim(pname: String) -> void:
	if not sympathy():
		return
	for pid in Game.planets:
		var p: Dictionary = Game.planets[pid]
		if String(p.name) == pname and p.owner == Game.REPUBLIC:
			p.rep = maxi(Game.econ.rep(p), 45)


## Every second: the worlds' mood every 6 hours, and the cool-off.
static func tick(now: float, paused: bool) -> void:
	if Game.phase != "campaign" or paused or Game.game_over != "":
		return
	var s := state()
	if now < float(s.next_at):
		return
	s.next_at = float(s.next_at) + MOOD_EVERY
	if float(s.next_at) < now:
		s.next_at = now + MOOD_EVERY   # long away: one step, not a flood
	var mood := 0.0
	for p in Game.planets.values():
		if p.owner == Game.REPUBLIC and p.get("kind", "") != "station":
			mood += float(MOOD.get(Game.econ.rep_name(p), 0.0))
	if mood != 0.0:
		add(mood, "How your worlds feel about you")
	if float(s.support) > COOL_ABOVE:
		add(-1.0, "The Senate has a short memory")


## The war was paused: the 6-hour clock waits too.
static func shift(secs: float) -> void:
	if not Game.senate.is_empty():
		Game.senate.next_at = float(Game.senate.get("next_at", 0.0)) + secs
		if Game.senate.has("sympathy_until"):
			Game.senate.sympathy_until = float(Game.senate.sympathy_until) + secs


## "Call to the Outer Rim" is running.
static func sympathy() -> bool:
	return Game._now() < float(state().get("sympathy_until", 0.0))


static func broadcast_wait(id: String) -> float:
	return maxf(0.0, float(state().get("cd", {}).get(id, 0.0)) - Game._now())


## Why a broadcast can't run right now ("" = it can).
static func broadcast_problem(id: String) -> String:
	var b: Dictionary = BROADCASTS[id]
	if broadcast_wait(id) > 0.0:
		return "Ready again in %s" % Game.duration_text(broadcast_wait(id))
	if int(Game.credits[Game.REPUBLIC]) < int(b.credits) or Game.econ.supplies() < int(b.supplies):
		return "Not enough credits or supplies"
	return ""


## Run a holonet broadcast. Returns what happened.
static func broadcast(id: String) -> String:
	var b: Dictionary = BROADCASTS[id]
	var why := broadcast_problem(id)
	if why != "":
		return why + "."
	if not Game.econ.spend(int(b.credits), int(b.supplies)):
		return "Not enough credits or supplies."
	var s := state()
	if not s.has("cd"):
		s.cd = {}
	s.cd[id] = Game._now() + float(b.cd) * 3600.0
	add(float(b.support), "Holonet: %s" % b.name)
	var touched := 0
	for pid in Game.planets:
		var p: Dictionary = Game.planets[pid]
		if p.owner != Game.REPUBLIC or p.get("kind", "") == "station":
			continue
		if b.has("rep_all"):
			Game.econ.add_rep(p, int(b.rep_all), "Holonet: %s" % b.name)
			touched += 1
		elif b.has("rep_new") and Game._now() - float(p.get("taken_at", -1e12)) < 72.0 * 3600.0:
			Game.econ.add_rep(p, int(b.rep_new), "Holonet: %s" % b.name)
			touched += 1
	if id == "outer_rim":
		s.sympathy_until = Game._now() + SYMPATHY_SECS
	Game._log("Holonet broadcast: %s." % b.name, "broadcast", {"who": "chime", "name": b.name})
	Game.queue_save()
	Game.changed.emit()
	match id:
		"heroes":
			return "%s goes out on every channel. Senate support +%d, and %d world%s like you a little more." % [b.name, int(b.support), touched, "" if touched == 1 else "s"]
		"liberation":
			return "The %s air. %s Senate support +%d." % [b.name, ("%d freed world%s cheer%s." % [touched, "" if touched == 1 else "s", "" if touched != 1 else "s"]) if touched > 0 else "No world taken in the last 3 days, but the Senate liked it.", int(b.support)]
		_:
			return "The call goes out to the Outer Rim. For 24 hours, unclaimed worlds take half the time to claim and start Friendly."


## The hover list for the top bar.
static func summary() -> String:
	var s := state()
	var lines := ["SENATE SUPPORT %d / %d: %s" % [support(), int(MAX), standing()],
		"What the Senate thinks of your command. L/Cpl Chime spends it on ships and troops. Click for his holonet office."]
	if sympathy():
		lines.append("Call to the Outer Rim: %s left" % Game.duration_text(float(s.sympathy_until) - Game._now()))
	for e in s.get("log", []):
		lines.append("%s%d  %s" % ["+" if float(e.n) >= 0.0 else "", int(round(float(e.n))), String(e.why)])
	return "\n".join(lines)
