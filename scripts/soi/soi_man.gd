class_name SoiMan
extends VetFloorMan
## One of the two who go into the fort (Soi's story, Team A): a soldier with his
## own gun. He goes low and makes no sound, jogs, or runs; comes up behind a
## droid and switches it off; and kneels or stands at something with both hands
## (a charge, a grate, a cable). Whoever has him says where he goes (`want` or
## `goal`), `crouched` and `sprint`; the rest is his own.
##
##   man.switch_off(watch, done)       up behind it, a hand to its neck
##   man.work({at, face, point, secs, kneel, thing, done})
##   man.climb({at, out, top, from})    a ladder: `rise` is up and down

enum {SWITCH = 20, WORK = 21, CLIMB = 22, LEAP = 23}

const CREEP := 2.05              ## metres a second: low, on his way as he does, and as fast as he can
const JOG := 3.3
const DASH := 5.0
const HEARD := [0.0, 4.6, 10.5]  ## metres off that somebody hears him: low, jogging, running
const TALL := 1.55               ## how high the camera keeps its eye on him
const TALL_LOW := 1.14
const BEHIND := 0.6              ## metres off a droid's back he stands to get at its neck
const NECK := 1.5                ## and how high that is

var crouched := false:
	set(v):
		crouched = v
		_gait_for = 0.0
var sprint := false
var must_crouch := false         ## there is something right over his head
var style := "drive"             ## how he runs (CrewLife.RUNS)
var pace := 1.0                  ## and how fast, next to the others
var catches := 1.0               ## (the second of the two, to keep up)
var heavy := 0.0                 ## (a Z-6 weighs something)
var job := {}                    ## what he is at
var rise := 0.0                  ## on a ladder: up (1) or down (-1)
var level: Variant = null        ## the height of the deck he is on, where there are several
var on_rung := Callable()        ## called with where, each time he has a boot on the next one
var foe: Variant = null          ## where he has his rifle on (Vector3)
var foot_w := 0.0                ## how much of his feet the ladder has
var _k := 0.0                    # how low he is, 0 to 1
var _gait_for := 9.0
var _gait := ""
var _slung_to := 0.0
var _from := Vector3.ZERO
var _from_yaw := 0.0
var _said_off := false
var _mine_v := 0.0               # how fast he goes to his place at something


## t: a soldier of the roster (or {"look", "cast"}). Everything about him as he is.
static func rig_of(t: Dictionary) -> TrooperRig:
	var look := TrooperRig.look_for(t)
	var r := TrooperRig.create(1.83, Color.WHITE, look, true)
	r.anim_set = "loco"
	r.sidearm = String(t.get("rank", "")) in Guns.OFFICERS and r.gun == ""
	return r


func setup(r: TrooperRig, p: LivePlace, s: VetDashSolids, at_: Transform3D) -> VetDashMan:
	super(r, p, s, at_)
	low = false
	armed = true
	heavy = 1.0 if r.gun == "z6" else 0.0
	return self


## His own way of running, and never the one the other of the two has.
func runs_as(cast: String, id: String, not_as := "") -> void:
	var w: Dictionary = CrewLife.RUNNERS.get(cast, {})
	style = String(w.get("run", CrewLife.ANYBODY[absi(hash(id)) % CrewLife.ANYBODY.size()]))
	pace = float(w.get("pace", 1.0))
	if style == not_as:
		style = CrewLife.ANYBODY[(CrewLife.ANYBODY.find(style) + 4) % CrewLife.ANYBODY.size()]


## Low, at the moment (what a droid makes of him).
func is_low() -> bool:
	return _k > 0.5


## How far off he is heard.
func noise() -> float:
	if speed < 0.6 or mode >= SWITCH:
		return 0.0
	if _k > 0.4:
		return HEARD[0]
	return lerpf(HEARD[1], HEARD[2], smoothstep(JOG + 0.2, DASH - 0.2, speed)) * smoothstep(0.6, 2.2, speed)


func tall() -> float:
	if mode >= SWITCH and job.has("kneel"):
		return lerpf(TALL, 1.05, TrooperRig.ease(_k))
	return lerpf(TALL, TALL_LOW, TrooperRig.ease(_k))


func chest() -> Vector3:
	return pos + Vector3.UP * lerpf(1.2, 0.78, _k)


