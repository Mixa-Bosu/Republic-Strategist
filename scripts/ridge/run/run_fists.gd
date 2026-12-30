class_name RunFists
extends RefCounted
## What Rook does with his bare hands when the rifle is gone, against somebody
## who knows how to use a blade (RunDuel).
##
##   Left mouse          a blow, one hand after the other; held down he winds
##                       up for a heavy one that goes through its guard
##   Right mouse         he holds out a hand: at the right moment he has it by
##                       the arm with the blade. Then left mouse hits it, right
##                       mouse throws it (into the wall, if there is one)
##   Shift and a way     a quick step aside or back
##   E, from behind      he pulls it down before it knows he's there
##
## All of it costs breath (`wind`): with none left his blows are weak, his
## hands sink, and he can't get out of the way.
## With a spade in them (RunSpade) his blows weigh more.
##
## It only says where his hands are, before his eyes; RunHands lays them there.

const REACH := 1.75               ## metres, from you to it
const LANDS := 0.12               ## seconds into a blow
const LONG := 0.40                ## all of it
const AGAIN := 0.27               ## the next one can start here
const WINDS := 0.42               ## seconds until a heavy one is ready
const HEAVY := {"lands": 0.15, "long": 0.62, "again": 0.50}
const OPEN := 0.24                ## seconds in which a hand held out catches a blade
const KINDER := 0.035             ## ... and so much longer each time he has gone down here
const SLOW := 0.62                ## seconds until he can hold it out again
const HOLDS := 1.30               ## seconds he can keep hold of it
const HITS := 2                   ## blows he gets in meanwhile
const THROWS := 0.30              ## seconds a throw takes
const PULL := 1.15                ## seconds, from behind
const STEP := 1.45                ## metres, a quick step
const FAR := 6.0                  ## metres: with one of them this near he fights, and Shift is that step
const COSTS := {"blow": 0.10, "hook": 0.15, "heavy": 0.24, "step": 0.20, "catch": 0.06}
const BREATH := 0.30              ## a second, that he gets back
const DAZED := 0.55               ## seconds, after a kick

## Before his eyes: where a fist is, where its knuckles point, and its palm.
const GUARD := {
	"r": [Vector3(0.175, -0.205, -0.43), Vector3(-0.20, 0.62, -0.76), Vector3(-0.92, -0.18, 0.10)],
	"l": [Vector3(-0.155, -0.165, -0.51), Vector3(0.22, 0.60, -0.78), Vector3(0.92, -0.18, 0.10)],
}
const SHOULDER := Vector3(0.185, -0.36, -0.17)

## What he has done often enough not to be told any more: name -> times.
static var knows := {}

var part: RunPart
var up := false                   ## his fists are up (no rifle)
var spade: RunSpade               ## what he has in them, if he found one
var grips := Callable()           ## (side) -> [at, fingers, palm, curl]: somebody else says what they hold
var wind := 1.0                   ## his breath
var caught := 0                   ## how often he has got hold of a blade arm
var _k := 0.0                     # 1: up before his eyes
var _blow := {}                   # {side, t, hit, kind, lands, long}
var _n := 0
var _since := 9.0                 # since the last blow
var _winds := -1.0                # seconds he has wound up for
var _hold := -1.0                 # seconds into holding out a hand
var _tired := 0.0
var _rests := 0.0                 # until he gets breath back
var _dazed := 0.0
var _ran := false                 # Shift was down in the last frame
var _pant := 0.0
var _has: RunHunter               # the one he has by the arm, or by the head
var _has_t := -1.0
var _hits := 0                    # blows since he has it
var _elbow := -1.0
var _throws := -1.0
var _pulls := false
var _side := 1.0
var _at := {"r": RangeHands.Spring.new(24.0, 0.80), "l": RangeHands.Spring.new(24.0, 0.80)}
var _lies := {"r": Quaternion.IDENTITY, "l": Quaternion.IDENTITY}
var _curl := {"r": 1.0, "l": 1.0}
var _t := 0.0


func _init(p: RunPart) -> void:
	part = p


