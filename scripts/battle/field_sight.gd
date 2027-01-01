class_name FieldSight
extends RefCounted
## Who sees what on open ground: droids are hidden until spotted. Every mission
## on a planet has one (battle.sight); aboard ships, in the tutorial and against
## boarders it is null and nothing here runs.
##
## Your side: a droid shows while any of your men has it in sight (in_sight).
## Sight reaches further than anything can shoot, so whatever can hit you, you
## can see. It also shows while it is marked, lit up by a flare, or has just
## been hit.
## Their side: they only know where your men are if a droid that is awake sees
## them or heard them (known, foes, hunt). Until then they go by the mission,
## their last word of you, or search the field.
## At night and in a storm everybody sees less far (FieldAir, battle.air).
## Some of the groups on guard walk a beat between the posts (plan_beats, walk).
## On some missions they knew you were coming (Mission.known): nobody is caught
## off guard, and only what guards the target itself stays at its post.

const REP := "republic"
const CIS := "cis"

## How many tiles each of them sees.
const MEN := 10.0
const SCOUTS := 13.0
const SCOUT_CLASSES := ["arf", "barc", "sniper"]
const DROID := 10.0
const TACTICAL := 13.0        # (and a sharpshooter, through its scope)
const VIP := 7.0
const HIGH := 2.0             # from the top of a hill or a platform
const HIGH_FROM := 0.55
const HEARD := 12.0           # droids on the move that nobody sees are heard this far
const OFF_GUARD := 15         # aim against a droid that hasn't noticed you
const FORGET := 3             # rounds a droid goes by where it last saw a man
const LAST := 2               # this many droids left: they come looking for you
const QUIET := 3              # rounds without a sight of each other until both sides get a hint
const BEAT := 3               # tiles a patrol walks in a turn
const BEAT_CLEAR := 7.0       # how near your landing a beat may go

var b: Node                   # battle.gd
var known := {}               # uid of one of yours -> {"cell", "round"}: what the droids know
var noises: Array = []        # [{"cell", "n", "t": whose}]: what your men heard on the droids' turn
var beats: Array = []         # [{"stops": [tile], "at": index, "post": group}]
var quiet := 0                # rounds in a row nobody saw anybody
var closing := false          # the last of them are on their way to you
var _snap: Snap
var _sum := 0
var _lines := {}


## The field as far as looking is concerned. Worked out once and handed to the
## picture's worker thread as well, which must not touch the battle itself.
class Snap extends RefCounted:
	var cols := 0
	var rows := 0
	var shut := PackedByteArray()       # stops a look
	var full := PackedByteArray()       # tall enough to lean round
	var free := PackedByteArray()       # a man could lean out onto it
	var dug := PackedByteArray()        # down in a trench
	var up := PackedFloat32Array()
	var hides := 0.6

	func at(c: Vector2i) -> int:
		return c.x * rows + c.y

	func has(c: Vector2i) -> bool:
		return c.x >= 0 and c.y >= 0 and c.x < cols and c.y < rows

	## As battle.gd _clear_line has it.
	func clear(a: Vector2i, c: Vector2i) -> bool:
		var steps: int = maxi(absi(c.x - a.x), absi(c.y - a.y)) * 3
		var ia := at(a)
		var ic := at(c)
		var ha := up[ia]
		var hc := up[ic]
		for i in range(1, steps):
			var k := float(i) / steps
			var j := roundi(lerpf(a.x, c.x, k)) * rows + roundi(lerpf(a.y, c.y, k))
			if j != ia and j != ic and shut[j] == 1:
				return false
			if up[j] > 0.0 and up[j] - lerpf(ha, hc, k) > hides:
				return false
		return true

	## The tiles beside him he could lean out to (battle.gd peeks, whoever
	## happens to stand there: so nobody can be shot at who can't be seen).
	func peeks(c: Vector2i, toward: Vector2i) -> Array:
		var out := []
		var way := Vector2(toward - c).normalized()
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if not has(c + d) or full[at(c + d)] == 0 or Vector2(d).dot(way) <= 0.3:
				continue
			for o: Vector2i in [Vector2i(d.y, d.x), Vector2i(-d.y, -d.x)]:
				if has(c + o) and free[at(c + o)] == 1 and dug[at(c + o)] == dug[at(c)] and not out.has(c + o):
					out.append(c + o)
		return out

	func sees(a: Vector2i, c: Vector2i) -> bool:
		if a == c or clear(a, c):
			return true
		var pa := peeks(a, c)
		var pc := peeks(c, a)
		for x in pa:
			if clear(x, c):
				return true
		for y in pc:
			if clear(a, y):
				return true
		for x in pa:
			for y in pc:
				if clear(x, y):
					return true
		return false

	## Every tile a man at `a` sees, as one byte a tile (255 = sees it). What
	## is lit (one byte a tile, or empty) he sees from `far` tiles off.
	func mask(a: Vector2i, reach: float, far := 0.0, lit := PackedByteArray()) -> PackedByteArray:
		var out := PackedByteArray()
		out.resize(cols * rows)
		if not has(a):
			return out
		var most := reach if lit.is_empty() else maxf(reach, far)
		for x in range(maxi(0, a.x - ceili(most)), mini(cols, a.x + ceili(most) + 1)):
			for y in range(maxi(0, a.y - ceili(most)), mini(rows, a.y + ceili(most) + 1)):
				var c := Vector2i(x, y)
				var d := Vector2(a).distance_to(Vector2(c))
				if d <= most and (d <= reach or lit[at(c)] == 1) and sees(a, c):
					out[at(c)] = 255
		return out


