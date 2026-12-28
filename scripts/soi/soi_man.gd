class_name SoiMan
extends VetFloorMan
## One of the two who go into the fort (Soi's story, Team A): a soldier with his
## own gun. He goes low and makes no sound, jogs, or runs; comes up behind a
## droid and shuts it down with the 496th's key; and kneels or stands at something with both hands
## (a charge, a grate, a cable). Whoever has him says where he goes (`want` or
## `goal`), `crouched` and `sprint`; the rest is his own.
##
##   man.wears_key()                   the key on his belt (SoiKey)
##   man.take_down(watch, done)        up behind it, the key on its back
##   man.work({at, face, point, secs, kneel, thing, done})
##   man.climb({at, out, top, from})    a ladder: `rise` is up and down

enum {TAKES = 20, WORK = 21, CLIMB = 22, LEAP = 23}

const CREEP := 2.5               ## metres a second: low, on his way as he does, and as fast as he can
const JOG := 3.3
const DASH := 5.0
const HEARD := [0.0, 2.6, 7.0]   ## metres off that somebody hears him: low, jogging, running
const TALL := 1.55               ## how high the camera keeps its eye on him
const TALL_LOW := 1.14
const BEHIND := 0.96             ## metres behind a droid he stands to get at its back
const BESIDE := 0.22             ## ... and to his right, so that it is his left shoulder that is behind it
const PORT := 1.36               ## and how high it is, where the key goes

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
	if speed < 0.6 or mode >= TAKES:
		return 0.0
	if _k > 0.4:
		return HEARD[0]
	return lerpf(HEARD[1], HEARD[2], smoothstep(JOG + 0.2, DASH - 0.2, speed)) * smoothstep(0.6, 2.2, speed)


func tall() -> float:
	if mode >= TAKES and job.has("kneel"):
		return lerpf(TALL, 1.05, TrooperRig.ease(_k))
	return lerpf(TALL, TALL_LOW, TrooperRig.ease(_k))


func chest() -> Vector3:
	return pos + Vector3.UP * lerpf(1.2, 0.78, _k)


func head_at() -> Vector3:
	return pos + Vector3.UP * lerpf(1.68, 1.2, _k)


func busy() -> bool:
	return mode >= TAKES


# ================================================================ a frame

func tick(dt: float) -> void:
	if dt <= 0.0:
		return
	_gait_for += dt
	var lows := crouched or must_crouch
	if mode == TAKES:
		lows = false
	elif mode == WORK:
		lows = bool(job.get("kneel", false)) or must_crouch
	elif mode in [CLIMB, LEAP]:
		lows = false
	_k = move_toward(_k, 1.0 if lows else 0.0, dt / 0.42)
	if rig.body != null and not rig.body.boots is Treads:
		rig.body.boots = Treads.new(rig)
		(rig.body.boots as Treads).man = self
		(rig.body.boots as Treads).trails = 0.17         # (his legs went out like a pair of compasses as he set off)
	# (before VetDashMan does its own: it doesn't know these)
	match mode:
		TAKES:
			_at_its_back(dt)
		WORK:
			_at_work(dt)
		CLIMB:
			_on_ladder(dt)
		LEAP:
			_leaps(dt)
	if mode in [TAKES, WORK]:
		_standing_there(dt)
	if _hangs > 0.0:
		_hangs -= dt
		if _hangs <= 0.0:
			key.on_belt(rig, 0.16)
			let_hand("l", 0.3)
	if rig.can_sling():
		rig.on_back = _slung_to > 0.5         # (round behind him on its strap: TrooperRig._on_sling)
	else:
		rig.slung = move_toward(rig.slung, _slung_to, dt / 0.32)
	var mine := _mine_v
	_mine_v = 0.0
	super(dt)
	if mode >= TAKES:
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
	elif job.get("backs", false) and v > 0.2:
		_play("walk_backward", clampf(v / 1.6, 0.5, 1.3), 0.2)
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


## His hands are wanted for something else: he has done with whatever he had his
## rifle on.
func _eyes_off() -> void:
	foe = null
	turn_to = null
	if rig.body != null:
		rig.body.aim_at = null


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


# ================================================================ the shutdown key, on its back

## Up behind it, the key flat on its back, between the shoulders, and it goes
## out on its feet without a sound. done: () once it is over. job.click: () as
## it shuts down. (It was a hand on a switch, then a knife. Casper, Dec 28:
## "can we make it so that they are given a device by the 496th that can turn
## droids off if you press it against their chest at the back?")
func take_down(w: SoiWatch, done := Callable()) -> void:
	_eyes_off()
	job = {"watch": w, "done": done, "steps": 2.5, "low_after": crouched}
	_go(TAKES)
	w.grab()