func head_at() -> Vector3:
	return pos + Vector3.UP * lerpf(1.68, 1.2, _k)


func busy() -> bool:
	return mode >= SWITCH


# ================================================================ a frame

func tick(dt: float) -> void:
	if dt <= 0.0:
		return
	_gait_for += dt
	var lows := crouched or must_crouch
	if mode == SWITCH:
		lows = false
	elif mode == WORK:
		lows = bool(job.get("kneel", false)) or must_crouch
	elif mode in [CLIMB, LEAP]:
		lows = false
	_k = move_toward(_k, 1.0 if lows else 0.0, dt / 0.42)
	if rig.body != null and not rig.body.boots is Treads:
		rig.body.boots = Treads.new(rig)
		(rig.body.boots as Treads).man = self
	# (before VetDashMan does its own: it doesn't know these)
	match mode:
		SWITCH:
			_at_its_neck(dt)
		WORK:
			_at_work(dt)
		CLIMB:
			_on_ladder(dt)
		LEAP:
			_leaps(dt)
	if mode in [SWITCH, WORK]:
		_standing_there(dt)
	rig.slung = move_toward(rig.slung, _slung_to, dt / 0.32)
	var mine := _mine_v
	_mine_v = 0.0
	super(dt)
	if mode >= SWITCH:
		speed = mine


func _ground(p: Vector3) -> float:
	if mode in [CLIMB, LEAP]:
		_y = job.y
		return job.y
	return float(level) if level != null else super(p)


func _free(dt: float) -> void:
	foot_w = 0.0
	var w := want.limit_length(1.0)
	var lows := crouched or must_crouch
	var fast := sprint and not lows
	top = (CREEP if lows else (DASH if fast else JOG * pace)) * (0.9 if heavy > 0.0 else 1.0) * catches
	var was := vel
	var to := w * top
	# (feet have to get there: no more than a stride's worth of pull, and he
	# stops within a step)
	vel = vel.move_toward(to, (11.0 if w.length() > 0.1 else 13.0) * (0.75 if lows else 1.0) * dt)
	_move(dt)
	var v := vel.length()
	var off := 0.0
	if w.length() > 0.1 and not facing:
		_swing(atan2(w.x, w.z), 9.0 if v > 0.5 else 11.0, 7.0 if not lows else 5.6, dt)
	elif turn_to is Vector3 and Vector2(turn_to.x - pos.x, turn_to.z - pos.z).length() > 0.05:
		var y := atan2(turn_to.x - pos.x, turn_to.z - pos.z)
		off = absf(angle_difference(yaw, y))
		_swing(y, 7.0, 4.0, dt)
	else:
		_swing(yaw, 9.0, 7.0, dt)
	_walk_on(v, off, lows, fast, to.length())
	if rig.body != null:
		rig.body.aim_at = foe
	var acc := (vel - was) / maxf(dt, 0.001)
	sway.tip_to = fore() * (0.10 * clampf(v / DASH, 0.0, 1.0)) * (1.0 - _k) + (acc * 0.007).limit_length(0.09)
	sway.crouch_to = 0.02 if v > 0.5 else 0.03


## The clip that goes with how he goes, its feet at the speed he has.
func _walk_on(v: float, off: float, lows: bool, fast: bool, wants: float) -> void:
	var steps_on := v > 0.25 or off > 0.4 and absf(_yaw_v) > 0.5 and foe == null
	if lows:
		if steps_on:
			_gait = "creep"
			_play("walk_crouching_forward", clampf(maxf(v, 0.9) / 2.13, 0.45, 1.25), 0.3)
		else:
			_gait = "low"
			_play("idle_crouching" if foe == null else "idle_crouching_aiming", 1.0, 0.3)
		return
	var goes := maxf(v, minf(wants, v + 1.6))
	if fast and goes > 3.9 or _gait == "dash" and v > 4.1:
		_gait = "dash"
		_play("run_forward", clampf(v / 5.02, 0.75, 1.15), 0.26)
	elif goes > (2.0 if _gait == "jog" else 2.4):
		_gait = "jog"
		var r: Array = CrewLife.RUNS[style]
		_play("run/" + style + ("_gun" if rig.gun != "twin" and not rig.sidearm else ""), clampf(v / float(r[0]), 0.62, 1.3), 0.26)
	elif steps_on:
		_gait = "walk"
		_play("walk_forward", clampf(maxf(v, 0.8) / 2.01, 0.45, 1.4), 0.26)
	else:
		_gait = "stand"
		_play("idle" if foe == null else "idle_aiming", 1.0, 0.36)