func _init(battle: Node) -> void:
	b = battle


# ================================================================ looking

## How far he sees.
func reach(u: Dictionary) -> float:
	return reach_at(u, u.cell)


func reach_at(u: Dictionary, c: Vector2i) -> float:
	var own: float = b.mission.eyes(u, c)
	if own >= 0.0:
		return own
	return b.air.see(day_at(u, c, not b.air.storm())) * (FieldAir.POWER_OUT if u.side == CIS and b.air.blackout else 1.0)


## ... by day, and at night into the light.
func day_at(u: Dictionary, c: Vector2i, hills := true) -> float:
	var r := MEN
	if u.side == CIS:
		r = TACTICAL if u.get("kind", "") in ["tactical", "sharp"] else DROID
	elif u.get("vip", false):
		r = VIP
	elif Classes.of(u.t) in SCOUT_CLASSES and not u.t.get("droid", false):
		r = SCOUTS
	if u.side == REP:
		r += Skills.sight(u.t)
	return r + (HIGH if hills and float(b.lift.get(c, 0.0)) >= HIGH_FROM else 0.0)


## Standing at `from`, would he see as far as `to`? less = tiles nearer than that
## it would take.
func near_enough(u: Dictionary, from: Vector2i, to: Vector2i, less := 0.0) -> bool:
	var d := Vector2(from).distance_to(Vector2(to)) + less
	return d <= reach_at(u, from) or (b.air.night() and d <= day_at(u, from) and b.air.lit(to))


## The field as it is now: read again when a wall, a crate or a door has changed.
func snap() -> Snap:
	var open := []
	for i in b.doors.size():
		open.append(b.door_open(i))
	var now := hash([b.grid, open, b.cols, b.trench.cells if b.trench != null else null])
	if _snap != null and now == _sum:
		return _snap
	_sum = now
	_lines.clear()
	var s := Snap.new()
	s.cols = b.cols
	s.rows = b.rows
	s.hides = b.HILL_HIDES
	var n: int = s.cols * s.rows
	s.shut.resize(n)
	s.full.resize(n)
	s.free.resize(n)
	s.up.resize(n)
	s.dug.resize(n)
	for x in s.cols:
		for y in s.rows:
			var c := Vector2i(x, y)
			var i := s.at(c)
			var k: int = b.cover_at(c)
			var door: bool = b._doors.has(c)
			s.shut[i] = 1 if int(b.grid[x][y]) == b.WALL or door and not b.door_open(b._doors[c]) else 0
			s.full[i] = 1 if k >= b.COVER_FULL else 0
			s.free[i] = 1 if k == 0 and b.passable(c) else 0
			s.up[i] = float(b.lift.get(c, 0.0))
			s.dug[i] = 1 if b.trench != null and b.trench.has(c) else 0
	_snap = s
	return s