## He carries it on his belt, behind his left hip.
var key: SoiKey

func wears_key() -> void:
	if key == null:
		key = SoiKey.new()
		place.add_child(key)
		key.on_belt(rig)
		key.gets_to_know(rig)


const TAKES_IT := 0.32           ## seconds until his hand is at his belt,
const PRESSES := 0.84            ## ... the plate is on its back,
const HOLDS := 0.42              ## ... and has been there long enough
const STEPS_BACK := 0.25         ## metres
const PUTS_BACK := 0.62          ## and until it is on his belt again

var _hangs := 0.0                ## seconds until it hangs there again

func _hip() -> Array:
	return [key.grip_at_belt() * SoiKey.fist().affine_inverse(), (-right() + Vector3.DOWN * 0.4).normalized()]


func _at_hip() -> Array:
	var h := _hip()
	return _hand_at(h[0], h[1])


## Where his left hand is, from when it sets off for his belt.
func _keying(w: SoiWatch) -> Array:
	var k := t - float(job.get("reaches", t))
	var hip := _hip()
	if not is_instance_valid(w):
		return _hand_at(hip[0], hip[1])
	var out := w.port()
	var there := Transform3D(Basis(-out.basis.x, out.basis.y, -out.basis.z), out.origin + out.basis.z * (SoiKey.DEEP + 0.006))
	# (the handle upright in his fist: his thumb is on top)
	there.basis = there.basis * Basis(Vector3.BACK, PI / 2.0)
	var on := there * SoiKey.fist().affine_inverse()
	var out_k := TrooperRig.ease(k, TAKES_IT, PRESSES - 0.10)
	var last := TrooperRig.ease(k, PRESSES - 0.14, PRESSES)
	var back_k := TrooperRig.ease(k, PRESSES + HOLDS, PRESSES + HOLDS + PUTS_BACK - 0.1)
	var near := on.translated(out.basis.z * 0.10 * (1.0 - last))
	var at_ := (hip[0] as Transform3D).interpolate_with(near, out_k * (1.0 - back_k))
	# (round his side, not through his own rifle)
	var mid := sin(PI * out_k * (1.0 - back_k)) if out_k < 1.0 or back_k > 0.0 else 0.0
	at_.origin += -right() * 0.10 * mid
	return _hand_at(at_, ((hip[1] as Vector3).lerp((-right() * 0.75 + Vector3.DOWN * 0.8).normalized(), out_k * (1.0 - back_k))).normalized())


func _hand_at(palm: Transform3D, elbow: Vector3) -> Array:
	return [palm.origin, palm.basis.z.normalized(), palm.basis.y.normalized(), 0.85, elbow]


func _at_its_back(_dt: float) -> void:
	var w: SoiWatch = job.watch
	if not is_instance_valid(w):
		_over()
		return
	wears_key()
	if not job.has("in"):
		job["faces"] = _behind_it(w)
	var to: float = job.faces
	# (and a step back from it while the key goes home, or his rifle would be in its legs once he is low again)
	var backs := job.has("reaches") and t - float(job.reaches) > PRESSES + HOLDS + 0.12
	job["backs"] = backs
	if backs and not job.has("room"):
		job["room"] = STEPS_BACK if _fits(_spot_by(w, to, STEPS_BACK)) else 0.0
	var spot := _spot_by(w, to, float(job.get("room", 0.0)))
	var there := _goes_to(spot, to, _dt)
	# (round it, not through it)
	var off := Vector3(pos.x - w.global_position.x, 0, pos.z - w.global_position.z)
	if not backs and off.length() < ROUND_IT and off.length() > 0.01:
		pos += off.normalized() * (ROUND_IT - off.length())
	look = w.global_position + Vector3.UP * PORT
	if not job.has("reaches") and (there or t > 0.22 and Vector2(pos.x - spot.x, pos.z - spot.z).length() < 0.40 or t > 2.4):
		job["reaches"] = t
		reach("l", _keying.bind(w), TAKES_IT)
	if not job.has("reaches"):
		return
	var k: float = t - float(job.reaches)
	if k > TAKES_IT and not job.has("has"):
		job["has"] = true
		key.in_hand(rig, "l", 0.2)      # (it turns out of its holder round the handle)
		Sfx.play_from("job_cloth", place, part("l_palm"), -16.0, 0.1)
	if k > PRESSES and not job.has("in"):
		job["in"] = true
		key.works()
		Sfx.play_from("charge_set", place, key.global_position, -15.0, 0.06, 1.4)
	if k > PRESSES + HOLDS * 0.45 and not job.has("falls"):
		job["falls"] = true
		w.off()
		if job.has("click"):
			(job.click as Callable).call()
	if k > PRESSES + HOLDS + PUTS_BACK and not job.has("lets"):
		job["lets"] = true
		key.on_belt(rig, 0.2)
		let_hand("l", 0.34)
	if k > PRESSES + HOLDS + PUTS_BACK + 0.12:
		_over()