## At something, on the spot: his feet are where he was put (VetDashMan's own
## modes end at PULL: it only places him).
func _standing_there(dt: float) -> void:
	var v := speed
	var goes := t < float(job.get("steps", 0.0)) and v > 0.35
	if _k > 0.5 or bool(job.get("kneel", false)):
		_play("walk_crouching_forward" if goes else "idle_crouching", clampf(v / 2.13, 0.5, 1.2) if goes else 1.0, 0.3)
	elif goes:
		_play("walk_forward", clampf(v / 2.01, 0.5, 1.5), 0.2)
	else:
		_play("idle", 1.0, 0.3)
	sway.tip_to = fore() * float(job.get("bends", 0.0))
	sway.crouch_to = 0.04


## To his place there, not in a jump: at a walk.
func _goes_to(at_: Vector3, to: float, dt: float) -> bool:
	var d := Vector3(at_.x - pos.x, 0, at_.z - pos.z)
	var step := minf(d.length(), minf(1.9, 0.5 + t * 8.0) * dt * clampf(d.length() / 0.25, 0.35, 1.0))
	if d.length() > 0.001:
		pos += d.normalized() * step
	_mine_v = step / dt
	vel = Vector3.ZERO
	_swing(to, 9.0, 5.5, dt)
	return d.length() < 0.03 and absf(angle_difference(yaw, to)) < 0.12


## One shot at what he has his rifle on. `beside`: how far off it goes.
func fire(fx: BattleFx, beside := Vector3.ZERO) -> void:
	if foe == null or not rig.visible:
		return
	var a: Vector3 = rig.muzzle()
	var b: Vector3 = (foe as Vector3) + beside
	rig.recoil()
	fx.muzzle(a, (b - a).normalized(), Color("4aa8ff"), 1.0)
	if beside != Vector3.ZERO:
		b = a + (b - a).normalized() * (a.distance_to(b) + 9.0)
	SoiKit.bolt(place, a, b, Color("4aa8ff"))
	Sfx.play_from("blaster_clone", place, a, -2.0, 0.08)


# ================================================================ a droid's switch

## Up behind it and off with it. done: () once it is over.
func switch_off(w: SoiWatch, done := Callable()) -> void:
	job = {"watch": w, "done": done, "steps": 0.5, "low_after": crouched}
	_go(SWITCH)
	_said_off = false
	w.grab()


func _neck(w: SoiWatch) -> Array:
	if not is_instance_valid(w):
		return [part("l_palm"), fore(), Vector3.DOWN, 0.5, Vector3.DOWN]
	var back := Vector3(sin(w.yaw), 0, cos(w.yaw))
	var at_ := w.global_position + Vector3.UP * NECK - back * 0.13
	return [at_, (back * 0.8 + Vector3.UP * 0.55).normalized(), (back * 0.6 + Vector3.DOWN * 0.5 + right() * 0.5).normalized(), 0.55, (Vector3.DOWN * 0.6 - right() * 0.8).normalized()]


func _at_its_neck(dt: float) -> void:
	var w: SoiWatch = job.watch
	if not is_instance_valid(w):
		_over()
		return
	var back := Vector3(sin(w.yaw), 0, cos(w.yaw))
	var side := Vector3(-back.z, 0, back.x)
	var there := _goes_to(w.global_position - back * BEHIND + side * 0.1, w.yaw, dt)
	look = _neck(w)[0]
	if not job.has("reaches") and (there or t > 0.22 and Vector2(pos.x - w.global_position.x, pos.z - w.global_position.z).length() < 0.95 or t > 0.8):
		job["reaches"] = t
		reach("l", _neck.bind(w), 0.26)
	if job.has("reaches"):
		var k: float = t - float(job.reaches)
		if k > 0.34 and not _said_off:
			_said_off = true
			job["bends"] = 0.0
			w.off()
			if job.has("click"):
				(job.click as Callable).call()
		if k > 0.62 and not job.has("lets"):
			job["lets"] = true
			let_hand("l", 0.34)
		if k > 0.86:
			_over()


