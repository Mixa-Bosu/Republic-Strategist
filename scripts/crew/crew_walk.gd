class_name CrewWalk
extends Node
## Walks the hub's clones round the ship by themselves. CrewLife says who goes
## where and how he walks, CrewPaths finds the way; this moves them, a step a
## frame: he gets up, turns to where he's off to, walks, steps aside for you
## and for each other, turns to face what he came for and stands about in his
## own way. CrewBody keeps his boots on the deck through all of it. To another
## deck he takes the lift, one man at a time.
##
## The command room still makes the clones (its _crew and _bunkers) and puts
## each at his post. That's where he lives: he waits there when he has
## something to tell you, and until he first sets off nothing about him
## changes. Turned off (aboard the Bastion, or in the opening) everyone
## stays at his post.

enum {STAY, RISE, TURN, WALK, SETTLE, RIDE, SERVE, RUN}

const RISE_TIME := 1.15       # getting up off a bench
const CLEAR := 0.2            # how far off a mess bench he turns round: a leg swings out as he does
const SETTLE_TIME := 1.1      # and down onto one
const BUNK_TURN := 0.55       # how far before a bunk's edge he turns round to sit down on it
const SPIN := 2.5             # rad/s he turns at as he sits down or gets up, at most
const VEER := 3.0             # and as he walks
const PUSH := 1.9             # m/s2 he gets going with
const BRAKE := 1.0            # and slows with, coming up to where he stops
const ASIDE := 0.42           # how far he steps out of somebody's way
const PATIENCE := 1.8         # seconds behind something before he tries another way
const RIDE_TIME := 3.4        # seconds between the war room and either deck
const DOORS := 0.7            # and for the lift's doors to open
const AWAY := 25000           # ms gone from the ship: they've all moved on when you're back
const CONSOLE := "walk/console"
const READS := ["walk/pad", "walk/reading"]   # with a datapad in his hand
const HANGING := ["gest/idle_neutral", "gest/idle_happy", "gest/idle_happy2", "gest/idle_sad", "gest/weight_shift", "unarmed_idle", "bored", "melee/idle", "melee/look", "melee/look2"]   # his arms hang free
const LIT := {"war": 1, "hall": 16, "bunk": 16, "lock": 16, "med": 16, "mess": 16, "hangar": 1, "reactor": 32, "range": 1 << (RangeRoom.LAYER - 1), "brig": 1 << (BrigRoom.LAYER - 1), "memorial": 1 << (MemorialRoom.LAYER - 1), "cockpit": 1}
const DECK_Y := {"cockpit": ShipDecks.COCKPIT_Y, "hangar": ShipDecks.HANGAR_Y, "reactor": ShipDecks.HANGAR_Y, "range": ShipDecks.HANGAR_Y, "brig": ShipDecks.HANGAR_Y, "memorial": ShipDecks.HANGAR_Y}
## How dark the deck is under him, by room: less where the lamps are low and close.
const SHADE := {"bunk": 0.75, "lock": 0.8, "mess": 0.8, "med": 0.8, "reactor": 0.85, "brig": 0.8, "memorial": 0.8}
const HANGS := 0.4            # how far the head hangs of a man who leans on a wall (a slope)


class Man:
	var id := ""
	var life := {}
	var rig: TrooperRig
	var post := {}             # his own place, and how he was set up there
	var place := {}            # where he is, or is on his way to
	var deck := "hub"
	var doing := STAY
	var left := 0.0            # seconds till he moves on
	var stood := 0.0           # seconds till he stands another way
	var sways := 6.0           # and in a talk, till he takes his weight onto his other leg
	var clip := ""             # what the walker has him playing ("" = as he was at his post)
	var way := PackedVector2Array()
	var total := 0.0
	var gone := 0.0
	var speed := 0.0
	var side := 0.0            # metres to the right of his way
	var drift := 0.0           # and how fast that's changing
	var yaw := 0.0
	var spin := 0.0            # rad/s he's turning at
	var turn := {}             # the turn on the spot he's in: {from, by, to, v, secs, t}
	var vel := Vector2.ZERO    # m/s he still had when he got there
	var hatted := false        # back at his post with his helmet still on, as you were looking
	var body: CrewBody
	var rifle: CrewRifle       # if he has one
	var moves: ParadeMoves     # he has braced up with it for you (CrewParade)
	var leg := ""              # the lift: "in", then "turn", "shut", "away", "open", "out"
	var off := 0.0             # metres of his way that are inside the lift
	var stuck := 0.0
	var brave := 0.0           # seconds he walks on past the others regardless
	var steps := 0.0
	var from := Transform3D.IDENTITY
	var t := 0.0
	var bowed := 0.0           # degrees he leant forward by where he last sat or stood
	var held := false          # you're talking to him
	var brisk := false         # he's clearing the pad (make_way)
	var alarm := false         # he's hurrying to his station (CrewAlarm)
	var most := INF            # m/s he goes at the most: there's somebody with him (BrigWalk)
	var again := false         # his way goes where the craft on the pad stands now: another one as soon as he can
	var busy := false          # he's in a chat, or on his way to one: he stays till it's over
	var look := Vector3.INF    # something he turns to while he stands
	var looks := Vector3.INF   # what that will be in a moment
	var eyes := Vector3.INF    # sitting or leaning somewhere: what he has his eyes on for a while
	var eyes_in := 4.0         # and how long till he looks at something else
	var turned := Vector2.ZERO # radians his shoulders are round to his left as he sits, and will be
	var look_in := -1.0        # and how long till then
	var lit := 0
	var last := Transform3D.IDENTITY   # where he was a frame ago, whatever rig he wore
	var beat := 0              # his place in Uro's round of the rooms
	var pad: Node3D
	var foot: AudioStreamPlayer3D
	var away := false          # he was off the ship
	var moved := false         # the room has given him another post, and he's at it (moved)
	var via: Array = []        # stops on the way: the mess hall's counter
	var next := {}             # where he's off to once he's packed up his meal
	var dash: CrewDash         # he's coming over at a run (run_over)
	var meal: CrewMeal
	var job: CrewJob           # what he's getting on with there
	var idle := 2.0            # seconds till he starts on it (again)
	var rest: CrewRest         # he's in bed, or about to be
	var bench: CrewBench       # he's getting in to a mess table, or out
	var side_on := 0.0         # which way he faces as he stands beside its bench (CrewBench.way)
	var clear := Vector2.ZERO  # how far he still has to go away from it as he turns to leave
	var tired := 0.0           # seconds till he could do with some sleep

	func at_post() -> bool:
		return place == post and doing == STAY

	## Where this walk of his ends: the next stop, or his place.
	func goal() -> Dictionary:
		return place if via.is_empty() else via[0]

	func pos() -> Vector2:
		return Vector2(rig.position.x, rig.position.z)


var room: Node3D               # the command room
var men := {}                  # id -> Man
var _shook := INF              # seconds since the ship shuddered (startle)
var _starts := {}              # and what each man makes of it: [when he looks down, for how long, up for how long, to which side]
var places: Array = []
var tools := {}                # what there is to work with (CrewTools.stock)
var shade: CrewShade           # the soft dark under everybody aboard
var on := false
var still := false             # everybody stays where he is (RollCall)
var alarmed := false           # red alert: nobody goes for a stroll (CrewAlarm)
var ask := true                # (a test may have them roam whatever they'd like to tell you)
var guard: CrewGuard           # the Military Police and their rifles
var polite: CrewPass           # who goes first where there's room for one
var asks: CrewAsk              # and what he says if it's you who stands there
var parade: CrewParade         # the men on watch, as you walk past them
var _plans := {}               # deck -> CrewPaths
var _rider: Man                # who has the lift, till its doors shut behind him
var _mine := {}                # deck -> true: its doors are open for one of them
var _last := 0
var _look := 0.0
var _news := {}                # id -> true: he has something to tell you
var _hurt := {}                # and id -> true: he's wounded
var _ask := 0
var _held_at := 0
var _stacked := 0.0            # seconds till somebody moves the crates again
var _climbs := 0.0             # seconds till the next man may get in to a mess table
var _clear := false            # the attack shuttle fills the pad: nobody under her (clear_hangar)
var _floors := {}              # the hangar's floor plan, by whether she is there: true, false (_floor_of)
var _sites := {}               # deck -> what stands about there while something is being built (stand)
var _making := {}              # ... and one that is being made on another thread: [its task, [the plan]]


func setup(r: Node3D) -> void:
	room = r
	shade = CrewShade.new()
	add_child(shade)
	places = CrewLife.places(r._dressing, r._decks)
	tools = CrewTools.stock(r)
	guard = CrewGuard.new(self, r._dressing, r._decks)
	polite = CrewPass.new(self)
	asks = CrewAsk.new(self)
	parade = CrewParade.new(self)
	_plans["hub"] = CrewPaths.new(r._dressing.boxes, r._dressing.walls, [[Vector2.ZERO, 1.12]])
	if r._decks.has("hangar"):
		var h: Dictionary = r._decks.hangar
		_plans["hangar"] = _floor_of(h, bool(h.get("shuttle_in", false)))
	if r._decks.has("cockpit"):
		var c: Dictionary = r._decks.cockpit
		_plans["cockpit"] = CrewPaths.new(c.boxes, c.walls, [])


## A boarding call: the attack shuttle stands in the hangar in the gunship's
## place, and she fills it. Nobody works or waits where she is (the welding
## under the gunship, the fuel cart, the crates by its door), whoever is posted
## there stands by the mouth, the crates are all on the pile by the wall, and the
## ways round the deck are worked out again. `yes` false: the gunship is back,
## and so are they. Called with the deck's boxes changed already
## (ShipDecks.craft_in), while nobody is looking.
const CLEAR_POST := [Vector3(6.9, 0.0, -9.6), Vector3(1.0, 0.0, -11.0)]   ## where a man posted under her stands, and what he looks at

func clear_hangar(yes: bool, live := false) -> void:
	if not live and yes == _clear or not room._decks.has("hangar"):
		return
	_clear = yes
	var h: Dictionary = room._decks.hangar
	_plans["hangar"] = _floor_of(h, yes)
	if yes and tools.has("crates"):
		for c: Node3D in pile(1):
			stack(c, 0)
	for at in guard._faces.keys():
		# (what a watch looks out on from down there is worked out again too)
		if absf((at as Vector3).y - float(h.y)) < 1.0:
			guard._faces.erase(at)
	if live and on:
		_round_her(yes)
		return
	for m: Man in men.values():
		if m.rig == null:
			continue
		var moved := _post_aside(m, yes)
		if yes and m.post.has("home") and _shut(m.post):
			# (one of the police on watch under her: his own post again, and
			# he finds another to watch from)
			var there := m.place == m.post
			m.post = m.post.home
			if there:
				m.place = m.post
			moved = true
		if moved and m.place == m.post:
			_put(m, m.post)
			continue
		var bound := [m.place, m.goal(), m.next].any(func(p: Dictionary): return String(p.get("deck", "")) == "hangar")
		if not (m.deck == "hangar" or bound) or (m.doing == STAY and m.leg == "" and not _shut(m.place)):
			continue
		# (down there or on his way: where he was going if that is still
		# open, or somewhere else, at once)
		var to: Dictionary = m.post
		if m.place != m.post and not _shut(m.place):
			to = m.place
		elif m.place != m.post and on:
			var some := _next_place(m)
			if not some.is_empty():
				to = some
		_put(m, to)


## The brig has been built again, with a second floor or without (BrigDesk.fit):
## there are other places in it, `was` being the ones it had, other ways round it,
## and whoever is in there stands at his post.
func brig_fitted(was: Array) -> void:
	var h: Dictionary = room._decks.hangar
	places = places.filter(func(p): return not p in was) + h.brig_stops
	for k in _making:
		WorkerThreadPool.wait_for_task_completion(_making[k][0])
	_making.clear()
	_floors.clear()
	_plans["hangar"] = _floor_of(h, bool(h.get("shuttle_in", false)))
	for at in guard._faces.keys():
		if absf((at as Vector3).y - float(h.y)) < 5.0:
			guard._faces.erase(at)
	for m: Man in men.values():
		for i in mini(was.size(), BrigRoom.HOMES):
			for p: Dictionary in [m.post, m.post.get("home", {})]:
				if p.get("guard", false) and (p.at as Vector3).distance_to(was[i].at) < 0.05:
					p.at = h.brig_stops[i].at
					p.face = h.brig_stops[i].face
	for m: Man in men.values():
		if m.rig != null and (BrigRoom.has(m.rig.position) and m.deck == "hangar" or [m.place, m.next].any(func(p): return p in was)):
			# (one of the crew who has the watch has his own post elsewhere: he stays in here)
			var to := free_near(m, "brig", m.rig.position, 0.0) if m.life.has("duty") and not m.post.has("guard") else {}
			_put(m, m.post if to.is_empty() else to)


## The hangar's floor plan with either craft on the pad. (Kept: working one
## out takes a moment, and nothing else down there moves. The other one is
## made on another thread while the first fades out: make_way.)
func _floor_of(h: Dictionary, shuttle: bool) -> CrewPaths:
	if _making.has(shuttle):
		WorkerThreadPool.wait_for_task_completion(_making[shuttle][0])
		_floors[shuttle] = _making[shuttle][1][0]
		_making.erase(shuttle)
	if not _floors.has(shuttle):
		_floors[shuttle] = CrewPaths.new(_boxes_with(h, shuttle), h.walls, [])
	(_floors[shuttle] as CrewPaths).stand(_sites.get("hangar", []))
	return _floors[shuttle]


## What's in their way on a deck while rooms are being built there (WorksDesk).
func stand(deck: String, boxes: Array) -> void:
	_sites[deck] = boxes
	if _plans.has(deck):
		(_plans[deck] as CrewPaths).stand(boxes)


static func _boxes_with(h: Dictionary, shuttle: bool) -> Array:
	var fixed: Array = (h.boxes as Array).filter(func(b): return not b in h.gunship_boxes and not b in h.shuttle_boxes and not b in h.get("ring_boxes", []))
	if h.has("brig_door"):
		fixed.erase(h.brig_door.box)      # (it opens for whoever has business there)
		for c in h.brig_cells.cells:
			if not c.box in fixed:
				fixed.append(c.box)
		fixed = fixed.filter(func(b): return b.size() < 5 or b[4]) + h.brig_bars      # (what's only there for you, and only for them)
	var sites := WorksSite.in_the_way(h)      # (`stand` has those: they won't be there for good)
	fixed = fixed.filter(func(b): return not sites.any(func(s): return is_same(s, b)))
	return fixed + (h.shuttle_boxes if shuttle else h.gunship_boxes)


