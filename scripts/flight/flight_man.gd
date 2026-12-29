class_name FlightMan
extends SoiMan
## One of the two who fly: you, or the man on your wing, on his way from the
## holotable to his fighter. He walks and runs with his hands free, goes up the
## ladder as Soi's team does (SoiMan.climb), nods, puts a finger on a button,
## and climbs over the rim of a cockpit.
##
##   man.go([a, b, c], done)      a way with corners in it, at a walk or a run (`sprint`)
##   man.nod()                    with his eyes on whoever he looks at
##   man.press(point, out, done)  his right hand to a button and back
##   man.boards(ship, done)       from the root of her wing into her seat
##   man.leaves(ship, done)       and out of it again
##   man.climbs_down(l)           down a ladder, from up where he stands (l: SoiMan.climb)

enum {BOARD = 30}

const RUN_V := 4.5               ## metres a second, for one who hurries to his ship
const WALK_V := 1.75
const NODS := "gest/hard_nod"
const HEELS := {"gest/idle_neutral": 0.055, "walk/at_ease": 0.055, "walk/parade": 0.045}      ## (those clips have him on his heels a little: over his boots with him, radians)
const TALLER := 0.02             ## metres his hips come up as he stands: they were recorded with soft knees

var stands := "gest/idle_neutral"    ## what he does while he stands
var settles := 0.4                   ## ... and how long he takes to get into it
var ground := Callable()             ## the floor under him (world), or empty: the place's
var _way: Array = []
var _way_done := Callable()
var _stops := true
var _nods := -1.0
var _stood := 0.0                    # how much he stands, 0 to 1
var _went := Vector3.ZERO            # how fast he really went a moment ago, whatever he was at
var _her: Node3D                     # the ship he got in or out of last: his hand is still on her rim as he lets go


static func rig_of_look(look: String) -> TrooperRig:
	var r := TrooperRig.create(1.83, Color.WHITE, look, false)
	r.anim_set = "loco"
	return r


func setup(r: TrooperRig, p: LivePlace, s: VetDashSolids, at_: Transform3D) -> VetDashMan:
	super(r, p, s, at_)
	armed = false
	if r.body != null:
		var b := Steps.new(r)
		b.man = self
		b.trails = 0.17
		r.body.boots = b
	return self


# ================================================================ his way

## Along these points (world), the last one where he stops, unless he is to run
## on past it. done: () when he's there.
func go(points: Array, done := Callable(), stops := true) -> void:
	_way = points.duplicate()
	_way_done = done
	_stops = stops


func on_his_way() -> bool:
	return not _way.is_empty()


func _steer() -> void:
	if _way.is_empty():
		return
	var d: Vector3 = _way[0] - pos
	d.y = 0.0
	var last := _way.size() == 1
	var far := d.length()
	if far < ((0.07 if speed < 1.0 else 0.16) if last and _stops else 0.5):
		_way.pop_front()
		if _way.is_empty():
			want = Vector3.ZERO
			if _way_done.is_valid():
				_way_done.call()
			return
		d = _way[0] - pos
		d.y = 0.0
		far = d.length()
		last = _way.size() == 1
	want = d.normalized() * (clampf(far / (1.25 if sprint else 0.75), 0.16, 1.0) if last and _stops else 1.0)


func nod() -> void:
	_nods = 0.0


func tick(dt: float) -> void:
	if dt <= 0.0:
		return
	var from := pos
	if mode == FREE:
		_steer()
	if mode == BOARD:
		_boarding(dt)
	if _nods >= 0.0:
		_nods += dt
		if _nods > 1.5:
			_nods = -1.0
	super(dt)
	_went = Vector3(pos.x - from.x, 0, pos.z - from.z) / dt
	_press_on(dt)
	if mode == BOARD:
		speed = 0.0


func _ground(p: Vector3) -> float:
	if mode == BOARD:
		_y = job.y
		return job.y
	if mode in [CLIMB, LEAP] or not ground.is_valid():
		return super(p)
	# (a step up or down, from a wing to the walkway: over his stride, not all at once)
	var way := _went.limit_length(1.75) * 0.14
	if way.length() < 0.02:
		return float(ground.call(p))
	var sum := 0.0
	for i in range(-2, 3):
		sum += float(ground.call(p + way * i * 0.5))
	return sum / 5.0


