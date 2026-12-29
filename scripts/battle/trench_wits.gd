class_name TrenchWits
extends RefCounted
## How droids fight round trenches (Mimban), and your own men when they play a
## fight by themselves. battle.gd's _ai_once asks this in place of its own sum
## on a field that has some:
##  - whoever has a trench to hold stays in it while the others are far off, or
##    as long as he has a fair shot;
##  - whoever attacks goes from shell hole to shell hole, into an empty trench
##    if one is on the way, and best of all to where he can fire down the length
##    of theirs;
##  - nobody stops in the open beside a trench or in deep mud if he can help it,
##    nor right beside the next man, where one detonator does for both.
## Cover counts here against whoever can see the tile, and the worst of it does.

const HOLD := 6.0             # tiles: nearer than this, and he looks for a better place to fire from
const RAID := 9.0             # ... a commando droid does so sooner
const FAIR := 20              # a shot this good is good enough to stay for, percent
const SURE := 70              # those who think look for something better than a shot under this
const STAY := 8.0             # how much better another place has to be
const ALONG := 14.0           # firing down the length of a trench (they've no cover, and it hits hard)
const BESIDE := 12.0          # out in the open right beside a trench
const SLOW := 7.0             # to end up in mud
const ELBOWS := 9.0           # somebody of his own right beside him in the trench
const HOLE := 6.0             # a shell hole, for whoever is on his way over
const GAIN := 2               # who has nobody to shoot at goes at least this much further
const MUSTER := 2             # rounds droids wait in their trench for the others, to come over together
const FRONT := 3              # ... for whoever is this much further back, unless somebody is this much ahead
const RED := 80.0             # where a rocket of theirs is about to come down
const OUT := 60.0             # a droideka in a trench
const STORM := 9              # steps to go: this near, they get up and run for the trench they are after ...
const RUSH := 3               # ... once there are this many of them, or it is nearly over
const POOR := 30              # ... and further off they keep running while a shot is worse than this


## Has this one a trench to hold? The droids where you come to them, your men
## where the droids do, and whoever stands where his mission wants him.
static func holds(b: Node, u: Dictionary, goals: Array) -> bool:
	var dug: Trenches = b.trench
	if b.mission == null or u.has("bubble_max") or u.get("turret", false) or not dug.has(u.cell) and not dug.dents.has(u.cell):
		return false
	if not goals.is_empty():
		return goals.has(u.cell)
	if not dug.has(u.cell):
		return false
	if u.side == Game.CIS:
		return b.mission.guards and not (b.sight != null and b.sight.closing)
	return not b.mission.attacking


## The last bit of the way to a trench that is held: they don't lie out there
## shooting till they are all dead, they get up together and run for it.
static func storms(b: Node, u: Dictionary, stays: bool) -> bool:
	if stays or u.side != Game.CIS or b.mission == null or not b.mission.storming() or b.mission.line.has(u.cell) or not _runs(u):
		return false
	if _to_go(b, u) > STORM:
		return false
	return b.mission.nearly() or b.alive(Game.CIS).filter(func(o): return _runs(o) and _to_go(b, o) <= STORM).size() >= RUSH


## After his first move: does he run on, sooner than fire a poor shot out in
## the open? Until he is near, there he waits for the others in a shell hole.
static func hurries(b: Node, u: Dictionary, stays: bool, chance: int) -> bool:
	if stays or u.side != Game.CIS or int(u.ap) <= 0 or b.mission == null or not b.mission.storming() or not _runs(u):
		return false
	return chance < POOR and _to_go(b, u) > STORM


static func _runs(u: Dictionary) -> bool:
	return not u.has("bubble_max") and not u.get("turret", false) and not u.get("thing", false) and u.get("kind", "") not in ["sharp", "tactical", "rocket"]


static func _to_go(b: Node, u: Dictionary) -> int:
	return b.mission.line.keys().map(func(c): return b._cheb(c, u.cell)).min()


