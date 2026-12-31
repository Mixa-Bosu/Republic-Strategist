class_name VetRunCam
extends RefCounted
## The camera behind the pilot's shoulder. The mouse turns it, and at once; it
## goes with him on a spring, comes nearer when there is a wall behind it and
## takes its time going back, changes shoulders to look round the edge he is
## at, and never stands in anything.

const SENS := 0.0021
const UP := 0.62                 # how far it tilts
const DOWN := -1.05
const THICK := 0.17              # as far as it keeps off a wall
const WAYS := [1.0, 0.6, 0.25, -0.2, -0.6, -1.0]   # beside a wall: how far out over his shoulder it may be

var cam: Camera3D
var solids: VetDashSolids
var floor_at := Callable()       ## (x, z) -> how high the ground is: looking up, it doesn't go down into it
var yaw := 0.0                   # 0 looks along -z
var pitch := -0.08
var shake := Transform3D.IDENTITY
var close := 0.0                 ## 1: right at his shoulder, looking down his rifle
var hands := false              ## he is at something with his hands: nearer, with what he works at in the middle
var _hands := 0.0
var _works := 1.0                # the side of the picture it is on, since side_on
var _swing: Variant = null       # the way it turns by itself (side_on), until the mouse wants something else
var _at := Vector3.ZERO          # what it goes round: his shoulders
var _v := Vector3.ZERO
var _to := Vector3.ZERO          # where he was a frame ago
var _side := 1.0                 # which shoulder, -1 to 1
var _off := 0.55
var _far := 2.9
var _lift := 0.0
var _fov := 64.0
var _leant := ""               # what he leaned on last, and how long ago
var _leant_t := 9.0
var _face := Vector3.ZERO        # out of it by this side
var _aside := Vector3.ZERO       # and this far
var _in: VetDashSolids.Box = null     # out of this
var _soft := false               # not all at once
var _clear := 1.0                # how much of the way out over his shoulder is free
var _shut := 0.0                 # how long something has stood between them
var _side_v := 0.0               # ... and how fast each of them goes
var _off_v := 0.0
var _lift_v := 0.0
var _aside_v := Vector3.ZERO
var _best := 1.0                 # beside a wall: so far out over his shoulder (-1 the other one)
var _open := 0.0                 # ... with so much room behind him
var _asked := 1.0
var _seek := 0.0
var _way := 0
var _most := 0.0
var _next := Vector2.ZERO
var _wall := false               # there is one
var _end := Vector3.ZERO


func setup(c: Camera3D, s: VetDashSolids) -> void:
	cam = c
	solids = s


func turn(by: Vector2) -> void:
	if by.length() > 1.5:
		_swing = null
	yaw = wrapf(yaw - by.x * SENS, -PI, PI)
	pitch = clampf(pitch - by.y * SENS, DOWN, UP)


## He kneels down at something, facing `faces` (radians, 0 is +z) at `at`: it
## comes round to where there is room, and one sees what his hands do.
## prefers: 1.0 his right side, -1.0 his left, if both are free.
func side_on(at: Vector3, faces: float, tall := 1.05, prefers := 0.0) -> void:
	var a := at + Vector3.UP * tall
	var best := -9.0
	for off: float in [1.15, -1.15, 0.8, -0.8, 1.6, -1.6, 0.4, -0.4]:
		var y := faces + PI + off
		var f := Vector3(-sin(y), -0.24, -cos(y)).normalized()
		var b := a + Vector3(cos(y), 0, -sin(y)) * 0.5
		var out := solids.ray(a, b, THICK)
		var h := solids.ray(b, b - f * 2.75, THICK)
		var score := (1.0 if h.is_empty() else float(h.t)) * 2.0 + (0.3 if out.is_empty() else 0.0) - absf(absf(off) - 1.15) * 0.35 + 0.35 * cos(y - yaw) + 0.4 * signf(off) * prefers
		if score > best:
			best = score
			_swing = y
			_works = signf(off)


func ahead() -> Vector3:
	return Vector3(-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))


func level() -> Vector3:
	return Vector3(-sin(yaw), 0, -cos(yaw))


func right() -> Vector3:
	return Vector3(cos(yaw), 0, -sin(yaw))


## A hand's x and y as a way over the ground.
func flat(h: Vector2) -> Vector3:
	return (right() * h.x + level() * h.y).limit_length(1.0)