## To his place at something: with the speed he came with, and he slows down
## into it.
func _goes_to(at_: Vector3, to: float, dt: float) -> bool:
	var d := Vector3(at_.x - pos.x, 0, at_.z - pos.z)
	var far := d.length()
	var wants := d.normalized() * minf(1.9, sqrt(2.0 * 4.0 * far)) if far > 0.001 else Vector3.ZERO
	var v := _went.move_toward(wants, 12.0 * dt)
	if far <= maxf(0.012, v.length() * dt) and v.length() < 0.8:
		pos += d
		v = d / dt
	else:
		pos += v * dt
	_mine_v = v.length()
	vel = Vector3.ZERO
	_swing(to, 9.0, 5.5, dt)
	return far < 0.03 and absf(angle_difference(yaw, to)) < 0.12


func _free(dt: float) -> void:
	var w := want.limit_length(1.0)
	top = (RUN_V if sprint else WALK_V) * pace * catches
	var was := vel
	var to := w * top
	vel = vel.move_toward(to, (9.0 if w.length() > 0.1 else 11.0) * dt)
	_move(dt)
	var v := vel.length()
	var off := 0.0
	if w.length() > 0.1 and not facing:
		_swing(atan2(w.x, w.z), 9.0 if v > 0.5 else 8.0, 6.0, dt)
	elif turn_to is Vector3 and Vector2(turn_to.x - pos.x, turn_to.z - pos.z).length() > 0.05:
		var y := atan2(turn_to.x - pos.x, turn_to.z - pos.z)
		off = absf(angle_difference(yaw, y))
		_swing(y, 5.6, 3.0, dt)
	else:
		_swing(yaw, 9.0, 7.0, dt)
	_walk_on(v, off, false, false, to.length())
	var acc := (vel - was) / maxf(dt, 0.001)
	_stood = move_toward(_stood, 1.0 if v < 0.25 and _gait == "stand" else 0.0, dt / 0.35)
	var up_ := float(HEELS.get(NODS if _nods >= 0.0 else stands, 0.055 if _nods >= 0.0 else 0.0)) * (1.0 - clampf(v / 0.6, 0.0, 1.0))
	sway.tip_to = fore() * (0.11 * clampf(v / RUN_V, 0.0, 1.0) + up_) + (acc * 0.007).limit_length(0.09)
	sway.crouch_to = 0.02 if v > 0.5 else 0.0


func _walk_on(v: float, off: float, _lows: bool, _fast: bool, wants: float) -> void:
	var goes := maxf(v, minf(wants, v + 1.6))
	if goes > (2.0 if _gait == "jog" else 2.4):
		_gait = "jog"
		_play("run/" + style, clampf(v / float(CrewLife.RUNS[style][0]), 0.7, 1.3), 0.26)
	elif v > 0.25 or off > 0.35 and absf(_yaw_v) > 0.4:
		_gait = "walk"
		_play("act/walk", clampf(maxf(v, 0.8) / WALK_CLIP, 0.45, 1.5), 0.28)
	else:
		_gait = "stand"
		if _nods >= 0.0:
			_play(NODS, 1.0, 0.22)
		else:
			_play(stands, 1.0, settles)


## (SoiMan's own moves ask for a soldier's clips: his hands are free)
func _play(clip: String, pace_ := 1.0, blend := 0.2) -> void:
	match clip:
		"walk_forward":
			super("act/walk", pace_ * 2.01 / WALK_CLIP, blend)
		"idle":
			super(stands, pace_, blend)
		_:
			super(clip, pace_, blend)


# ================================================================ down a ladder

## From the floor up there, his back to the drop: the way he got off it at the
## top, the other way round, then rung by rung, and a step back at the foot.
func climbs_down(l: Dictionary) -> void:
	_eyes_off()
	_way.clear()
	want = Vector3.ZERO
	vel = Vector3.ZERO
	job = l.duplicate()
	job["u"] = float(l.top) * 0.5
	job["y"] = pos.y
	job["v"] = 0.0
	job["on"] = 1.0
	job["stage"] = "turns"
	rise = -1.0
	_go(CLIMB)


