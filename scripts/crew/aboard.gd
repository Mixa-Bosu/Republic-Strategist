class_name Aboard
extends RefCounted
## Who is on the ship with you, and the men of yours who have no name in the
## story.
##
## Not only the story's crew (CrewLife.MEN) have bodies. Everybody on your
## roster who is aboard walks about: the numbers from Kamino, whoever has
## joined since, the men of the ships that fly with you. In the hub each goes by
## an id like one of the crew's: "ct_" and his uid ("ct_41"). Cast.info() and
## Game.cast_trooper() know them, so his tag, his looks, his voice and his
## wounds come from the trooper he is, and CrewWalk walks him like the rest.
##
## Away is: in a world's garrison or its patrol, or aboard a ship of yours that
## is somewhere else. That goes for the crew as well (`off`): Soi on patrol on
## Anaxes isn't by his rack. Only if the story waits for him he is here anyway.

const TAG := "ct_"
const MOST := 12              ## bodies at once besides the crew's: a Venator beside you has forty men

## Where each of them has his place, as the crew have their posts, and what he
## looks at there. Most of it is the hangar, which has the room; two pairs of
## them stand together. Clear of every place in CrewLife.places and of the
## attack shuttle. x and z as the room itself counts them.
const LODGE := [
	["mess", 2.6, 14.6, 0.0, 12.5], ["hangar", 9.2, 3.4, 3.0, 0.0], ["annex", 0.0, 11.15, -1.5, 12.6],
	["hangar", 8.6, -13.2, 9.5, -11.9], ["hangar", 9.9, -12.3, 8.6, -11.9], ["hangar", -8.0, 9.6, -2.0, 13.0],
	["hangar", -8.6, -13.4, -7.6, -12.2], ["hangar", -7.4, -14.0, -7.9, -12.5], ["hangar", 13.5, -6.0, 4.0, -5.0],
	["hangar", -12.4, -4.6, -3.0, -5.0], ["hangar", -9.4, 3.2, -3.0, 0.0], ["hangar", 10.0, -21.5, 4.0, -34.0],
]

## Ways to walk and to stand for a man nobody knows yet: he is on his best
## behaviour. The others have picked up habits.
const NEW_GAITS := ["plain", "march", "stiff", "easy"]
const NEW_STANDS := ["walk/at_ease", "unarmed_idle", "gest/idle_neutral", "walk/parade"]
const GAITS := ["easy", "stroll", "slouch", "jaunty", "heavy", "prowl", "bounce", "swagger", "plain", "march"]
const STANDS := ["unarmed_idle", "gest/idle_neutral", "gest/weight_shift", "melee/look", "melee/look2", "melee/idle", "walk/folded", "walk/belt", "walk/hips", "walk/chin", "gest/idle_happy2"]
const JOBS := ["sweep", "haul", "wipe", "push_ups", "jacks", "stretch", "fix", "hammer", "guitar"]
const COLOURS := ["9fb4d0", "b9c4a4", "c9b48c", "a9c0c4", "c4a8a0", "b4b0cc"]

static var _men := {}         # id -> trooper, of every man of yours
static var _with := {}        # id -> the army he's in, the crew's as well
static var _works := {}       # id -> the job he's been put on (Works)
static var _duty := []        # the ids of the men on guard in the brig (Brig.squad)
static var _seen := -1000     # the frame that was looked up


# ================================================================ who

static func is_man(id: String) -> bool:
	return id.begins_with(TAG)


static func id_of(t: Dictionary) -> String:
	var c := String(t.get("cast", ""))
	return c if c != "" else TAG + str(int(t.get("uid", 0)))


## Something has changed (Game.changed): look again.
static func forget() -> void:
	_seen = -1000


static func _look() -> void:
	var now := Engine.get_process_frames()
	if now - _seen < 12 and _seen <= now:
		return
	_seen = now
	_men = {}
	_with = {}
	_works = {}
	for a in Game.armies:
		if a.faction != Game.REPUBLIC:
			continue
		for sq in a.get("squads", []):
			for t in sq.troopers:
				if t.get("droid", false) or t.get("hero", false):
					continue
				var id := id_of(t)
				_with[id] = a
				if Works.busy(t):
					_works[id] = String(t.works)
				if is_man(id) and t.has("uid"):
					_men[id] = t
	_duty = Brig.roster().map(func(t): return id_of(t))