## The same with you looking on (CraftSwap): the moment it begins, whoever
## is where the next craft will stand puts down what he's doing and walks out
## of there, by the ways there are while the old one is still in the room.
## clear_hangar follows when the pad is empty, and sweep when she appears.
func make_way(yes: bool) -> void:
	var h: Dictionary = room._decks.hangar
	if not _floors.has(yes) and not _making.has(yes):
		var boxes := _boxes_with(h, yes)
		var walls: Array = h.walls.duplicate()
		var made := [null]
		_making[yes] = [WorkerThreadPool.add_task(func(): made[0] = CrewPaths.new(boxes, walls, [])), made]
	if not yes or not on:
		return
	_clear = true
	for m: Man in men.values():
		if m.rig == null:
			continue
		var moved := _post_aside(m, true)
		if m.post.has("home") and _shut(m.post):
			var there := m.place == m.post
			m.post = m.post.home
			if there:
				m.place = m.post
			moved = true
		if not m.next.is_empty() and _shut(m.next):
			m.next = m.post
		var under: bool = m.deck == "hangar" and ShipDecks.in_her_way(h, m.rig.position)
		if m.job != null and m.job.kind == "haul":
			_haul_off(m, under)
			continue
		if not (_shut(m.place) or (moved and m.place == m.post) or under):
			continue
		var gone := _divert(m, m.post if moved and m.place == m.post else _open_place(m))
		m.brisk = gone and under


## Somewhere in the hangar that stays open: the nearest place to him, or to
## the lift if he's still on his way down. His own post if there's none.
func _open_place(m: Man) -> Dictionary:
	var from: Vector3 = m.rig.position if m.deck == "hangar" and m.leg == "" else room._lift_of("hangar").step
	var to := free_near(m, "hangar", from, 0.0)
	return m.post if to.is_empty() else to


## He was carrying the crates over: the one in his arms goes on the pile by
## the wall, and that's that for now.
func _haul_off(m: Man, under: bool) -> void:
	m.job.wind_up()
	if m.job.on_the_way:
		if _shut(m.place):
			_divert(m, place_named(CrewLife.PILES[0]) if m.job.loaded() else _open_place(m))
	elif _shut(m.place) and m.job.doing() != "lift":
		m.next = _open_place(m)
	m.brisk = under


## Another place for him than the one he's off to, whatever he's in the middle
## of: on the move he bends off without a halt, and in the lift he's told
## while he's in it. False if there's no way there.
func _divert(m: Man, to: Dictionary) -> bool:
	to = guard.at(m, to)
	if m.leg != "" or m.doing == SERVE:
		m.place = to
		m.again = m.leg in ["open", "out"]
		return true
	var arms: bool = m.rifle != null and not m.rifle.peg.is_empty() and m.rifle.has != _on_watch(m, to)
	if m.doing in [WALK, TURN, RISE] and m.gone < m.total - 0.1 and m.via.is_empty() and m.meal == null and m.rest == null \
			and not arms and (m.job == null or m.job.on_the_way):
		var was := m.place
		m.place = to
		if _think_again(m):
			return true
		m.place = was
	return go(m, to)


## Is he on his way off the pad? (Then he has no time to talk.)
func hurries(id: String) -> bool:
	var m: Man = men.get(id)
	return m != null and m.brisk and m.doing != STAY


## Is nobody left where the craft that's coming will stand?
func pad_clear(yes: bool) -> bool:
	if not on:
		return true
	var h: Dictionary = room._decks.hangar
	return not men.values().any(func(m: Man): return m.rig != null and m.rig.visible and m.deck == "hangar" and ShipDecks.in_her_way(h, m.rig.position, 0.25, yes))


## About how long till that is so, in seconds: the last man's way out of
## there, at his pace, with a moment for whoever isn't on it yet.
func pad_clears_in(yes: bool) -> float:
	var h: Dictionary = room._decks.hangar
	var most := 0.0
	for m: Man in men.values():
		if not on or m.rig == null or not m.rig.visible or m.deck != "hangar" or not ShipDecks.in_her_way(h, m.rig.position, 0.25, yes):
			continue
		if m.doing != WALK:
			most = maxf(most, 7.0)
			continue
		var at := m.gone
		while at < m.total:
			var p := CrewPaths.smooth(m.way, at, m.total)
			if not ShipDecks.in_her_way(h, Vector3(p.x, 0, p.y), 0.25, yes):
				break
			at += 0.25
		most = maxf(most, (at - m.gone) / maxf(_pace(m), 0.5) + 0.3)
	return most


## Who is in the fuel cart's way there (CraftSwap)? 0: nobody. 1: one of them
## stands there, or will be there within `secs` of his walk (0: within his
## next step). 2: you, or somebody you're talking to.
func road_taken(points: PackedVector2Array, near: float, secs: float) -> int:
	var on_it := func(p: Vector2) -> bool:
		for q in points:
			if p.distance_squared_to(q) < near * near:
				return true
		return false
	if room.walking and room._deck == "hangar" and on_it.call(Vector2(room._walk.pos.x, room._walk.pos.z)):
		return 2
	var out := 0
	for m: Man in men.values():
		if not on or m.rig == null or not m.rig.visible or m.deck != "hangar":
			continue
		var there: bool = on_it.call(m.pos())
		if not there and m.doing in [WALK, TURN, RISE] and not m.held:
			var at := m.gone
			var till := minf(m.gone + maxf(0.9, _pace(m) * secs), m.total)
			while at < till and not there:
				at = minf(at + 0.35, till)
				there = on_it.call(CrewPaths.smooth(m.way, at, m.total))
		if there:
			out = maxi(out, 2 if m.held else 1)
	return out


## Are you keeping one of them on the pad with your talk? (Then she waits for
## as long as it takes.)
func kept(yes: bool) -> bool:
	var h: Dictionary = room._decks.hangar
	return on and men.values().any(func(m: Man): return m.held and m.rig != null and m.deck == "hangar" and ShipDecks.in_her_way(h, m.rig.position, 0.25, yes))


## She's being drawn: anybody still standing there (he was waited for long
## enough) is at his place at once.
func sweep(yes: bool) -> void:
	var h: Dictionary = room._decks.hangar
	for m: Man in men.values():
		if on and m.rig != null and m.deck == "hangar" and ShipDecks.in_her_way(h, m.rig.position, 0.1, yes):
			_put(m, m.post if _shut(m.place) else m.place)


## The pad has changed under them: another way round for anybody whose own
## goes through the craft that's there now, and back to their posts with those
## she had moved. (Whoever is still on the pad walks off it first, and one in
## the lift's doorway steps out of it: _anew.)
func _round_her(yes: bool) -> void:
	var h: Dictionary = room._decks.hangar
	for m: Man in men.values():
		if m.rig == null:
			continue
		var home := not yes and _post_aside(m, false) and m.place == m.post
		if yes and _shut(m.place) and (m.job == null or m.job.kind != "haul"):
			_divert(m, _open_place(m))
		if m.deck != "hangar":
			continue
		if m.leg != "":
			m.again = m.leg in ["open", "out"]
		elif m.doing in [STAY, SETTLE] or (m.doing == TURN and m.gone >= m.total - 0.1):
			if home:
				go(m, m.post)
		elif m.doing != SERVE and (home or _through_her(h, m, yes)):
			m.again = true


## Does the rest of his way go where she stands?
func _through_her(h: Dictionary, m: Man, yes: bool) -> bool:
	var at := m.gone
	while at < m.total:
		var p := CrewPaths.smooth(m.way, at, m.total)
		if ShipDecks.in_her_way(h, Vector3(p.x, 0, p.y), 0.2, yes):
			return true
		at += 0.3
	return false


## His way is out of date: a new one from where he is, now that he's clear of
## her, or to somewhere else if there is none.
func _anew(m: Man) -> void:
	if ShipDecks.in_her_way(room._decks.hangar, m.rig.position, 0.25, _clear):
		return
	if not _shut(m.place) and _think_again(m):
		return
	m.again = false
	if m.job != null and m.job.kind == "haul":
		return
	if not _divert(m, _open_place(m)):
		_divert(m, m.post)


## A man whose own post is under her stands by the hangar's mouth for as
## long as she is there. True if his post moved.
func _post_aside(m: Man, yes: bool) -> bool:
	var home: Dictionary = m.post.get("home", m.post)
	if home.is_empty() or String(home.get("deck", "")) != "hangar":
		return false
	if yes and not home.has("was") and ShipDecks.in_her_way(room._decks.hangar, home.at):
		var y := float((home.at as Vector3).y)
		home["was"] = [home.at, home.face]
		home.at = Vector3(CLEAR_POST[0].x, y, CLEAR_POST[0].z)
		home.face = Vector3(CLEAR_POST[1].x, y, CLEAR_POST[1].z)
		return true
	if not yes and home.has("was"):
		# (one of the police who took up his watch right there: it's his own
		# post again, and he finds another to watch from)
		if m.post.has("home") and (m.post.at as Vector3).distance_to(home.at) < 0.1:
			var there := m.place == m.post
			m.post = home
			if there:
				m.place = home
		home.at = home.was[0]
		home.face = home.was[1]
		home.erase("was")
		return true
	return false


## Is a place under her, or too near her to stand at, while she is there?
func _shut(p: Dictionary) -> bool:
	return _clear and not p.is_empty() and String(p.get("deck", "")) == "hangar" and ShipDecks.in_her_way(room._decks.hangar, p.at)


## Are they free to roam? Not before the campaign. (Aboard the Bastion, where
## the lift is locked, on the one deck, and each from the day you've met him.)
func roaming() -> bool:
	return Prologue.step() == "setup" or (Game.phase == "campaign" and not room.lift_locked())


func tick(delta: float) -> void:
	var now := Time.get_ticks_msec()
	_shook += delta
	if _shook > 5.0 and not _starts.is_empty():
		_starts.clear()
	_find_men()
	if roaming() != on:
		on = not on
		if on:
			# (the room moves Bell and Plasma to their posts below decks first)
			room._refresh_crew()
			_find_men()
			for m: Man in men.values():
				if m.rig != null:
					_learn_post(m)
					if _clear:
						_post_aside(m, true)
			scatter()
			_lay_tables()
		else:
			for m: Man in men.values():
				m.post = m.post.get("home", m.post)
				_put(m, m.post)
			_lay_tables()
			room._refresh_men()
	elif on and _last > 0 and now - _last > AWAY and not alarmed:
		scatter()
	_last = now
	_restock(now)
	_stacked -= delta
	_climbs -= delta
	if on:
		_ask_one()
		_send_somebody(delta)
	_doors(delta)
	guard.tick()
	polite.tick()
	asks.tick(delta)
	parade.tick(delta)
	for m: Man in men.values():
		if m.rig == null:
			continue
		if on:
			guard.mind(m)
			_step(m, delta)
			if m.body != null:
				m.body.walking = m.doing == RUN or m.doing == WALK and m.clip == _gait(m)   # (he may just have stopped, or set off)
			parade.mind(m, delta)
		_show(m)
		m.last = m.rig.transform


## Who's here, and the rig he wears now (the room swaps a clone's rig when
## his look changes).
func _find_men() -> void:
	for id in _all():
		var rig: TrooperRig = room.crew_rig(id)
		if rig != null and rig.is_queued_for_deletion():
			rig = null
		var m: Man = men.get(id)
		if rig == null or not _aboard(id):
			if m != null:
				_no_meal(m)
				_no_job(m)
				_no_rest(m)
				if m.rifle != null:
					m.rifle.gone()
					guard.let_go(m)
				if rig == null:
					men.erase(id)
				else:
					m.rig = null
					m.body = null
					m.away = true
			continue
		if m == null:
			m = Man.new()
			m.id = id
			m.life = _life_of(id)
			m.left = randf_range(10.0, 120.0)
			men[id] = m
		if String(m.life.get("works", "")) != Aboard.works(id):
			m.life = _life_of(id)      # (he's been put on a job, or it's done)
			m.left = randf_range(0.5, 5.0)
		elif m.life.has("works"):
			pass
		elif int(m.life.get("duty", -1)) != Aboard.duty(id) or Aboard.is_man(id) and (m.rig != rig or m.life.new != RankRules.unassigned(Aboard.trooper(id))):
			m.life = _life_of(id)      # (another class, he's one of the regiment now, or he has the duty in the brig)
			m.left = minf(m.left, randf_range(4.0, 20.0))
		if m.rig == rig and not m.moved:
			continue
		# (his old rig may be long gone: the room swaps them while you're down
		# on a planet as well, and then its body went with it)
		if m.rig != rig:
			var was: CrewBody = m.body if is_instance_valid(m.body) else null
			m.rig = rig
			m.lit = 0
			m.pad = null
			m.foot = null
			m.body = CrewBody.on_rig(rig, was)
			m.rifle = guard.rifle_for(m, rig)
			m.moves = null
		if m.post.is_empty() or m.moved:
			_learn_post(m)
			if _clear and _post_aside(m, true) or m.moved:
				_put(m, m.post)
			m.moved = false
		elif m.away:
			_put(m, m.post)
		else:
			_dress(m)
		m.away = false


func _life_of(id: String) -> Dictionary:
	var life: Dictionary = CrewLife.MEN[id] if CrewLife.MEN.has(id) else Aboard.life(id)
	return Aboard.on_guard(life, Aboard.duty(id)) if Aboard.works(id) == "" else Aboard.at_work(life, Aboard.works(id))


## The room has stood somebody at another post (whose post is below decks
## depends on the lift). It counts from the next frame on.
func moved(id: String) -> void:
	if men.has(id):
		men[id].moved = true


## He has another post now ({at, face}, Aboard.lodgings), and goes there by
## himself, soon.
func repost(id: String, spot: Dictionary) -> void:
	var m: Man = men.get(id)
	if m == null or m.rig == null or m.post.is_empty():
		return
	var where := CrewLife.room_at(spot.at)
	m.post = {"name": "post of " + id, "who": id, "room": where, "deck": CrewLife.deck_of(where), "at": spot.at, "face": spot.face, "kind": "stand",
		"anim": "unarmed_idle", "cycle": [], "turn": 0.0}
	_on_duty(m)
	m.left = minf(m.left, randf_range(1.0, 6.0))


## Is his post one of the brig's? Then he stands there as it says.
func _on_duty(m: Man) -> void:
	for p in places:
		if p.has("guard") and (p.at as Vector3).distance_to(m.post.at) < 0.05:
			m.post.guard = true
			if p.has("watch"):
				m.post.watch = true


## The crew, the men who have a body in the room (command_room._refresh_men),
## and whoever was here a moment ago.
func _all() -> Array:
	var out := CrewLife.MEN.keys()
	for id in room._crew:
		if Aboard.is_man(id):
			out.append(id)
	for id in men:
		if Aboard.is_man(id) and not room._crew.has(id):
			out.append(id)
	return out


## Alive, and not off the ship on an errand or a world's defence.
func _aboard(id: String) -> bool:
	return not Cast.gone(id) and not Cast.away(id)