func _on_ladder(dt: float) -> void:
	var out: Vector3 = job.out
	var in_ := atan2(-out.x, -out.z)
	match String(job.stage):
		"turns":
			look = null
			sway.tip_to = Vector3.ZERO
			var there := _goes_to(Vector3(job.at.x - out.x * OFF_IN, pos.y, job.at.z - out.z * OFF_IN), in_, dt)
			_play("walk_forward" if _mine_v > 0.35 or absf(_yaw_v) > 0.6 else stands, 0.7, 0.24)
			foot_w = 0.0
			if there or absf(angle_difference(yaw, in_)) < 0.10 and _mine_v < 0.2:
				job["stage"] = "on"
				job["was"] = {"l": _foot_at("l"), "r": _foot_at("r")}
				job["last"] = "l" if (job.was.l - job.was.r).dot(out) > 0.0 else "r"
				job["stage"] = "back"
				job["k"] = 1.0
		"back":
			var k := maxf(0.0, float(job.k) - dt / OFF_TIME)
			job["k"] = k
			var d := lerpf(-OFF, OFF_IN, smoothstep(0.0, 1.0, k) * 0.7 + 0.3 * k)
			var q: Vector3 = job.at - out * d
			_mine_v = Vector2(q.x - pos.x, q.z - pos.z).length() / dt
			pos.x = q.x
			pos.z = q.z
			job["in"] = d
			job["y"] = (job.at as Vector3).y + float(job.top) * SoiKit.RUNG
			_swing(in_, 9.0, 5.0, dt)
			foot_w = 1.0 - smoothstep(0.90, 1.0, k)
			_play(stands, 1.0, 0.45)
			look = pos + out * 0.5 - Vector3.UP * 0.4
			for e in [["l", 0.86], ["r", 0.74]]:
				if k < float(e[1]) and not job.has("has_" + String(e[0])):
					job["has_" + String(e[0])] = true
					reach(e[0], _on_rung.bind(e[0]), 0.4)
			if k <= 0.0:
				job.erase("in")
				job["stage"] = "on"
		_:
			super(dt)
			if job.get("stage", "") == "on" and rise < 0.0 and float(job.u) <= float(job.get("low", 0)) * 0.5 + 0.001:
				for s in ["l", "r"]:
					let_hand(s, 0.4)
				_over()


func _foot_at(s: String) -> Vector3:
	if job.get("stage", "") != "back":
		return super(s)
	job["stage"] = "off"
	var p := super(s)
	job["stage"] = "back"
	return p


# ================================================================ a button

## point: the button (world). out: the way out of the wall it is on.
func press(point: Vector3, out: Vector3, done := Callable(), side := "r") -> void:
	var from := part(side + "_upper")
	job = {"press": 0.0, "point": point, "out": out, "done": done, "side": side, "from": from}
	reach(side, _pressing, 0.46)


func pressing() -> bool:
	return job.has("press")


func _pressing() -> Array:
	var p: Vector3 = job.point
	var out: Vector3 = job.out
	var k := float(job.get("press", 1.0))
	# (up before it, on it, and off it again)
	var on := smoothstep(0.42, 0.60, k) * (1.0 - smoothstep(0.74, 0.92, k))
	var r := right() * (1.0 if job.side == "r" else -1.0)
	# (his palm: a hand's length behind the finger that does it)
	var fing := (-out * 0.93 + Vector3.UP * 0.16 - r * 0.12).normalized()
	return [p + out * (0.135 - 0.028 * on) - Vector3.UP * 0.02 + r * 0.01, fing, (Vector3.DOWN * 0.86 - r * 0.42).normalized(), 0.62, (Vector3.DOWN * 0.9 + r * 0.5).normalized()]


func _press_on(dt: float) -> void:
	if not job.has("press"):
		return
	var was := float(job.press)
	job.press = was + dt
	if was < 0.62 and job.press >= 0.62 and (job.done as Callable).is_valid():
		(job.done as Callable).call()
	if was < 0.90 and job.press >= 0.90:
		let_hand(job.side, 0.42)
	if job.press > 1.4:
		job = {}


# ================================================================ into her cockpit

