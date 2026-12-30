class_name RunSpade
extends Node3D
## The engineers' spade in Rook's hands. Left mouse swings it, from over his
## right shoulder and back from the left: it goes through a commando's guard, and
## three of them do for it. Right mouse holds the shaft out across him, and a
## blade that comes just then goes no further. It hangs before his eyes, and his hands go where its shaft
## is (RunHands lays them there).

const REACH := 2.05               ## metres, from you to it
const LANDS := 0.27               ## seconds into a swing
const LONG := 0.74                ## all of it
const AGAIN := 0.58               ## the next one can start here
const OPEN := 0.30                ## seconds in which the shaft stops a blade
const SLOW := 0.40                ## seconds until he can hold it out again
const TOP := 0.50                 ## where his right hand is on it, metres up from its middle
const DOWN := 0.05                ## ... and his left

## Where his hands are before his eyes, and which way its flat looks:
## [seconds, right hand, left hand, flat].
const REST := [Vector3(0.185, -0.285, -0.330), Vector3(-0.125, -0.215, -0.560), Vector3(0.15, 0.75, 0.62)]
const ACROSS := [Vector3(0.235, -0.150, -0.440), Vector3(-0.225, -0.030, -0.500), Vector3(0.0, 0.1, 1.0)]
const SWINGS := [
	[[0.00, REST[0], REST[1], REST[2]],
	[0.15, Vector3(0.270, -0.130, -0.300), Vector3(0.235, 0.120, -0.480), Vector3(0.75, 0.15, 0.6)],
	[0.27, Vector3(0.175, -0.150, -0.420), Vector3(-0.075, -0.040, -0.690), Vector3(-0.55, -0.35, -0.75)],
	[0.36, Vector3(0.050, -0.205, -0.420), Vector3(-0.300, -0.200, -0.560), Vector3(-0.85, -0.35, -0.40)],
	[0.74, REST[0], REST[1], REST[2]]],
	[[0.00, REST[0], REST[1], REST[2]],
	[0.15, Vector3(-0.020, -0.215, -0.330), Vector3(-0.320, -0.110, -0.420), Vector3(-0.60, 0.30, 0.70)],
	[0.27, Vector3(0.120, -0.180, -0.420), Vector3(-0.030, -0.060, -0.710), Vector3(0.60, -0.30, -0.75)],
	[0.37, Vector3(0.250, -0.210, -0.360), Vector3(0.190, -0.110, -0.660), Vector3(0.90, -0.30, -0.30)],
	[0.74, REST[0], REST[1], REST[2]]],
]

var part: RunPart
var _n := 0
var _t := -1.0                    # seconds into a swing
var _hold := -1.0                 # ... into holding it out
var _tired := 0.0
var _clock := 0.0
var _since := 9.0
var _r := RangeHands.Spring.new(26.0, 0.82)
var _l := RangeHands.Spring.new(26.0, 0.82)
var _flat := Vector3(0, 0.7, 0.7)
var _it: Node3D


func _init(p: RunPart) -> void:
	part = p
	name = "Spade"
	p.hands.add_child(self)
	_it = RunMineKit.tool_(self, "spade")
	RunHands._shows(self)
	_r.x = REST[0]
	_l.x = REST[1]


func lets_be() -> void:
	_t = -1.0
	_hold = -1.0
	_tired = 0.0


func acts(hits: bool, holds: bool) -> void:
	if holds and _hold < 0.0 and _tired <= 0.0 and (_t < 0.0 or _t > LANDS + 0.10):
		_hold = 0.0
		_t = -1.0
		Sfx.play("armour_move", -9.0, 0.1, 1.1)
	elif hits and _hold < 0.0 and (_t < 0.0 or _t > AGAIN):
		_n = 1 - _n if _since < 1.2 else 0
		_t = 0.0
		part.fists._costs("blow" if part.fists.wind > 0.3 else "hook")
		Voice.grunt("rook", "heave", {"db": -10.0})
		Sfx.play("blade_swing", -11.0, 0.08, 0.55)


## Its edge is there: is the shaft in the way?
func stops(d: RunHunter) -> bool:
	if _hold < 0.0 or _hold > OPEN + RunFists.KINDER * mini(part._downs, 4):
		return false
	var e := part.walk.eye()
	var to := ((d.pos - part.you.pos) * Vector3(1, 0, 1)).normalized()
	if to.dot((-e.basis.z * Vector3(1, 0, 1)).normalized()) < 0.35:
		return false
	Sfx.play("blade_clash", -2.0, 0.06)
	part.bits.shake = maxf(part.bits.shake, 0.4)
	part._punch_v += Vector2(0.3, 1.0)
	var n := part.fx.get_child_count()
	part.fx.sparks(e.origin - e.basis.z * 0.55, -e.basis.z, 12, Color(1.0, 0.8, 0.5), 0.8)
	part.through_fog(n)
	part.fists.knew("block")
	d.thrown(to, 2.6, 0.55)
	if d.duel != null:
		d.duel.shaken(0.25)
	part._note("stopped it")
	return true


