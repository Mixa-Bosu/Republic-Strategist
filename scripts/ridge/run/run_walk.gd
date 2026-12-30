class_name RunWalk
extends HubWalk
## You on your feet out there: you run (Shift), get down (Space), drop into a
## trench, climb a ladder, and lean out: when you ask for it (Q and E), and by
## yourself when you take aim beside a corner.

const PACE := 2.7
const RUN := 1.9                 # times that
const CREEP := 0.52
const AIMED := 0.55
const WADES := 0.42              # how much slower he is with water up to his knees
const LOW := 0.98                # your eyes when you're down
const FALLS := 13.0
const LEANS := 0.66              # metres to the side, at the most
const ROLLS := 0.015             # radians: your head stays level, only the rifle tips over
const STEP := 1.0                # metres a step is, walking
const STRIDE := 1.63             # ... and running
const WALL := 1.7                # a corner nearer than this is one to lean round
const STOOPS := 1.30             ## metres from floor to roof: lower than this and you have to be down

signal landed(speed: float)

var land: RunLand
var low := false                 ## down
var runs := false                ## you hold Shift
var aims := false
var held := false                ## somebody else moves you (a ladder)
var lean := 0.0                  ## -1 to 1: out to the left, out to the right
var asks := 0.0                  ## -1 or 1: you hold the key for that
var dip := 0.0                   ## metres your knees give
var up_v := 0.0
var air := false
var tired := 0.0                 ## 1: out of breath, no running until it's gone
var wades := 0.0                 ## how deep he stands in water, metres
var going := 0.0                 ## how fast you are, metres a second
var bumps := 0.0                 ## above 0: the roof is too low for you there, standing up
var _dip_v := 0.0
var _lean_to := 0.0
var _looks := 0.0
var _climb := {}
var _aside := {}                 # a quick step: {way, far, t}
var _tilt := 0.0

const QUICK := 0.30              # seconds it takes


func _init(l: RunLand = null) -> void:
	land = l


func _step(input: Vector2, dt: float) -> bool:
	if held:
		_aside = {}
		return _climbs(dt)
	var right := Vector3(cos(yaw), 0.0, -sin(yaw))
	var want := forward() * input.y + right * input.x
	if want.length() > 1.0:
		want = want.normalized()
	var fleet := runs and not low and not aims and asks == 0.0 and input.y > 0.35 and tired < 1.0
	fast = RUN if fleet else (CREEP if low else 1.0) * (AIMED if aims or absf(lean) > 0.3 else 1.0)
	wades = lerpf(wades, land.water(pos.x, pos.z) if not air and pos.y < land.lie(pos.x, pos.z) + 0.3 else 0.0, 1.0 - exp(-8.0 * dt))
	fast *= 1.0 - WADES * clampf(wades / 0.45, 0.0, 1.0)
	var grip := 9.0 if not air else 1.6
	vel = vel.lerp(want * PACE * fast * land.slow(pos), 1.0 - exp(-grip * dt))
	if not _aside.is_empty():
		_aside.t = float(_aside.t) + dt
		var k := float(_aside.t) / QUICK
		vel = (_aside.way as Vector3) * float(_aside.far) / QUICK * PI * 0.5 * cos(minf(k, 1.0) * PI * 0.5)
		if k >= 1.0:
			_aside = {}
	if vel.length() < 0.01 and want == Vector3.ZERO:
		vel = Vector3.ZERO
	var before := Vector2(pos.x, pos.z)
	var p := resolve(before + Vector2(vel.x, vel.z) * dt)
	bumps = maxf(0.0, bumps - dt)
	if not low and p != before and land.head_room(Vector3(p.x, pos.y, p.y)) < STOOPS and land.head_room(pos) >= STOOPS:
		p = before
		bumps = 0.8
	pos.x = p.x
	pos.z = p.y
	var h := land.stands(p.x, p.y, pos.y)
	if air or pos.y > h + 0.42:
		air = true
		up_v -= FALLS * dt
		pos.y += up_v * dt
		if pos.y <= h:
			pos.y = h
			air = false
			_dip_v -= clampf(-up_v, 0.0, 7.0) * 0.36
			landed.emit(-up_v)
			up_v = 0.0
	else:
		pos.y = lerpf(pos.y, h, 1.0 - exp(-14.0 * dt))
	var moved := p.distance_to(before)
	vel = (Vector3(p.x - before.x, 0.0, p.y - before.y) / maxf(dt, 0.0001)).limit_length(PACE * maxf(fast, 1.0)) if moved > 0.0 else Vector3.ZERO
	going = moved / maxf(dt, 0.0001)
	tired = clampf(tired + dt * (0.085 if fleet and going > 2.0 else -0.16), 0.0, 1.0)
	tall = lerpf(tall, minf(LOW if low else EYE, land.head_room(pos) - 0.11), 1.0 - exp(-11.0 * dt))
	_dip_v += (-dip * 190.0 - _dip_v * 19.0) * dt
	dip += _dip_v * dt
	_tilt = lerpf(_tilt, 0.0, 1.0 - exp(-7.0 * dt))
	_leans(dt)
	var was := floori(_bob / PI)
	if not air:
		_bob += moved / (lerpf(STEP, STRIDE, clampf((going / PACE - 1.0) / (RUN - 1.0), 0.0, 1.0)) * clampf(going / PACE, 0.6, 1.0) * (0.85 if low else 1.0)) * PI
	_stride = lerpf(_stride, clampf(going / PACE, 0.0, 1.7), 1.0 - exp(-8.0 * dt))
	return floori(_bob / PI) != was and going > 0.4 and not air