func _learn_post(m: Man) -> void:
	var r := m.rig
	if r.pose == "console":
		# Vale's hands on the keys, as a clip: he can get up from it.
		r.pose = ""
		r.anim_set = "hub"
		r.anim = CONSOLE
		CrewFlow.round_off(CONSOLE)
	var sits := _is_sitting(r)
	var ahead := r.transform.basis.z
	m.deck = "hub" if absf(r.position.y) < 20.0 else ("hangar" if r.position.y < 0.0 else "cockpit")
	var anim := r.anim
	var cycle := r.anim_cycle
	if String(r.get_meta("mood", "")) != "" and room._base_moves.has(m.id):
		anim = room._base_moves[m.id][0]
		cycle = room._base_moves[m.id][1]
	var where := CrewLife.room_at(r.position)
	m.post = {"name": "post of " + m.id, "who": m.id, "room": where, "deck": m.deck, "at": r.position,
		"face": r.position + ahead * 2.0, "kind": ("eat" if where == "mess" else "sit") if sits else ("lean" if r.anim == "leaning" else ("console" if r.anim == CONSOLE else "stand")),
		"anim": anim, "cycle": cycle.duplicate(true), "turn": r.talk_turn}
	_on_duty(m)
	m.place = m.post
	m.doing = STAY
	m.clip = ""
	m.yaw = atan2(ahead.x, ahead.z)
	_hold_pad(m, anim in READS)


static func _is_sitting(r: TrooperRig) -> bool:
	if r.anim.begins_with("sitting"):
		return true
	return r.anim_cycle.any(func(e): return String(e[0]).begins_with("sitting"))


# ---------------------------------------------------------------- what he does next

## He has news for you: he goes back to his post and waits there. One man is
## asked each frame, so nobody's asked more than a few times a second.
func _ask_one() -> void:
	var ids := men.keys()
	if ids.is_empty():
		return
	_ask = (_ask + 1) % ids.size()
	var id: String = ids[_ask]
	_hurt[id] = Game.cast_wounded(id)
	if not ask:
		_news.clear()
		return
	_news[id] = Game.has_new_talk(id)


func hurt(id: String) -> bool:
	if not _hurt.has(id):
		_hurt[id] = Game.cast_wounded(id)
	return _hurt[id]


func _walking() -> int:
	var n := 0
	for m: Man in men.values():
		if m.doing in [RISE, TURN, WALK, RIDE, RUN]:
			n += 1
	return n


func _send_somebody(delta: float) -> void:
	if still or alarmed:
		return
	# (fewer of them go anywhere while they mourn)
	var most := CrewLife.walkers(men.size()) if Game.mourning() == "" else 1
	# (whoever has waited longest goes first)
	var line := men.values()
	line.sort_custom(func(a: Man, b: Man): return a.left < b.left)
	for m: Man in line:
		m.tired -= delta
		if m.rig == null or m.doing != STAY or m.held or m.busy or not m.next.is_empty() or braced(m):
			continue
		if hurt(m.id):
			# To the medbay with him, or to a bunk if the bed's taken.
			if not m.place.has("bed") and _walking() < most + 1:
				var bed := _sick_bed(m)
				if not bed.is_empty():
					go(m, bed)
				elif m.place != m.post:
					go(m, m.post)
			continue
		if m.rest != null and m.rest.hurt:
			m.rest.hurt = false   # (he's mended: up he gets)
			m.left = minf(m.left, randf_range(2.0, 12.0))
		if _news.get(m.id, false) and not m.life.has("works"):
			if m.place != m.post and _walking() < most + 1:
				go(m, m.post)
			continue
		if m.life.has("follows"):
			_follow(m)
			continue
		m.left -= delta
		if m.left > 0.0 or _walking() >= most + (3 if m.place.has("cards") else 0):      # (nobody sits on where a game is over)
			continue
		if m.at_post() and room.bare_headed(m.id) and watched(m) and m.left > -40.0:
			continue   # (he puts his helmet on when you aren't looking)
		var to := _next_place(m)
		if to.is_empty() or polite.shut_off(m, to) or not go(m, to):
			m.left = randf_range(6.0, 15.0)


## Marker goes wherever Cider goes, a few steps behind.
func _follow(m: Man) -> void:
	var boss: Man = men.get(m.life.follows)
	if boss == null or boss.rig == null:
		if m.place != m.post:
			go(m, m.post)
		return
	if boss.doing in [RISE, TURN] or boss.place.room == m.place.room:
		return
	if boss.doing == WALK and boss.gone < 0.5:
		return
	if boss.place == boss.post or boss.place.room == m.post.room:
		go(m, m.post)
		return
	var near := _free_places(m, boss.place.room)
	if near.is_empty():
		return
	var busy := near.filter(func(p): return p.has("jobs"))
	if not busy.is_empty():
		go(m, busy.pick_random())      # (the lane next to his, at the firing range)
		return
	near = guard.rather(m, near, boss.place.room != "mess" or randf() < CrewGuard.HOLDS)
	near.sort_custom(func(a, b): return (a.at as Vector3).distance_to(boss.place.at) < (b.at as Vector3).distance_to(boss.place.at))
	go(m, near[0])


func _free_places(m: Man, where: String) -> Array:
	if CrewLife.deck_of(where) != "hub" and room.lift_locked():
		return []
	# (with a rocket launcher on his back he doesn't sit down like that, and
	# there's no room for any pack under the upper bunk)
	var long := m.rig != null and m.rig.outfit.contains("back=rocket")
	var packed := m.rig != null and m.rig.has_pack()
	var job := String(m.life.get("works", ""))
	if job == "" and closed(where):
		return []
	if hatless(m):
		return places.filter(func(p): return p.room == where and p.kind == "stand" and not p.has("jobs") and not p.has("guard") and not p.has("works") and p.name != m.place.name and not _shut(p) and not _taken(p, m))
	return places.filter(func(p):
		return p.room == where and String(p.get("works", "")) == job and p.name != m.place.name and (not p.has("guard") or m.life.has("duty") and not (p.has("boss") and m.life.duty > 0)) and not _shut(p) and (p.at as Vector3).distance_to(m.place.at) > 0.3 and not p.has("bed") and not (p.kind == "sit" and (long or packed and p.room == "bunk")) and (not p.has("jobs") or CrewLife.jobs_at(m.life, p).any(func(j): return _could(m, p, j))) and not _taken(p, m))


## A bunk for a man whose shift is over, if not too many are asleep already.
func _bunk_for(m: Man) -> Dictionary:
	if m.tired > 0.0 or m.life.get("wakeful", false) or m.life.has("follows") or hurt(m.id):
		return {}
	if men.values().filter(func(o: Man): return o != m and o.place.has("bed") and not hurt(o.id)).size() >= CrewRest.SLEEPERS:
		return {}
	var some := places.filter(func(p): return p.has("bed") and p.room == "bunk" and p != m.place and not _taken(p, m))
	return some.pick_random() if not some.is_empty() else {}


## With a pack on his back he can't sit under the upper bunk: he stands before
## his bed till he lies down, as by the medbay's table.
func _by_bed(m: Man, p: Dictionary) -> Dictionary:
	if p.get("kind", "") != "bunk" or m.rig == null or not m.rig.has_pack():
		return p
	var mine := p.duplicate()
	mine.kind = "cot"
	mine.at = p.at + (p.at as Vector3).direction_to(p.face) * BUNK_TURN
	return mine


## Where a hurt man lies: in the medbay, or in his bunk if somebody's there.
func _sick_bed(m: Man) -> Dictionary:
	var some := places.filter(func(p): return p.has("bed") and not _taken(p, m))
	for p in some:
		if p.room == "med":
			return p
	return some.pick_random() if not some.is_empty() else {}


## Who's lying in the medbay, for his mates to go and see, or "".
func patient() -> String:
	for m: Man in men.values():
		if m.rest != null and m.rest.down and m.rest.hurt and m.place.room == "med":
			return m.id
	return ""


## The bed he's lying in, or null.
func abed(id: String) -> CrewRest:
	var m: Man = men.get(id)
	return m.rest if on and m != null and m.rest != null and m.rest.down else null


## Would there be anything for him to do there, once he got there?
func _could(m: Man, p: Dictionary, what: String) -> bool:
	if armed(m) and (p == m.place or _on_watch(m, p)):
		return false
	if what == "haul":
		return can_haul(CrewLife.PILES.find(p.name))
	return CrewJob.can(self, m, what)


func place_named(n: String) -> Dictionary:
	for p in places:
		if p.name == n:
			return p
	return {}


## The crates on one of the two piles, the top one last.
func pile(k: int) -> Array:
	var on_it: Array = tools.get("crates", []).filter(func(c: Node3D): return int(c.get_meta("pile")) == k)
	on_it.sort_custom(func(a, b): return int(a.get_meta("slot")) < int(b.get_meta("slot")))
	return on_it


## Anything there to carry over? The crates stay put for a few minutes when
## they've been moved, or they'd be going back and forth all day. (And there's
## nowhere to take them while the attack shuttle stands on the other pile.)
func can_haul(k: int) -> bool:
	return _stacked <= 0.0 and not CrewLife.PILES.any(func(n): return _shut(place_named(n))) and not pile(k).is_empty() and not men.values().any(func(o: Man): return o.job != null and o.job.kind == "haul")


func hauled() -> void:
	_stacked = randf_range(240.0, 480.0)


func stack(crate: Node3D, k: int) -> void:
	var slot := pile(k).size()
	crate.set_meta("pile", k)
	crate.set_meta("slot", slot)
	crate.global_transform = tools.piles[k][mini(slot, 2)]
	CrewTools.shade(crate)


## Is it somebody's: is he there, or on his way, or is it where he always sits?
func somebodys(p: Dictionary, by: Man = null) -> bool:
	for o: Man in men.values():
		if o == by or o.rig == null:
			continue
		var room_for := maxf(_room_for(p), _room_for(o.place))
		if o.place == p or o.next == p or polite.bars(p, o.place) or (o.place.at as Vector3).distance_to(p.at) < room_for or (o.post.at as Vector3).distance_to(p.at) < room_for:
			return true
	for id in room._crew:
		var r: Node3D = room._crew[id]
		if not men.has(id) and r.visible and r.position.distance_to(p.at) < 0.8:
			return true
	return false


## Or are you standing in it (or sitting there)?
func _taken(p: Dictionary, by: Man) -> bool:
	return somebodys(p, by) or room.walking and Vector2(p.at.x - room._walk.pos.x, p.at.z - room._walk.pos.z).length() < 0.9 and room._deck == p.deck


## Somebody flat on the deck, or in the bunk you'd sit on, needs more of it.
func _room_for(p: Dictionary) -> float:
	return 1.25 if "push_ups" in p.get("jobs", []) or p.kind == "bunk" else (1.1 if "jacks" in p.get("jobs", []) else 0.75)


## The free place in a room nearest to a point, but `least` metres off it.
func free_near(m: Man, where: String, to: Vector3, least: float) -> Dictionary:
	var open := _free_places(m, where).filter(func(p): return not p.has("jobs"))
	if m.post.room == where and m.place != m.post:
		open.append(m.post)
	open = open.filter(func(p): return (p.at as Vector3).distance_to(to) >= least)
	open.sort_custom(func(a, b): return (a.at as Vector3).distance_to(to) < (b.at as Vector3).distance_to(to))
	if open.is_empty():
		return {}
	# (with his rifle he'd go a step further to keep it in his hands)
	var stands: Dictionary = guard.rather(m, open)[0]
	return stands if (stands.at as Vector3).distance_to(to) < (open[0].at as Vector3).distance_to(to) + 1.2 else open[0]


## Is it one of the rooms that aren't there yet (Works), or still shown like that?
func closed(where: String) -> bool:
	return where in Works.JOBS and (Works.closed(where) or room != null and room._works != null and room._works.shows_shut(where))


## A room has been put right, or is a wreck again in the campaign you've loaded:
## nobody stands where he can't be any more. While nobody is looking.
func works_changed(what: String) -> void:
	room._build_bunkers()
	room._refresh_men()
	_find_men()
	for m: Man in men.values():
		if m.rig == null:
			continue
		m.life = _life_of(m.id)
		var gone := func(p: Dictionary) -> bool:
			return not p.is_empty() and (p.get("room", "") == what and not p.has("works") if closed(what) else p.get("works", "") == what)
		if m.place == m.post or not [m.place, m.goal(), m.next].any(gone):
			continue
		var to := _next_place(m) if on else {}
		_put(m, m.post if to.is_empty() else to)


func _next_place(m: Man) -> Dictionary:
	if m.life.has("works"):
		# At work: wherever there's something for him to do.
		var some := _free_places(m, m.life.rooms.keys()[0])
		return some.pick_random() if not some.is_empty() else {}
	var holds := randf() < CrewGuard.HOLDS   # (one of the police would rather keep his rifle)
	var rooms: Dictionary = CrewMood.rooms(m.life.rooms, self)
	if m.life.get("rounds", false):
		# Uro looks into every room in turn.
		for k in rooms.size():
			m.beat += 1
			var some := guard.rather(m, _free_places(m, rooms.keys()[m.beat % rooms.size()]), holds)
			if not some.is_empty():
				return some.pick_random()
		return {}
	var weigh := []
	var sum := 0.0
	for r in rooms:
		var open := _free_places(m, r)
		if r == m.post.room and m.place != m.post:
			open.append(m.post)
		if open.is_empty():
			continue
		open = guard.rather(m, open, holds)
		var bed := _bunk_for(m) if r == "bunk" else {}
		if not bed.is_empty() and randf() < 0.45:
			open = [bed]
		var w := (float(rooms[r]) + CrewMood.pull(r, self)) * (0.5 if r == m.place.room and rooms.size() > 1 else 1.0)
		sum += w
		weigh.append([w, open])
	var pick := randf() * sum
	for e in weigh:
		pick -= e[0]
		if pick <= 0.0:
			# Home as often as anywhere else put together, in his own room, and
			# where there's work for him more often than not.
			var busy: Array = e[1].filter(func(p): return p.has("jobs"))
			if m.post in e[1] and randf() < (0.4 if busy.is_empty() else 0.25):
				return m.post
			return busy.pick_random() if not busy.is_empty() and randf() < 0.75 else e[1].pick_random()
	return {}


# ---------------------------------------------------------------- getting about

