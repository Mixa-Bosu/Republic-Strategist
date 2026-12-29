class_name CrewPass
extends RefCounted
## Who goes first. CrewWalk has a man step aside for whoever comes the other
## way, and that is enough where there's room for two. A doorway or the gap
## between two tables has room for one: left to themselves, two men who meet
## there stand nose to nose for a moment and then walk through each other. So
## whoever is in it, or nearer to it, goes first, and the other waits a step back.
## Two whose ways cross don't bump into each other either: the one who has the
## other on his right slows down.

const BOTH := 0.75            # metres the middle of a man needs from side to side for two to get by
const LOOK := 2.8             # how far ahead he looks for a place like that
const BACK := 1.15            # how far in front of it he waits
const LONG := 7.0             # metres of it he can see down
const ROOM := 1.0             # a wider bit in it, shorter than this, is no place to get by
const LINE := 1.15            # and how far before a stop at the counter
const TIRED := 9.0            # seconds he waits before he's had enough
const AGAIN := 0.15           # metres he walks before that's worked out again
const NEAR := 0.45            # nearer than this to somebody who stands there isn't past him

var crew: CrewWalk
var _narrow := {}             # CrewPaths -> {cell: is there only room for one}
var _seen := {}               # id -> what is ahead of him: {from, inside, points, ways}
var _kept := {}               # id -> [his way, how far along it he was, what was ahead of him there]
var _waits := {}              # id -> seconds he has waited
var _beside := {}             # id -> how far to the side of his way he waits
var _shut := {}               # id -> how often he couldn't get anywhere
var _held_up := {}            # id -> [how often he has been held up just now, when last]
var _bars := {}               # place's name -> the places nobody gets to while a man is there


func _init(w: CrewWalk) -> void:
	crew = w


## Every frame, before any of them takes a step.
func tick() -> void:
	_seen.clear()


# ---------------------------------------------------------------- room for one

func narrow(plan: CrewPaths, p: Vector2) -> bool:
	var known: Dictionary = _narrow.get_or_add(plan, {})
	var c := CrewPaths.cell(p)
	if known.has(c):
		return known[c]
	var least := INF
	for k in 4:
		var d := Vector2.RIGHT.rotated(k * PI / 4.0)
		var free := 0.0
		for s in [1.0, -1.0]:
			var on := 0.0
			while on < BOTH + 0.1 and plan.is_free(p + d * s * (on + 0.1)):
				on += 0.1
			free += on
		least = minf(least, free)
	known[c] = least < BOTH
	return known[c]


## The narrow stretch he's in or coming to, {} if there's none ahead.
func _ahead(m: CrewWalk.Man) -> Dictionary:
	if m.leg != "" or not m.doing in [CrewWalk.WALK, CrewWalk.TURN, CrewWalk.RISE] or m.gone >= m.total - 0.05:
		return {}
	var was: Array = _kept.get(m.id, [])
	if was.is_empty() or m.gone < was[1] or m.gone > was[1] + AGAIN or m.way != was[0]:
		was = [m.way, m.gone, _stretch(crew._plans[m.deck], m.way, m.gone, m.total)]
		_kept[m.id] = was
	if (was[2] as Dictionary).is_empty():
		return {}
	var now: Dictionary = (was[2] as Dictionary).duplicate()
	now.from = maxf(0.0, float(now.from) - (m.gone - float(was[1])))
	now.inside = now.inside or now.from < 0.1
	return now