## Where he stands beside her cockpit to get in, in her own space: on the root
## of her wing, his nose the way hers is.
const BESIDE_HER := Vector3(0.98, 0.0, 0.02)
const RIM := Vector3(0.50, 0.655, -0.50)         ## where his left hand takes hold
const RIM_R := Vector3(0.47, 0.655, 0.16)        ## and then his right, behind him
const CUSHION := -0.175
const SOLE := 0.115                              ## his ankle over what he stands on
const INTO := 2.1                                ## seconds from his first boot off the wing to sitting down

## how: her node, and how high the wing is under him there.
func boards(ship: Node3D, done := Callable()) -> void:
	_eyes_off()
	_way.clear()
	want = Vector3.ZERO
	job = {"ship": ship, "done": done, "y": pos.y, "c": -1.0}
	_go(BOARD)


## Seconds since his boot left the wing, or -1.
func boarding() -> float:
	return float(job.get("c", -1.0)) if mode == BOARD else -1.0


## Up out of the seat and over the rim, onto the root of her wing.
func leaves(ship: Node3D, done := Callable()) -> void:
	_eyes_off()
	_way.clear()
	want = Vector3.ZERO
	vel = Vector3.ZERO
	turn_to = null
	var x := ship.global_transform
	var ahead := x.basis * Vector3.FORWARD
	yaw = atan2(ahead.x, ahead.z)
	var stand := x * BESIDE_HER
	stand.y = x.origin.y + 0.445 + SOLE
	job = {"ship": ship, "done": done, "y": stand.y, "c": INTO, "out": true, "holds": true, "other": true,
		"was": {"l": stand + x.basis * Vector3(-0.10, 0, 0.02), "r": stand + x.basis * Vector3(0.11, 0, 0.05)}}
	_go(BOARD)
	reach("l", _on_rim.bind("l"), 0.01)
	reach("r", _on_rim.bind("r"), 0.01)


func _boarding(dt: float) -> void:
	var ship: Node3D = job.ship
	_her = ship
	var x := ship.global_transform
	var root := x.origin.y + 0.445
	var beside := x * BESIDE_HER
	beside.y = root
	look = x * Vector3(0.0, 0.5, -1.0)
	sway.tip_to = Vector3.ZERO
	sway.crouch_to = 0.0
	var ahead := x.basis * Vector3.FORWARD
	var to := atan2(ahead.x, ahead.z)
	if float(job.c) < 0.0:
		var there := _goes_to(beside, to, dt)
		job.y = lerpf(pos.y, root, 1.0 - exp(-10.0 * dt))
		_play("act/walk" if _mine_v > 0.35 else stands, clampf(_mine_v / WALK_CLIP, 0.5, 1.2) if _mine_v > 0.35 else 1.0, 0.24)
		foot_w = 0.0
		if not job.has("holds") and Vector2(pos.x - beside.x, pos.z - beside.z).length() < 0.45:
			job["holds"] = true
			reach("l", _on_rim.bind("l"), 0.45)
		# (both boots on the wing first: he goes over from there)
		job["calm"] = float(job.get("calm", 0.0)) + dt if there and maxf(part("l_foot").y, part("r_foot").y) < root + SOLE + 0.035 else 0.0
		if float(job.calm) > 0.1 and absf(pos.y - root) < 0.02 and reached("l"):
			job.c = 0.0
			job["was"] = {"l": part("l_foot"), "r": part("r_foot")}
		return
	var out: bool = job.get("out", false)
	var c := float(job.c) + (dt if not out else -dt * 0.92)
	if out:
		c = maxf(c, 0.0)
	job.c = c
	foot_w = smoothstep(0.0, 0.12, c) if out else 1.0
	_play(stands, 1.0, 0.3)
	# His weight goes over the boot that is in, then down between his hands.
	var in_ := TrooperRig.ease(c, 0.34, 1.35)
	var down := TrooperRig.ease(c, 0.55, INTO)
	var local := Vector3(lerpf(BESIDE_HER.x, 0.0, in_), 0.0, lerpf(BESIDE_HER.z, -0.10, in_))
	var p := x * local
	pos.x = p.x
	pos.z = p.z
	job.y = root - 0.06 * sin(PI * clampf(c / 0.6, 0.0, 1.0)) - 0.74 * down
	_swing(to, 9.0, 5.0, dt)
	if c > 0.75 and not job.has("other"):
		job["other"] = true
		reach("r", _on_rim.bind("r"), 0.4)
	if out:
		if c < 0.80 and job.has("other"):
			job.erase("other")
			let_hand("r", 0.45)
		if c < 0.16 and job.has("holds"):
			job.erase("holds")
			let_hand("l", 0.5)
		if c <= 0.0:
			var off: Callable = job.done
			job = {}
			look = null
			_go(FREE)
			if off.is_valid():
				off.call()
		return
	if c >= INTO:
		var done: Callable = job.done
		job["over"] = true
		if done.is_valid():
			job.done = Callable()
			done.call()