func reset() -> void:
	up = part.rifle == "" and up
	_blow = {}
	_winds = -1.0
	_hold = -1.0
	_lets_go()
	_tired = 0.0
	_dazed = 0.0
	_since = 9.0
	_k = 0.0
	wind = 1.0
	caught = 0
	if spade != null:
		spade.lets_be()
	part.hands.bare = up


## Rifle gone: his fists come up.
func raise() -> void:
	up = true
	part.hands.bare = true
	for g: Dictionary in part.hands._guns.values():
		(g.node as Node3D).visible = false


func lower() -> void:
	up = false
	part.hands.bare = false


func busy() -> bool:
	return _has != null


## A spade in his hands from now on, or not any more.
func takes_spade(yes := true) -> void:
	if yes == (spade != null):
		return
	if yes:
		spade = RunSpade.new(part)
	else:
		spade.queue_free()
		spade = null


# ================================================================ what he does

## hits, holds: pressed this very frame. h: all his keys.
func acts(h: Dictionary, hits: bool, holds: bool, dt: float) -> void:
	_tired = maxf(0.0, _tired - dt)
	var ran := bool(h.get("run", false))
	var fresh := ran and not _ran
	_ran = ran
	if _has != null:
		_with_hold(h, hits, holds)
		return
	if _dazed > 0.0:
		_winds = -1.0
		return
	if fresh and _steps_aside(h.get("move", Vector2.ZERO)):
		return
	if spade != null:
		spade.acts(hits, holds)
		return
	if holds and _hold < 0.0 and _tired <= 0.0 and (_blow.is_empty() or float(_blow.t) > float(_blow.lands)):
		_hold = 0.0
		_blow = {}
		_winds = -1.0
		_costs("catch")
		Sfx.play("armour_move", -10.0, 0.1, 1.2)
		return
	if _hold >= 0.0:
		return
	if hits and _winds < 0.0 and (_blow.is_empty() or float(_blow.t) > float(_blow.again)):
		_n = _n + 1 if _since < 0.9 else 0
		var kind: String = ["jab", "cross", "hook"][_n % 3]
		_strikes(kind, "r" if _n % 3 == 1 else "l")
	elif bool(h.get("fire", false)) and (_blow.is_empty() or float(_blow.t) > float(_blow.again)):
		# (he keeps it down: his right goes back)
		if _winds < 0.0:
			Sfx.play("armour_move", -14.0, 0.1, 0.85)
		_winds = maxf(_winds, 0.0) + dt
	elif _winds >= 0.0:
		if _winds >= WINDS and wind > 0.05:
			_strikes("heavy", "r")
		_winds = -1.0


func _strikes(kind: String, side: String) -> void:
	var heavy := kind == "heavy"
	var slow := 1.0 + 0.35 * clampf(1.0 - wind / 0.25, 0.0, 1.0)
	_blow = {"side": side, "t": 0.0, "hit": false, "kind": kind, "lands": (HEAVY.lands if heavy else LANDS) * slow, "long": (HEAVY.long if heavy else LONG) * slow, "again": (HEAVY.again if heavy else AGAIN) * slow}
	_costs(kind if kind in ["hook", "heavy"] else "blow")
	Voice.grunt("rook", "heave", {"db": -13.0 if not heavy else -7.0})
	Sfx.play("blade_swing", -17.0 if not heavy else -12.0, 0.1, 0.7 if not heavy else 0.55)


func _costs(what: String) -> void:
	wind = maxf(0.0, wind - float(COSTS[what]))
	_rests = 0.55


## One of them near enough to fight?
func near() -> bool:
	return part.droids.any(func(d: RunDroid) -> bool: return d is RunHunter and d.alive() and d.mode in [RunHunter.HUNTS, RunHunter.CUTS, RunHunter.DUELS, RunDroid.REELS] and d.far() < FAR)


func _steps_aside(move: Vector2) -> bool:
	if move.length() < 0.3 or move.y > absf(move.x) + 0.1 or not near() or part.walk.low or part.walk.air:
		return false
	if wind < 0.08:
		return true
	_costs("step")
	knew("step")
	_blow = {}
	_winds = -1.0
	_hold = -1.0
	var right := Vector3(cos(part.walk.yaw), 0, -sin(part.walk.yaw))
	part.walk.steps_aside((part.walk.forward() * minf(move.y, 0.0) + right * move.x).normalized(), STEP)
	Sfx.play("boots_land", -13.0, 0.1, 1.15)
	Sfx.play("armour_move", -9.0, 0.1, 1.1)
	return true