## Send him to a place. False if he can't get there.
func go(m: Man, to: Dictionary) -> bool:
	to = _by_bed(m, guard.at(m, to))
	var plan: CrewPaths = _plans.get(m.deck)
	if plan == null or not _plans.has(to.deck) or m.leg != "" or m.doing == SERVE:
		return false
	if m.bench != null and m.doing == RISE:
		m.next = to      # (out from the table first)
		return true
	var seated := sits_at(m.place) and m.doing in [STAY, SETTLE]
	if seated and m.meal != null and not m.meal.packed():
		# His helmet, his pack and his tray first.
		if m.next.is_empty():
			m.next = to
			m.meal.pack()
		return true
	if m.job != null and not m.job.on_the_way and m.job.doing() != "go" and not (m.job.doing() == "home" and to == m.place):
		# He puts down what he's doing.
		if m.next.is_empty():
			m.next = to
			m.job.pack()
		return true
	if m.job != null and m.job.on_the_way and m.job.doing() == "home":
		# He's on his way to put his things back: that first, or he takes his job along.
		m.next = to
		m.job.pack()
		return true
	if m.rest != null:
		# He's in bed: he gets up first.
		m.next = to
		m.rest.leaving = true
		return true
	var dines: bool = to.kind == "eat" and to.room == "mess" and not to.has("cards")
	var via := []
	if not room._dressing.has("mess_line"):
		pass
	elif m.meal != null and not m.meal is CrewCards:
		if not dines:
			via = [room._dressing.mess_line.stops[2]]
	elif dines:
		via = [room._dressing.mess_line.stops[0], room._dressing.mess_line.stops[1]]
	if m.rifle != null and not m.rifle.peg.is_empty() and m.rifle.has != _on_watch(m, to):
		# His rifle stays on the rack, or it's what he goes there for.
		if m.rifle.has:
			guard.rack_for(m, to)
			via.push_front(m.rifle.peg.stop)
		else:
			via.append(m.rifle.peg.stop)
	var stop: Dictionary = to if via.is_empty() else via[0]
	var ride: bool = stop.deck != m.deck
	var from := m.pos()
	if seated:
		# (he stands up over his own feet, if there's room there)
		var up := m.body.over_feet() if m.body != null else m.rig.position
		if m.meal != null:
			# (or beside the bench)
			var seat := _seat_of(m.place)
			m.side_on = _which_side(m, seat, _flat(stop.at) - _flat(m.place.at))
			up = CrewBench.beside(seat, m.side_on).origin
		from = Vector2(up.x, up.z)
	var end := _flat(room._lift_of(m.deck).step) if ride else _walks_to(stop)
	if sits_at(stop) and not ride:
		end = _before_seat(plan, stop, m)
	var way := plan.way(from, end, _crowd(m))
	if way.is_empty():
		return false
	if seated and not plan.is_free(from):
		from = plan.nearest(from)
		way[0] = from
	if from.distance_to(way[0]) > 0.05:
		way.insert(0, from)
	_take_way(m, way)
	m.speed = 0.0
	m.vel = Vector2.ZERO
	m.side = 0.0
	m.drift = 0.0
	m.stuck = 0.0
	m.steps = 0.0
	turn_to(m, Vector3.INF)
	m.idle = randf_range(1.2, 3.0)
	if m.at_post():
		m.hatted = false
		_wear(m, true)
	m.via = via
	m.from = m.rig.transform
	m.t = 0.0
	m.rig.talk_turn = 0.0
	m.place = to
	if seated:
		m.doing = RISE
		if m.meal == null:
			_play(m, _ready_clip(m), 0.75)
	elif absf(angle_difference(m.yaw, _heading(m))) > 0.75:
		m.doing = TURN
		_play(m, _ready_clip(m), 0.5)
	else:
		_set_off(m)
	return true


## You're talking to somebody at `other`, and it's his business too: he comes
## to you at a run, from wherever he is. From far away he's started off nearer,
## where you don't see it. False if he can't (hurt, asleep, off the ship, or
## there is no room beside you): then he stays out of the talk as well.
## only_ask: could he?
func run_over(id: String, other: Vector3, only_ask := false) -> bool:
	var m: Man = men.get(id)
	if not on or m == null or m.rig == null or m.body == null or m.busy or m.leg != "" or m.dash != null or hurt(id) or abed(id) != null or armed(m) \
			or not room.walking or room._deck != "hub":
		return false
	var plan: CrewPaths = _plans.get("hub")
	if plan == null:
		return false
	var from := m.pos() if m.deck == "hub" else _flat(room._lift_of("hub").step)
	var to := CrewDash.place_for(plan, room._walk.pos, other, from)
	if to.is_empty():
		return false
	if not plan.is_free(from):
		from = plan.nearest(from)
	var way := plan.way(from, _flat(to.at), _crowd(m))
	if way.is_empty() or only_ask:
		return not way.is_empty()
	var skip := maxf(0.0, CrewPaths.length(way) - CrewDash.FROM)
	if watched(m) and m.deck == "hub":
		skip = 0.0
	var start := CrewPaths.at(way, skip)
	var ahead := CrewPaths.at(way, skip + 0.6)
	_put(m, {"name": "on his way", "room": "", "deck": "hub", "at": Vector3(start.x, RoomDressing.floor_at(start), start.y),
		"face": Vector3(ahead.x, 0.0, ahead.y), "kind": "stand"})
	_wear(m, true)
	m.idle = 60.0
	_take_way(m, way)
	m.gone = skip
	m.place = to
	m.place.other = Vector3(other.x, 0.0, other.z)
	m.left = randf_range(45.0, 90.0)
	m.doing = RUN
	m.dash = CrewDash.new(self, m)
	return true


## He's there, and stands: from now on he turns to you while you talk (hold),
## and to whoever you came for when you've gone.
func came(id: String) -> bool:
	var m: Man = men.get(id)
	if m == null or m.doing != STAY:
		return false
	m.place.face = m.place.get("other", m.place.face)
	hold(id)
	return true


func _take_way(m: Man, way: PackedVector2Array) -> void:
	m.way = way
	m.total = CrewPaths.length(way)
	m.gone = 0.0
	m.again = false


static func _flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)


static func sits_at(p: Dictionary) -> bool:
	return p.get("kind", "") in ["sit", "eat", "bunk"]


## Where his way ends that goes there: at the counter he turns round a little
## off it and then steps up to it.
static func _walks_to(p: Dictionary) -> Vector2:
	var at := _flat(p.at)
	return at - at.direction_to(_flat(p.face)) * 0.13 if p.get("kind", "") == "line" else at


## Where he stands to sit down there: in front of it, his back to it, or beside
## the bench of a table.
func _before_seat(plan: CrewPaths, p: Dictionary, m: Man = null) -> Vector2:
	if _at_table(p):
		var seat := _seat_of(p)
		if m != null:
			m.side_on = _which_side(m, seat, _flat(p.at) - m.pos())
		return plan.nearest(_flat(CrewBench.beside(seat, m.side_on if m != null else 1.0).origin - seat.basis.z * CLEAR))
	var ahead := Vector2(p.face.x - p.at.x, p.face.z - p.at.z).normalized()
	# (a bunk has a front down to the deck: he turns round clear of it)
	return plan.nearest(Vector2(p.at.x, p.at.z) + ahead * (BUNK_TURN if p.room == "bunk" else 0.4))


## The way his path sets off.
func _heading(m: Man) -> float:
	var a := CrewPaths.at(m.way, m.gone)
	var b := CrewPaths.at(m.way, m.gone + 0.5)
	return atan2(b.x - a.x, b.y - a.y) if a.distance_to(b) > 0.02 else m.yaw


## Off he goes, on whichever foot is free to.
func _set_off(m: Man) -> void:
	m.clear = Vector2.ZERO
	m.doing = WALK
	m.turn = {}
	_play(m, _gait(m), 0.4, _first_foot(m))


## Where in his walk he starts: his left foot just off the deck, or his right.
func _first_foot(m: Man) -> float:
	return 0.6 if m.body != null and m.body.left_first() else 0.1


## How he stands for a moment before he walks and after, his arms already as
## they'll be.
func _ready_clip(m: Man) -> String:
	if hurt(m.id):
		return CrewLife.hurt_stand(m.id)
	if m.life.gait in ["officer", "pad"] and not _hands_full(m) and not m.alarm:
		return "walk/at_ease" if m.life.gait == "officer" else "walk/reading"
	var near := _clips_near(m)
	for c in ["gest/idle_neutral", "unarmed_idle", "gest/weight_shift", "melee/idle"]:
		if not near.has(c):
			return c
	return "gest/idle_neutral"


## His helmet on, or off if he lives bareheaded.
func _wear(m: Man, helmet: bool) -> void:
	room.helmet_on(m.id, helmet)


## His helmet off and under his left arm (MemorialDesk). Not while anybody can
## see him: it's there at once. False: it doesn't come off, or he has none on.
func hat_off(m: Man) -> bool:
	if hatless(m):
		return true
	if m.rig == null or m.body == null or m.id == "hunker" or armed(m) or m.meal != null or m.job != null or m.rest != null or Cast.bare.get(m.id, false):
		return false
	if m.moves == null:
		m.moves = ParadeMoves.new(m.rig, m.body)
	if not m.moves.helmet(true):
		return false
	m.lit = 0
	if m.doing == STAY:
		_play(m, _stand_clip(m), 0.0)
	return true


func hat_on(m: Man) -> void:
	if hatless(m):
		m.moves.reset()
		m.moves.helmet(false)


func hatless(m: Man) -> bool:
	return m.moves != null and m.moves.has_hat()


## Everybody somewhere new, all at once: while nobody was looking.
func scatter() -> void:
	if room._brig != null:
		room._brig.scattered()
	for m: Man in men.values():
		if m.rig == null or m.busy and m.meal is CrewCards and not Game.cast_wounded(m.id):
			continue      # (he's at cards with you, and you'll be right back)
		_news[m.id] = ask and Game.has_new_talk(m.id)
		_hurt[m.id] = Game.cast_wounded(m.id)
		m.left = randf_range(8.0, 90.0)
		m.tired = 0.0 if randf() < 0.5 else randf_range(60.0, 600.0)
		var to: Dictionary = m.post
		if hurt(m.id):
			if m.place.has("bed"):
				continue
			var bed := _sick_bed(m)
			if not bed.is_empty():
				to = bed
		elif m.life.has("works") or not _news[m.id] and not m.life.has("follows") and randf() < 0.65:
			var some := _next_place(m)
			if not some.is_empty():
				to = some
		if to == m.place and m.doing == STAY:
			continue
		_put(m, to)
	for m: Man in men.values():
		if m.rig != null and m.life.has("follows") and not _news[m.id] and not hurt(m.id):
			var boss: Man = men.get(m.life.follows)
			if boss != null and boss.rig != null and boss.place.room != m.place.room:
				var near := _free_places(m, boss.place.room)
				if not near.is_empty():
					_put(m, near.pick_random())
	# (and the first of them sets off soon)
	var idle := men.values().filter(func(m: Man): return m.rig != null and not _news.get(m.id, false) and not m.life.has("follows") and m.rest == null)
	idle.shuffle()
	for i in mini(2, idle.size()):
		(idle[i] as Man).left = randf_range(2.0, 9.0) + 7.0 * i


func _put(m: Man, to: Dictionary) -> void:
	if m.rig == null:
		return
	if to != m.post and men.values().any(func(o: Man): return o != m and o.rig != null and (o.place.at as Vector3).distance_to(to.at) < 0.3):
		# (never two men on the one seat)
		to = free_near(m, to.room, to.at, 0.0)
		if to.is_empty():
			to = m.post
	to = _by_bed(m, guard.at(m, to))
	_no_meal(m)
	_no_job(m)
	_no_rest(m)
	_off_bench(m)
	m.via = []
	m.next = {}
	_wear(m, to != m.post)
	m.hatted = false
	m.place = to
	m.deck = to.deck
	m.leg = ""
	m.brisk = false
	m.alarm = false
	m.again = false
	m.dash = null
	m.doing = STAY
	m.speed = 0.0
	m.spin = 0.0
	m.turn = {}
	m.vel = Vector2.ZERO
	turn_to(m, Vector3.INF)
	m.rig.position = to.at
	m.yaw = _yaw_to(to.at, to.face)
	m.rig.rotation = Vector3(0, m.yaw, 0)
	m.lit = 0
	if m.body != null:
		m.body.reset()
	if m.moves != null:
		hat_on(m)
		m.moves.reset()
	if m.rifle != null:
		if not _on_watch(m, to):
			guard.rack_for(m, to)
		m.rifle.settle(_on_watch(m, to))
	_settled(m, 0.0)
	# (he's been here a while: likely as not he's in the middle of something)
	m.idle = randf_range(1.2, 8.0)
	if on and randf() < 0.8:
		var some := CrewLife.jobs_at(m.life, to).filter(func(j): return _could(m, to, j))
		if not some.is_empty():
			m.job = CrewJob.midway(self, m, some.pick_random())
	if on and to.has("bed"):
		m.rest = CrewRest.new(self, m)
		m.rest.lie()


## A new rig (his look changed): as the old one was.
func _dress(m: Man) -> void:
	if m.meal != null:
		m.meal.dress()
	if not on or (m.at_post() and m.clip == ""):
		return
	m.rig.transform = m.last
	var c := m.clip
	m.clip = ""
	if m.doing == STAY:
		_settled(m, 0.0)
	else:
		_play(m, c, 0.0)
	if m.job != null:
		m.job.dress()
	if m.rest != null:
		m.rest.dress()


static func _yaw_to(from: Vector3, to: Vector3) -> float:
	return atan2(to.x - from.x, to.z - from.z)


## The brig's gallery goes round over its floor: are you both on the same one?
func _on_your_floor(m: Man) -> bool:
	return absf(room._walk.pos.y - m.rig.position.y) < BrigUpper.HALFWAY


## The people on a deck he'd walk round: [where, radius].
func _crowd(m: Man) -> Array:
	var out := []
	for o: Man in men.values():
		if o != m and o.rig != null and o.deck == m.deck and o.doing == STAY:
			out.append([o.pos(), 0.55 if o.job == null else CrewJob.WIDE.get(o.job.kind, 0.55)])
	for id in room._crew:
		var r: Node3D = room._crew[id]
		if not men.has(id) and r.visible and absf(r.position.y - m.rig.position.y) < 3.0:
			out.append([Vector2(r.position.x, r.position.z), 0.55])
	if room.walking and room._deck == m.deck and _on_your_floor(m):
		out.append([Vector2(room._walk.pos.x, room._walk.pos.z), 0.6])
	if room._swap != null and m.deck == "hangar":
		out.append_array(room._swap.road_left())     # (the fuel cart's coming through there)
	out.append_array(room._droid.for_his_way(m.deck))
	return out