## A quick step that way, so many metres.
func steps_aside(way: Vector3, far: float) -> void:
	_aside = {"way": (way * Vector3(1, 0, 1)).normalized(), "far": far, "t": 0.0}
	_dip_v -= 0.9
	_tilt = -way.dot(Vector3(cos(yaw), 0.0, -sin(yaw))) * 0.075


## Is there room to get up here?
func can_stand() -> bool:
	return land.head_room(pos) >= STOOPS


func resolve(p: Vector2) -> Vector2:
	for c: Array in circles:
		var d: Vector2 = p - c[0]
		var r: float = float(c[1]) + BODY
		if d.length() < r:
			p = c[0] + (d.normalized() if d.length() > 0.0001 else Vector2(0, 1)) * r
	return land.keep_out(p, BODY, pos.y)


# ---------------------------------------------------------------- round a corner

## Aiming at a wall right before you with a clear way beside it: your head and
## your rifle go out to that side.
func _leans(dt: float) -> void:
	_looks -= dt
	if air:
		_lean_to = 0.0
	elif asks != 0.0:
		if _looks <= 0.0 or signf(_lean_to) != asks:
			_looks = 0.06
			_lean_to = asks * _room(asks)
	elif not aims:
		_lean_to = 0.0
	elif _looks <= 0.0:
		_looks = 0.06
		var from := pos + Vector3.UP * tall
		var way := -Basis.from_euler(Vector3(pitch * 0.5, yaw, 0.0)).z
		var right := Vector3(cos(yaw), 0.0, -sin(yaw))
		var here := _free(from, way)
		if here < WALL:
			var best := 0.0
			var most := here + 2.6
			for k: float in [0.45, 0.72, 1.0]:
				for s: float in [1.0, -1.0]:
					var beside := from + right * s * k * LEANS
					if not land.sees(from, beside + right * s * 0.08):
						continue
					var far := _free(beside + right * s * 0.06, way)
					if far > most:
						most = far
						best = s * minf(1.0, k + 0.12)
				if best != 0.0:
					break
			_lean_to = best
		elif absf(_lean_to) > 0.2:
			# (it stays out for as long as there's a wall where he stands)
			_lean_to = 0.0
	lean = lerpf(lean, _lean_to, 1.0 - exp(-9.0 * dt))


## How far out your head can go on that side.
func _room(s: float) -> float:
	var from := pos + Vector3.UP * tall
	var right := Vector3(cos(yaw), 0.0, -sin(yaw))
	for k: float in [1.0, 0.8, 0.6, 0.4, 0.2]:
		if land.sees(from, from + right * s * (k * LEANS + 0.14)):
			return k
	return 0.0


func _free(from: Vector3, way: Vector3) -> float:
	var g := land.earth(from, way, 14.0)
	var h := land.solids.ray(from, from + way * g, 0.04)
	return g if h.is_empty() else float(h.t) * g


# ---------------------------------------------------------------- a ladder

## Up (or down) that one.
func climb(l: Dictionary, up := true) -> void:
	held = true
	var a: Vector3 = l.foot
	var b: Vector3 = l.top
	_climb = {"t": 0.0, "from": pos, "a": a if up else b, "b": b if up else a, "yaw": atan2(-(l.out as Vector2).x, -(l.out as Vector2).y), "secs": 1.9, "up": up}
	vel = Vector3.ZERO
	low = false


func _climbs(dt: float) -> bool:
	if _climb.is_empty():
		# (he has his hands full: he stands where he is)
		vel = Vector3.ZERO
		going = 0.0
		lean = lerpf(lean, 0.0, 1.0 - exp(-8.0 * dt))
		return false
	var c := _climb
	var was := float(c.t)
	c.t = was + dt
	var k := clampf(float(c.t) / float(c.secs), 0.0, 1.0)
	var a: Vector3 = c.a
	var b: Vector3 = c.b
	var y0 := (c.from as Vector3).lerp(a, smoothstep(0.0, 0.18, k))
	# (rung by rung, then over the top)
	var rungs := smoothstep(0.12, 0.84, k)
	rungs = (floorf(rungs * 4.0) + smoothstep(0.15, 0.85, fmod(rungs * 4.0, 1.0))) / 4.0 if rungs < 1.0 else 1.0
	pos.y = lerpf(y0.y, b.y, rungs)
	var over := smoothstep(0.66, 1.0, k)
	pos.x = lerpf(y0.x, b.x, over)
	pos.z = lerpf(y0.z, b.z, over)
	yaw = lerp_angle(yaw, float(c.yaw), 1.0 - exp(-7.0 * dt))
	tall = lerpf(tall, EYE, 1.0 - exp(-8.0 * dt))
	lean = lerpf(lean, 0.0, 1.0 - exp(-8.0 * dt))
	dip = lerpf(dip, -0.04 * sin(rungs * TAU * 4.0), 1.0 - exp(-12.0 * dt))
	if k >= 1.0:
		held = false
		_climb = {}
		air = false
		up_v = 0.0
	return floori(was / 0.36) != floori(float(c.t) / 0.36)


# ---------------------------------------------------------------- your eyes

func eye() -> Transform3D:
	var right := Vector3(cos(yaw), 0.0, -sin(yaw))
	var run := clampf((_stride - 1.0) / 0.7, 0.0, 1.0)
	var bob := absf(sin(_bob)) * lerpf(0.022, 0.026, run) * _stride - 0.012 * _stride
	var sway := right * sin(_bob) * lerpf(0.010, 0.012, run) * _stride
	var roll := -lean * ROLLS + sin(_bob) * 0.004 * run + _tilt
	return Transform3D(Basis.from_euler(Vector3(pitch, yaw, roll)), pos + Vector3(0.0, tall + bob + dip - absf(lean) * 0.05, 0.0) + sway + right * lean * LEANS)