func _lands() -> void:
	_since = 0.0
	part._punch_v += Vector2(0.5 if _n == 0 else -0.5, -0.4)
	var e := part.walk.eye()
	var f := (-e.basis.z * Vector3(1, 0, 1)).normalized()
	var best: RunHunter = null
	var least := REACH
	for d in part.droids:
		if d is RunHunter and d.alive():
			var to := (d.pos - part.you.pos) * Vector3(1, 0, 1)
			if to.length() < least and to.normalized().dot(f) > 0.64:
				least = to.length()
				best = d
	if best == null:
		# (into the wall, if there is one so near)
		var m: Dictionary = part.place.meets(e.origin, -e.basis.z, 1.15)
		if m.what != "":
			Sfx.play_from("spade_hit", part.place, m.at, -9.0, 0.1, 1.25)
			part.mud(m.at, 8, 0.5)
			part.you.noise = maxf(part.you.noise, 12.0)
		return
	var way := ((best.pos - part.you.pos) * Vector3(1, 0, 1)).normalized()
	var at := best.pos + Vector3.UP * minf(1.55, best.tall() - 0.2) - way * 0.12
	part.bits.shake = maxf(part.bits.shake, 0.55)
	Sfx.play_from("spade_hit", part.place, at, 4.0, 0.06)
	Sfx.play_from("hit_metal", part.place, at, 1.0, 0.08, 0.7)
	var n := part.fx.get_child_count()
	part.fx.sparks(at, -way, 18, Color(1.0, 0.78, 0.45), 0.9)
	part.through_fog(n)
	part._glows(at - way * 0.2, Color(1.0, 0.75, 0.45), 0.16, 0.14)
	part.you.noise = maxf(part.you.noise, 7.0)
	var side := e.basis.x * (-1.0 if _n == 0 else 1.0)
	best.struck_by("spade", at, (way + side * 0.6).normalized())
	part.fists.knew("open")
	part._note("spade")


func tick(dt: float, up: float) -> void:
	_clock += dt
	_since += dt
	_tired = maxf(0.0, _tired - dt)
	if _t >= 0.0:
		var was := _t
		_t += dt
		if was < LANDS and _t >= LANDS:
			_lands()
		if _t >= LONG:
			_t = -1.0
	if _hold >= 0.0:
		_hold += dt
		if _hold > OPEN + RunFists.KINDER * mini(part._downs, 4) + 0.10:
			_hold = -1.0
			_tired = SLOW
	var to := _where()
	var quick := 0.35 if _t >= 0.0 else 0.6 if _hold >= 0.0 else 1.0
	var off := Vector3(0.0, -0.55, 0.10) * (1.0 - smoothstep(0.0, 1.0, up))
	_r.go((to[0] as Vector3) + off, dt, quick)
	_l.go((to[1] as Vector3) + off, dt, quick)
	_flat = _flat.lerp(to[2], 1.0 - exp(-(30.0 if quick < 1.0 else 10.0) * dt)).normalized()
	_lies()


## Where both hands should be now.
func _where() -> Array:
	var out := [REST[0], REST[1], REST[2]]
	var w := part.walk
	if _t >= 0.0:
		var keys: Array = SWINGS[_n]
		for i in keys.size() - 1:
			if _t <= float(keys[i + 1][0]):
				var k := inverse_lerp(float(keys[i][0]), float(keys[i + 1][0]), _t)
				k = k * k if i == 1 else TrooperRig.ease(k)
				return [(keys[i][1] as Vector3).lerp(keys[i + 1][1], k), (keys[i][2] as Vector3).lerp(keys[i + 1][2], k), (keys[i][3] as Vector3).slerp(keys[i + 1][3], k)]
	if _hold >= 0.0:
		var k := smoothstep(0.0, 0.09, _hold) * (1.0 - smoothstep(OPEN, OPEN + 0.10, _hold))
		for i in 3:
			out[i] = (REST[i] as Vector3).lerp(ACROSS[i], k)
	var run := clampf((w.going - 3.2) / 1.6, 0.0, 1.0) if w.fast > 1.2 else 0.0
	var step := Vector3(sin(w._bob) * 0.010, -absf(sin(w._bob)) * 0.013, 0.0) * minf(w._stride, 1.3) + Vector3(0.0, sin(_clock * 1.7) * 0.005, 0.0)
	out[0] = (out[0] as Vector3) + step + Vector3(-0.02, -0.03, 0.03) * run
	out[1] = (out[1] as Vector3) + step * 1.2 + Vector3(0.02, -0.05 + 0.02 * sin(w._bob), 0.06) * run
	return out


## The shaft goes through both hands, and each lies round it.
func _lies() -> void:
	var r := _r.x
	var l := _l.x
	var down := (l - r).normalized()                  # (towards its blade)
	var z := (_flat - down * _flat.dot(down)).normalized()
	_it.transform = Transform3D(Basis((-down).cross(z), -down, z), r + down * TOP)
	# (the left one slides along it: it's where the shaft is, not where it was told to be)
	l = r + down * (TOP - DOWN)
	for s: String in ["r", "l"]:
		var at := r if s == "r" else l
		var from := RunFists.SHOULDER * Vector3(1.0 if s == "r" else -1.0, 1, 1)
		var f := at - (from + Vector3(0.10 if s == "r" else -0.10, -0.22, 0.05))
		f = (f - down * f.dot(down)).normalized()
		var palm := down.cross(f) if s == "r" else f.cross(down)
		part.hands.bare_at[s] = [at - palm * 0.022, RangeHands._lying(f, palm), 0.86]