func _on_rim(s: String) -> Array:
	var x: Transform3D = _her.global_transform if is_instance_valid(_her) else rig.global_transform
	var b := x.basis
	# (over the rim from outside: his fingers go down into the cockpit; the
	# right one on the same side behind him, till he is over it, then both sides)
	if s == "l":
		var over := TrooperRig.ease(float(job.get("c", 0.0)), 0.62, 1.0)
		var at_ := RIM.lerp(RIM * Vector3(-1, 1, 1), over) + Vector3(0, 0.10 * sin(PI * over), 0)
		return [x * at_, (b * Vector3(-0.35, -0.15, -0.9)).normalized(), (b * Vector3(0.05, -1.0, 0.0)).normalized(), 0.55, (b * Vector3(-0.4, -0.5, 0.6)).normalized()]
	return [x * RIM_R, (b * Vector3(-0.25, -0.2, -0.9)).normalized(), (b * Vector3(-0.05, -1.0, 0.0)).normalized(), 0.5, (b * Vector3(0.7, -0.2, 0.6)).normalized()]


## A boot as he gets in: off the wing, up over the rim, down on the seat.
func _boot_in(s: String) -> Vector3:
	var x: Transform3D = (job.ship as Node3D).global_transform
	var c := maxf(0.0, float(job.c))
	var from: Vector3 = x.affine_inverse() * (job.was[s] as Vector3)
	var start := 0.05 if s == "l" else 0.98
	var u := clampf((c - start) / 0.80, 0.0, 1.0)
	u = u * u * (3.0 - 2.0 * u)
	var to := Vector3(-0.13 if s == "l" else 0.13, CUSHION + SOLE + 0.02, -0.42)
	var mid := Vector3(0.60, RIM.y + 0.34, -0.14 if s == "l" else -0.10)
	var q := 1.0 - u
	# (a curve through the point over the rim)
	var ctl := (mid - from * 0.25 - to * 0.25) * 2.0
	var p := from * q * q + ctl * 2.0 * q * u + to * u * u
	# and on from the seat to the pedals as he sits
	var on := TrooperRig.ease(c, 1.45 if s == "l" else 1.6, INTO)
	p = p.lerp(Vector3(to.x, -0.33, -0.86), on)
	return x * p


## His boots: as ever, and over the rim of a cockpit.
class Steps extends SoiMan.Treads:
	func step(sk: Skeleton3D, dt: float, clip: String, goes: bool, mine: bool, goal = null) -> void:
		var f := man as FlightMan
		shove = Vector3.UP * TALLER * smoothstep(0.0, 1.0, f._stood) if f != null and f.mode == FlightMan.FREE else Vector3.ZERO
		if f != null and f.mode == FlightMan.BOARD and float(f.job.c) >= 0.0:
			for s in ["l", "r"]:
				rig.put_foot(s, f._boot_in(s), f.foot_w)
			_root = Vector3.INF
			return
		super(sk, dt, clip, goes, mine, goal)

	## (a step he sets off with may be over while his clip still swings that
	## boot on: it goes with it then, and isn't pinned down halfway)
	func _stepping(it: One, dt: float, clip: Vector3, yaw: float, floor_y: float, k: float, end) -> void:
		super(it, dt, clip, yaw, floor_y, k, end)
		if end == null and it.step < 0.0 and it.low > DOWN * k:
			it.down = false