## Whom a blow would reach: right before him, and near.
func _before() -> RunHunter:
	var e := part.walk.eye()
	var best: RunHunter = null
	var least := REACH
	for d in part.droids:
		if not (d is RunHunter) or not d.alive():
			continue
		var to := (d.pos - part.you.pos) * Vector3(1, 0, 1)
		var f := -e.basis.z * Vector3(1, 0, 1)
		if to.length() < least and to.normalized().dot(f.normalized()) > 0.72:
			least = to.length()
			best = d
	return best


## One he could pull down now: its back to him, and it knows nothing.
func from_behind() -> RunHunter:
	if not up or _has != null or spade != null:
		return null
	var d := _before()
	if d == null or not d.unaware() and not d.sleeps:
		return null
	var to := (part.you.pos - d.pos) * Vector3(1, 0, 1)
	return d if absf(angle_difference(d.yaw, atan2(to.x, to.z))) > 1.75 else null


func pull_down() -> void:
	var d := from_behind()
	if d == null:
		return
	_has = d
	_has_t = 0.0
	_pulls = true
	_blow = {}
	_winds = -1.0
	_hold = -1.0
	d.held()
	part.walk.held = true
	part.walk._climb = {}
	Sfx.play("armour_move", -6.0, 0.1, 0.9)
	Voice.grunt("rook", "heave", {"db": -9.0})
	part._note("pulls one down")


## Its edge is there: has he got the arm? (Then it doesn't touch him.)
func catches(d: RunHunter) -> bool:
	if not up or d.duels() and not bool(d.duel.move.catch):
		return false
	if spade != null:
		return spade.stops(d)
	if _hold < 0.0 or _hold > OPEN + KINDER * mini(part._downs, 4):
		return false
	var e := part.walk.eye()
	var to := (d.pos - part.you.pos) * Vector3(1, 0, 1)
	if to.normalized().dot((-e.basis.z * Vector3(1, 0, 1)).normalized()) < 0.35:
		return false
	_has = d
	_has_t = 0.0
	_hits = 0
	_elbow = -1.0
	_throws = -1.0
	_pulls = false
	_hold = -1.0
	caught += 1
	knew("catch")
	d.held()
	# to the side where there's something near for it to hit
	var right := Vector3(cos(part.walk.yaw), 0, -sin(part.walk.yaw))
	var free := func(s: float) -> float: return float(part.place.meets(d.pos + Vector3.UP, right * s, 4.0).far)
	var r: float = free.call(1.0)
	var l: float = free.call(-1.0)
	_side = 1.0 if (r < l and r > 0.5) or l <= 0.5 else -1.0
	Sfx.play("blade_clash", -4.0, 0.06)
	part.bits.shake = maxf(part.bits.shake, 0.35)
	part._punch_v += Vector2(0.4 * _side, 0.8)
	part._note("caught it")
	return true


## A boot in his chest: he goes back, and his hands are down for a moment.
func shoved(way: Vector3) -> void:
	_dazed = DAZED
	_blow = {}
	_winds = -1.0
	_hold = -1.0
	wind = maxf(0.0, wind - 0.2)
	_rests = 0.6
	part.walk.steps_aside(way, 1.25)
	part._punch_v += Vector2(0.0, 1.4)


## He has it by the arm: what he does with that.
func _with_hold(h: Dictionary, hits: bool, throws: bool) -> void:
	if _pulls or _throws >= 0.0:
		return
	var move: Vector2 = h.get("move", Vector2.ZERO)
	if hits and _hits < HITS and (_elbow < 0.0 or _elbow > 0.24) and _has_t > 0.14:
		_hits += 1
		_elbow = 0.0
		_costs("blow")
		Voice.grunt("rook", "heave", {"db": -10.0})
		knew("elbow")
	elif throws and _has_t > 0.2:
		if absf(move.x) > 0.4:
			_side = signf(move.x)
		_throws = 0.0
		knew("throw")
		Voice.grunt("rook", "heave", {"db": -6.0})