## A man who has a card in Cast (one of the 83rd: Cast.MIASMA), by the id he
## goes by aboard: his own if he's one of the crew, or "ct_" and his number.
## "" = he isn't on any roster of yours.
static func named(who: String) -> String:
	_look()
	if _with.has(who):
		return who
	for id in _men:
		if Cast.id_in(_men[id]) == who:
			return id
	return ""


## Is he on the ship with you? (Cast's id; for the lines that name him)
static func here(who: String) -> bool:
	var id := named(who)
	return id != "" and not off(id)


## The trooper behind an id of ours, {} if he's no longer yours.
static func trooper(id: String) -> Dictionary:
	_look()
	return _men.get(id, {})


## Are the men of this ship on board with you? She is the Mixoo-1, flies with
## her, or lies at the same world. (A garrison has no ship.)
static func with_you(a: Dictionary) -> bool:
	if a.is_empty() or not a.has("ship"):
		return false
	var base := Game.mixoo_ship()
	if base.is_empty() or is_same(a, base):
		return true
	if a.has("fleet") and a.fleet == base.get("fleet", -1):
		return true
	return String(a.get("planet", "")) == String(base.get("planet", "")) and not Game.in_transit(a) and not Game.in_transit(base)


## His number among the men on guard in the brig, from 0: their commander, then
## the police. -1 = he isn't one of them.
static func duty(id: String) -> int:
	_look()
	return _duty.find(id)


## The room he helps to put right (Works), "" = none.
static func works(id: String) -> String:
	_look()
	return _works.get(id, "")


## The same routine for a man who does: he goes from one end of the job to the
## other and nowhere else.
static func at_work(life: Dictionary, what: String) -> Dictionary:
	if what == "":
		return life
	var out := life.duplicate(true)
	for k in ["follows", "duty", "rounds"]:
		out.erase(k)
	out.merge({"works": what, "rooms": {{"mess": "mess", "range": "reactor", "brig": "hangar"}[what]: 1.0}, "jobs": ["fix", "hammer", "sweep"], "stay": [2.0, 9.0], "wakeful": true}, true)
	return out


## The same routine for a man who has the duty there. Their commander and the
## first police never leave it, so that there are always Brig.LEAST about.
static func on_guard(life: Dictionary, n: int) -> Dictionary:
	if n < 0:
		return life
	var out := life.duplicate(true)
	out.duty = n
	out.erase("follows")
	out.stay = [90.0, 240.0]
	out.jobs = []
	if n <= Brig.LEAST:
		out.rooms = {"brig": 1.0}
		out.wakeful = true
	else:
		for r in out.rooms:
			out.rooms[r] = float(out.rooms[r]) * 0.25
		out.rooms.brig = 6.0
	return out


## Is he off somewhere? One of the crew, or one of ours.
static func off(id: String) -> bool:
	_look()
	return _with.has(id) and not with_you(_with[id]) and not _wanted(id)


## Nobody misses his part in the story because he's on patrol.
static func _wanted(id: String) -> bool:
	return not is_man(id) and (Prologue.urgent(id) or Pods.urgent(id) or ChipStory.urgent(id) or SideStories.urgent(id) or Kamino.urgent(id) or ShipLesson.urgent(id) or BedLesson.urgent(id))


## Where he is, for his card: "Patrol: Anaxes", "Defence: Anaxes", "Aboard:
## Steadfast". "" = here.
static func where(id: String) -> String:
	if not off(id):
		return ""
	var a: Dictionary = _with[id]
	if a.has("ship"):
		return "Aboard: %s" % String(a.name)
	var pid := String(a.get("planet", ""))
	var world := String(Game.planets[pid].name) if Game.planets.has(pid) else "?"
	var pat := Game.patrol_of(pid)
	var walks: bool = not pat.is_empty() and (pat.squad.troopers as Array).any(func(t): return id_of(t) == id)
	return ("Patrol: %s" if walks else "Defence: %s") % world