func _over() -> void:
	var done: Callable = job.get("done", Callable())
	job = {}
	look = null
	mode = FREE
	t = 0.0
	free_for = 0.0      # (he stands closer to it than one can walk up to: off it in a few steps)
	if done.is_valid():
		done.call()


# ================================================================ both hands at something

## how: {at: where he stands, face: Vector3 he turns to, point: Vector3 (or a
## Callable -> Vector3) his hands go to, secs, kneel, wide (his hands apart,
## metres), thing: Node3D he has in his right hand and leaves there, down: its
## Transform3D in the world once it's fixed, does (Callable, 0 to 1 as he goes
## on), done}
func work(how: Dictionary) -> void:
	job = how.duplicate()
	job["steps"] = 1.2
	_go(WORK)


func _point_now() -> Vector3:
	var p: Variant = job.get("point")
	return (p as Callable).call() if p is Callable else p


## A hand at it: they are busy there, each with something else.
func _on_it(s: String, how: Dictionary) -> Array:
	var at_: Variant = how.get("point")
	var p: Vector3 = (at_ as Callable).call() if at_ is Callable else at_
	var k := 1.0 if s == "r" else -1.0
	var r := right()
	var f := fore()
	var q := clock * (3.1 if s == "l" else 2.3)
	var busy_ := float(how.get("fiddles", 1.0))
	var by := (r * 0.012 * sin(q) + Vector3.UP * 0.010 * sin(q * 1.7 + 1.0) + f * 0.008 * sin(q * 2.3)) * busy_
	return [p + r * k * float(how.get("wide", 0.07)) - f * 0.03 + by, (f * 0.9 + Vector3.UP * 0.25 - r * k * 0.3).normalized(), (-r * k * 0.8 + Vector3.DOWN * 0.35 + f * 0.2).normalized(), 0.5 + 0.12 * sin(q * 1.3) * busy_, (Vector3.DOWN * 0.7 + r * k * 0.75).normalized()]


func _at_work(dt: float) -> void:
	var face_: Vector3 = job.face
	var there := _goes_to(job.at, atan2(face_.x - (job.at as Vector3).x, face_.z - (job.at as Vector3).z), dt)
	look = _point_now()
	if not job.has("began") and (there or t > 1.6):
		job["began"] = t
		_slung_to = 1.0
		job["bends"] = float(job.get("lean", 0.12))
		if job.get("thing") is Node3D:
			(job.thing as Node3D).visible = false
	if not job.has("began"):
		return
	var k: float = t - float(job.began)
	if k > 0.18 and not job.has("hands"):
		job["hands"] = true
		for s in ["r", "l"]:
			reach(s, _on_it.bind(s, job), 0.42 if s == "r" else 0.5)
	var thing: Node3D = job.get("thing")
	if thing != null and k > 0.3:
		# (it comes off his belt with his right hand)
		var u := smoothstep(0.62, 0.8, k)
		thing.visible = true
		var d: Transform3D = job.down
		var h := part("r_palm").lerp(part("l_palm"), 0.35)
		thing.global_transform = Transform3D(Basis(Quaternion(Basis(Vector3.UP, yaw)).slerp(Quaternion(d.basis.orthonormalized()), u)), h.lerp(d.origin, u))
	var secs := float(job.get("secs", 2.0))
	var part_ := clampf((k - 0.6) / secs, 0.0, 1.0)
	if job.has("does"):
		(job.does as Callable).call(part_)
	if part_ >= 1.0 and not job.has("lets"):
		job["lets"] = t
		job["bends"] = 0.0
		let_hand("l", 0.4)
		let_hand("r", 0.34)
		_slung_to = 0.0
	if job.has("lets") and t - float(job.lets) > 0.42:
		_over()


## He drops what he is at (he has been seen).
func stop_it() -> void:
	if mode < SWITCH:
		return
	let_hand("l", 0.3)
	let_hand("r", 0.3)
	_slung_to = 0.0
	var thing: Variant = job.get("thing")
	if thing is Node3D and not job.has("lets"):
		(thing as Node3D).queue_free()
	job["done"] = Callable()
	_over()


