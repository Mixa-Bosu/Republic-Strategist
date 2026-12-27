class_name VetGunMan
extends VetDashMan
## The same man with a pistol in his hand (VetMain, the main street). He runs
## with it, fires from where he stands or on the move, and from behind something:
## up over what is low, out past the edge of what is tall, and back.
##
##   var m := VetGunMan.new(); m.setup(rig, place, solids, at)     rig: VetMen.make(.., {"gun": true, "pistol": true, ..})
##   m.want = ..; m.aiming = true; m.aim_to = point; m.tick(dt)
##   if m.ready(): m.shot()          he has it up: the kick (the bolt is whoever plays him's)
##
## Aiming, both his hands are on it. Otherwise his left one is on the
## respirator at his hip (VetDashMan.Sway).

const AIM_RUN := 3.5             # metres a second with it up
const UP_IN := 0.17              # out of cover, seconds till he is nearly up
const STEP_OUT := 0.46           # past the edge of something tall

var aiming := false              ## he has it up, or is on his way
var aim_to := Vector3.ZERO       ## where at (the world)
var out_u := 0.0                 # 0 behind it, 1 up over it or out beside it
var _out_side := 1.0             # which edge of it he is out at
var _strafes := ""


func tick(dt: float) -> void:
	if mode == COVER and aiming or mode == FREE and aiming:
		sway.tip_to = Vector3.ZERO
	super(dt)
	_carry()


## Which of its holds it is in, and what it points at.
func _carry() -> void:
	var up := lifted()
	if rig.body != null:
		rig.body.aim_at = aim_to if up else null
		rig.body.aim_rate = 7.0
	sway.holds_to = 0.0 if up or mode in [THROWN, ROLL, DUCK, PULL, PUSH] else 1.0
	if up:
		rig.carry = "rest" if not (cover != null and cover.low) else "low"
		return
	match mode:
		COVER, TAKE:
			rig.carry = "low" if cover != null and cover.low else "wall"
		THROWN, ROLL, DUCK:
			rig.carry = "low"
		_:
			rig.carry = "run" if speed > 2.4 else ("walk" if speed > 0.4 else "rest")


## Is he where he can use it, and does he want to?
func lifted() -> bool:
	return aiming and (mode == FREE or mode == COVER and out_u > 0.35)


## It is up and on it.
func ready() -> bool:
	return lifted() and rig.body != null and rig.body.aim_w > 0.8 and (mode == FREE or out_u > 0.75)


func aim_w() -> float:
	return rig.body.aim_w if rig.body != null else 0.0


func shot() -> void:
	rig.recoil()


## Out of cover with it up: he stands the way he looks already, so he sets off
## from that, and doesn't turn on the spot first.
func leave(to: Vector3) -> void:
	var up := aim_w() > 0.25 and out_u > 0.2
	out_u = 0.0
	if not up:
		super(to)
		return
	peek = 0.0
	free_for = 0.0
	vel = vel * 0.5 + to.limit_length(1.0) * 0.6
	cover = null
	slot = {}
	sway.crouch_to = 0.0
	_go(FREE)


## Can they see him?
func hidden() -> bool:
	return super() and out_u < 0.4


# ---------------------------------------------------------------- in the open