## The way he faces when he stands square behind the pack on its back; if
## something is in his way there, as near to it as there is room.
func _behind_it(w: SoiWatch) -> float:
	var out := w.port().basis.z
	var to := atan2(-out.x, -out.z)
	var by := angle_difference(to, w.yaw)
	for k: float in [0.0, 0.35, 0.7, 1.0]:
		var a := to + by * k
		if _fits(_spot_by(w, a)):
			return a
	return w.yaw


const ROUND_IT := 0.62           ## metres he keeps from the middle of it on his way

## Where he stands for that, `to` the way he faces.
func _spot_by(w: SoiWatch, to: float, back := 0.0) -> Vector3:
	var f := Vector3(sin(to), 0, cos(to))
	return w.global_position - f * (BEHIND + back) + Vector3(-f.z, 0, f.x) * BESIDE


func _fits(p: Vector3) -> bool:
	return solids == null or not solids.inside(p + Vector3.UP * 0.5, 0.24) and not solids.inside(p + Vector3.UP * 1.2, 0.24)


## The place for his boots behind that one, or null if there is no room at all.
func room_behind(w: SoiWatch) -> Variant:
	var p := _spot_by(w, _behind_it(w))
	return p if _fits(p) else null


func _over() -> void:
	var done: Callable = job.get("done", Callable())
	if key != null and job.has("has") and not job.has("lets"):
		# (seen with it in his hand: it goes to his belt, and only then is his hand his own)
		reach("l", _at_hip, 0.28)
		_hangs = 0.3
	var w: Variant = job.get("watch")
	if is_instance_valid(w) and not job.has("falls"):
		if job.has("in"):
			(w as SoiWatch).off()
		else:
			(w as SoiWatch).held = false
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
	_eyes_off()
	job = how.duplicate()
	job["steps"] = 1.2
	_go(WORK)


const FETCHED := 0.55             ## seconds until he has the charge in his hand, behind him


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
	var out := [p + r * k * float(how.get("wide", 0.07)) - f * 0.03 + by, (f * 0.9 + Vector3.UP * 0.25 - r * k * 0.3).normalized(), (-r * k * 0.8 + Vector3.DOWN * 0.35 + f * 0.2).normalized(), 0.5 + 0.12 * sin(q * 1.3) * busy_, (Vector3.DOWN * 0.7 + r * k * 0.75).normalized()]
	if s == "r" and how.get("thing") != null and job.has("began"):
		# (behind him for it first: out of the pack, or off the back of his belt)
		var u := TrooperRig.ease(t - float(job.began), FETCHED, FETCHED + 0.42)
		if u < 1.0:
			var back: Vector3 = part("pelvis") + r * 0.20 - f * 0.17 + Vector3.UP * 0.16
			out[0] = back.lerp(out[0], u) + r * 0.17 * sin(PI * u)
			out[1] = (-f * 0.75 + Vector3.DOWN * 0.45 - r * 0.2).normalized().slerp(out[1], u)
			out[2] = (-r * 0.8 + Vector3.UP * 0.1 - f * 0.3).normalized().slerp(out[2], u)
			out[4] = (r * 0.8 - f * 0.5 + Vector3.DOWN * 0.2).normalized().slerp(out[4], u)
	return out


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
	if thing != null and k > FETCHED + 0.02:
		# (it comes round with his right hand)
		var u := smoothstep(FETCHED + 0.50, FETCHED + 0.72, k)
		thing.visible = true
		var d: Transform3D = job.down
		var h := part("r_palm").lerp(part("l_palm"), 0.35 * smoothstep(FETCHED + 0.2, FETCHED + 0.5, k))
		thing.global_transform = Transform3D(Basis(Quaternion(Basis(Vector3.UP, yaw)).slerp(Quaternion(d.basis.orthonormalized()), u)), h.lerp(d.origin, u))
	var secs := float(job.get("secs", 2.0))
	var part_ := clampf((k - (0.6 if thing == null else FETCHED + 0.7)) / secs, 0.0, 1.0)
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
	if mode < TAKES:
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
const OFF_TIME := 1.3            ## seconds he takes to get off it at the top
const OFF_IN := 0.66             ## and how far in from it he stands then