## Is there a clear look from one tile to the other, leaning out included?
## (Remembered until something changes: call snap() before a round of these.)
func sees(a: Vector2i, c: Vector2i) -> bool:
	if not _snap.has(a) or not _snap.has(c):
		return false
	var key := Vector4i(a.x, a.y, c.x, c.y)
	if not _lines.has(key):
		_lines[key] = _snap.sees(a, c)
	return _lines[key]


func can_see(m: Dictionary, c: Vector2i) -> bool:
	return near_enough(m, m.cell, c) and sees(m.cell, c)


## The same for a droid and one of your men, who can be good at not being seen.
func notices(d: Dictionary, m: Dictionary) -> bool:
	return near_enough(d, d.cell, m.cell, Skills.quiet(m.t)) and sees(d.cell, m.cell)


## Can any of your men see this tile?
func _any_sees(c: Vector2i) -> bool:
	snap()
	for m in b.units:
		if m.side == REP and m.hp > 0 and not m.get("thing", false) and can_see(m, c):
			return true
	return false


## Does this droid show, whoever is looking?
func gives_itself_away(u: Dictionary) -> bool:
	return int(u.get("marked", 0)) > 0 or int(u.get("shown", -1)) >= int(b.round_no) or b.perks.lit(u.cell) or b.mission.hears(u.cell)


## The red light on a sharpshooter's scope: whoever it could shoot at sees it,
## from however far (nobody is shot by a droid he had no way of seeing).
func _light(u: Dictionary, c: Vector2i) -> bool:
	if u.get("kind", "") != "sharp":
		return false
	snap()
	return b.units.any(func(m): return m.side == REP and m.hp > 0 and not m.get("thing", false) and near_enough(u, c, m.cell) and sees(m.cell, c))


## Do your men have it in sight?
func in_sight(u: Dictionary) -> bool:
	return gives_itself_away(u) or _any_sees(u.cell) or _light(u, u.cell)


## Would a droid show on this tile?
func tile_seen(u: Dictionary, c: Vector2i) -> bool:
	if int(u.get("marked", 0)) > 0 or int(u.get("shown", -1)) >= int(b.round_no) or b.perks.lit(c) or b.mission.hears(c):
		return true
	return _any_sees(c) or _light(u, c)


## It has been hit, or has done something nobody could miss: it shows until
## your next turn starts.
func give_away(u: Dictionary) -> void:
	if u.side == CIS:
		u.shown = maxi(int(u.get("shown", -1)), int(b.round_no))
		u.last_cell = u.cell


## The droids he can't see now that he would see from one of these tiles:
## where along his way he calls out ("Contact!"), and who is there. A droid that
## stands where it was last seen is no surprise.
func first_contact(u: Dictionary, path: Array) -> Dictionary:
	var dark := []
	for f in b.alive(CIS):
		if not in_sight(f) and Vector2i(f.get("last_cell", Vector2i(-99, -99))) != f.cell:
			dark.append(f)
	if dark.is_empty():
		return {}
	snap()
	for i in path.size():
		var who := dark.filter(func(f): return _seen_from(u, path[i], f))
		if not who.is_empty():
			return {"i": i, "who": who}
	return {}


func _seen_from(u: Dictionary, c: Vector2i, f: Dictionary) -> bool:
	return (near_enough(u, c, f.cell) or f.get("kind", "") == "sharp" and near_enough(f, f.cell, c)) and sees(c, f.cell)


## He comes by this tile: whoever he sees from it, he knows the place of from
## now on.
func passes(u: Dictionary, c: Vector2i) -> void:
	snap()
	for f in b.alive(CIS):
		if _seen_from(u, c, f):
			f.last_cell = f.cell


## Remembers where every droid in sight stands (the ghosts, and your men on
## their own, go by it).
func note() -> void:
	for f in b.alive(CIS):
		if in_sight(f):
			f.last_cell = f.cell


## A droid has gone along these tiles: the last of them your men saw it on.
func track(u: Dictionary, path: Array) -> void:
	for c in path:
		if tile_seen(u, c):
			u.last_cell = c


# ================================================================ what the droids know