# ================================================================ a ladder

const UP_V := 1.12               ## metres a second up it, as fast as he can, and down
const UP_FAST := 1.6
const DOWN_V := 0.95
const OFF := 0.47                ## his middle from the rungs
const PASS := 2.0 * SoiKit.RUNG  ## what he gains while each hand and each boot goes on once

## l: {at: the middle of the ladder at rung 0 (a floor's height), out: from the
## ladder to him, top: the rung that is level with the floor up there, from: the
## rung he starts at (0: he walks up to it), low: how far down he may go, done}
func climb(l: Dictionary) -> void:
	job = l.duplicate()
	job["u"] = float(l.get("from", 0)) * 0.5
	job["y"] = pos.y
	job["v"] = 0.0
	job["on"] = 0.0
	job["stage"] = "mount"
	_go(CLIMB)
	_slung_to = 1.0
	for s in ["l", "r"]:
		reach(s, _on_rung.bind(s), 0.02 if int(l.get("from", 0)) > 0 else 0.55)
	if int(l.get("from", 0)) > 0:
		var out: Vector3 = l.out
		pos = l.at + out * OFF + Vector3.UP * job.u * PASS
		yaw = atan2(-out.x, -out.z)
		_yaw_v = 0.0
		job["y"] = pos.y
		job["on"] = 1.0
		job["stage"] = "on"
		rig.slung = 1.0
		foot_w = 1.0
		_set_rig()


## How high he is on it, in metres over its foot.
func climbed() -> float:
	return float(job.get("u", 0.0)) * PASS if mode == CLIMB else 0.0


func on_ladder() -> bool:
	return mode == CLIMB and job.stage == "on"


func _on_ladder(dt: float) -> void:
	var out: Vector3 = job.out
	var foot: Vector3 = job.at + out * OFF
	var in_ := atan2(-out.x, -out.z)
	sway.tip_to = Vector3.ZERO
	sway.crouch_to = 0.0
	look = pos - out * 1.4 + Vector3.UP * (2.6 if rise >= 0.0 else 0.6)
	match String(job.stage):
		"mount":
			_goes_to(Vector3(foot.x, pos.y, foot.z), in_, dt)
			job["on"] = move_toward(float(job.on), 1.0, dt / 0.6)
			foot_w = TrooperRig.ease(clampf(float(job.on) * 1.3 - 0.3, 0.0, 1.0))
			job["y"] = lerpf(pos.y, foot.y + float(job.u) * PASS, TrooperRig.ease(float(job.on)))
			if float(job.on) >= 1.0:
				job["stage"] = "on"
		"on":
			var top := float(job.top) * 0.5
			var low := float(job.get("low", 0)) * 0.5
			var u: float = job.u
			var most := (UP_FAST if sprint and rise > 0.0 else (UP_V * pace if rise > 0.0 else DOWN_V)) * catches * (0.9 if heavy > 0.0 else 1.0)
			var v: float = job.v
			if absf(rise) > 0.1:
				v = move_toward(v, rise * most, dt * 4.0)
			else:
				# (he doesn't stop with a boot in the air: on to the next rung)
				var goes := 1.0 if v >= 0.0 else -1.0
				var next := (ceilf(u * 2.0 - 0.02) if goes > 0.0 else floorf(u * 2.0 + 0.02)) * 0.5
				var left := absf(next - u) * PASS
				v = goes * minf(absf(v), sqrt(2.0 * 3.2 * left) + 0.02) if left > 0.004 else 0.0
			job["v"] = v
			var was := int(floorf(u * 2.0))
			# (he pulls himself up, hand over hand: not like a lift)
			u = clampf(u + v * dt / PASS * (0.82 + 0.36 * pow(sin(u * TAU), 2.0)), low, top)
			job["u"] = u
			if int(floorf(u * 2.0)) != was and on_rung.is_valid():
				on_rung.call(pos)
			job["y"] = foot.y + u * PASS
			pos.x = lerpf(pos.x, foot.x, 1.0 - exp(-12.0 * dt))
			pos.z = lerpf(pos.z, foot.z, 1.0 - exp(-12.0 * dt))
			_swing(in_, 9.0, 5.0, dt)
			foot_w = move_toward(foot_w, 1.0, dt * 4.0)
			_play_ladder(u, v)
			if u >= top - 0.001 and rise > 0.0:
				job["stage"] = "off"
				job["k"] = 0.0
				job["p"] = Vector3(foot.x, 0, foot.z)
				let_hand("l", 0.5)
				let_hand("r", 0.62)
		"off":
			# (over the edge and on: two steps)
			var k: float = job.k + dt / 0.95
			job["k"] = k
			var s := smoothstep(0.0, 1.0, minf(k, 1.0))
			var a: Vector3 = job.p
			var b := a - out * (OFF + 0.72)
			var q := a.lerp(b, lerpf(k, s, 0.55))
			_mine_v = Vector2(q.x - pos.x, q.z - pos.z).length() / dt
			pos.x = q.x
			pos.z = q.z
			job["y"] = foot.y + float(job.top) * SoiKit.RUNG
			foot_w = 1.0 - smoothstep(0.12, 0.6, k)
			_play("walk_forward", clampf(_mine_v / 2.01, 0.55, 1.3), 0.3)
			look = pos - out * 3.0 + Vector3.UP * 1.5
			if k > 0.6:
				_slung_to = 0.0
			if k >= 1.0:
				level = job.y
				vel = -out * 0.9
				_over()
	if job.get("stage", "") == "mount":
		_play_ladder(float(job.u), 0.0)