## What he leans on may stand between them for a moment, but the camera is never
## inside it: out by the nearest of its sides or its top, the same one for as
## long as it is in there, and then back slowly. any: nor in anything else, and
## out of that on the side he is on himself.
func _beside(c: Vector3, tag: String, any: bool, dt: float) -> Vector3:
	for e in solids.list:
		var leans := tag != "" and e.tag == tag
		if not leans and not (any and e.shot):
			continue
		var p := e.inv * c
		var h := e.half + Vector3.ONE * THICK
		if absf(p.x) >= h.x or absf(p.y) >= h.y or absf(p.z) >= h.z:
			continue
		if _face == Vector3.ZERO or _in != e and (not leans or _in.tag != tag):
			_in = e
			_soft = not leans
			var least := h.y - p.y
			_face = Vector3.UP
			for i: int in [0, 2]:
				if h[i] - absf(p[i]) < least:
					least = h[i] - absf(p[i])
					_face = Vector3.ZERO
					_face[i] = signf(p[i])
			if not leans:
				var he := e.inv * _at
				least = -INF
				for i in 3:
					if absf(he[i]) - h[i] > least:
						least = absf(he[i]) - h[i]
						_face = Vector3.ZERO
						_face[i] = signf(he[i])
		var i := _face.abs().max_axis_index()
		var q := p
		q[i] = _face[i] * h[i]
		var out: Vector3 = e.xf * q - c
		if _soft:
			out = _aside + (out - _aside).limit_length(8.0 * dt)
		_aside_v = ((out - _aside) / dt).limit_length(6.0) if dt > 0.0 else Vector3.ZERO
		_aside = out
		return c + _aside
	_face = Vector3.ZERO
	var b := _aside_v + _aside * 9.0
	_aside = (_aside + b * dt) * exp(-9.0 * dt)
	_aside_v = b * exp(-9.0 * dt) - _aside * 9.0
	return c + _aside


## From x, going at v, to there: it sets off softly and stops softly (w: how
## fast). [where it is then, how fast it goes]
static func _glide(x: float, v: float, to: float, w: float, dt: float) -> Array:
	var y := x - to
	var b := v + y * w
	var e := exp(-w * dt)
	return [to + (y + b * dt) * e, (v - b * w * dt) * e]


## Which side of him has the more room, the one it is on by preference, and
## before that the one where he stands out past the thing (edge, -1 to 1).
func _roomier(off: float, now: float, skip: String, edge := 0.0) -> float:
	var best := now
	var most := -1.0
	for s: float in [now, -now]:
		var b := _at + right() * s * off
		var h := solids.ray(_at, b, THICK, skip)
		var u := 1.0 if h.is_empty() else float(h.t)
		b = _at.lerp(b, u)
		var g := solids.ray(b, b - level() * 2.4, THICK, skip)
		var score := u * 1.6 + (1.0 if g.is_empty() else float(g.t)) + (0.3 if s == now else 0.0) + 1.5 * edge * s
		if score > most:
			most = score
			best = s
	return best


## As low as it may be there.
func _lowest(p: Vector3) -> float:
	return float(floor_at.call(Vector2(p.x, p.z))) + THICK if floor_at.is_valid() else -INF


## How far back there is room for it, that far out beside him.
func _back(out: float, far: float, skip: String) -> float:
	var b := _at + right() * out
	var h := solids.ray(_at, b, THICK, skip)
	if not h.is_empty():
		b = _at.lerp(b, maxf(0.0, float(h.t) - 0.02 / absf(out)))
	_end = b - ahead() * far
	h = solids.ray(b, _end, THICK, skip)
	return far * (1.0 if h.is_empty() else float(h.t))


## With a wall on that side of him: less far out, or over the other shoulder, so
## that it doesn't stand in the wall. It looks at two of the ways a frame. What
## he is only running past is left to tick.
func _by_wall(side: float, off: float, far: float, skip: String, dt: float) -> float:
	_seek -= dt
	if _asked != side:
		_asked = side
		_best = side
		_way = 0
	elif _way == 0 and _seek > 0.0:
		return _best
	for i in 2:
		var to: float = side * WAYS[_way]
		var room := _back(to * off, far, skip)
		if _way == 0:
			_wall = room < far * 0.95 and (_wall or _shut > 0.3 or solids.inside(_end, THICK - 0.03))
			if not _wall:
				_best = side
				_open = room
				_seek = 0.05
				return side
		# (rather the usual one, and rather the one it has now)
		var score := room - 0.45 * absf(side - to) + (0.25 if to == _best else 0.0)
		if _way == 0 or score > _most:
			_most = score
			_next = Vector2(to, room)
		_way = (_way + 1) % WAYS.size()
	if _way == 0:
		_best = _next.x
		_open = _next.y
	return _best