func _free(dt: float) -> void:
	out_u = 0.0
	if not aiming:
		_strafes = ""
		super(dt)
		return
	# He faces what he aims at, and goes whichever way he likes.
	var w := want.limit_length(1.0)
	var was := vel
	vel = vel.move_toward(w * AIM_RUN, 17.0 * dt)
	_move(dt)
	var to := aim_to - pos
	var at := atan2(to.x, to.z)
	_swing(at, 11.0, 8.5, dt)
	var v := vel.length()
	_still = 0.0 if w.length() > 0.1 else _still + dt
	if v < 0.35 and w.length() < 0.1:
		_strafes = ""
		_runs = false
		_play("idle_aiming", 1.0, 0.24)
		if v > 0.12:
			_stands(pos + vel * 0.06, yaw)
	else:
		var a := angle_difference(yaw, atan2(vel.x, vel.z))
		# (which way that is for his legs; the one he is in holds on a little longer)
		var ways := {"forward": 0.0, "left": PI / 2.0, "backward": PI, "right": -PI / 2.0}
		var best := ""
		var least := INF
		for k: String in ways:
			var off := absf(angle_difference(a, ways[k])) - (0.25 if k == _strafes else 0.0)
			if off < least:
				least = off
				best = k
		_strafes = best
		_runs = true
		_play("run_" + best, clampf(v / 4.3, 0.55, 1.2), 0.18)
	var acc := (vel - was) / dt
	sway.tip_to = (acc * 0.010).limit_length(0.10)
	sway.crouch_to = 0.05


# ---------------------------------------------------------------- behind something

## Low: he is down on a knee facing it, not with his back to it.
func _take(dt: float) -> void:
	out_u = 0.0
	if cover == null or not cover.low:
		super(dt)
		return
	if not cover.stands:
		leave(Vector3.ZERO)
		return
	var to: Vector3 = slot.pos - pos
	to.y = 0.0
	var far := to.length()
	var round: Variant = _way_round()
	if round != null and t < 1.6:
		to = (round as Vector3) - pos
		to.y = 0.0
		far += 1.0
		vel = vel.move_toward(to.normalized() * RUN, 30.0 * dt)
	else:
		var w := 8.6
		vel += (to * w * w - vel * 2.0 * w).limit_length(36.0) * dt
		vel = vel.limit_length(RUN * 1.06)
	_move(dt)
	if far > 0.8 and t < 1.2:
		_swing(atan2(to.x, to.z), 14.0, 12.0, dt)
		_play("act/run", clampf(vel.length() / RUN_CLIP, 0.7, 1.3), 0.16)
		sway.tip_to = Vector3(sin(yaw), 0, cos(yaw)) * 0.2
		return
	_swing(_in_yaw(), 13.0, 11.0, dt)
	sway.tip_to = Vector3.ZERO
	_hold(0.24)
	if far > 0.03:
		_stands(slot.pos, _in_yaw())
	if far < 0.06 and vel.length() < 0.4 and absf(angle_difference(yaw, _in_yaw())) < 0.3 or t > 1.6:
		_go(COVER)


func _hold(blend := 0.26) -> void:
	if cover != null and cover.low:
		_play("idle_crouching", 1.0, blend)
	else:
		super(blend)


func _cover(dt: float) -> void:
	if cover == null or not cover.stands:
		leave(Vector3.ZERO)
		return
	var goes := 1.0 if aiming else 0.0
	out_u = move_toward(out_u, goes, dt / (0.26 if goes > out_u else 0.3))
	if out_u <= 0.0:
		if cover.low:
			_low(dt)
		else:
			super(dt)
		return
	if cover.low:
		_over(dt)
	else:
		_past(dt)