# ================================================================ what he learns

func knew(what: String) -> void:
	knows[what] = int(knows.get(what, 0)) + 1


## The key and the words for what would help him now, until he has done it
## twice.
func hint() -> Array:
	if not up or not part.alive_now():
		return []
	if _has != null and not _pulls and _throws < 0.0:
		if _hits < HITS and int(knows.get("elbow", 0)) < 3:
			return ["Click", "Hit it"]
		return ["Right click", "Throw it"] if int(knows.get("throw", 0)) < 3 else []
	for d in part.droids:
		if not (d is RunHunter) or not d.alive() or (d as RunHunter).duel == null or d.far() > 3.4:
			continue
		var f: RunDuel = (d as RunHunter).duel
		if d.mode == RunHunter.CUTS and not f.move.is_empty() and f.lands_in() > 0.0:
			if bool(f.move.catch):
				var what := "catch" if spade == null else "block"
				if int(knows.get(what, 0)) < 2 and f.lands_in() < 0.34:
					return ["Right click", "Catch its arm" if spade == null else "Block"]
				return []
			return ["Shift + A or D", "Step aside"] if int(knows.get("step", 0)) < 2 else []
		if f.is_open() and int(knows.get("open", 0)) < 4:
			return ["Click", "Hit it"]
		if int(knows.get("guarded", 0)) > 1 and int(knows.get("heavy", 0)) < 2:
			return ["Hold click", "Break its guard"]
	return []


# ================================================================ a frame of it

func tick(dt: float) -> void:
	_t += dt
	_since += dt
	_dazed = maxf(0.0, _dazed - dt)
	_rests -= dt
	if _rests <= 0.0:
		wind = minf(1.0, wind + BREATH * dt * (0.6 if part.walk.fast > 1.2 else 1.0))
	_pants(dt)
	_k = move_toward(_k, 1.0 if up and not part._busy else 0.0, dt / 0.35)
	if not _blow.is_empty():
		var was: float = _blow.t
		_blow.t = was + dt
		if was < float(_blow.lands) and float(_blow.t) >= float(_blow.lands):
			_lands()
		if float(_blow.t) >= float(_blow.long):
			_blow = {}
	if _hold >= 0.0:
		_hold += dt
		if _hold > OPEN + KINDER * mini(part._downs, 4) + 0.10:
			_hold = -1.0
			_tired = SLOW - OPEN
	if _has != null:
		_with_it(dt)
	if spade != null:
		spade.visible = _k > 0.02
		if up or _k > 0.0:
			spade.tick(dt, _k)
	elif up or _k > 0.0:
		_hands_go(dt)


## Short of breath one hears it.
func _pants(dt: float) -> void:
	_pant -= dt
	if up and wind < 0.38 and _pant <= 0.0:
		_pant = lerpf(0.9, 1.6, wind / 0.38)
		Voice.grunt("rook", "sigh", {"db": -11.0})


func _lands() -> void:
	_since = 0.0
	var d := _before()
	var heavy: bool = _blow.kind in ["hook", "heavy"]
	part._punch_v += Vector2((-0.35 if _blow.side == "r" else 0.35) * (1.7 if heavy else 1.0), -0.25)
	if d == null:
		return
	_blow.hit = true
	var way := ((d.pos - part.you.pos) * Vector3(1, 0, 1)).normalized()
	var at := d.pos + Vector3.UP * (1.62 if not heavy else 1.5) - way * 0.14
	var kind: String = _blow.kind
	if wind <= 0.02 and kind != "jab":
		kind = "jab"
	var came := d.struck_by(kind, at, way)
	if came == "guard":
		# (steel: it jars his arm, and he is slower with the next one)
		knew("guarded")
		_blow.again = float(_blow.again) + 0.16
		part.bits.shake = maxf(part.bits.shake, 0.2)
		part._punch_v += Vector2(0.5 if _blow.side == "r" else -0.5, 0.3)
		part.you.noise = maxf(part.you.noise, 5.0)
		return
	knew("heavy" if _blow.kind == "heavy" else "open")
	_thuds(at, way, heavy)


