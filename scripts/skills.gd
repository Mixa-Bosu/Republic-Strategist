class_name Skills
extends RefCounted
## What a trooper is good at besides his class and his rank: six skills, five
## levels each. He learns them on expeditions (Expeditions) and nowhere else, and
## every level counts in a ground battle.
##
## On the trooper: t.skills = {id: points}. NEED says how many points a level
## takes. The crew have theirs from the start (CREW), because they don't go on
## expeditions.

const ALL := ["aim", "awareness", "reflexes", "endurance", "stealth", "salvage"]
const INFO := {
	"aim": {"name": "Aim", "icon": "aim", "what": "Hit chance: +%d%% a level"},
	"awareness": {"name": "Awareness", "icon": "eye", "what": "Reaction shots: +%d%% a level\nLevel 2 and 4: sees 1 tile further"},
	"reflexes": {"name": "Reflexes", "icon": "bolt", "what": "Shots at him: -%d%% a level"},
	"endurance": {"name": "Endurance", "icon": "heart", "what": "Level 2 and 4: +1 health\nWounded on expeditions: -%d%% a level"},
	"stealth": {"name": "Stealth", "icon": "ghost", "what": "Droids see him half a tile later, every level"},
	"salvage": {"name": "Salvage", "icon": "crate", "what": "His team's pay: +%d%% a level\nFinds: +%d%% a level"},
}

const TOP := 5
const NEED := [0, 2, 5, 9, 14, 20]       ## points for level 0, 1, 2 ...

const AIM := 2                ## percent a level
const WATCH := 3              ## ... on overwatch
const DODGE := 2              ## ... off a shot at him
const TOUGH := 10             ## ... off the risk of an expedition
const QUIET := 0.5            ## tiles
const PAY := 5                ## percent, for the whole team
const FIND := 5

const CREW := {
	"minks": {"awareness": 2, "endurance": 2, "aim": 1},
	"rook": {"aim": 3, "reflexes": 2, "endurance": 2, "stealth": 1},
	"hunker": {"reflexes": 2, "endurance": 1, "salvage": 1},
	"tessek": {"awareness": 2, "aim": 1, "endurance": 1},
	"vale": {"salvage": 2, "awareness": 1},
	"chime": {"awareness": 2, "stealth": 1},
	"pike": {"endurance": 1, "reflexes": 1, "awareness": 1},
	"sully": {"aim": 3},
	"torque": {"salvage": 2, "endurance": 1},
	"halves": {"reflexes": 1, "aim": 1},
	"dumpling": {"endurance": 2},
	"crowe": {"stealth": 2, "aim": 1},
	"plasma": {"endurance": 1, "reflexes": 1},
	"starrs": {"awareness": 2, "salvage": 1},
	"finch": {"stealth": 2, "awareness": 2},
	"looker": {"awareness": 2, "reflexes": 1},
	"uro": {"aim": 2, "awareness": 2, "endurance": 1},
	"creed": {"awareness": 2, "aim": 1, "endurance": 1},
	"hex": {"aim": 2, "reflexes": 2},
	"litmus": {"awareness": 1, "salvage": 2},
	"acrid": {"endurance": 2, "salvage": 1},
	"moth": {"stealth": 2, "endurance": 1},
	"flamsley": {"endurance": 1, "awareness": 1},
}


# ================================================================ how good he is

static func points(t: Dictionary, id: String) -> int:
	var born := int(CREW.get(Cast.id_in(t), {}).get(id, 0))
	return int(NEED[born]) + int(t.get("skills", {}).get(id, 0))


static func level_at(n: int) -> int:
	var out := 0
	for i in NEED.size():
		if n >= int(NEED[i]):
			out = i
	return out


static func level(t: Dictionary, id: String) -> int:
	return 0 if t.get("droid", false) else level_at(points(t, id))


## The same with the way to the next one: 2.5 = half way from 2 to 3.
static func along(n: int) -> float:
	var at := level_at(n)
	return float(TOP) if at >= TOP else at + (n - int(NEED[at])) / float(int(NEED[at + 1]) - int(NEED[at]))


static func any(t: Dictionary) -> bool:
	return ALL.any(func(id): return points(t, id) > 0)


## He learns. gains = {id: points}. Who went up: {id: the new level}.
static func train(t: Dictionary, gains: Dictionary) -> Dictionary:
	var up := {}
	for id in gains:
		if not INFO.has(id):
			continue
		var was := level(t, id)
		var his: Dictionary = t.get_or_add("skills", {})
		his[id] = int(his.get(id, 0)) + mini(int(gains[id]), maxi(0, int(NEED[TOP]) - points(t, id)))
		if level(t, id) > was:
			up[id] = level(t, id)
	return up


# ================================================================ what it does for him

static func aim(t: Dictionary) -> int:
	return AIM * level(t, "aim")


static func watch(t: Dictionary) -> int:
	return WATCH * level(t, "awareness")


static func sight(t: Dictionary) -> int:
	return level(t, "awareness") / 2


static func dodge(t: Dictionary) -> int:
	return DODGE * level(t, "reflexes")


static func health(t: Dictionary) -> int:
	return level(t, "endurance") / 2


static func quiet(t: Dictionary) -> float:
	return QUIET * level(t, "stealth")


## On an expedition: the odds of a wound are multiplied by this.
static func tough(t: Dictionary) -> float:
	return 1.0 - TOUGH / 100.0 * level(t, "endurance")


# ================================================================ in words

static func title(id: String) -> String:
	return String(INFO[id].name)


## What a level gives, short enough for a list ("" = nothing yet).
static func gives(id: String, n: int) -> String:
	if n <= 0:
		return ""
	match id:
		"aim":
			return "Hit chance +%d%%" % (AIM * n)
		"awareness":
			return "Reaction +%d%%" % (WATCH * n) + (", sight +%d" % (n / 2) if n >= 2 else "")
		"reflexes":
			return "Shots at him -%d%%" % (DODGE * n)
		"endurance":
			return "Health +%d" % (n / 2) if n >= 2 else "Risk -%d%%" % (TOUGH * n)
		"stealth":
			return "Seen %s later" % ("1 tile" if n == 2 else "%s tiles" % str(QUIET * n).trim_suffix(".0"))
		"salvage":
			return "Team pay +%d%%" % (PAY * n)
	return ""


## The rule behind it, for a right click.
static func help(id: String) -> String:
	var n := {"aim": [AIM], "awareness": [WATCH], "reflexes": [DODGE], "endurance": [TOUGH], "salvage": [PAY, FIND]}
	return "%s\n%s\nTrained on: expeditions" % [title(id), String(INFO[id].what) % n.get(id, [])]