## Along it, on his knees or nearly, and away from it.
func _low(dt: float) -> void:
	var out: Vector3 = slot.out
	var along: Vector3 = slot.along
	var a := want.dot(along)
	var o := want.dot(out)
	_away = _away + dt if o > 0.45 and o > absf(a) * 0.55 else 0.0
	if _away > 0.06:
		leave(want)
		return
	_fresh = _fresh or want.length() < 0.3
	_into = _into + dt if o < -0.5 and absf(a) < -o else 0.0
	var half := float(slot.half)
	if _into > (0.1 if _fresh else 0.8):
		var side := _open_side()
		if absf(side) >= 1.0:
			_corner = {"mid": slot.mid, "along": along * side, "far": half + cover.margin, "into": -out}
			leave(along * side)
			_round = 1.8
			return
	var go := 0.0
	if absf(a) > 0.25 and _into <= 0.0:
		go = signf(a) * ALONG_LOW * clampf(absf(a) * 1.3, 0.4, 1.0)
	if go != 0.0 and u * signf(go) >= half - 0.02:
		go = 0.0
		_edge += dt
		if _edge > 0.24:
			leave(want)
			return
	else:
		_edge = maxf(0.0, _edge - dt * 3.0)
	u = clampf(u + go * dt, -maxf(half, absf(u)), maxf(half, absf(u)))
	_to_place((slot.mid as Vector3) + along * u + out * GAP, dt)
	_swing(_in_yaw(), 13.0, 11.0, dt)
	sway.tip_to = Vector3.ZERO
	sway.crouch_to = 0.12
	peek = 0.0
	if go != 0.0:
		var x := Vector3(cos(yaw), 0, -sin(yaw))
		_side = signf(x.dot(along) * go)
		_play("walk_crouching_left" if _side > 0.0 else "walk_crouching_right", clampf(absf(vel.dot(along)) / 1.6, 0.5, 1.5), 0.2)
	else:
		_hold()


## Up over it, both feet where they are.
func _over(dt: float) -> void:
	var a := want.dot(slot.along)
	var half := float(slot.half)
	u = clampf(u + a * 1.5 * dt, -maxf(half, absf(u)), maxf(half, absf(u)))
	_to_place((slot.mid as Vector3) + (slot.along as Vector3) * u + (slot.out as Vector3) * (GAP + 0.04), dt)
	_face_it(dt)
	sway.tip_to = Vector3.ZERO
	sway.crouch_to = 0.05
	if not aiming:
		_hold(0.26)
	else:
		_play("idle_aiming", 1.0, 0.22)
		_stands(pos, yaw)


## A step out beside it, and he faces the street.
func _past(dt: float) -> void:
	var along: Vector3 = slot.along
	var half := float(slot.half) + cover.margin
	if aiming and out_u < 0.12:
		var s := _open_side()
		_out_side = signf(s) if absf(s) >= 1.0 else (1.0 if u >= 0.0 else -1.0)
	var way: float = absf(_out_side * half - u)
	# (far from its edge he goes there first)
	if way > 0.7 and aiming:
		out_u = minf(out_u, 0.2)
		u = move_toward(u, _out_side * float(slot.half), 3.0 * dt)
	var k := smoothstep(0.0, 1.0, out_u)
	var to: Vector3 = (slot.mid as Vector3) + along * (u + (_out_side * (half + STEP_OUT) - u) * k) + (slot.out as Vector3) * (GAP - 0.1 * k)
	_to_place(to, dt)
	sway.tip_to = Vector3.ZERO
	sway.crouch_to = 0.04
	if aiming:
		_face_it(dt)
		_play("idle_aiming", 1.0, 0.26)
		_stands(to, yaw)
	else:
		_swing(_in_yaw(), 13.0, 11.0, dt)
		_side = 1.0 if _out_side * Vector3(cos(yaw), 0, -sin(yaw)).dot(along) > 0.0 else -1.0
		_hold(0.3)
		_stands(to, _in_yaw())


func _face_it(dt: float) -> void:
	var to := aim_to - pos
	var at := atan2(to.x, to.z)
	# (no further round than a right angle from the thing itself)
	var off := clampf(angle_difference(_in_yaw(), at), -1.35, 1.35)
	_swing(_in_yaw() + off, 11.0, 8.0, dt)


func _to_place(to: Vector3, dt: float) -> void:
	to.y = 0.0
	var here := Vector3(pos.x, 0, pos.z)
	var w := 14.0
	vel += ((to - here) * w * w - vel * 2.0 * w).limit_length(46.0) * dt
	pos.x += vel.x * dt
	pos.z += vel.z * dt


func tall() -> float:
	if mode == COVER and cover != null and cover.low:
		return lerpf(1.16, 1.5, smoothstep(0.0, 1.0, out_u))
	return super()