func _thuds(at: Vector3, way: Vector3, heavy: bool) -> void:
	part.bits.shake = maxf(part.bits.shake, 0.34 if heavy else 0.24)
	Sfx.play_from("hit_metal", part.place, at, 2.0, 0.08, 0.72)
	Sfx.play("hit_armour", -8.0, 0.1, 1.15)
	var n := part.fx.get_child_count()
	part.fx.sparks(at, -way, 7 if not heavy else 14, Color(1.0, 0.78, 0.45), 0.7)
	part.through_fog(n)
	part._glows(at - way * 0.2, Color(1.0, 0.75, 0.45), 0.12, 0.12)
	part.you.noise = maxf(part.you.noise, 5.0)


## He has it by the arm or by the head.
func _with_it(dt: float) -> void:
	var was := _has_t
	_has_t += dt
	var d := _has
	if not d.alive() or d.mode != RunHunter.HELD:
		_lets_go()
		return
	var to_it := d.pos - part.you.pos
	if _has_t < 0.4:
		var k := 1.0 - exp(-10.0 * dt)
		part.walk.yaw = lerp_angle(part.walk.yaw, atan2(-to_it.x, -to_it.z), k)
		part.walk.pitch = lerpf(part.walk.pitch, -0.05, k)
	var fwd := Vector3(-sin(part.walk.yaw), 0, -cos(part.walk.yaw))
	var right := Vector3(cos(part.walk.yaw), 0, -sin(part.walk.yaw))
	if _pulls:
		# Up against its back, a jerk, and down.
		var to := part.you.pos + fwd * lerpf(0.95, 0.62, smoothstep(0.0, 0.3, _has_t))
		d.stays_at(to, atan2(fwd.x, fwd.z), dt)
		if was < 0.42 and _has_t >= 0.42:
			Sfx.play_from("hit_metal", part.place, d.pos + Vector3.UP * 1.6, -5.0, 0.1, 0.6)
			part._punch_v += Vector2(0.9, 0.6)
			part.bits.shake = maxf(part.bits.shake, 0.3)
		if _has_t >= PULL * 0.72:
			d.twisted_off((-fwd + right * 0.35).normalized())
			part._punch_v += Vector2(-0.6, -1.6)
			_lets_go()
		return
	# (it pulls: they both sway with it)
	var pull := right * 0.05 * sin(_has_t * 9.0) + fwd * 0.03 * sin(_has_t * 6.3)
	d.stays_at(part.you.pos + fwd * 0.92 + pull + right * _side * 0.40 * smoothstep(0.0, THROWS, _throws), atan2(-fwd.x, -fwd.z), dt)
	if _throws < 0.0:
		part.bits.shake = maxf(part.bits.shake, 0.05 + 0.08 * _has_t)
		if _elbow >= 0.0:
			var e := _elbow
			_elbow += dt
			if e < 0.10 and _elbow >= 0.10:
				var way := fwd
				var at := d.pos + Vector3.UP * 1.60 - way * 0.12
				part._punch_v += Vector2(0.25, -0.35)
				_thuds(at, way, false)
				if d.struck_by("elbow", at, way) == "down":
					_lets_go()
					return
			if _elbow > 0.40:
				_elbow = -1.0
		if _has_t > HOLDS:
			_torn_loose(d, fwd)
		return
	_throws += dt
	if _throws >= THROWS:
		part._punch_v += Vector2(-1.5 * _side, -0.3)
		part.bits.shake = maxf(part.bits.shake, 0.3)
		Sfx.play("armour_move", -3.0, 0.1, 0.8)
		var it := d
		_lets_go()
		it.flung((right * _side + fwd * 0.45).normalized())


## He has held on for too long.
func _torn_loose(d: RunHunter, fwd: Vector3) -> void:
	_lets_go()
	_tired = SLOW
	Sfx.play("armour_move", -5.0, 0.1, 1.2)
	d.thrown(fwd, 2.4, 0.25)
	if d.duel != null:
		d.duel.shaken(0.0)