func _step(m: Man, delta: float) -> void:
	var b := m.body
	if b != null:
		b.walking = m.doing == RUN or m.doing == WALK and m.clip == _gait(m)
		b.in_step = m.doing != RUN
		b.lands = 0.02 if hurt(m.id) else 0.0      # (he's a little longer on his good leg)
		b.still = false
		b.floor_at = Callable()
		if m.doing in [WALK, TURN]:
			if m.deck == "hub":
				b.floor_at = RoomDressing.floor_at      # (the step round the holotable)
			elif m.deck == "hangar" and BrigRoom.has(m.rig.position):
				b.floor_at = _brig_floor
		# (on the edge of a bunk he sits forward, out from under the upper one)
		b.bow = RoomDressing.BUNK_BOW if m.doing in [STAY, SETTLE] and m.place.kind in ["sit", "bunk"] and m.place.room == "bunk" else 0.0
		if m.doing in [STAY, SETTLE]:
			m.bowed = b.bow
		if m.doing != STAY or m.rest != null:
			m.turned.x *= exp(-5.0 * delta)
		b.swing = m.turned.x
		b.dip = 0.0
		b.tilt = Vector2.ZERO
		b.sat = m.held and room.walking and m.doing == STAY and sits_at(m.place)
		b.upright = m.doing in [TURN, SERVE, RIDE] or (m.doing == STAY and not sits_at(m.place) and m.place.kind != "lean" \
			and (m.job == null or not String(m.job.beat().get("clip", "")).begins_with("life/")))
		b.loose = m.clip in HANGING and not _hands_full(m)
		if m.rig.flow != null:
			m.rig.flow.full = _hands_full(m) or m.doing == SERVE
			m.rig.flow.minds = m.doing == STAY and m.meal == null and (m.held and room.walking or m.look != Vector3.INF)
		b.after = _pose_hands.bind(m) if m.meal != null or m.job != null or m.rifle != null or m.moves != null else Callable()
		b.afloor = false
		b.lying = m.rest if m.rest != null and m.rest.down else null
		b.gaze = _gaze(m)
	if m.rifle != null:
		m.rifle.tick(m.doing != STAY and not (_on_watch(m, m.place) and m.gone >= m.total - 0.1 and m.via.is_empty()), delta)
	match m.doing:
		STAY:
			if m.place.kind == "eat" and m.place.room == "mess" and room._dressing.has("mess_line"):
				_dine(m, delta)
				if m.doing != STAY:
					return
			if m.place.has("bed") and _lie(m, delta):
				return
			if _work(m, delta):
				if b != null and m.job != null:
					b.bow = m.job.lean
					b.swing = m.job.swing
					b.afloor = m.job.afloor
				return
			_stay(m, delta)
		SERVE:
			# At the counter: a tray, his stew, or bringing it back.
			var arms: bool = m.via[0].what == "rifle"
			var done := m.rifle.serve(delta) if arms else m.meal == null or m.meal.tick(delta) or m.meal.packed()
			if b != null and (arms or m.meal != null):
				b.bow = m.rifle.lean() if arms else m.meal.lean
			if done and (arms or not m.held):
				if m.via[0].what == "drop":
					_no_meal(m)
				m.via.pop_front()
				_go_on(m)
		RISE:
			# Leaning forward, up over his own feet, and then away.
			if m.meal != null:
				_over_bench(m, delta)
				return
			m.t += delta / RISE_TIME
			var up := Vector3(m.way[0].x, _floor(m, m.way[0]), m.way[0].y)
			m.rig.position = m.from.origin.lerp(up, _ease(m.t / 0.8))
			if b != null:
				b.still = m.t < 0.75
				b.bow = maxf(27.0 * CrewBody.up_and_down(m.t / 0.8), m.bowed * (1.0 - _ease(m.t / 0.5)))
			if m.t > 0.8:
				_face(m, _heading(m), delta)
			if m.t >= 1.0:
				m.doing = TURN
		TURN:
			# Round on the spot: to set off, or to face what he came for.
			if m.held and room.walking:
				_face(m, _yaw_to(m.rig.position, room._walk.pos), delta)
				return
			if m.again:
				_anew(m)
				if m.doing != TURN:
					return
			if m.clear != Vector2.ZERO:
				# (away from the bench as he turns)
				var step := m.clear * (1.0 - exp(-3.5 * delta))
				m.clear = m.clear - step if m.clear.length() > 0.01 else Vector2.ZERO
				m.rig.position += Vector3(step.x, 0, step.y)
				m.way[0] = m.pos()
			var there := m.gone >= m.total - 0.1
			var goal := m.goal()
			if there and not sits_at(goal) and goal.deck == m.deck and m.way[-1].distance_to(_flat(goal.at)) > 0.6 \
					and m.way[-1].distance_to((_plans[m.deck] as CrewPaths).nearest(_flat(goal.at))) > 0.6:
				# (it isn't where it was when he set off)
				_go_on(m)
				return
			var beside := CrewBench.beside(_seat_of(goal), m.side_on) if there and _at_table(goal) else Transform3D.IDENTITY
			var want := _heading(m) if not there else (CrewBody._yaw(beside.basis) if _at_table(goal) else _yaw_to(goal.at, goal.face))
			var off := _face(m, want, delta, 1.0 if there or m.held else 0.8)
			if there and (not sits_at(goal) or _at_table(goal)):
				# (the last of his walk goes into it)
				var spot: Vector3 = beside.origin if _at_table(goal) else goal.at
				var to := _flat(spot) - m.pos()
				if _at_table(goal) or goal.kind == "line":
					# (round first, clear of the bench or the counter)
					to *= smoothstep(0.9, 0.3, off)
				m.vel += (to * 20.0 - m.vel * 9.0) * minf(delta, 0.05)
				m.rig.position += Vector3(m.vel.x, 0, m.vel.y) * delta
				m.rig.position.y = lerpf(m.rig.position.y, spot.y, 1.0 - exp(-8.0 * delta))
			if not there and not m.held and off < 0.95:
				# (his last step round is his first one off)
				_set_off(m)
				m.speed = 0.4
			elif there and off < (0.3 if sits_at(goal) and not _at_table(goal) else 0.06) and not (_at_table(goal) and b != null and b.stepping()):
				if _at_table(goal):
					# (two at once would climb in like one man)
					if _climbs > 0.0:
						return
					_climbs = randf_range(0.45, 0.7)
				_sit_or_stand(m)
		WALK:
			_walk(m, delta)
		RUN:
			if m.dash.tick(delta):
				m.dash = null
				_arrive(m)
		RIDE:
			_ride(m, delta)
		SETTLE:
			if m.meal != null:
				_over_bench(m, delta)
				return
			m.t += delta / SETTLE_TIME
			var e := _ease(m.t / 0.85)
			m.rig.position = m.from.origin.lerp(m.place.at, e)
			_turn_to(m, _yaw_to(m.place.at, m.place.face), delta, SPIN)
			if b != null and sits_at(m.place):
				b.still = m.t < 0.95
				b.bow = maxf(b.bow, 24.0 * CrewBody.up_and_down(m.t / 0.85))
			if m.t >= 1.0:
				m.doing = STAY


## In to a mess table and down onto its bench, or up and out again (CrewBench).
func _over_bench(m: Man, delta: float) -> void:
	var up := m.doing == RISE
	if m.bench == null:
		m.bench = CrewBench.on(m.body, m.from if up else _seat_of(m.place), m.side_on, up, Vector3(m.vel.x, 0, m.vel.y), m.spin, m.meal is CrewCards)
		m.vel = Vector2.ZERO
		m.spin = 0.0
		m.turn = {}
	elif m.bench.body != m.body:
		m.bench.body = m.body      # (another look, in the middle of it)
		m.body.legs = m.bench
	var sat := m.bench.sitting
	var done := m.bench.tick(delta)
	m.rig.global_transform = m.bench.root()
	m.yaw = m.rig.rotation.y
	m.body.bow = m.bench.bow()
	m.meal.slings(m.bench.u > 0.3)
	if m.bench.sitting != sat:
		if up:
			_play(m, _ready_clip(m), CrewBench.TAKES)
		else:
			_settled(m, CrewBench.TAKES)
	if not done:
		return
	var away := -_flat(m.bench.seat.basis.z)
	_off_bench(m)
	if up:
		m.doing = TURN
		if m.meal is CrewCards:
			_no_meal(m)
		if not m.next.is_empty():
			var to := m.next
			m.next = {}
			go(m, to)
		m.clear = away * CLEAR if m.doing == TURN else Vector2.ZERO
	else:
		m.doing = STAY
		m.meal.sit()


func _off_bench(m: Man) -> void:
	m.bench = null
	if m.body != null:
		m.body.legs = null


## The seat at a table, facing it.
static func _seat_of(p: Dictionary) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, _yaw_to(p.at, p.face)), p.at)


static func _at_table(p: Dictionary) -> bool:
	return p.get("kind", "") == "eat" and p.get("room", "") == "mess"


## Which way he faces beside the bench of `seat`: the way he comes along it (or
## goes), unless somebody sits there.
func _which_side(m: Man, seat: Transform3D, along: Vector2) -> float:
	var x := Vector2(seat.basis.x.x, seat.basis.x.z)
	var want := 1.0 if x.dot(along) >= 0.0 else -1.0
	for side: float in [want, -want]:
		var by := _flat(seat.origin) + x * side * MessHall.APART
		if not men.values().any(func(o: Man): return o != m and o.rig != null and _at_table(o.place) and _flat(o.place.at).distance_to(by) < 0.4):
			return side
	return want


## What he has in his hands or on his back, once he's posed.
func _pose_hands(delta: float, m: Man) -> void:
	if m.meal != null:
		m.meal.pose(delta)
	elif m.job != null:
		m.job.pose(delta)
	if m.rifle != null:
		m.rifle.pose(delta)
	if m.moves != null:
		m.moves.apply(delta)


## Sat in the mess hall with his meal, or getting up from it.
func _dine(m: Man, delta: float) -> void:
	if m.meal == null:
		m.meal = CrewCards.seated(self, m) if m.place.has("cards") else CrewMeal.laid(self, m)
		if m.rig.playing() != "sitting_idle":
			m.rig.play_anim("sitting_idle", 0.0)
	m.meal.tick(delta)
	if m.body != null:
		m.body.bow = m.meal.lean
		m.body.swing = m.meal.swing
		m.body.dip = m.meal.dip
		if m.meal is CrewCards:
			m.body.tilt = m.meal.tilt
		m.body.after = _pose_hands.bind(m)
	if not m.next.is_empty() and m.meal.packed() and not m.held:
		if room._dressing.has("mess_line") and not m.meal is CrewCards and polite.let_by(m, room._dressing.mess_line.stops[2].at, delta):
			return
		var to := m.next
		m.next = {}
		if not go(m, to):
			m.meal.leaving = false
			m.meal.sit()
			m.left = randf_range(6.0, 15.0)


## In bed, or on the edge of it. True while there's nothing else to see to.
func _lie(m: Man, delta: float) -> bool:
	if m.rest == null:
		m.rest = CrewRest.new(self, m)
	_look_back(m, delta)
	if not m.rest.tick(delta):
		return m.rest.down
	_no_rest(m)
	_settled(m, 0.0)
	var to := m.next
	m.next = {}
	if to.is_empty() or not go(m, to):
		m.left = randf_range(4.0, 10.0)
	return true


func _no_rest(m: Man) -> void:
	if m.rest != null:
		m.rest.clear()
		m.rest = null


## What he gets on with where he is, if he's the man for it. True while it
## has him.
func _work(m: Man, delta: float) -> bool:
	if m.job != null:
		if m.held or m.busy or not m.next.is_empty():
			m.job.pack()
		_look_back(m, delta)
		if m.job.caught():
			room._chat.caught(m.id)
		if not m.job.tick(delta):
			return true
		var saw := m.job.caught()
		m.idle = randf_range(8.0, 20.0) if m.job.kind != "stretch" else randf_range(25.0, 50.0)
		_no_job(m)
		if m.next.is_empty():
			_play(m, _stand_clip(m), 0.6)
			if saw:
				m.look = room._walk.pos
				turn_to(m, Vector3.INF, 3.5)
	if m.meal == null and not m.next.is_empty() and not m.held:
		var to := m.next
		m.next = {}
		if not go(m, to):
			m.brisk = false
			m.left = randf_range(6.0, 15.0)
		return m.doing != STAY
	if not m.place.has("jobs") or m.held or m.busy or m.look != Vector3.INF or not m.turn.is_empty():
		return false
	m.idle -= delta
	if m.idle > 0.0 or absf(angle_difference(m.yaw, _yaw_to(m.place.at, m.place.face))) > 0.2:
		return false
	m.idle = randf_range(8.0, 20.0)
	var some := CrewLife.jobs_at(m.life, m.place).filter(func(j): return CrewJob.can(self, m, j))
	if m.left < 20.0 and not m.life.has("follows"):
		some.erase("shoot")      # (not with one foot out of the door: he'd pick it up to lay it down)
	if some.is_empty():
		return false
	m.job = CrewJob.new(self, m, some.pick_random())
	return true


func _no_job(m: Man) -> void:
	if m.job != null:
		m.job.clear()
		m.job = null


## Is he carrying something in both hands?
func _hands_full(m: Man) -> bool:
	return m.meal != null or (m.job != null and m.job.on_the_way) or (m.rifle != null and m.rifle.has)


## On from the counter: to the pot, to his seat, or wherever he's off to.
func _go_on(m: Man) -> void:
	var plan: CrewPaths = _plans[m.deck]
	var goal := m.goal()
	var end := _walks_to(goal)
	if goal.deck != m.deck:
		end = _flat(room._lift_of(m.deck).step)
	elif sits_at(goal):
		end = _before_seat(plan, goal, m)
	var way := plan.way(m.pos(), end, _crowd(m))
	if way.is_empty():
		_put(m, m.place)
		return
	if m.pos().distance_to(way[0]) > 0.05:
		way.insert(0, m.pos())
	_take_way(m, way)
	m.speed = 0.0
	m.vel = Vector2.ZERO
	m.side = 0.0
	m.drift = 0.0
	m.stuck = 0.0
	m.steps = 0.0
	if absf(angle_difference(m.yaw, _heading(m))) > 0.75:
		m.doing = TURN
	else:
		_set_off(m)


## The trays that stand there for show are somebody's own once they roam.
func _lay_tables() -> void:
	for t in room._dressing.get("mess_trays", []):
		(t as Node3D).visible = not on


## Stew puts out another bowl and another mug.
func _restock(now: int) -> void:
	var line: Dictionary = room._dressing.get("mess_line", {})
	for k in ["bowl", "mug"]:
		if line.has(k) and not (line[k] as Node3D).visible and now > int((line[k] as Node3D).get_meta("back", 0)):
			(line[k] as Node3D).visible = true


func _no_meal(m: Man) -> void:
	if m.meal != null:
		m.meal.clear()
		m.meal = null


## Who has his helmet off to eat or sleep (the room marks them in Cast.bare).
func eating_bare() -> Array:
	return men.values().filter(func(m: Man): return (m.meal != null and m.meal.bare) or (m.rest != null and m.rest.bare())).map(func(m: Man): return m.id)


## Is one of them at the counter for that ("take", "serve", "drop")?
func at_counter(what: String) -> bool:
	return men.values().any(func(m: Man): return m.rig != null and m.doing == SERVE and not m.via.is_empty() and m.via[0].what == what)


