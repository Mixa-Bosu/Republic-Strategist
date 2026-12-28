class_name SoiMate
extends RefCounted
## The second of the two in the fort: he goes where you went, a few steps
## behind, low when you are low, and gets out of your way when you turn round.
## No droid takes any notice of him: it is you who is watched.

const NEAR := 3.1                ## metres of your track he leaves between you
const FAR := 4.3
const LOST := 7.5                ## further than this and he runs, however it looks
const ROOM := 0.95               ## this close to you is in your way

var man: SoiMan
var you: SoiMan
var ways: SoiWays
var must_low := Callable()       ## (Vector3) -> bool: something right over his head there
var trail: Array = []            ## where you were, the oldest first
var calm := false                ## (a small deck: he walks about it, he doesn't chase anybody)
var wait_at: Variant = null      ## somewhere he waits by himself (a hatch he keeps watch at)
var _goes := false
var _aside := Vector3.ZERO
var _aside_for := 0.0
var _path: Array = []
var _path_for := 0.0
var _sees_in := 0.0


func setup(m: SoiMan, y: SoiMan, w: SoiWays) -> SoiMate:
	man = m
	you = y
	ways = w
	trail = [m.pos, y.pos]
	return self


## How far it is to you along your own track.
func gap() -> float:
	var d := man.pos.distance_to(trail[0]) if not trail.is_empty() else 0.0
	for i in trail.size() - 1:
		d += (trail[i] as Vector3).distance_to(trail[i + 1])
	return d + ((trail[-1] as Vector3).distance_to(you.pos) if not trail.is_empty() else man.pos.distance_to(you.pos))


func tick(dt: float) -> void:
	if trail.is_empty() or (trail[-1] as Vector3).distance_to(you.pos) > 0.45:
		trail.append(you.pos)
	while trail.size() > 1 and _flat(trail[0], man.pos) < 0.4:
		trail.pop_front()
	# (he needn't have stood on every one of them: the furthest he can walk straight to)
	_sees_in -= dt
	if _sees_in <= 0.0 and trail.size() > 2:
		_sees_in = 0.2
		for j in range(mini(7, trail.size() - 1), 0, -1):
			if _flat(trail[j], man.pos) < 3.8 and ways.clear(man.pos, trail[j]):
				trail = trail.slice(j)
				break
	if man.busy():
		man.want = Vector3.ZERO
		man.tick(dt)
		return
	man.must_crouch = must_low.is_valid() and bool(must_low.call(man.pos))
	var far := gap()
	var off := _flat(man.pos, you.pos)
	# (he gets up when you do, not in the same moment)
	if man.crouched != you.is_low() and far < LOST - 1.0 and (randf() < dt * 5.0 or far > 6.0):
		man.crouched = you.is_low()
	man.sprint = far > (7.0 if you.crouched else 5.6)
	if far > LOST and not man.must_crouch:
		man.crouched = false
	man.catches = lerpf(1.0, 1.24, smoothstep(FAR, FAR + 1.4, far))
	if calm:
		man.sprint = false
		man.catches = 1.0
	_aside_for -= dt
	if wait_at is Vector3:
		_walk_to(wait_at, dt)
	elif off < ROOM and you.want.length() > 0.2 and (man.pos - you.pos).normalized().dot(you.want.normalized()) > 0.2:
		# You come back his way: he steps out of it, to the side he has room on.
		if _aside_for <= 0.0:
			var side := Vector3(-you.want.z, 0, you.want.x).normalized()
			if side.dot(man.pos - you.pos) < 0.0:
				side = -side
			_aside = side
			for s: Vector3 in [side, -side, you.want.normalized()]:
				if ways.open_at(man.pos + s * 1.0):
					_aside = s
					break
			_aside_for = 0.55
		man.want = _aside
		_goes = false
	elif _aside_for > 0.0:
		man.want = _aside
	else:
		# Off again when you have a few steps on him, and up to where he was behind you.
		if _goes and (far < NEAR or off < 1.6 and far < 5.0):
			_goes = false
		elif not _goes and far > FAR:
			_goes = true
		if _goes and not trail.is_empty():
			var to: Vector3 = trail[0] if _flat(trail[0], man.pos) > 0.9 or trail.size() == 1 else trail[1]
			# (round the corner you went round, not through it)
			if not ways.clear(man.pos, to):
				_path_for -= dt
				if _path_for <= 0.0 or _path.is_empty():
					_path_for = 0.5
					_path = ways.way(man.pos, trail[mini(2, trail.size() - 1)])
				while _path.size() > 1 and _flat(_path[0], man.pos) < 0.3:
					_path.pop_front()
				# (as near to that bit of your track as he gets, close by a wall: on to
				# the next bit, or he stood there for good)
				if trail.size() > 1 and (_path.is_empty() or _path.size() == 1 and _flat(_path[0], man.pos) < 0.3):
					trail = trail.slice(mini(2, trail.size() - 1))
					_path = []
				if not _path.is_empty():
					to = _path[0]
			var d := Vector3(to.x - man.pos.x, 0, to.z - man.pos.z)
			man.want = d.normalized() * clampf((far - NEAR + 0.25) / 0.8, 0.45, 1.0)
		else:
			man.want = Vector3.ZERO
	man.turn_to = null
	if man.foe != null:
		man.turn_to = man.foe
	elif man.want == Vector3.ZERO and off > 0.6:
		# (he watches your back, not you)
		man.turn_to = man.pos + (man.pos - you.pos).rotated(Vector3.UP, 1.9)
	man.tick(dt)


func _walk_to(p: Vector3, dt: float) -> void:
	_path_for -= dt
	if _path_for <= 0.0:
		_path_for = 0.8
		_path = ways.way(man.pos, p)
	while not _path.is_empty() and _flat(_path[0], man.pos) < 0.3:
		_path.pop_front()
	if _path.is_empty():
		man.want = Vector3.ZERO
		return
	var d := Vector3(_path[0].x - man.pos.x, 0, _path[0].z - man.pos.z)
	var most := 1.0
	if calm:
		# (a few steps he walks, across the deck he jogs)
		most = 0.58 if d.length() < 3.4 and _path.size() == 1 and man._gait != "jog" else 0.92
	man.want = d.normalized() * minf(most, clampf(d.length() / (1.3 if calm else 0.6) if _path.size() == 1 else 1.0, 0.3, 1.0))


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