## Everybody without a name in the story who is here, the brig's guard, the
## men at work on a room, the 83rd's six and then the Mixoo-1's own first: no more than MOST of them. but = somebody who stands about already (the
## medic in the medbay).
static func men(but := -1) -> Array:
	_look()
	var base := Game.mixoo_ship()
	var out := []
	for id in _men:
		if with_you(_with[id]) and int(_men[id].uid) != but:
			out.append(id)
	out.sort_custom(func(x, y):
		if (x in _duty) != (y in _duty):
			return x in _duty
		if x in _duty:
			return _duty.find(x) < _duty.find(y)
		if _works.has(x) != _works.has(y):
			return _works.has(x)
		var a := Cast.id_in(_men[x]) != ""
		var b := Cast.id_in(_men[y]) != ""
		if a != b:
			return a
		a = is_same(_with[x], base)
		b = is_same(_with[y], base)
		return a if a != b else int(_men[x].uid) < int(_men[y].uid))
	return out.slice(0, MOST)


# ================================================================ what he's like

## His card, as Cast.info() has one for each of the crew.
static func card(id: String) -> Dictionary:
	var t := trooper(id)
	if t.is_empty():
		return {}
	var rank := String(t.get("rank", "private"))
	var says := Classes.trade(t).capitalize()
	if RankRules.unassigned(t):
		var b := RankRules.battles(t)
		says = "Unassigned. Battles: %d of %d" % [b[0], b[1]]
	elif says == "":
		says = String(Classes.info(Classes.of(t)).name)
	return {"tag": "", "name": "%s %s" % [Ranks.info(rank).n, t.get("name", "")], "short": Ranks.called(t), "rank": rank, "role": says,
		"col": COLOURS[_part(id, 0, COLOURS.size())]}


## One of n, always the same for him. k: for which of his habits.
static func _part(id: String, k: int, n: int) -> int:
	return absi(hash("%s/%d" % [id, k])) % n


static func _some(id: String, k: int, of: Array, n: int) -> Array:
	var out := []
	var i := _part(id, k, of.size())
	while out.size() < mini(n, of.size()):
		out.append(of[i % of.size()])
		i += 1 + _part(id, k + 1, 3)
		while of[i % of.size()] in out and out.size() < of.size():
			i += 1
	return out


## How he walks and stands, where he likes to be and what he gets on with
## (CrewLife.MEN has the same for the crew).
static func life(id: String) -> Dictionary:
	var t := trooper(id)
	var fresh := RankRules.unassigned(t)
	var gait: String = (NEW_GAITS if fresh else GAITS)[_part(id, 1, (NEW_GAITS if fresh else GAITS).size())]
	var rooms := {"mess": 2.0, "bunk": 1.5, "lock": 1.5, "hangar": 3.0, "war": 0.8, "reactor": 0.5, "cockpit": 0.3, "med": 0.15}
	var jobs := _some(id, 4, JOBS, 4)
	match Classes.of(t):
		"medic":
			rooms.merge({"med": 3.5, "hangar": 1.0}, true)
		"pilot":
			rooms.merge({"hangar": 5.0, "cockpit": 1.5}, true)
			jobs = ["fix", "wipe", "haul", "stretch"]
		"ordnance", "heavy":
			rooms.merge({"hangar": 4.0, "lock": 2.5}, true)
		"signaller":
			rooms.merge({"war": 2.0}, true)
	var k := 0
	for r in rooms:
		rooms[r] = float(rooms[r]) * (0.6 + 0.2 * _part(id, 10 + k, 5))
		k += 1
	return {"gait": gait, "pace": float(CrewLife.GAITS[gait][0]) * (0.96 + 0.02 * _part(id, 2, 5)),
		"stands": NEW_STANDS if fresh else _some(id, 6, STANDS, 4), "rooms": rooms, "jobs": jobs, "stay": [45.0, 130.0 + 10.0 * _part(id, 3, 6)], "new": fresh}


## Their places, as [{room, at, face}] in the hub's own space; those with `guard`
## are for the men on duty in the brig.
static func lodgings(decks: Dictionary) -> Array:
	var out := []
	for e in LODGE:
		var at := Vector3(e[1], 0, e[2])
		var face := Vector3(e[3], 0, e[4])
		match String(e[0]):
			"mess":
				at = CrewLife.mess(at.x, at.z)
				face = CrewLife.mess(face.x, face.z)
			"annex":
				at = CrewLife.annex(at.x, at.z)
				face = CrewLife.annex(face.x, face.z)
			"hangar":
				if not decks.has("hangar"):
					continue
				at.y = float(decks.hangar.y)
				face.y = at.y
		out.append({"room": e[0], "at": at, "face": face})
	out.append_array((decks.get("hangar", {}) as Dictionary).get("brig_stops", []).slice(0, BrigRoom.HOMES))
	return out