func _play_ladder(u: float, v: float) -> void:
	rig.drive_to("rescue/climb_ladder", fposmod(u, 3.0) * 1.2, v / PASS * 1.2, 0.35, 0.05)


## Where a hand holds: a rung, or the rail where there are no more.
func _hold_at(n: float, k: float) -> Vector3:
	var out: Vector3 = job.out
	var r := right()
	var past := smoothstep(-0.5, 0.5, n - float(job.top) - 0.5)
	return job.at + Vector3.UP * n * SoiKit.RUNG + r * k * lerpf(0.13, SoiKit.RAIL, past) + out * 0.03


## A side's hand and boot go on together, the other side holds: [from which
## rung, to which, how far it is on the way].
func _goes_on(s: String, base: int) -> Array:
	var u: float = job.u
	var n := floorf(u)
	var f := u - n
	if s == "l":
		var a := 2.0 * n + base
		return [a, a + 2.0, smoothstep(0.0, 1.0, clampf((f - 0.5) * 2.0, 0.0, 1.0))]
	var b := 2.0 * n + base - 1.0
	return [b, b + 2.0, smoothstep(0.0, 1.0, clampf(f * 2.0, 0.0, 1.0))]


func _on_rung(s: String) -> Array:
	var k := 1.0 if s == "r" else -1.0
	var r := right()
	var f := fore()
	if not job.has("at"):
		return [part(s + "_palm"), f, Vector3.DOWN, 0.3, Vector3.DOWN]
	var g := _goes_on(s, 4)
	var air := sin(PI * float(g[2]))
	var p := _hold_at(g[0], k).lerp(_hold_at(g[1], k), g[2]) - f * 0.09 * air
	var past := smoothstep(-0.5, 0.5, lerpf(g[0], g[1], g[2]) - float(job.top) - 0.5)
	var fing := (f * 0.55 + Vector3.UP * 0.83).lerp(f * 0.9 + Vector3.UP * 0.3, past).normalized()
	var palm := (f * 0.83 - Vector3.UP * 0.55).lerp(-r * k, past).normalized()
	return [p, fing, palm, lerpf(0.92, 0.3, air), (Vector3.DOWN * 0.85 + r * k * 0.55 - f * 0.1).normalized()]


## Where a boot stands: the ankle over a rung, or on the floor up there.
func _foot_at(s: String) -> Vector3:
	var k := 1.0 if s == "r" else -1.0
	var out: Vector3 = job.out
	var g := _goes_on(s, 1)
	var a: Vector3 = _tread(g[0], k)
	var b: Vector3 = _tread(g[1], k)
	return a.lerp(b, g[2]) + (out * 0.13 + Vector3.UP * 0.05) * sin(PI * float(g[2]))


