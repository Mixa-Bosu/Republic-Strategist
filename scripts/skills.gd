class_name Skills
extends RefCounted
## What a trooper is good at besides his class and his rank: six skills, five
## levels each. Every man comes with a few levels of his own (born), the rest he
## learns on expeditions (Expeditions). Every level counts in a ground battle, and
## half a level counts half.
##
## On the trooper: t.born = what he came with and t.skills = what he has learned,
## both {id: points}. NEED says how many points a level takes. The crew's are
## written down (CREW).

const ALL := ["aim", "awareness", "reflexes", "endurance", "stealth", "salvage"]
const INFO := {
	"aim": {"name": "Aim", "icon": "aim", "what": "Hit chance: +%d%% a bar"},
	"awareness": {"name": "Awareness", "icon": "eye", "what": "Reaction shots: +%d%% a bar\n2 bars, 4 bars: sees 1 tile further"},
	"reflexes": {"name": "Reflexes", "icon": "bolt", "what": "Shots at him: -%d%% a bar"},
	"endurance": {"name": "Endurance", "icon": "heart", "what": "2 bars, 4 bars: +1 health\nWounded on expeditions: -%d%% a bar"},
	"stealth": {"name": "Stealth", "icon": "ghost", "what": "Droids see him half a tile later, every bar"},
	"salvage": {"name": "Salvage", "icon": "crate", "what": "His team's pay: +%d%% a bar\nFinds: +%d%% a bar"},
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

## How many levels a man comes with, spread over the skills, and the most of them
## in any one. Part of a level counts too.
const START := 3.0
const START_OFFICER := 6.0
const START_MOST := 2
const START_MOST_OFFICER := 3

## What a man leans to who has his class already when he comes.
const LEANS := {"medic": ["endurance", "awareness"], "sniper": ["aim", "stealth"], "arf": ["stealth", "awareness"], "barc": ["reflexes", "awareness"],
	"ordnance": ["salvage", "endurance"], "heavy": ["endurance", "aim"], "arc": ["aim", "reflexes"], "commando": ["stealth", "aim"],
	"mp": ["endurance", "reflexes"], "signaller": ["salvage", "awareness"], "pilot": ["reflexes", "awareness"]}

## The story's men, by level: START each, the officers START_OFFICER.
const CREW := {
	"minks": {"awareness": 2, "endurance": 2, "aim": 1, "reflexes": 1},
	"rook": {"aim": 3, "reflexes": 2, "stealth": 1},
	"uro": {"aim": 2, "awareness": 2, "endurance": 2},
	"looker": {"awareness": 3, "reflexes": 2, "stealth": 1},
	"creed": {"awareness": 2, "aim": 2, "endurance": 2},
	"hunker": {"reflexes": 2, "salvage": 1},
	"tessek": {"awareness": 2, "endurance": 1},
	"vale": {"salvage": 2, "awareness": 1},
	"chime": {"awareness": 2, "stealth": 1},
	"pike": {"endurance": 1, "reflexes": 1, "awareness": 1},
	"sully": {"aim": 3},
	"torque": {"salvage": 2, "endurance": 1},
	"halves": {"reflexes": 1, "aim": 1, "awareness": 1},
	"dumpling": {"endurance": 2, "awareness": 1},
	"crowe": {"stealth": 2, "aim": 1},
	"plasma": {"endurance": 1, "reflexes": 1, "salvage": 1},
	"starrs": {"awareness": 2, "salvage": 1},
	"finch": {"stealth": 2, "awareness": 1},
	"hex": {"reflexes": 2, "aim": 1},
	"litmus": {"salvage": 2, "awareness": 1},
	"acrid": {"endurance": 2, "salvage": 1},
	"moth": {"stealth": 2, "endurance": 1},
	"flamsley": {"endurance": 1, "awareness": 1, "stealth": 1},
}


# ================================================================ how good he is

static func points(t: Dictionary, id: String) -> int:
	return int(born(t).get(id, 0)) + int(t.get("skills", {}).get(id, 0))


## What he could do when he came: {id: points}. The first time anybody asks it is
## drawn up and kept (t.born).
static func born(t: Dictionary) -> Dictionary:
	var crew: Dictionary = CREW.get(Cast.id_in(t), {})
	if not crew.is_empty():
		var out := {}
		for id in crew:
			out[id] = int(NEED[int(crew[id])])
		return out
	if t.get("droid", false):
		return {}
	if not t.has("born"):
		var got := _draw_up(t)
		if t.is_read_only():
			return got
		t.born = got
	return t.born


## START levels, a point at a time: some men spread them wide, some put nearly all
## of it into two things. The same man always comes out the same.
static func _draw_up(t: Dictionary) -> Dictionary:
	var officer: bool = String(t.get("rank", "private")) in Guns.OFFICERS
	var most: int = START_MOST_OFFICER if officer else START_MOST
	var left: float = START_OFFICER if officer else START
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(t.get("num", t.get("name", ""))))
	var lean := {}
	for id in ALL:
		lean[id] = 0.04 + pow(rng.randf(), 2.5) + (0.7 if id in LEANS.get(Classes.of(t), []) else 0.0)
	var out := {}
	while true:
		var can := ALL.filter(func(id): return level_at(int(out.get(id, 0))) < most and _part(int(out.get(id, 0))) <= left + 0.1)
		if can.is_empty():
			return out
		var roll: float = rng.randf() * can.reduce(func(n, id): return n + lean[id], 0.0)
		for id in can:
			roll -= lean[id]
			if roll <= 0.0 or id == can[-1]:
				left -= _part(int(out.get(id, 0)))
				out[id] = int(out.get(id, 0)) + 1
				break
	return out