## Every droid that is awake looks round and tells the others.
func droids_look() -> void:
	snap()
	var eyes: Array = b.alive(CIS).filter(func(d): return d.get("awake", true) and int(d.get("stunned", 0)) == 0)
	for m in b.alive(REP):
		if m.get("thing", false):
			continue
		for d in eyes:
			if notices(d, m) and not b.mission.hidden(m, d):
				hear_of(m)
				break


func hear_of(m: Dictionary) -> void:
	known[m.t.uid] = {"cell": m.cell, "round": int(b.round_no)}


## The men a droid can reckon with: the ones it knows the place of. What the
## mission is about stands where it always stood.
func foes() -> Array:
	return b.alive(REP).filter(func(m): return m.get("thing", false) or known.has(m.t.uid) and known[m.t.uid].cell == m.cell)


## Where a droid goes that has nobody in front of it: to the freshest word of
## your men, or through the posts until somebody turns up.
func hunt(u: Dictionary) -> Array:
	snap()
	var out := []
	var men := {}
	for m in b.alive(REP):
		men[m.t.uid] = m
	for id in known.keys():
		var k: Dictionary = known[id]
		if not men.has(id) or int(b.round_no) - int(k.round) > FORGET or (k.cell != men[id].cell and can_see(u, k.cell)):
			known.erase(id)        # (gone, forgotten, or it can see he isn't there any more)
			continue
		out.append(k.cell)
	return out if not out.is_empty() else [_search(u, b.mission.map.get("start", []))]


## The next place to look: one after the other, starting with `first`.
func _search(u: Dictionary, first: Array) -> Vector2i:
	var goal: Vector2i = u.get("search", Vector2i(-1, -1))
	if goal.x < 0 or Vector2(goal).distance_to(Vector2(u.cell)) <= 3.0 or not b.passable(goal):
		var places := _places()
		if goal.x < 0 and not first.is_empty():
			places = first.filter(func(c): return b.passable(c))
		places = places.filter(func(c): return Vector2(c).distance_to(Vector2(u.cell)) > 4.0)
		goal = places[randi() % places.size()] if not places.is_empty() else Vector2i(u.cell)
		u.search = goal
	return goal


func _places() -> Array:
	var out := []
	for g in b.mission.map.get("posts", []):
		for c in g:
			if b.passable(c):
				out.append(c)
				break
	for x in [0.25, 0.5, 0.75]:
		for y in [0.25, 0.75]:
			var c := Vector2i(int(b.cols * x), int(b.rows * y))
			if b.passable(c):
				out.append(c)
	return out


# ================================================================ your men on their own (auto-resolve)

func our_foes() -> Array:
	return b.alive(CIS).filter(func(f): return in_sight(f))


## Where they go when no droid shows: to where one was last seen, then from
## post to post.
func our_hunt(u: Dictionary) -> Array:
	snap()
	var out := []
	for f in b.alive(CIS):
		var at: Vector2i = f.get("last_cell", Vector2i(-99, -99))
		if at.x >= 0 and not can_see(u, at):
			out.append(at)
	if not out.is_empty():
		return out
	if u.get("search", Vector2i(-1, -1)) == Vector2i(-1, -1):
		var posts := []
		for g in b.mission.map.get("posts", []):
			posts.append_array(g.slice(0, 1))
		posts.sort_custom(func(x, y): return Vector2(x).distance_to(Vector2(u.cell)) < Vector2(y).distance_to(Vector2(u.cell)))
		return [_search(u, posts.slice(0, 1))]
	return [_search(u, [])]


# ================================================================ rounds

## The droids' turn is over, yours begins. Returns a line for the log, or "".
func new_round() -> String:
	note()
	var left: Array = b.fighters(CIS)
	var seen := left.any(func(f): return in_sight(f))
	quiet = 0 if seen or left.is_empty() else quiet + 1
	if b.mission.more_coming() or left.is_empty():
		return ""
	if left.size() <= LAST and not closing and int(b.round_no) > 2:
		closing = true
		b.wits.set_off(true)
		for f in left:
			b._wake_post(f)
		if not seen:
			tell_all()
			return "Last hostiles: attacking"
	if quiet >= QUIET:
		quiet = 0
		# Nobody has seen anybody for a while: the gunship overhead helps out,
		# and a droid that is awake picks up your comms.
		var men: Array = b.alive(REP)
		var near: Dictionary = left[0]
		var best := INF
		for f in left:
			for m in men:
				var d := Vector2(f.cell).distance_to(Vector2(m.cell))
				if d < best:
					best = d
					near = f
		give_away(near)
		if b.wits.all_lurk():
			b.wits.set_off()
		if closing or left.any(func(f): return f.get("awake", true)):
			tell_all()
		return "Gunship: %shostile located" % ("last " if left.size() == 1 else "")
	return ""