## Where he jumps in if all his steps together get him there: he has no time
## left to shoot then. (-1, -1): they don't, or one move is enough.
static func leap(b: Node, u: Dictionary, foes: Array) -> Vector2i:
	var ways: Dictionary = b.reachable(u)
	var into: Array = ways.keys().filter(func(c): return b.mission.line.has(c))
	if into.is_empty() or into.any(func(c): return int(ways[c]) <= int(u.move)):
		return Vector2i(-1, -1)
	var best := Vector2i(-1, -1)
	var top := -INF
	for c: Vector2i in into:
		# (Beside somebody, so that the next shot can't miss, but not in a heap.)
		var s := -float(ways[c]) * 0.5
		for f in foes:
			if b.trench.joined(c, f.cell):
				s += 4.0 - 0.5 * b._cheb(c, f.cell)
		for p in b.alive(u.side):
			if b._cheb(p.cell, c) <= 1:
				s -= 3.0
		if b.rockets.in_zone(c):
			s -= RED
		if s > top:
			top = s
			best = c
	return best


## What he shoots at once for, percent.
static func sure(b: Node, u: Dictionary, foes: Array, stays: bool) -> int:
	if u.has("bubble_max"):
		return 30
	# (Somebody has got into his trench: he turns to face him first.)
	if stays and not foes.any(func(f): return b.trench.has(f.cell) and b._cheb(f.cell, u.cell) <= int(HOLD)):
		return FAIR
	return SURE if b._smart(u) else 45


## With nobody to shoot at: does he stay where he is? Not if they come close, nor
## if somebody hits him from where he can't shoot back (ducks: see tile).
static func sits(b: Node, u: Dictionary, foes: Array) -> bool:
	u.ducks = int(u.get("sat", u.hp)) > int(u.hp)
	u.sat = int(u.hp)
	var far := RAID if u.get("kind", "") == "commando" else HOLD
	return not u.ducks and foes.all(func(f): return Vector2(f.cell).distance_to(Vector2(u.cell)) > far)


## He stays, and watches the ground in front if he is one of those who think.
static func wait(b: Node, u: Dictionary) -> float:
	if not b._smart(u) or not b.can_overwatch(u):
		u.ap = 0
		return 0.0
	b._bark(u, "ready", 0.5)
	var start: Array = b.mission.map.get("start", [])
	var known: bool = b.sight == null or u.side != Game.CIS or not b.sight.foes().is_empty()
	if known or start.is_empty():
		return b.overwatch(u, b.ow_default(u))
	return b.overwatch(u, Vector2(start[start.size() / 2] - u.cell).angle())