## Is somebody at that stop of the counter already (you, with your bowl)?
func _stop_taken(m: Man, stop: Dictionary) -> bool:
	if room._dinner.at_stop(stop.what):
		return true
	for o: Man in men.values():
		if o == m or o.rig == null:
			continue
		if o.deck == m.deck and o.doing in [WALK, TURN, SERVE] and o.pos().distance_to(_flat(stop.at)) < 0.5 \
				and (o.doing == SERVE or o.speed > 0.08 or m.stuck < CrewPass.TIRED):
			return true      # (he's done, but he isn't out of the way yet)
		if o.via.is_empty():
			continue
		# (two pegs on a rack are too close for two men)
		var same: bool = o.via[0] == stop or (stop.what == "rifle" and o.via[0].what == "rifle" and (o.via[0].at as Vector3).distance_to(stop.at) < 0.9)
		if o.doing == SERVE and same:
			return true
		if same and o.doing in [WALK, TURN] and o.deck == m.deck and m.via[0] == stop and o.total - o.gone < m.total - m.gone:
			return true
	return false


static func _ease(t: float) -> float:
	var x := clampf(t, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)


func _floor(m: Man, p: Vector2) -> float:
	if m.deck == "hub":
		return RoomDressing.floor_at(p)
	return _brig_floor(p) if m.deck == "hangar" else float(room._decks[m.deck].y)


## The hangar's deck, with the brig's platform.
func _brig_floor(p: Vector2) -> float:
	return float(room._decks.hangar.y) + BrigRoom.floor_at(p)


## Turns him towards `want`, getting into it and out of it gently. Returns
## how far off he still is.
func _turn_to(m: Man, want: float, delta: float, most: float) -> float:
	var off := angle_difference(m.yaw, want)
	var quick := 8.0 if m.doing == WALK else 5.5
	m.spin += clampf(quick * quick * off - 2.0 * quick * m.spin, -16.0, 16.0) * minf(delta, 0.05)
	m.spin = clampf(m.spin, -most, most)
	m.yaw = wrapf(m.yaw + m.spin * delta, -PI, PI)
	m.rig.rotation = Vector3(0, m.yaw, 0)
	return absf(off)


## Round to face `want` on his own two feet, in his own time: a turn with a
## beginning and an end, his boots taking the steps for it (CrewBody). Returns
## how far off he still is.
func _face(m: Man, want: float, delta: float, takes := 1.0) -> float:
	if not m.turn.is_empty() and absf(angle_difference(m.turn.to, want)) > 0.35:
		m.turn = {}   # (what he's turning to has moved)
	if m.turn.is_empty():
		var by := angle_difference(m.yaw, want)
		if absf(by) < 0.05:
			m.spin = 0.0
			return absf(by)
		if absf(by) > 2.7 and signf(by) != signf(m.spin) and absf(m.spin) > 0.3:
			by -= TAU * signf(by)   # (he goes on round the way he's going)
		var secs := (0.5 + 0.62 * absf(by) / (PI / 2.0)) * clampf(float(_gait_of(m)[1]) / 1.1, 0.88, 1.2) * (1.2 if hurt(m.id) else 1.0) * takes
		m.turn = {"from": m.yaw, "by": by, "to": want, "v": m.spin, "secs": secs, "t": 0.0}
		if m.body != null:
			m.body.turn(by, secs)
	var t: Dictionary = m.turn
	t.t = minf(1.0, float(t.t) + delta / float(t.secs))
	var u := float(t.t)
	var v := float(t.v) * float(t.secs)
	# (from the way he was turning already to standing still)
	var go := (u * u * u - 2.0 * u * u + u) * v + u * u * (3.0 - 2.0 * u) * float(t.by)
	m.spin = ((3.0 * u * u - 4.0 * u + 1.0) * v + 6.0 * u * (1.0 - u) * float(t.by)) / float(t.secs)
	m.yaw = wrapf(float(t.from) + go, -PI, PI)
	m.rig.rotation = Vector3(0, m.yaw, 0)
	if u >= 1.0:
		m.turn = {}
		m.spin = 0.0
	return absf(angle_difference(m.yaw, want))


## What he's looking at: whoever he's talking to, you as you come by, or the
## way he's going, a moment before he turns there himself.
func _gaze(m: Man) -> Vector3:
	var eyes := Vector3(0, 1.62, 0)
	var start := _startled(m)
	if start != Vector3.INF:
		return start
	if m.held and room.walking:
		return room._walk.pos + eyes
	if m.meal != null and m.doing in [STAY, SERVE]:
		return m.meal.gaze()
	if m.job != null and m.doing == STAY:
		return m.job.gaze()
	if m.moves != null and m.moves.raised() and m.moves.whom != Vector3.INF:
		return m.moves.whom + eyes
	if m.doing in [STAY, SETTLE]:
		return m.look + eyes if m.look != Vector3.INF else m.eyes
	if room.walking and room._deck == m.deck and _on_your_floor(m):
		var you := Vector2(room._walk.pos.x, room._walk.pos.z) - m.pos()
		if you.length() < 2.6 and you.normalized().dot(Vector2(sin(m.yaw), cos(m.yaw))) > 0.45:
			return room._walk.pos + eyes
	if m.doing == RIDE:
		return Vector3.INF
	if m.gone >= m.total - 0.35 and m.goal().deck == m.deck:
		return m.goal().face * Vector3(1, 0, 1) + Vector3(0, m.rig.position.y + 1.3, 0)
	var on := CrewPaths.at(m.way, minf(m.gone + 1.9, m.total))
	return Vector3(on.x, m.rig.position.y + 1.45, on.y)


## The ship shudders (CommandRoom.tremor): one after the other the men on
## their feet look at the deck under them, then up at the hull. Whoever is
## talking to you looks back at you instead.
func startle() -> void:
	_shook = 0.0
	_starts.clear()
	for id in men:
		_starts[id] = [randf_range(0.12, 0.7), randf_range(0.8, 1.3), randf_range(1.0, 1.9), randf_range(-1.6, 1.6)]


func _startled(m: Man) -> Vector3:
	if not _starts.has(m.id) or not (m.held or m.doing in [STAY, SETTLE]):
		return Vector3.INF
	var s: Array = _starts[m.id]
	var t := _shook - (float(s[0]) if not m.held else 0.15)
	if t < 0.0:
		return Vector3.INF
	var ahead := Vector3(sin(m.yaw), 0, cos(m.yaw))
	var feet := Vector3(m.pos().x, m.rig.position.y, m.pos().y)
	if t < float(s[1]):
		return feet + ahead * 0.9
	if t < float(s[1]) + float(s[2]) and not m.held:
		return feet + ahead * 2.2 + ahead.cross(Vector3.UP) * float(s[3]) + Vector3(0, 3.4, 0)
	return Vector3.INF


func _walk(m: Man, delta: float) -> void:
	if m.again and m.leg == "":
		_anew(m)
		if m.doing != WALK:
			return
	if m.brisk and (m.deck != "hangar" or not ShipDecks.in_her_way(room._decks.hangar, m.rig.position)):
		m.brisk = false      # (off the pad: he has all the time in the world again)
	var plan: CrewPaths = _plans[m.deck]
	var here := CrewPaths.smooth(m.way, m.gone, m.total)
	var next := CrewPaths.smooth(m.way, minf(m.gone + 0.22, m.total), m.total)
	var dir := (next - here).normalized() if next.distance_to(here) > 0.01 else Vector2(sin(m.yaw), cos(m.yaw))
	var right := Vector2(-dir.y, dir.x)
	m.brave = maxf(0.0, m.brave - delta)

	# Who's in the way: you, the others.
	var pace := _pace(m)
	var want := minf(pace, sqrt(2.0 * BRAKE * maxf(0.0, m.total - m.gone - 0.02)) + 0.04)
	# He slows a little for a corner.
	var bend := CrewPaths.smooth(m.way, minf(m.gone + 0.9, m.total), m.total) - CrewPaths.smooth(m.way, minf(m.gone + 0.6, m.total), m.total)
	if bend.length() > 0.05:
		want *= 1.0 - 0.35 * clampf(absf(dir.angle_to(bend)) / 1.4, 0.0, 1.0)
	want = minf(want, m.most)
	var aside := 0.0
	var you := false          # it's you he can't get past
	for e in _others(m):
		var to: Vector2 = e[0] - m.pos()
		var ahead := to.dot(dir)
		var beside := to.dot(right)
		if m.brave > 0.0 and to.length() < 0.55:
			m.brave = maxf(m.brave, 0.4)      # (not to stop halfway past him)
		if ahead < -0.1 or ahead > 2.4:
			continue
		var moving: Vector2 = e[1]
		var along := moving.dot(dir)
		if along > 0.35 * pace:
			# Going his way: keep behind, unless he's well to the side.
			if absf(beside) < 0.45 and ahead < 1.0 and not e[2]:
				want = minf(want, along * clampf((ahead - 0.35) / 0.5, 0.0, 1.0))
			continue
		if absf(along) <= 0.35 * pace and CrewPass.yields(to, moving, dir * m.speed):
			want = minf(want, 0.3 * pace if to.length() > 0.85 else 0.0)
			continue
		var clear := 0.62 if e[2] else 0.56
		if absf(beside - (aside if aside != 0.0 else 0.0)) < clear + 0.1:
			# Coming the other way, both keep right, unless their ways lie
			# apart already with the other's on the right; round somebody
			# standing, whichever side has the room.
			var apart: float = beside + m.side + e[3]
			var s := (1.0 if apart < 0.25 else -1.0) if along < -0.35 * pace else (-1.0 if beside > 0.0 else 1.0)
			if plan.room_beside(here, right * s * ASIDE) < 0.5:
				if absf(beside) > 0.12 and ahead < 1.2 and beside * s < 0.0:
					aside = m.side      # (not into him: he's on the only side there is)
					s = 0.0
				else:
					s = -s
			if s != 0.0:
				aside = s * ASIDE * plan.room_beside(here, right * s * ASIDE)
		# (stood in the lift's doorway, you get squeezed past after a moment)
		if ahead > 0.0 and absf(beside) < clear * 0.8 and (m.brave <= 0.0 or (e[2] and m.leg == "")):
			want = minf(want, pace * clampf((ahead - 0.72) / 0.6, 0.0, 1.0))
			you = you or e[2] and ahead < 0.95
	var gap := polite.stop_in(m, delta)
	if gap < INF and aside == 0.0:
		aside = polite.beside(m)
	if _queues(m) and m.total - m.gone < 4.0 and aside == 0.0:
		aside = 0.72 if plan.room_beside(here, right * 0.72) >= 1.0 else -0.72      # (next to the doors, not in front of them)
	if aside != 0.0 or m.side != 0.0:
		aside *= plan.room_beside(here, right * aside)
		# (a doorway coming up: back to the middle of his way before it)
		var on := CrewPaths.smooth(m.way, minf(m.gone + 0.55, m.total), m.total)
		if m.side != 0.0 and plan.room_beside(on, right * m.side) < 1.0:
			aside = 0.0
			m.side = move_toward(m.side, 0.0, 0.45 * delta)
	m.drift += (12.0 * (aside - m.side) - 7.0 * m.drift) * minf(delta, 0.05)
	m.side += m.drift * delta * clampf(m.speed / 0.35, 0.0, 1.0)      # (nobody slides sideways where he stands)
	if m.held:
		want = 0.0
	if gap < INF:
		want = minf(want, sqrt(2.0 * BRAKE * maxf(0.0, gap - 0.02)))
	var waits := _at_lift(m) or gap < 0.1 or m.most < 0.1
	# (The stops are on one deck: the way to the lift is no line for them.)
	if m.leg == "" and not m.via.is_empty() and m.via[0].deck == m.deck and m.total - m.gone < 4.0 and polite.in_line(m):
		waits = true   # (he's next in the line)
	if waits:
		want = 0.0

	m.speed = move_toward(m.speed, want, PUSH * delta * (2.0 if want < m.speed else 1.0))
	var off := 0.0
	if m.held and room.walking:
		_face(m, _yaw_to(m.rig.position, room._walk.pos), delta)
	else:
		off = _turn_to(m, atan2(dir.x + right.x * m.drift * 0.6, dir.y + right.y * m.drift * 0.6), delta, VEER)
	# A sharp turn is taken almost on the spot.
	var go_on := m.speed * clampf(1.25 - off / 1.1, 0.08, 1.0)
	m.gone = minf(m.gone + go_on * delta, m.total)
	var p := CrewPaths.smooth(m.way, m.gone, m.total) + right * m.side
	var y := (_floor(m, p) + _floor(m, p + dir * 0.18) + _floor(m, p - dir * 0.18)) / 3.0
	m.rig.position = Vector3(p.x, lerpf(m.rig.position.y, y, 1.0 - exp(-14.0 * delta)), p.y)

	if m.speed < 0.08 and want < 0.08 and (off < 0.4 or m.held):
		m.stuck += delta
		if m.clip == _gait(m):
			_play(m, _ready_clip(m), 0.45)
		if you and not m.held and not waits:
			asks.held_up(m, delta, "lift" if m.leg != "" else "")
		if m.stuck > PATIENCE + polite.after_him(m) and not m.held and not waits:
			m.stuck = 0.0
			if asks.waits_for_you(m):
				_past_you(m)
			elif not _think_again(m, polite.in_front(m)) or polite.had_enough(m):
				m.brave = 2.5
	else:
		m.stuck = 0.0
		if m.clip != _gait(m):
			_play(m, _gait(m), 0.4, _first_foot(m))
		# Slower, he takes shorter steps as well as fewer of them.
		var g := _gait_of(m)
		var k := maxf(go_on, 0.12) / float(g[0])
		var stride := clampf(sqrt(k), 0.35, 1.12)
		if m.body != null:
			m.body.stride = stride
		m.rig.clip_speed(clampf(k / stride, 0.5, 1.5))
		m.steps += go_on * delta
		if m.steps >= float(g[0]) * float(g[1]) * 0.5 * stride:
			m.steps = 0.0
			_footfall(m)
	# (he starts to turn to what he came for with his last step, not after it)
	var early := 0.03
	var goal := m.goal()
	if m.leg == "" and goal.deck == m.deck and goal.kind in ["stand", "console", "line"] and m.total > 1.0 \
			and absf(angle_difference(m.yaw, _yaw_to(goal.at, goal.face))) > 0.7:
		early = 0.26
	if m.gone >= m.total - early:
		m.vel = dir * m.speed
		_arrive(m)


## Another way there: he has stood behind somebody for too long, or what's on
## the pad has changed. On the move he goes on for a step and bends off from
## there. False if there is none.
func _think_again(m: Man, more := []) -> bool:
	var way := _another_way(m, more)
	if way.is_empty():
		return false
	_take_way(m, way)
	m.side = 0.0
	return true


## You stand there, and he's waited a while. Hardly any further round you, he
## goes that way without a word; else he asks you first (CrewAsk).
func _past_you(m: Man) -> void:
	var patient := asks.patient(m)
	if m.leg != "":
		if not patient:
			m.brave = 2.5
		return
	var way := _another_way(m, polite.in_front(m))
	var long := CrewPaths.length(way)
	if not way.is_empty() and (not patient or long < m.total - m.gone + CrewAsk.SHORT) and not polite._through(m, way, 0.0, 3.0):
		asks.gives_up(m)
		_take_way(m, way)
		m.side = 0.0
	elif not patient and polite._elsewhere(m):
		asks.gives_up(m, true)