func _lets_go() -> void:
	if _has != null:
		part.walk.held = false
	_has = null
	_has_t = -1.0
	_throws = -1.0
	_elbow = -1.0
	_pulls = false


# ================================================================ where his hands are

func _hands_go(dt: float) -> void:
	var run := clampf((part.walk.going - 3.2) / 1.6, 0.0, 1.0) if part.walk.fast > 1.2 else 0.0
	var stride := part.walk._bob
	var eye := part.walk.eye()
	for s: String in ["r", "l"]:
		var sign_ := 1.0 if s == "r" else -1.0
		var g: Array = GUARD[s]
		var at: Vector3 = g[0]
		var fingers: Vector3 = g[1]
		var palm: Vector3 = g[2]
		var curl := 1.0
		var quick := 1.0
		# breath, and the way he walks
		at += Vector3(sin(_t * 1.3 + sign_) * 0.003, sin(_t * 1.9 + sign_ * 0.7) * 0.006, 0.0)
		at += Vector3(0.0, absf(sin(stride)) * -0.012, sin(stride) * 0.014 * sign_) * minf(part.walk._stride, 1.0)
		if run > 0.0:
			at = at.lerp(Vector3(0.20 * sign_, -0.30 + 0.05 * sin(stride) * sign_, -0.36 - 0.10 * sin(stride) * sign_), run)
		if not _blow.is_empty() and _blow.side == s:
			var k := _out(float(_blow.t), float(_blow.lands), float(_blow.long))
			quick = 0.45
			match _blow.kind:
				"heavy":
					at = at.lerp(Vector3(-0.05, -0.035, -0.93), k) + Vector3(0.05, 0.07, 0.0) * sin(k * PI)
					fingers = fingers.lerp(Vector3(-0.16, -0.06, -1.0), k)
					palm = palm.lerp(Vector3(-0.50, -0.86, 0.0), k)
				"jab":
					at = at.lerp(Vector3(0.015 * sign_, -0.055, -0.86), k)
					fingers = fingers.lerp(Vector3(0.0, 0.06, -1.0), k)
					palm = palm.lerp(Vector3(-0.25 * sign_, -0.97, 0.0), k)
				"cross":
					at = at.lerp(Vector3(-0.02 * sign_, -0.075, -0.90), k)
					fingers = fingers.lerp(Vector3(-0.10 * sign_, 0.04, -1.0), k)
					palm = palm.lerp(Vector3(-0.30 * sign_, -0.95, 0.0), k)
				"hook":
					var arc := sin(k * PI * 0.5)
					at = at.lerp(Vector3(-0.10 * sign_, -0.03, -0.72), k) + Vector3(0.20 * sign_, 0.02, 0.0) * sin(k * PI) * 0.9
					fingers = fingers.lerp(Vector3(-0.92 * sign_, 0.10, -0.38), arc)
					palm = palm.lerp(Vector3(-0.35 * sign_, -0.35, 0.86), arc)
		elif not _blow.is_empty():
			# (the other one goes back to his chin)
			at += Vector3(-0.02 * sign_, 0.02, 0.07) * _out(float(_blow.t), float(_blow.lands), float(_blow.long))
		if _winds > 0.0:
			# (the right one goes back beside his ear, the left one out before him)
			var k := TrooperRig.ease(clampf(_winds / WINDS, 0.0, 1.0))
			at += (Vector3(0.075, 0.055, 0.17) if s == "r" else Vector3(0.03, 0.02, -0.07)) * k
			at += Vector3(sin(_t * 33.0), cos(_t * 29.0), 0.0) * 0.0016 * k
		var sinks := clampf(1.0 - wind / 0.35, 0.0, 1.0) * (1.0 if _blow.is_empty() and _hold < 0.0 else 0.4)
		at += Vector3(0.015 * sign_, -0.075, 0.03) * sinks + Vector3(0.0, 0.012 * sin(_t * 6.5), 0.0) * sinks
		if _dazed > 0.0:
			var k := smoothstep(0.0, 0.25, _dazed) * smoothstep(0.0, 0.10, DAZED - _dazed)
			at += Vector3(0.13 * sign_, -0.10 if s == "l" else 0.04, 0.05) * k
			curl = lerpf(1.0, 0.45, k)
			quick = 0.6
		if _hold >= 0.0 and _has == null:
			var k := smoothstep(0.0, 0.07, _hold) * (1.0 - smoothstep(OPEN, OPEN + 0.10, _hold))
			quick = 0.5
			if s == "l":
				at = at.lerp(Vector3(-0.055, 0.015, -0.66), k)
				fingers = fingers.lerp(Vector3(0.18, 0.96, -0.20), k)
				palm = palm.lerp(Vector3(0.15, 0.18, -0.97), k)
				curl = lerpf(1.0, 0.22, k)
			else:
				at = at.lerp(Vector3(0.13, -0.13, -0.50), k)
				curl = lerpf(1.0, 0.5, k)
		if _has != null:
			var to := _grips(s, eye)
			at = to[0]
			fingers = to[1]
			palm = to[2]
			curl = to[3]
			quick = 0.6
		if grips.is_valid():
			var to: Array = grips.call(s)
			at = to[0]
			fingers = to[1]
			palm = to[2]
			curl = to[3]
			quick = 0.5
		at = at + Vector3(0.0, -0.45, 0.12) * (1.0 - smoothstep(0.0, 1.0, _k))
		(_at[s] as RangeHands.Spring).go(at, dt, quick)
		_lies[s] = (_lies[s] as Quaternion).slerp(RangeHands._lying(fingers, palm), 1.0 - exp(-(30.0 if quick < 1.0 else 14.0) * dt))
		_curl[s] = lerpf(_curl[s], curl, 1.0 - exp(-22.0 * dt))
	for s: String in ["r", "l"]:
		part.hands.bare_at[s] = [(_at[s] as RangeHands.Spring).x, _lies[s], _curl[s]]