## The first narrow stretch of a way from `gone` on: {from: how far it is,
## inside: is that where he is now, points, ways}.
func _stretch(plan: CrewPaths, way: PackedVector2Array, gone: float, total: float) -> Dictionary:
	var points := PackedVector2Array()
	var ways := PackedVector2Array()
	var from := 0.0
	var wide := 0.0
	var at := gone
	while at < total and at < gone + (LOOK if points.is_empty() else LOOK + LONG):
		var p := CrewPaths.smooth(way, at, total)
		var tight := narrow(plan, p)
		if tight and points.is_empty():
			from = at - gone
		if not points.is_empty():
			wide = 0.0 if tight else wide + 0.2
			if wide >= ROOM:
				break
		if tight or not points.is_empty():
			points.append(p)
		at += 0.2
	for i in roundi(wide / 0.2):      # (what is left of the wider bit at its end)
		if points.size() > 1:
			points.remove_at(points.size() - 1)
	if points.is_empty():
		return {}
	for i in points.size() - 1:
		ways.append((points[i + 1] - points[i]).normalized())
	var end := gone + from + 0.2 * (points.size() - 1)
	ways.append((CrewPaths.smooth(way, minf(end + 0.2, total), total) - CrewPaths.smooth(way, maxf(end - 0.05, 0.0), total)).normalized())
	var inside := from < 0.1
	var back := 0.2
	while not inside and from + back < ROOM and gone - back > 0.0:      # (or in a wider bit of one)
		inside = narrow(plan, CrewPaths.smooth(way, gone - back, total))
		back += 0.2
	return {"from": from, "inside": inside, "points": points, "ways": ways}


## He wants to get up from the table, and somebody is coming along between the
## benches the other way: he lets him by first. to: where he goes from there.
func let_by(m: CrewWalk.Man, to: Vector3, delta: float) -> bool:
	var plan: CrewPaths = crew._plans[m.deck]
	var up := CrewWalk._flat(CrewBench.beside(CrewWalk._seat_of(m.place), 1.0).origin)
	var way := plan.way(up, CrewWalk._flat(to), [])
	var mine := {} if way.is_empty() else _stretch(plan, way, 0.0, CrewPaths.length(way))
	if not mine.is_empty() and float(_waits.get(m.id, 0.0)) < TIRED:
		for o: CrewWalk.Man in crew.men.values():
			if o == m or o.rig == null or o.deck != m.deck or o.pos().distance_to(m.pos()) > LOOK + LONG:
				continue
			var his := _ahead(o)
			if not his.is_empty() and (his.inside or his.from < 0.8) and _against(mine, his):
				_waits[m.id] = float(_waits.get(m.id, 0.0)) + delta
				return true
	_waits.erase(m.id)
	return false


## How far he may walk on before he has to let somebody through, INF if he
## needn't.
func stop_in(m: CrewWalk.Man, delta: float) -> float:
	var mine := _look(m)
	if not mine.is_empty() and not mine.inside:
		for o: CrewWalk.Man in crew.men.values():
			if o == m or o.rig == null or o.deck != m.deck or o.held or o.pos().distance_to(m.pos()) > LOOK + LONG:
				continue
			var his := _look(o)
			if his.is_empty() or not _against(mine, his) or not _first(o, his, m, mine):
				continue
			_waits[m.id] = float(_waits.get(m.id, 0.0)) + delta
			if _waits[m.id] < TIRED:
				if not _beside.has(m.id):
					_beside[m.id] = _out_of_his_way(m, o, m.gone + maxf(0.0, float(mine.from) - BACK))
				return maxf(0.0, float(mine.from) - BACK)
			return INF
	_waits.erase(m.id)
	_beside.erase(m.id)
	return INF


## While he waits he doesn't stand right in front of it: how far to the right
## of his way he waits.
func beside(m: CrewWalk.Man) -> float:
	return float(_beside.get(m.id, 0.0))


func _out_of_his_way(m: CrewWalk.Man, o: CrewWalk.Man, at: float) -> float:
	var plan: CrewPaths = crew._plans[m.deck]
	var p := CrewPaths.smooth(m.way, at, m.total)
	var dir := (CrewPaths.smooth(m.way, minf(at + 0.25, m.total), m.total) - CrewPaths.smooth(m.way, maxf(at - 0.05, 0.0), m.total)).normalized()
	var right := Vector2(-dir.y, dir.x)
	var best := 0.0
	var clear := -1.0
	for want in [0.0, 0.65, -0.65]:
		var side: float = want * plan.room_beside(p, right * want) if want != 0.0 else 0.0
		var least := INF
		var on := o.gone
		while on < minf(o.total, o.gone + LONG):
			least = minf(least, CrewPaths.smooth(o.way, on, o.total).distance_to(p + right * side))
			on += 0.2
		if least > clear + 0.05:
			clear = least
			best = side
		if clear > 0.8:
			break
	return best