func _another_way(m: Man, more: Array) -> PackedVector2Array:
	if m.leg != "":
		return []
	var plan: CrewPaths = _plans[m.deck]
	var goal := m.goal()
	var end := _walks_to(goal)
	if goal.deck != m.deck:
		end = _flat(room._lift_of(m.deck).step)
	elif sits_at(goal):
		end = _before_seat(plan, goal, m)
	var from := m.way[0] if m.doing == RISE else m.pos()
	var ahead := from
	if m.doing == WALK and m.speed > 0.3 and m.gone < m.total - 0.1:
		var on := CrewPaths.smooth(m.way, minf(m.gone + 0.2, m.total), m.total) - CrewPaths.smooth(m.way, m.gone, m.total)
		for k in [0.55, 0.3]:
			if ahead == from and on.length() > 0.02 and plan.is_free(from + on.normalized() * m.speed * k):
				ahead = from + on.normalized() * m.speed * k
	var way := plan.way(ahead, end, _crowd(m) + more)
	if way.is_empty():
		return []
	if ahead.distance_to(way[0]) > 0.05:
		way.insert(0, ahead)
	way.insert(0, from)
	return way


# ---------------------------------------------------------------- the lift

## The last steps to the lift, or the first out of it. True while he has to
## wait: for whoever has it (you, too), or for the doors.
func _at_lift(m: Man) -> bool:
	var lift: Dictionary = room._lift_of(m.deck)
	if m.leg == "out":
		if m.gone > m.off + 0.35:
			m.leg = ""   # (and the doors shut behind him)
			_rider = null
		return false
	var left := m.total - m.gone
	if m.leg == "in":
		return left > m.off + 0.12 and left < m.off + 0.5 and float(lift.open) < 0.85
	if m.goal().deck == m.deck or left > 2.2:
		return false
	if _rider == null and not room._lifting and not m.held:
		_rider = m
		m.leg = "in"
		m.off = _flat(lift.step).distance_to(_flat(lift.car))
		var on := m.way
		on.append(_flat(lift.car))
		m.way = on
		m.total += m.off
		return false
	return left < 1.7


## Has somebody else got the lift he's walking to?
func _queues(m: Man) -> bool:
	return m.leg == "" and m.goal().deck != m.deck and (_rider != null and _rider != m or room._lifting)


## In the lift: he turns round, the doors shut, and a moment later they open
## on the other deck.
func _ride(m: Man, delta: float) -> void:
	var lift: Dictionary = room._lift_of(m.deck)
	if m.held and room.walking and m.leg in ["turn", "shut"]:
		m.leg = "turn"   # (you've caught him in the doorway)
		m.t = 0.0
		_face(m, _yaw_to(m.rig.position, room._walk.pos), delta)
		return
	match m.leg:
		"turn":
			m.t += delta
			if _face(m, float(lift.out_yaw) + PI, delta) < 0.5 and m.t > 0.5:
				m.leg = "shut"
		"shut":
			_face(m, float(lift.out_yaw) + PI, delta)
			if float(lift.open) <= 0.0:
				m.leg = "away"
				m.t = 0.0
		"away":
			m.t += delta
			# (to where his next stop is: his rifle may hang on another deck)
			var goal := m.goal()
			if m.t < RIDE_TIME * (2.0 if "hub" not in [m.deck, goal.deck] else 1.0) or room._lifting:
				return
			var there: Dictionary = room._lift_of(goal.deck)
			var plan: CrewPaths = _plans[goal.deck]
			m.deck = goal.deck
			var way := plan.way(_flat(there.step), _before_seat(plan, goal, m) if sits_at(goal) else _walks_to(goal), _crowd(m))
			if way.is_empty():
				way = PackedVector2Array([_flat(there.step)])
			way.insert(0, _flat(there.car))
			_take_way(m, way)
			m.off = way[0].distance_to(way[1])
			m.rig.position = Vector3(there.car.x, 0.0 if m.deck == "hub" else float(room._decks[m.deck].y), there.car.z)
			m.yaw = wrapf(float(there.out_yaw) + PI, -PI, PI)
			m.spin = 0.0
			m.rig.rotation = Vector3(0, m.yaw, 0)
			if m.body != null:
				m.body.reset()
			m.leg = "open"
		"open":
			if float(lift.open) > 0.85 and not m.held:
				m.leg = "out"
				_set_off(m)


## The doors of the lift he's at. (The ones you ride move by themselves.)
func _doors(delta: float) -> void:
	if _rider != null and (_rider.rig == null or _rider.leg == "" or men.get(_rider.id) != _rider):
		_rider = null
	if _rider != null and not _mine.has(_rider.deck) and _rider.leg != "away":
		_mine[_rider.deck] = false
	for deck in _mine.keys():
		var lift: Dictionary = room._lift_of(deck)
		if room._lifting:
			continue
		var yes: bool = _rider != null and _rider.deck == deck and _rider.leg in ["in", "turn", "open", "out"]
		if _mine[deck] != yes:
			_mine[deck] = yes
			_door_sound(lift.car)
		var k := move_toward(float(lift.open), 1.0 if yes else 0.0, delta / DOORS)
		ShipDecks.set_doors(lift, k)
		if not yes and k <= 0.0:
			_mine.erase(deck)


func _door_sound(at: Vector3) -> void:
	var far: float = room._camera.global_position.distance_to(at) if room._camera != null else 0.0
	if far < 14.0:
		Sfx.play("lift_doors", -2.0 - maxf(0.0, far - 2.5) * 1.6, 0.03)


## You want the lift. False if one of them is stepping in or out of it just
## now where you are; if he's between decks he's there already.
func give_lift(deck: String, to: String) -> bool:
	if _rider == null:
		return true
	if _rider.leg == "in" and _rider.deck == deck and _rider.gone < _rider.total - _rider.off + 0.1:
		# He's not in it yet: after you, sir.
		_rider.way = _rider.way.slice(0, -1)
		_rider.total -= _rider.off
		_rider.leg = ""
		_rider = null
		return true
	if _rider.leg != "away":
		return _rider.deck != deck and _rider.deck != to
	_put(_rider, _rider.place)
	_rider = null
	return true


## Who's in the way of the lift doors.
func lift_rider() -> String:
	return "" if _rider == null else _rider.id


## Everyone else on his deck: [where, velocity, is it you, how far he has
## stepped to the right of his way].
func _others(m: Man) -> Array:
	var out := []
	for o: Man in men.values():
		if o == m or o.rig == null or o.deck != m.deck:
			continue
		var v := Vector2(sin(o.yaw), cos(o.yaw)) * o.speed if o.doing in [WALK, RUN] else Vector2.ZERO
		out.append([o.pos(), v, false, o.side if o.doing == WALK else 0.0])
	for id in room._crew:
		var r: Node3D = room._crew[id]
		if not men.has(id) and r.visible and absf(r.position.y - m.rig.position.y) < 3.0:
			out.append([Vector2(r.position.x, r.position.z), Vector2.ZERO, false, 0.0])
	if room.walking and room._deck == m.deck and not room._lifting and _on_your_floor(m):
		out.append([Vector2(room._walk.pos.x, room._walk.pos.z), Vector2(room._walk.vel.x, room._walk.vel.z), true, 0.0])
	if m.deck == "hangar" and room._brig != null and room._brig.walked != null:
		var led: Array = room._brig.walked.body()
		if not led.is_empty():
			out.append(led + [false, 0.0])
	out.append_array(room._droid.for_him(m))
	return out


## There: he turns to what he came for.
func _arrive(m: Man) -> void:
	m.brisk = false
	m.speed = 0.0
	m.gone = m.total
	if m.leg == "in":
		m.leg = "turn"
		m.t = 0.0
		m.doing = RIDE
		m.rig.clip_speed(1.0)
		_play(m, _ready_clip(m), 0.5)
		return
	if m.leg == "out":
		m.leg = ""
		_rider = null
	m.alarm = m.alarm and not m.via.is_empty()
	m.doing = TURN
	m.rig.clip_speed(1.0)
	var goal := m.goal()
	if goal == m.post:
		# (his helmet comes off once you aren't looking)
		m.hatted = room.bare_headed(m.id) or m.hatted
	if sits_at(goal) or goal.kind in ["lean", "line"]:
		_play(m, _ready_clip(m), 0.5)
	else:
		_settled(m, 0.6)
	polite.settled(m)


func _sit_or_stand(m: Man) -> void:
	if not m.via.is_empty():
		hat_on(m)
		m.doing = SERVE
		if m.via[0].what == "rifle":
			return
		if m.meal == null or m.meal is CrewCards:
			_no_meal(m)
			m.meal = CrewMeal.new(self, m)
		m.meal.at_stop(m.via[0].what)
		return
	if sits_at(m.place) or m.place.kind == "lean":
		hat_on(m)
		m.doing = SETTLE
		m.t = 0.0
		m.from = m.rig.transform
		if sits_at(m.place):
			rustle(m)
		if m.place.has("cards") and not m.meal is CrewCards:
			_no_meal(m)
			m.meal = CrewCards.new(self, m)
		if m.meal == null:
			_settled(m, 0.85)
	else:
		m.doing = STAY


## Down to whatever he came for.
func _settled(m: Man, blend: float) -> void:
	m.rig.clip_speed(1.0)
	var stay: Array = m.life.stay
	if m.left <= 0.0 or blend > 0.0:
		m.left = randf_range(stay[0], stay[1])
	m.clip = ""
	m.eyes = Vector3.INF
	if m.place == m.post:
		m.rig.talk_turn = m.post.turn
		if m.post.kind in ["sit", "lean"] or not on:
			if (m.post.cycle as Array).is_empty():
				m.rig.play_anim(m.post.anim, blend)
			else:
				m.rig.play_cycle(m.post.cycle, blend)
			_hold_pad(m, m.post.anim in READS)
			return
	if m.place.kind != "stand":
		hat_on(m)
	match m.place.kind:
		"eat":
			m.rig.play_anim("sitting_idle", blend)
			_hold_pad(m, false)
		"bunk":
			# (with a man next to him he has something to say now and then)
			if men.values().any(func(o: Man): return o != m and o.rig != null and o.deck == m.deck and o.doing == STAY and o.pos().distance_to(m.pos()) < 2.6):
				m.rig.play_cycle([["sitting_idle", 16.0, 34.0], ["sitting_talking", 6.0, 11.0]], blend)
			else:
				m.rig.play_anim("sitting_idle", blend)
			_hold_pad(m, false)
		"sit":
			m.rig.play_cycle([["sitting_idle", 14.0, 30.0], ["sitting_talking", 6.0, 11.0]], blend)
			_hold_pad(m, false)
		"lean":
			_play(m, "leaning", blend)
		_:
			_play(m, _stand_clip(m), blend)


# ---------------------------------------------------------------- standing about

## Something to turn to in `wait` seconds (or nothing: Vector3.INF). Nobody
## does it the moment somebody else does: all turning at once looks unnatural.
func turn_to(m: Man, at: Vector3, wait := 0.0) -> void:
	m.looks = at
	m.look_in = wait
	if wait <= 0.0:
		m.look = at
		m.look_in = -1.0


## The moment comes to look at something else.
func _look_back(m: Man, delta: float) -> void:
	if m.look_in > 0.0 and not m.held:
		m.look_in -= delta
		if m.look_in <= 0.0:
			m.look = m.looks


## With his back on a wall or on the edge of a bed he isn't a statue either: his eyes
## go to whoever comes by, to the room, to his own hands, and his shoulders
## come round a little with them.
func _sits_about(m: Man, delta: float) -> void:
	if m.body == null or m.rig == null or not m.rig.is_visible_in_tree():
		return
	var free: bool = not m.held and not m.busy and m.look == Vector3.INF and m.meal == null and m.job == null and m.clip in ["", "leaning"]
	m.eyes_in -= delta
	if not free:
		m.eyes = Vector3.INF
		m.turned.y = 0.0
	elif m.eyes_in <= 0.0:
		var ahead := Vector3(sin(m.yaw), 0, cos(m.yaw))
		var by := _comes_by(m, ahead)
		if m.eyes != Vector3.INF and by == Vector3.INF and randf() < 0.55:
			m.eyes = Vector3.INF
			m.eyes_in = randf_range(3.0, 8.0)
		else:
			var to := randf_range(0.25, 0.85) * (1.0 if randf() < 0.5 else -1.0)
			var leans: bool = m.place.kind == "lean"
			m.eyes = by if by != Vector3.INF else (m.rig.position + ahead * 0.9 + Vector3(0, 0.85, 0) if not leans and randf() < 0.3 \
				else m.rig.position + ahead.rotated(Vector3.UP, to) * 3.0 + Vector3(0, randf_range(1.35 if leans else 0.5, 1.7), 0))
			if leans:
				# (his head hangs in that clip, and a look adds to how it is held)
				m.eyes.y += (m.eyes - m.rig.position).slide(Vector3.UP).length() * HANGS
			m.eyes_in = randf_range(0.8, 1.6) if by != Vector3.INF else randf_range(2.2, 6.0)
			m.turned.y = 0.0 if m.place.kind in ["lean", "eat"] else clampf(to, -0.5, 0.5) * 0.18
	m.turned.x = lerpf(m.turned.x, m.turned.y, 1.0 - exp(-1.8 * delta))
	m.body.swing = m.turned.x


## Whoever walks past in front of him (you, or one of the crew), or Vector3.INF.
func _comes_by(m: Man, ahead: Vector3) -> Vector3:
	var best := 3.6
	var out := Vector3.INF
	var seen := func(at: Vector3) -> float:
		var to := (at - m.rig.position) * Vector3(1, 0, 1)
		return to.length() if to.normalized().dot(ahead) > 0.3 else INF
	if room.walking and room._deck == m.deck and seen.call(room._walk.pos) < best:
		return room._walk.pos + Vector3(0, 1.62, 0)
	for o: Man in men.values():
		if o != m and o.rig != null and o.deck == m.deck and o.doing == WALK and seen.call(o.rig.position) < best:
			best = seen.call(o.rig.position)
			out = o.rig.position + Vector3(0, 1.62, 0)
	var small: Vector3 = room._droid.to_look_at()
	if m.deck == "hub" and small != Vector3.INF and seen.call(small) < minf(best, 2.8):
		out = small
	return out