func snap(m: VetDashMan) -> void:
	_at = m.pos + Vector3.UP * m.tall()
	_v = Vector3.ZERO
	_side = 1.0
	_off = 0.55
	_lift = 0.0
	_face = Vector3.ZERO
	_aside = Vector3.ZERO
	_side_v = 0.0
	_off_v = 0.0
	_lift_v = 0.0
	_aside_v = Vector3.ZERO
	_seek = 0.0
	_way = 0
	_wall = false
	tick(m, 0.0)


## What it goes round follows him on a spring, tighter over the ground than up
## and down. Worked out for the whole frame at once, with him moving evenly
## through it: added up in steps it swung him about in the picture whenever
## one frame took longer than the last (7 pixels for a single late one).
func _spring(to: Vector3, dt: float) -> void:
	if dt > 0.0:
		var w := Vector3(17.0, 9.0, 17.0)
		var pace := (to - _to) / dt
		var behind := pace * 2.0 / w             # (where it ends up if he runs on like that)
		var y := _at - _to + behind
		var dy := _v - pace
		var b := dy + w * y
		var e := Vector3(exp(-w.x * dt), exp(-w.y * dt), exp(-w.z * dt))
		_at = to - behind + (y + b * dt) * e
		_v = pace + (dy - w * b * dt) * e
	_to = to
	if _at.distance_to(to) > 2.5:
		_at = to
		_v = Vector3.ZERO