## How much of a level the next point is.
static func _part(n: int) -> float:
	var at := level_at(n)
	return 1.0 / float(int(NEED[at + 1]) - int(NEED[at]))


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


## How many bars he has in it, the one he's filling up too.
static func bars(t: Dictionary, id: String) -> float:
	return 0.0 if t.get("droid", false) else along(points(t, id))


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
	return roundi(AIM * bars(t, "aim"))


static func watch(t: Dictionary) -> int:
	return roundi(WATCH * bars(t, "awareness"))


static func sight(t: Dictionary) -> int:
	return level(t, "awareness") / 2


static func dodge(t: Dictionary) -> int:
	return roundi(DODGE * bars(t, "reflexes"))


static func health(t: Dictionary) -> int:
	return level(t, "endurance") / 2


static func quiet(t: Dictionary) -> float:
	return QUIET * bars(t, "stealth")


## On an expedition: the odds of a wound are multiplied by this.
static func tough(t: Dictionary) -> float:
	return 1.0 - TOUGH / 100.0 * bars(t, "endurance")


# ================================================================ in words

static func title(id: String) -> String:
	return String(INFO[id].name)


## What n bars give, short enough for a list ("" = nothing yet).
static func gives(id: String, n: float) -> String:
	if n <= 0.0:
		return ""
	match id:
		"aim":
			return "Hit chance +%d%%" % roundi(AIM * n)
		"awareness":
			return "Reaction +%d%%" % roundi(WATCH * n) + (", sight +%d" % (int(n) / 2) if n >= 2.0 else "")
		"reflexes":
			return "Shots at him -%d%%" % roundi(DODGE * n)
		"endurance":
			return "Health +%d" % (int(n) / 2) if n >= 2.0 else "Risk -%d%%" % roundi(TOUGH * n)
		"stealth":
			return "Seen %s later" % ("1 tile" if n == 2.0 else "%s tiles" % String.num(QUIET * n, 1).trim_suffix(".0"))
		"salvage":
			return "Team pay +%d%%" % roundi(PAY * n)
	return ""


## The rule behind it, for a right click.
static func help(id: String) -> String:
	var n := {"aim": [AIM], "awareness": [WATCH], "reflexes": [DODGE], "endurance": [TOUGH], "salvage": [PAY, FIND]}
	return "%s\n%s\nTrained on: expeditions" % [title(id), String(INFO[id].what) % n.get(id, [])]