## The best tile he can get to with one move, his own among them.
## field: _walk_field() to where he wants to go. cones: the overwatch he knows of.
static func tile(b: Node, u: Dictionary, foes: Array, field: Dictionary, cones: Array, stays: bool) -> Vector2i:
	var dug: Trenches = b.trench
	var here: Vector2i = u.cell
	var ways: Dictionary = b.reachable(u, int(u.move))
	ways[here] = 0
	var wheels: bool = u.has("bubble_max")
	var smart: bool = b._smart(u)
	var kind := String(u.get("kind", ""))
	var startled: bool = int(u.get("startled", -1)) == int(b.round_no)
	var pals: Array = b.alive(u.side).filter(func(p): return not is_same(p, u)).map(func(p): return p.cell)
	var toward := _next(b, here, field)
	var worth := {}
	var odds := {}            # his best shot from there
	var eyes := {}            # how many of them can hit him there
	for c: Vector2i in ways:
		u.cell = c
		var shot: Dictionary = b._best_target(u, foes) if not startled else {"chance": 0, "target": {}}
		u.cell = here
		odds[c] = int(shot.chance)
		var near := float(field.get(c, 999))
		# Whoever can fire at him there: the worst of the cover, and how many they are.
		var cov := -1
		var risk := 0.0
		eyes[c] = 0
		for f in foes:
			var far := Vector2(c).distance_to(Vector2(f.cell))
			if far <= float(f.range) + 2.0 and b.line_of_sight(c, f.cell):
				eyes[c] += int(far <= float(f.range))
				var k: int = b.cover(c, f.cell)
				cov = k if cov < 0 else mini(cov, k)
				risk += maxf(0.0, 50.0 - k)
		var seen := cov >= 0
		if not seen:
			cov = b.cover(c, toward) if toward != c else 0
		var s := 0.0
		if startled:
			s = cov - near * 0.2
		elif wheels:
			s = float(shot.chance) - near * 2.0 - (45.0 if near <= 2.0 else 0.0) - (OUT if dug.has(c) else 0.0)
		elif kind == "tactical":
			s = float(shot.chance) * 0.6 + cov - absf(near - 7.0) * 3.0
		else:
			s = float(shot.chance) + cov * 0.6 - near * (2.0 if not stays else 0.5) - risk * (0.12 if smart else 0.06)
		if int(shot.chance) > 0 and dug.has(c) and dug.joined(c, shot.target.cell):
			s += ALONG
		if c == here and not wheels and (dug.has(c) or dug.dents.has(c)):
			s += STAY
		if dug.mud.has(c) and (wheels or not dug.dents.has(c)):
			s -= SLOW
		elif dug.dents.has(c) and not stays:
			s += HOLE
		if seen and cov < Trenches.DENT_COVER and not dug.has(c) and Trenches.DIRS8.any(func(d): return dug.has(c + d)):
			s -= BESIDE
		for p: Vector2i in pals:
			if b._cheb(p, c) <= 1:
				s -= ELBOWS if dug.has(c) and dug.has(p) else ELBOWS / 3.0
		if smart:
			for w in cones:
				if b.in_cone(w, c):
					s -= 30.0
		if b.rockets.in_zone(c):
			s -= RED
		worth[c] = s + b.mission.taste(u, c)
	# Nobody worth a shot from here: then he goes on, from cover to cover.
	var some: Array = worth.keys()
	var over: Array = some.filter(func(c): return b.mission.line.has(c) and not b.rockets.in_zone(c)) if not startled and storms(b, u, stays) else []
	if not over.is_empty():
		some = over
	elif not stays and not startled and int(odds[here]) < FAIR:
		if _musters(b, u, field):
			some = some.filter(func(c): return dug.has(c) != wheels and int(field.get(c, 999)) <= int(field.get(here, 999)))
		for gain in [GAIN, 1] if some.size() == worth.size() else []:
			var on := some.filter(func(c): return int(field.get(c, 999)) <= int(field.get(here, 999)) - gain or int(odds[c]) >= FAIR)
			if not on.is_empty():
				some = on
				break
	elif stays and u.get("ducks", false) and int(odds.values().max()) <= 0:
		# Down the trench, out of reach of whoever it is that hits him.
		for c: Vector2i in some:
			worth[c] = -100.0 * int(eyes[c]) - float(ways[c]) if dug.has(c) else -INF
	var best: Vector2i = here
	var top := -INF
	for c: Vector2i in some:
		if float(worth[c]) > top:
			top = worth[c]
			best = c
	return best


## Droids don't come over one by one: whoever gets to their trench first waits in
## it for the ones behind him, a round or two.
static func _musters(b: Node, u: Dictionary, field: Dictionary) -> bool:
	if u.side != Game.CIS or not Trenches.DIRS8.any(func(d): return b.trench.cells.get(u.cell + d, "") == "theirs"):
		return false
	var at := int(field.get(u.cell, 999))
	var others: Array = b.alive(u.side).filter(func(p): return p.get("awake", true) and not p.get("turret", false) and not p.get("thing", false))
	if others.any(func(p): return int(field.get(p.cell, 999)) < at - FRONT) or not others.any(func(p): return int(field.get(p.cell, 999)) > at + FRONT):
		return false
	if not u.has("mustered"):
		u.mustered = int(b.round_no)
	return int(b.round_no) < int(u.mustered) + MUSTER


## A few tiles along the way he is going: whoever turns up comes from there.
static func _next(b: Node, from: Vector2i, field: Dictionary) -> Vector2i:
	var at := from
	for i in 8:
		var next := at
		for d in b.DIRS4:
			if int(field.get(at + d, 9999)) < int(field.get(next, 9999)):
				next = at + d
		at = next
	return at