## How far out a blow is: quickly there, a moment of it, slowly back.
static func _out(t: float, lands: float, long: float) -> float:
	if t < lands:
		return TrooperRig.ease(t / lands)
	return 1.0 - smoothstep(lands + 0.05, long, t)


## Where he has hold of it: [at, fingers, palm, curl], before his eyes.
func _grips(s: String, eye: Transform3D) -> Array:
	var into := eye.affine_inverse()
	var sign_ := 1.0 if s == "r" else -1.0
	var d := _has
	if _pulls:
		# (a hand on each side of its head, and round)
		var head := into * d.head()
		var turn := smoothstep(0.42, 0.75, _has_t) * 1.0
		var off := Vector3(0.115 * sign_, 0.0, 0.07).rotated(Vector3.UP, turn * 0.9)
		return [head + off + Vector3(0, -0.05, 0), Vector3(-0.12 * sign_, 0.35, -0.93).rotated(Vector3.UP, turn * 0.7), Vector3(-1.0 * sign_, 0.0, -0.10).rotated(Vector3.UP, turn * 0.7), 0.42]
	var k := smoothstep(0.0, THROWS, _throws)
	if s == "l":
		var wrist := into * d.sword_arm()
		wrist = wrist.limit_length(0.80)
		wrist = wrist.lerp(Vector3(0.30 * _side, -0.10, -0.55), k * 0.7)
		return [wrist, Vector3(0.45, 0.72, -0.52), Vector3(0.70, -0.10, -0.70), 0.78]
	# (the right one: drawn back, into its face, or against its chest for the throw)
	var at := Vector3(0.20, -0.17, -0.36)
	var fingers := Vector3(-0.15, 0.55, -0.80)
	var palm := Vector3(-0.90, -0.25, 0.10)
	var hit := _out(_elbow, 0.10, 0.36) if _elbow >= 0.0 else 0.0
	at = at.lerp(Vector3(0.03, -0.02, -0.74), hit)
	fingers = fingers.lerp(Vector3(-0.10, 0.05, -1.0), hit)
	palm = palm.lerp(Vector3(-0.30, -0.95, 0.0), hit)
	return [at.lerp(Vector3(0.16 + 0.20 * _side, -0.14, -0.70), k), fingers.lerp(Vector3(-0.1, 0.75, -0.65), k), palm.lerp(Vector3(-0.35, 0.05, -0.93), k), lerpf(1.0, 0.30, k)]