func _look(m: CrewWalk.Man) -> Dictionary:
	if not _seen.has(m.id):
		_seen[m.id] = _ahead(m)
	return _seen[m.id]


## Do they want through the same gap from opposite ends?
func _against(a: Dictionary, b: Dictionary) -> bool:
	for i in a.points.size():
		for j in b.points.size():
			if (a.points[i] as Vector2).distance_squared_to(b.points[j]) < 0.09:
				return (a.ways[i] as Vector2).dot(b.ways[j]) < -0.2
	return false


func _first(o: CrewWalk.Man, his: Dictionary, m: CrewWalk.Man, mine: Dictionary) -> bool:
	if _waits.has(m.id) and not _waits.has(o.id):
		return true           # (he has let him go already: no second thoughts)
	if _waits.has(o.id) and not _waits.has(m.id):
		return his.inside
	if his.inside or absf(float(his.from) - float(mine.from)) > 0.15:
		return his.inside or his.from < mine.from
	return o.id < m.id


## Next in the line at the counter: does he have to wait here? A pace before
## the stop he wants; and if he comes past another one on his way there, before
## that one, till it's free as well.
func in_line(m: CrewWalk.Man) -> bool:
	var stop: Dictionary = m.via[0]
	var left := m.total - m.gone
	var before := LINE
	var on_his_way := {}
	for q in crew.room._dressing.get("mess_line", {}).get("stops", []):
		if q == stop or stop.what == "rifle":
			continue
		var at := LINE
		while at < minf(2.6, m.total) and CrewPaths.smooth(m.way, m.total - at, m.total).distance_to(CrewWalk._flat(q.at)) < 0.7:
			at += 0.1
			before = maxf(before, at)
			on_his_way = q
	if left > before:
		return false
	return crew._stop_taken(m, stop) or not on_his_way.is_empty() and left > before - 0.35 and crew._stop_taken(m, on_his_way)


# ---------------------------------------------------------------- crossing, and standing about

## Will his way cross somebody's who is as good as there, and is it his turn
## to be polite? to: where the other is from him, moving: how he moves.
static func yields(to: Vector2, moving: Vector2, mine: Vector2) -> bool:
	var by := moving - mine
	if moving.length() < 0.3 or by.length() < 0.2:
		return false
	var soon := -to.dot(by) / by.length_squared()
	if soon <= 0.0 or soon > 1.7 or (to + by * soon).length() > 0.62:
		return false
	var right := Vector2(-mine.y, mine.x).dot(to) > 0.0
	if right == (Vector2(-moving.y, moving.x).dot(-to) > 0.0):
		return to.x + to.y * 0.37 > 0.0      # (both have the other on the same side: it's all the same who)
	return right


## The others who are held up right in front of him, for another way round
## them: [where, radius] each.
func in_front(m: CrewWalk.Man) -> Array:
	var out := []
	for o: CrewWalk.Man in crew.men.values():
		if o != m and o.rig != null and o.deck == m.deck and o.doing != CrewWalk.STAY and o.speed < 0.15 and o.pos().distance_to(m.pos()) < 2.5:
			out.append([o.pos(), 0.5])
	return out


## Two who stand nose to nose don't both go round at once, or they do it again:
## one of them gives the other this many seconds.
func after_him(m: CrewWalk.Man) -> float:
	for o: CrewWalk.Man in crew.men.values():
		if o != m and o.rig != null and o.deck == m.deck and o.doing == CrewWalk.WALK and not o.held and o.id < m.id \
				and o.speed < 0.15 and o.stuck > 0.0 and o.pos().distance_to(m.pos()) < 1.1:
			return 1.5
	return 0.0


## He has been held up, and this is the new way he found. If somebody stands
## in that one too he goes somewhere else, and if it's nothing like that and
## the third time now, he squeezes past (true).
func had_enough(m: CrewWalk.Man) -> bool:
	var now := Time.get_ticks_msec()
	var had: Array = _held_up.get(m.id, [0, -100000])
	var n := int(had[0]) + 1 if now - int(had[1]) < 8000 else 1
	_held_up[m.id] = [n, now]
	if n >= 3 or (_through(m, m.way, m.gone, m.gone + 2.5) and not _elsewhere(m)):
		_held_up.erase(m.id)
		return true
	m.stuck = randf_range(-0.8, 0.0)      # (of two who both try, one is quicker)
	return false