func _tread(n: float, k: float) -> Vector3:
	var out: Vector3 = job.out
	var over := clampf(n - float(job.top), 0.0, 1.0)
	return job.at + Vector3.UP * (minf(n, float(job.top)) * SoiKit.RUNG + 0.115) + right() * k * 0.10 + out * lerpf(0.115, -0.24, over)


# ================================================================ a jump

const HOP := "board/leap"        ## a running jump: where in it he leaves the ground and lands (CineHangar.WAYS_IN)
const HOP_RATE := 1.12
const HOP_BOOT := 1.06           ## the boot he goes off from, ahead of where the clip begins
const HOP_AIR := [0.40, 0.87]
const HOP_OVER := 0.95

## At a run off an edge and onto something. l: {edge: where his last boot goes
## (a floor's height), to: where he lands, done}
func leap(l: Dictionary) -> void:
	job = l.duplicate()
	var way: Vector3 = (l.to - l.edge) * Vector3(1, 0, 1)
	job["way"] = way.normalized()
	job["start"] = (l.edge as Vector3) - job.way * HOP_BOOT
	job["y"] = pos.y
	job["low"] = (l.edge as Vector3).y
	job["stage"] = "run"
	job["v"] = maxf(speed, 1.5)
	_go(LEAP)


func _leaps(dt: float) -> void:
	var way: Vector3 = job.way
	sway.tip_to = Vector3.ZERO
	sway.crouch_to = 0.0
	look = job.to + Vector3.UP * 1.3 + way * 3.0
	_swing(atan2(way.x, way.z), 12.0, 8.0, dt)
	if job.stage == "run":
		var d: Vector3 = job.start - pos
		var left := d.dot(way)
		var side := d - way * left
		side.y = 0.0
		job["v"] = move_toward(float(job.v), 3.9 if left > 1.3 else 3.4, 9.0 * dt)
		var step := minf(left, float(job.v) * dt)
		pos += way * step + side * minf(1.0, dt * 5.0)
		_mine_v = step / dt
		rig.drive("sprint_forward", clampf(float(job.v) / 6.75, 0.4, 1.0), 0.22)
		if left - step < 0.02:
			job["stage"] = "hop"
			job["at"] = 0.0
			job["from"] = pos
			job["more"] = (job.to - pos).dot(way) - CineSteps.root_at(HOP, HOP_OVER).origin.z
		return
	var at_: float = float(job.at) + dt * HOP_RATE
	job["at"] = at_
	if job.stage == "hop":
		var o := CineSteps.root_at(HOP, at_).origin
		var u := smoothstep(HOP_AIR[0], HOP_AIR[1], at_)
		var was := pos
		var f: Vector3 = job.from
		var q := f + way * (o.z + float(job.more) * u)
		pos.x = q.x
		pos.z = q.z
		job["y"] = lerpf(job.low, (job.to as Vector3).y, u) + o.y * 0.85
		_mine_v = Vector2(pos.x - was.x, pos.z - was.z).length() / dt
		rig.drive_to(HOP, at_, HOP_RATE, 0.14)
		if at_ >= HOP_OVER:
			job["stage"] = "in"
			job["k"] = 0.0
			job["v"] = 1.5
	else:
		# (a step to take the rest of it up)
		job["k"] = float(job.k) + dt
		job["v"] = move_toward(float(job.v), 0.0, 3.4 * dt)
		pos += way * float(job.v) * dt
		job["y"] = lerpf(float(job.y), (job.to as Vector3).y, 1.0 - exp(-12.0 * dt))
		_mine_v = job.v
		if float(job.v) > 0.35:
			_play("walk_forward", clampf(float(job.v) / 2.01, 0.5, 1.2), 0.22)
		else:
			_play("idle", 1.0, 0.3)
		if float(job.k) > 0.6:
			level = (job.to as Vector3).y
			_over()


## His boots: on the rungs while he is on a ladder, else as ever.
class Treads extends VetFloorMan.Soles:
	var man: SoiMan

	func step(sk: Skeleton3D, dt: float, clip: String, goes: bool, mine: bool, goal = null) -> void:
		if man != null and man.mode == SoiMan.CLIMB:
			for s in ["l", "r"]:
				rig.put_foot(s, man._foot_at(s), man.foot_w)
			_root = Vector3.INF
			return
		super(sk, dt, clip, goes, mine, goal)