## l: {at: the middle of the ladder at rung 0 (a floor's height), out: from the
## ladder to him, top: the rung that is level with the floor up there, from: the
## rung he starts at (0: he walks up to it), low: how far down he may go, done}
func climb(l: Dictionary) -> void:
	_eyes_off()
	job = l.duplicate()
	job["u"] = float(l.get("from", 0)) * 0.5
	job["y"] = pos.y
	job["v"] = 0.0
	job["on"] = 0.0
	job["stage"] = "mount"
	_go(CLIMB)
	_slung_to = 1.0
	if int(l.get("from", 0)) > 0:
		for s in ["l", "r"]:
			reach(s, _on_rung.bind(s), 0.02)
		var out: Vector3 = l.out
		pos = l.at + out * OFF + Vector3.UP * job.u * PASS
		yaw = atan2(-out.x, -out.z)
		_yaw_v = 0.0
		job["y"] = pos.y
		job["on"] = 1.0
		job["stage"] = "on"
		rig.slung = 1.0
		if rig.can_sling():
			rig.on_back = true
			rig.across = 1.0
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
			# (he takes hold of it once he is there, and not from a step off)
			if job.on > 0.0 or Vector2(foot.x - pos.x, foot.z - pos.z).length() < 0.32:
				if not _own.has("l") or not _own.has("r"):
					for s in ["l", "r"]:
						reach(s, _on_rung.bind(s), 0.5)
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
			u = clampf(u + v * dt / PASS * (0.82 + 0.36 * pow(sin(u * TAU), 2.0)), minf(low, u), top)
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
				job["was"] = {"l": _foot_at("l"), "r": _foot_at("r")}
				job["stage"] = "off"
				job["k"] = 0.0
				# (one of his boots is on the floor already, the other on the last rung)
				job["last"] = "l" if (job.was.l - job.was.r).dot(out) > 0.0 else "r"
		"off":
			# Over the edge, between the rails, his hands on them: the boot from
			# the last rung comes in past the other, and that one follows it.
			var k: float = minf(1.0, float(job.k) + dt / OFF_TIME)
			job["k"] = k
			var d := lerpf(-OFF, OFF_IN, smoothstep(0.0, 1.0, k) * 0.7 + 0.3 * k)
			var q: Vector3 = job.at - out * d
			_mine_v = Vector2(q.x - pos.x, q.z - pos.z).length() / dt
			pos.x = q.x
			pos.z = q.z
			job["in"] = d
			job["y"] = foot.y + float(job.top) * SoiKit.RUNG
			_swing(in_, 9.0, 5.0, dt)
			foot_w = 1.0 - smoothstep(0.90, 1.0, k)
			_play("walk_forward", 0.55, 0.45)
			look = pos - out * 3.0 + Vector3.UP * 1.5
			for e in [["r", 0.50], ["l", 0.60]]:
				if k > float(e[1]) and not job.has("lets_" + String(e[0])):
					job["lets_" + String(e[0])] = true
					let_hand(e[0], 0.42)
			if k > 0.72:
				_slung_to = 0.0
			if k >= 1.0:
				level = job.y
				vel = -out * 0.7
				_over()
	if job.get("stage", "") == "mount":
		if job.on > 0.0:
			_play_ladder(float(job.u), 0.0)
		else:
			_play("walk_forward", clampf(_mine_v / 2.01, 0.5, 1.2), 0.2)


func _play_ladder(u: float, v: float) -> void:
	rig.drive_to("rescue/climb_ladder", fposmod(u, 3.0) * 1.2, v / PASS * 1.2, 0.35, 0.05)


## Where a hand holds: a rung, or the rail where there are no more.
func _hold_at(n: float, k: float) -> Vector3:
	var out: Vector3 = job.out
	var r := right()
	var past := smoothstep(-0.5, 0.5, n - float(job.top) - 0.5)
	# (up there the rails go apart and in over the floor: his hands go along them)
	var high := minf(n * SoiKit.RUNG, float(job.top) * SoiKit.RUNG + SoiKit.GRAB)
	return job.at + Vector3.UP * high + r * k * lerpf(0.13, SoiKit.WAY, past) + out * lerpf(0.03, -clampf(float(job.get("in", -1.0)) + 0.12, 0.0, SoiKit.DEEP - 0.1), past)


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
	if job.get("stage", "") == "off":
		var u: float = job.k
		var last: bool = s == job.last
		var w := smoothstep(0.0, 1.0, clampf((u - 0.08) / 0.44 if last else (u - 0.52) / 0.40, 0.0, 1.0))
		var to: Vector3 = job.at + Vector3.UP * (float(job.top) * SoiKit.RUNG + 0.115) + right() * k * 0.11 - out * ((OFF_IN - 0.02) if last else (OFF_IN + 0.06))
		return (job.was[s] as Vector3).lerp(to, w) + Vector3.UP * (0.20 if last else 0.11) * sin(PI * pow(w, 0.8))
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
	_eyes_off()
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