## Every droid gets word of where all your men are.
func tell_all() -> void:
	for m in b.alive(REP):
		if not m.get("thing", false):
			hear_of(m)


## A droid nobody saw has moved: your men may have heard it. The mark lies a
## tile or so off, and two close together make one noise.
func moved_unseen(u: Dictionary) -> void:
	var near := INF
	for m in b.alive(REP):
		near = minf(near, Vector2(m.cell).distance_to(Vector2(u.cell)))
	if near > b.air.hear(HEARD):
		return
	for n in noises:
		if Vector2(n.cell).distance_to(Vector2(u.cell)) <= 3.5:
			n.n += 1
			return
	var at: Vector2i = u.cell + Vector2i(randi() % 3 - 1, randi() % 3 - 1)
	noises.append({"cell": Vector2i(clampi(at.x, 0, b.cols - 1), clampi(at.y, 0, b.rows - 1)), "n": 1, "t": u.t})


# ================================================================ the guards' beats

## Where droids stand guard some groups don't stand: with three groups or more
## one of them walks, with five two.
func plan_beats() -> void:
	beats.clear()
	if b.mission.known != "":
		tell_all()        # (they saw you land: they know where to start looking)
		return
	if not b.mission.guards:
		return
	var groups := {}
	for u in b.alive(CIS):
		if u.has("post") and not u.get("turret", false) and not u.t.get("boss", false):
			if not groups.has(u.post):
				groups[u.post] = []
			groups[u.post].append(u)
	# (The ones on the thing the mission is about stay with it.)
	var ids := groups.keys().filter(func(g): return int(g) > 0 or not b.mission.info.has("guard"))
	ids.shuffle()
	var start: Array = b.mission.map.get("start", [])
	var stops := _places().filter(func(c): return start.all(func(s): return Vector2(s).distance_to(Vector2(c)) > BEAT_CLEAR))
	if stops.size() < 3:
		return
	for i in mini(ids.size(), 0 if groups.size() < 3 else (1 if groups.size() < 5 else 2)):
		var way := stops.duplicate()
		way.shuffle()
		var beat := {"stops": way.slice(0, 4), "at": 0, "post": ids[i]}
		beats.append(beat)
		for u in groups[ids[i]]:
			u.beat = beat


## A patrol that hasn't noticed anything goes on its way, all of it at once.
## Returns how long it takes to show.
func walk(first: Dictionary) -> float:
	var beat: Dictionary = first.beat
	var goal: Vector2i = beat.stops[int(beat.at) % (beat.stops as Array).size()]
	var field: Dictionary = b._walk_field([goal])
	if int(field.get(first.cell, 999)) <= 2 or not field.has(first.cell):
		beat.at = int(beat.at) + 1
		goal = beat.stops[int(beat.at) % (beat.stops as Array).size()]
		field = b._walk_field([goal])
	var all: Array = b.alive(CIS).filter(func(o): return int(o.get("post", -2)) == int(beat.post) and o.has("beat"))
	var t := 0.0
	for u in all:
		if int(u.ap) <= 0:
			continue
		var best: Vector2i = u.cell
		var steps: Dictionary = b.reachable(u, BEAT)
		for c in steps:
			if int(field.get(c, 999)) < int(field.get(best, 999)):
				best = c
		if best != u.cell:
			u.strolls = true
			t = maxf(t, b.move_unit(u, best))
			u.erase("strolls")
			if u.hp > 0 and not is_same(u, first) and not in_sight(u):
				moved_unseen(u)
		u.ap = 0
	if all.any(func(u): return u.hp > 0 and b._awake(u)):
		# It walked into you: this turn goes on noticing.
		for u in all:
			u.startled = int(b.round_no)
	return t