func _stay(m: Man, delta: float) -> void:
	_look_back(m, delta)
	if m.hatted and m.place == m.post and not watched(m):
		m.hatted = false
		_wear(m, false)
		if m.body != null:
			m.body.reset()
		_settled(m, 0.0)
	if not m.place.kind in ["stand", "console", "cot"]:
		_sits_about(m, delta)
		return
	var aim: Vector3 = m.place.face
	if m.held and room.walking:
		aim = room._walk.pos
	elif m.look != Vector3.INF:
		aim = m.look
	# (he looks round first; he turns if it's more than a glance)
	var to := _yaw_to(m.rig.position, aim)
	if braced(m):
		pass      # (his heels are together: his rifle comes down first)
	elif not m.turn.is_empty() or absf(angle_difference(m.yaw, to)) > (0.2 if aim == m.place.face else 0.45):
		_face(m, to, delta)
	m.stood -= delta
	if m.look != Vector3.INF or m.held:
		# (nobody stands through a whole talk like a post, and least of all while it's his turn: `speaks`)
		m.sways -= delta
		if m.sways <= 0.0:
			sway(m)
			if m.body != null:
				m.body.listens()
	# (you're talking to him: whatever his arms were up to, he stands normally
	# for that. Once he faces you, and then he keeps to it)
	var settles: bool = m.held and (m.clip in HANGING or m.clip == "walk/chin") and not m.clip in CrewLife.CALM and hurt_or_sad(m.id) == ""
	if settles and m.turn.is_empty():
		m.stood = minf(m.stood, 0.4)
	if m.look != Vector3.INF and m.clip in HANGING and not m.clip in CrewLife.CALM and hurt_or_sad(m.id) == "":
		m.stood = 0.0   # (he stands still for a talk)
	if m.busy and m.clip in PoseFlow.BEHIND:
		m.stood = minf(m.stood, 0.9)   # (his hands come out from behind his back for it)
	if m.clip == CONSOLE and aim != m.place.face:
		m.stood = 0.0   # (he turns round to somebody: hands off the keys)
	# (a nod doesn't keep his arms from it)
	var free: bool = not m.rig.is_gesturing() or m.held and m.rig.flow != null and m.rig.flow.head_only()
	if m.stood <= 0.0 and free and (not m.held or m.clip == CONSOLE or settles):
		var c := _stand_clip(m)
		if settles and m.clip == "walk/chin" and not _clips_near(m).has("walk/folded"):
			c = "walk/folded"      # (his other arm is there already)
		if c != m.clip:
			_play(m, c, 0.8)
		m.stood = randf_range(9.0, 24.0)


## One of his own ways of standing, never one that somebody near him is
## doing already.
func _stand_clip(m: Man) -> String:
	if m.place.kind == "console" and m.doing in [STAY, TURN, SETTLE] and not m.held and m.look == Vector3.INF:
		return CONSOLE
	# (first of all: with his rifle in his hands that's the only way he stands)
	if armed(m) or (m.life.get("watch", false) and m.place == m.post and not on):
		return CrewRifle.WATCH
	var sad: String = hurt_or_sad(m.id)
	if sad != "":
		return sad
	var near := _clips_near(m)
	var ways: Array = m.life.stands
	if hatless(m):
		return "gest/idle_neutral" if near.has("unarmed_idle") or m.clip != "gest/idle_neutral" and not near.has("gest/idle_neutral") else "unarmed_idle"
	if CrewLife.room_at(m.rig.position) == "memorial":
		ways = CrewLife.QUIET
	if m.look != Vector3.INF or m.held:
		ways = ways.filter(func(c): return c in CrewLife.CALM)
		if ways.all(func(c): return near.has(c)):
			ways = CrewLife.CALM
	var mine: Array = ways.filter(func(c): return c != m.clip and not near.has(c))
	if mine.is_empty():
		mine = ways.filter(func(c): return not near.has(c))
	return mine.pick_random() if not mine.is_empty() else ways[0]


## Is his rifle in his hands? They're not free for anything else then: no
## gestures, no job, no other way of standing.
func armed(m: Man) -> bool:
	return m != null and m.rifle != null and m.rifle.has


## Has he his rifle up before him for you, or his boots still together from it?
func braced(m: Man) -> bool:
	return m.moves != null and m.moves.left() > 0.0


## Does he stand watch there? A wounded man leaves his rifle on the rack.
func _on_watch(m: Man, there: Dictionary) -> bool:
	if on and hurt(m.id):
		return false
	return there == m.post if m.life.get("watch", false) else there.has("watch")


## What he says goes with a nod if his rifle's in his hands (true then).
func nods(id: String) -> bool:
	var m: Man = men.get(id)
	if not armed(m):
		return false
	if m.body != null and randf() < 0.6 and m.rig.flow == null:
		m.body.nod()
	return true


## The way he stands because he's wounded or somebody died, "" if neither.
func hurt_or_sad(id: String) -> String:
	return room._mood_clip(id)


func _clips_near(m: Man) -> Dictionary:
	var near := {}
	for o: Man in men.values():
		if o != m and o.rig != null and o.deck == m.deck and o.pos().distance_to(m.pos()) < 7.0:
			near[o.clip] = true
	return near


func _gait(m: Man) -> String:
	return "walk/" + _way_he_walks(m)


## (with a tray in his hands nobody reads, or holds them behind his back)
func _way_he_walks(m: Man) -> String:
	if hurt(m.id):
		return CrewLife.hurt_way(m.id)
	if m.alarm:
		return CrewAlarm.way(m.life.gait)
	return "plain" if _hands_full(m) and m.life.gait in ["officer", "pad"] else String(m.life.gait)


func _gait_of(m: Man) -> Array:
	return CrewLife.GAITS[_way_he_walks(m)]


func _pace(m: Man) -> float:
	if hurt(m.id):
		return float(_gait_of(m)[0])
	var p := float(m.life.pace)
	if m.life.has("follows"):
		# He keeps up with his friend.
		var boss: Man = men.get(m.life.follows)
		if boss != null and boss.rig != null and boss.doing == WALK:
			p = clampf(float(boss.life.pace) * (1.2 if m.pos().distance_to(boss.pos()) > 1.5 else 1.0), 0.9, 1.6)
	if m.brisk or m.alarm:
		p = clampf(p * 1.3, 1.45, 1.75)      # (off the pad: something's coming in on it)
	elif m.place.has("cards"):
		p = clampf(p * 1.2, 1.25, 1.45)      # (you're sat there waiting for him)
	return p


func _play(m: Man, clip: String, blend: float, at := -1.0) -> void:
	m.clip = clip
	m.stood = randf_range(9.0, 24.0)
	if not CrewLife.GAITS.has(clip.trim_prefix("walk/")):
		m.rig.clip_speed(randf_range(0.92, 1.06) * (0.55 if clip == "gest/idle_sad" else 1.0))
	m.rig.play_anim(clip, blend, at)
	_hold_pad(m, clip in READS)


## The datapad he reads from, in his left hand.
func _hold_pad(m: Man, yes: bool) -> void:
	if m.pad == null and yes:
		m.pad = m.rig.hand_prop(_datapad())
		m.rig.set_meta("pad", m.pad)
	if m.pad != null:
		m.pad.visible = yes


static var _pad_mesh: ArrayMesh


static func _datapad() -> MeshInstance3D:
	var body := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.15, 0.012, 0.21)
	body.mesh = b
	body.material_override = Models.mat(Color("20262f"), 0.45, 0.4)
	var face := MeshInstance3D.new()
	var q := BoxMesh.new()
	q.size = Vector3(0.126, 0.004, 0.178)
	face.mesh = q
	face.position = Vector3(0, 0.007, 0)
	var lit := StandardMaterial3D.new()
	lit.albedo_color = Color(0.05, 0.14, 0.2)
	lit.emission_enabled = true
	lit.emission = Color(0.25, 0.62, 0.9)
	lit.emission_energy_multiplier = 0.7
	face.material_override = lit
	body.add_child(face)
	return body


## On a bench he talks with his hands, and stops when he's said it.
func sit_talking(m: Man) -> void:
	if m.meal != null or m.place.has("bed"):
		return   # (they're on the table by his tray: that clip has them in his lap, right through it)
	m.rig.play_cycle([["sitting_talking", 4.0, 7.0], ["sitting_idle", 8.0, 14.0]], 0.5)
	m.rig.play_first()


## His weight onto his other leg, unless he spares one of them.
func sway(m: Man) -> void:
	m.sways = randf_range(6.0, 12.0) if m.turn.is_empty() else 0.8      # (once he has turned round)
	if m.body != null and m.doing == STAY and m.turn.is_empty() and not hurt(m.id):
		m.body.shift()


## He says a line to you: if he sits, his hands go with it, and if he stands he
## shifts his weight, and often a hand does (not if he makes a gesture for it).
func speaks(id: String) -> void:
	var m: Man = men.get(id)
	if m != null and m.rig != null:
		sway(m)
		if m.body != null and sitting(id) != 1:
			m.body.has_word(2.4)
	if m != null and m.rig != null and sitting(id) == 1 and m.rig.playing() != "sitting_talking":
		sit_talking(m)


## He's said it.
func hushed(id: String) -> void:
	var m: Man = men.get(id)
	if m != null and not m.busy:
		sit_quiet(m)


## Is he talking to you, or in a chat?
func in_talk(id: String) -> bool:
	var m: Man = men.get(id)
	return m != null and (m.held or m.busy)


func sit_quiet(m: Man) -> void:
	if m.rig != null and sitting(m.id) == 1 and not m.rig.anim_cycle.is_empty() and String(m.rig.anim_cycle[0][0]) == "sitting_talking" and float(m.rig.anim_cycle[0][1]) == 4.0:
		if m.meal != null or m.place.kind in ["eat", "bunk"] or m.place == m.post and (m.post.cycle as Array).is_empty():
			m.rig.play_anim("sitting_idle", 0.7)
			return
		var rests: Array = m.post.cycle if m.place == m.post else [["sitting_idle", 14.0, 30.0], ["sitting_talking", 6.0, 11.0]]
		m.rig.play_cycle(rests, 0.7)
		if String(rests[0][0]) == "sitting_idle":
			m.rig.play_first(0.7)


# ---------------------------------------------------------------- the room's side of it

## You've stopped him to talk: he stands and faces you till you're done.
func hold(id: String, yes := true) -> void:
	var m: Man = men.get(id)
	if m != null:
		m.held = yes
		_held_at = Engine.get_process_frames()


func release() -> void:
	if Engine.get_process_frames() - _held_at < 30:
		return   # (the talk is only just opening)
	var wait := randf_range(0.8, 2.2)
	for m: Man in men.values():
		if m.held:
			m.held = false
			if m.busy:
				continue   # (he's back in the chat you walked in on)
			sit_quiet(m)
			if m.doing == STAY and room.walking:
				# He watches you go for a moment, then it's back to what he was at.
				m.look = room._walk.pos
				turn_to(m, Vector3.INF, wait)
				wait += randf_range(0.9, 2.6)


func is_out(id: String) -> bool:
	var m: Man = men.get(id)
	return on and m != null and not m.at_post()


## Is the walker running this clone's clips (so the room leaves them alone)?
func has(id: String) -> bool:
	return on and men.has(id)


## Is he sitting, wherever he is now? (-1: ask the room)
func sitting(id: String) -> int:
	var m: Man = men.get(id)
	if not on or m == null or m.rig == null:
		return -1
	return 1 if m.doing in [STAY, SETTLE] and sits_at(m.place) else 0


## Which room he's in now, or "" if he isn't a walker.
func room_of(id: String) -> String:
	var m: Man = men.get(id)
	return CrewLife.room_at(m.rig.position) if on and m != null and m.rig != null else ""


## Somebody is about to walk through this door.
func at_door(at: Vector3) -> bool:
	if not on:
		return false
	for m: Man in men.values():
		if m.rig != null and m.doing in [WALK, RUN] and absf(m.rig.position.y - at.y) < 3.0 and m.pos().distance_to(Vector2(at.x, at.z)) < 1.9:
			return true
	return false


## Could you see him from where you are?
func watched(m: Man) -> bool:
	var cam: Camera3D = room._camera
	return cam != null and m.rig.visible and cam.global_position.distance_to(m.rig.global_position) < 14.0 \
		and cam.is_position_in_frustum(m.rig.global_position + Vector3.UP)


## Drawn only where you can see him, and lit by the room he's in.
func _show(m: Man) -> void:
	var where := CrewLife.room_at(m.rig.position)
	if m.leg != "":
		where = "war" if m.deck == "hub" else m.deck   # (in the lift)
	var seen := m.leg != "away" and room_seen(where)
	if seen and not room.walking and room._deck == "hub" and room._camera.global_position.distance_to(m.rig.position + Vector3(0, 1.4, 0)) < 0.9:
		seen = false   # (he's walked in front of the holotable's camera)
	if m.rig.visible != seen:
		m.rig.visible = seen
		if not seen and m.moves != null:
			m.moves.reset()
		m.rig.process_mode = Node.PROCESS_MODE_INHERIT if seen else Node.PROCESS_MODE_DISABLED
	if seen:
		shade_under(m.rig, where)
	if not on and m.at_post():
		return
	var layers: int = LIT[where]
	if where == "war" and m.rig.position.dot(RoomDressing.wall_out(RoomDressing.SIDE_WALL)) > RoomDressing.RADIUS - 0.1:
		layers = LIT.hall
	if layers != m.lit and seen:
		m.lit = layers
		for v in m.rig.find_children("*", "VisualInstance3D", true, false):
			(v as VisualInstance3D).layers = layers


## The soft dark on the deck under somebody in that room, this frame.
func shade_under(rig: TrooperRig, where: String) -> void:
	shade.keep(rig, DECK_Y.get(where, 0.0), SHADE.get(where, 1.0), CrewShade.raised(where, BrigRoom.tall))


## Is that room being drawn?
func room_seen(where: String) -> bool:
	match where:
		"hall", "bunk", "lock":
			return _open("annex")
		"med", "mess":
			return _open(where)
		"hangar", "reactor", "range", "brig", "memorial":
			var h: Dictionary = room._decks.hangar
			return (h.root as Node3D).visible and (where == "hangar" or (h[where] as Node3D).visible)
		"cockpit":
			return (room._decks.cockpit.root as Node3D).visible
	return true


func _open(key: String) -> bool:
	var n: Node3D = room._dressing.get(key)
	return n == null or n.visible


## Cloth under his plates as he sits down, gets up or stretches, only near you.
func rustle(m: Man) -> void:
	var far := _how_far(m)
	if far < 9.0:
		Sfx.play("armour_move", -maxf(0.0, far - 1.5) * 2.0, 0.06)


## Metres from your eyes to him; far too many if he can't be seen anyway.
func _how_far(m: Man) -> float:
	if m.rig == null or not m.rig.visible or room._camera == null:
		return 999.0
	return room._camera.global_position.distance_to(m.rig.global_position + Vector3(0, 1.2, 0))


## A quiet boot on the deck, only near you.
func _footfall(m: Man) -> void:
	if _how_far(m) > 9.0:
		return
	if m.foot == null:
		m.foot = AudioStreamPlayer3D.new()
		m.foot.stream = Sfx.stream("step_crew")
		m.foot.unit_size = 2.0
		m.foot.max_distance = 10.0
		m.foot.max_polyphony = 2
		m.rig.add_child(m.foot)
		m.rig.set_meta("foot", m.foot)
	if Sfx.muted or m.foot.stream == null:
		return
	m.foot.pitch_scale = randf_range(0.95, 1.05)
	m.foot.play()