func tick(m: VetDashMan, dt: float) -> void:
	if _swing != null:
		yaw = lerp_angle(yaw, float(_swing), 1.0 - exp(-3.6 * dt))
		pitch = lerpf(pitch, -0.26, 1.0 - exp(-3.6 * dt))
		if absf(angle_difference(yaw, float(_swing))) < 0.01:
			_swing = null
	var to := m.pos + Vector3.UP * m.tall()
	_spring(to, dt)
	var side := 1.0
	var off := 0.52
	var far := 2.75
	var lift := 0.0
	var skip := ""
	var fov := 62.0 + 7.0 * clampf(m.speed / VetDashMan.RUN, 0.0, 1.0)
	if m.mode in [VetDashMan.COVER, VetDashMan.TAKE] and m.slot.has("out"):
		var out: Vector3 = m.slot.out
		var along: Vector3 = m.slot.along
		var x := right().dot(along)
		var half := float(m.slot.half) + 0.3
		skip = m.cover.id
		# Past the edge he is nearer to.
		if half > 0.55 or absf(m.peek) > 0.2:
			var e := m.peek if absf(m.peek) > 0.1 else clampf(m.u / maxf(half, 0.1), -1.0, 1.0)
			if absf(e * x) > 0.12:
				side = signf(e * x)
			else:
				side = signf(_side) if _side != 0.0 else 1.0
		else:
			side = signf(_side) if absf(_side) > 0.5 else 1.0
		var behind := smoothstep(0.1, 0.75, level().dot(out))          # the thing he leans on is between them
		if behind > 0.25:
			side = _roomier(half + 0.95, signf(_side) if absf(_side) > 0.1 else 1.0, skip, clampf(m.u * x / maxf(float(m.slot.half), 0.1), -1.0, 1.0))
		if m.cover.low:
			lift = 0.72 * behind
			off = lerpf(0.55, 0.62, behind)
			far = lerpf(2.4, 2.9, behind)
		else:
			off = lerpf(0.6, half + 1.0, behind)
			far = lerpf(2.3, 2.5, behind)
		off += absf(m.peek) * 0.22
	elif m.mode in [VetDashMan.PUSH, VetDashMan.PULL]:
		skip = "trolley"
		far = 2.6
		lift = 0.35
		off = 0.75
	elif m.mode in [VetDashMan.THROWN, VetDashMan.ROLL]:
		far = 3.2
		lift = 0.25
	elif m.mode == VetDashMan.DUCK:
		far = 3.1
	elif m.mode == VetDashMan.DEAD:
		far = lerpf(3.2, 4.4, smoothstep(0.0, 2.5, m.t))
		lift = 0.6
		off = 0.2
	_hands = lerpf(_hands, 1.0 if hands else 0.0, 1.0 - exp(-4.0 * dt)) if dt > 0.0 else 0.0
	if hands:
		side = _works
	far = lerpf(far, 1.9, _hands)
	fov = lerpf(fov, 54.0, _hands)
	far = lerpf(far, 1.35, close)
	off = lerpf(off, 0.46, close)
	fov = lerpf(fov, 40.0, close)
	# (what he has just let go of doesn't shove the camera about)
	if skip != "":
		_leant = skip
		_leant_t = 0.0
	else:
		_leant_t += dt
		skip = _leant if _leant_t < 0.7 or _aside.length() > 0.03 else ""
	# (the shoulder it was at behind the pillar it keeps for the next few steps)
	if m.mode == VetDashMan.FREE and _leant_t < 1.6:
		side = signf(_side) if absf(_side) > 0.3 else side
	var walks := m.mode == VetDashMan.FREE and not hands and dt > 0.0
	if walks:
		side = _by_wall(side, off, far, skip, dt)
	if dt > 0.0:
		var g := _glide(_side, _side_v, side, 6.0 if m.mode == VetDashMan.FREE else 9.0, dt)
		_side = g[0]
		_side_v = g[1]
		g = _glide(_off, _off_v, off, 9.0, dt)
		_off = g[0]
		_off_v = g[1]
		g = _glide(_lift, _lift_v, lift, 9.0, dt)
		_lift = g[0]
		_lift_v = g[1]
	else:
		_side = side
	_fov = lerpf(_fov, fov, 1.0 - exp(-4.0 * dt))
	# Out over his shoulder, then back: each as far as there is room.
	var a := _at + Vector3.UP * _lift * 0.5
	var b := a + right() * _side * _off
	var h := solids.ray(a, b, THICK, skip)
	var clear := maxf(0.0, float(h.t)) if not h.is_empty() else 1.0
	_clear = clear if dt <= 0.0 else lerpf(_clear, clear, 1.0 - exp(-(22.0 if clear < _clear else 5.0) * dt))
	var from := b
	b = a.lerp(b, _clear) + Vector3.UP * _lift * 0.5
	# (from just before the wall beside him: one that begins in it isn't stopped by it)
	from = a.lerp(from, maxf(0.0, minf(_clear, clear - 0.02 / maxf(a.distance_to(from), 0.02)))) + Vector3.UP * _lift * 0.5 if walks and clear < 1.0 else b
	var c := from - ahead() * far
	h = solids.ray(from, c, THICK, skip)
	var room := far * (float(h.t) if not h.is_empty() else 1.0)
	var low := _lowest(c)
	if c.y < low and b.y > c.y:
		room = minf(room, far * clampf((b.y - low) / (b.y - c.y), 0.0, 1.0))
	# (on its way to where there is more: until then it slides along the wall)
	var slides := walks and room < _open and (_wall or absf(_side - side) > 0.15)
	if slides:
		room = minf(_open, 1.4 + room * 0.5)                            # (and not too deep into it)
	elif walks and room < far * 0.95:
		_seek = 0.0
	if dt <= 0.0:
		_far = room
	elif room < _far:
		# In front of a wall: at once. Behind a pillar he is only running past:
		# it waits a moment, and then it comes gently.
		_shut += dt
		c = b - ahead() * _far
		var wall := solids.inside(c, 0.05) or c.y < _lowest(c)
		if wall or _shut > 0.3:
			_far = maxf(room, _far - minf((_far - room) * (1.0 - exp(-(24.0 if wall else 9.0) * dt)), (30.0 if wall else 9.0) * dt))
	else:
		_shut = 0.0
		_far = lerpf(_far, room, 1.0 - exp(-4.5 * dt))
	c = _beside(b - ahead() * _far, skip, slides, dt)
	c.y = maxf(c.y, _lowest(c))
	cam.transform = Transform3D(Basis.from_euler(Vector3(pitch, yaw, 0)), c) * shake
	cam.fov = _fov
	# (so near that he would fill the picture: what hangs on his strap goes with him)
	var seen := c.distance_to(_at) > 0.5
	m.rig.visible = seen
	for n: Node3D in [m.sway.pack, m.sway.strap]:
		if n != null:
			n.visible = seen