## Does this way go through somebody who stands or sits there?
func _through(m: CrewWalk.Man, way: PackedVector2Array, from: float, till: float) -> bool:
	var there := crew._crowd(m).filter(func(e): return (e[0] as Vector2).distance_to(m.pos()) > 0.2)
	var total := CrewPaths.length(way)
	var at := from
	while at < minf(till, total):
		var p := CrewPaths.smooth(way, at, total)
		for e in there:
			if (e[0] as Vector2).distance_to(p) < NEAR:
				return true
		at += 0.2
	return false


## He thinks of something else to do in the room he's in.
func _elsewhere(m: CrewWalk.Man) -> bool:
	if not m.via.is_empty() or m.meal != null or m.job != null or m.rest != null or m.busy or crew.hurt(m.id) or crew._news.get(m.id, false):
		return false
	var some := crew._free_places(m, CrewLife.room_at(m.rig.position)).filter(func(p): return not p.has("jobs") and not CrewWalk.sits_at(p))
	some.shuffle()
	for p in some.slice(0, 4):
		if not _through(m, crew._plans[m.deck].way(m.pos(), CrewWalk._flat(p.at), crew._crowd(m)), 0.0, INF) and crew._divert(m, p):
			return true
	return false


## Can't he get to a place now without walking through somebody? Then it
## waits. (Not for ever: he may be behind a man who has all day.)
func shut_off(m: CrewWalk.Man, to: Dictionary) -> bool:
	var plan: CrewPaths = crew._plans.get(m.deck)
	if plan == null or not to.has("at"):
		return false
	var end := CrewWalk._flat(crew.room._lift_of(m.deck).step) if to.deck != m.deck else (crew._before_seat(plan, to, m) if CrewWalk.sits_at(to) else CrewWalk._flat(to.at))
	if not _through(m, plan.way(m.pos(), end, crew._crowd(m)), 0.0, INF):
		_shut.erase(m.id)
		return false
	_shut[m.id] = int(_shut.get(m.id, 0)) + 1
	return _shut[m.id] < 5


## He stands there now, or sits: whoever was going to walk through that spot
## goes round him.
func settled(m: CrewWalk.Man) -> void:
	for o: CrewWalk.Man in crew.men.values():
		if o == m or o.rig == null or o.deck != m.deck or o.doing != CrewWalk.WALK or o.leg != "" or o.held:
			continue
		var at := o.gone + 0.8
		while at < o.total - 0.6:
			if CrewPaths.smooth(o.way, at, o.total).distance_to(m.pos()) < 0.55:
				crew._think_again(o)
				break
			at += 0.25


## Two places of which only one can be had: a man who sweeps between the tables
## is in the way to the bench behind them.
func bars(a: Dictionary, b: Dictionary) -> bool:
	return _barred(a).has(b.get("name", "")) or _barred(b).has(a.get("name", ""))


func _barred(p: Dictionary) -> Dictionary:
	if not "sweep" in p.get("jobs", []):
		return {}
	if _bars.has(p.name):
		return _bars[p.name]
	var out := {}
	var plan: CrewPaths = crew._plans[p.deck]
	var from := CrewWalk._flat(crew.room._lift_of(p.deck).step)
	var ends := [CrewWalk._flat(p.at), CrewWalk._flat(p.at + (p.work - p.at as Vector3).normalized() * CrewBroom.ON * CrewJob.PUSHES[0])]
	for q in crew.places:
		if q == p or q.room != p.room:
			continue
		var to := crew._before_seat(plan, q) if CrewWalk.sits_at(q) else CrewWalk._flat(q.at)
		var way := plan.way(from, to, ends.map(func(e): return [e, 0.55]))
		var total := CrewPaths.length(way)
		var at := 0.0
		while at <= total and not way.is_empty():
			var on := CrewPaths.smooth(way, at, total)
			if on.distance_to(Geometry2D.get_closest_point_to_segment(on, ends[0], ends[1])) < NEAR:
				out[q.name] = true
				break
			at += 0.15
	_bars[p.name] = out
	return out
