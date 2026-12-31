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
const STEP_OUT := 0.26           # past the edge of something tall his middle goes, and as much again he leans
const KNEEL := 0.84              # his middle from what he kneels behind
const TO_EDGE := 1.5             # as far as he goes along a wall by himself, to be at the end of it

var aiming := false              ## he has it up, or is on his way
var aim_to := Vector3.ZERO       ## where at (the world)
var vents := false               ## it is too hot: he holds it open before his chest till the steam is out
var ducks := false               ## something is about to come his way: he keeps his head in
var out_u := 0.0                 # 0 behind it, 1 up over it or out beside it
var _out_side := 1.0             # which edge of it he is out at
var _faces := 1.0                # behind something tall his shoulder is to it: which way along it he looks
var _strafes := ""
var _duck_w := 0.0
var _bend := 0.0                 # how far he is down on his knees, and is to be
var _bend_to := 0.0


func tick(dt: float) -> void:
	if mode == COVER and aiming or mode == FREE and aiming:
		sway.tip_to = Vector3.ZERO
	_duck_w = move_toward(_duck_w, 1.0 if ducks else 0.0, dt * (6.0 if ducks else 1.8))
	_bend_to = 0.0
	super(dt)
	if mode == DEAD:
		return
	_bend = lerpf(_bend, _bend_to, 1.0 - exp(-10.0 * dt))
	if rig.body != null and rig.body.boots is Footing:
		(rig.body.boots as Footing).bend = _bend
	_carry()


## Which of its holds it is in, and what it points at.
func _carry() -> void:
	var up := lifted()
	if rig.body != null:
		rig.body.aim_at = aim_to if up else null
		rig.body.aim_rate = 7.0 if up else 11.0       # (in again quicker than out)
	sway.holds_to = 0.0 if up or vents or mode in [THROWN, ROLL, DUCK, PULL, PUSH] else 1.0
	if up:
		# (from up at his chest it goes straight out, not by way of his hip)
		rig.carry = "rest" if cover == null else ("low" if cover.low else "wall")
		return
	if vents and mode in [FREE, COVER, TAKE]:
		rig.carry = "reload"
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
	var go := _free_way(w * AIM_RUN, dt) if w.length() > 0.1 else Vector3.ZERO
	if go == Vector3.ZERO:
		w = go
	var was := vel
	vel = vel.move_toward(go, 17.0 * dt)
	_brakes(go)
	_move(dt)
	if free_for >= 0.4:
		_elbow_room(dt)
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
	_bend_to = 0.05


# ---------------------------------------------------------------- behind something

## Low: he is down on a knee facing it. Tall: his shoulder is to it, and he
## looks along it to the end he can shoot from. Never with his back to it: from
## there he had to come half round before he could aim at anything.
func take(s: Dictionary) -> void:
	super(s)
	out_u = 0.0
	if cover.low:
		return
	var side := _open_side()
	_faces = signf(side) if side != 0.0 else (1.0 if u >= 0.0 else -1.0)
	var end := _faces * float(slot.half)
	if absf(side) >= 1.0 and absf(end - u) < TO_EDGE:
		u = end
		slot.pos = (slot.mid as Vector3) + (slot.along as Vector3) * u + (slot.out as Vector3) * room_for(false)


## Facing it on one knee he needs room for the leg he has before him.
func room_for(low: bool) -> float:
	return KNEEL if low else STANDS


## Behind something tall he has to get out past an end of it to shoot. Is one of
## them open?
func has_end(s: Dictionary) -> bool:
	if (s.cover as VetDashCover).low:
		return true
	var was := [slot, cover, u]
	slot = s
	cover = s.cover
	u = s.u
	var side := _open_side()
	slot = was[0]
	cover = was[1]
	u = was[2]
	return absf(side) >= 1.0


## Which way he is turned behind it.
func _stand_yaw() -> float:
	if cover == null or cover.low:
		return _in_yaw()
	var a: Vector3 = (slot.along as Vector3) * _faces
	return atan2(a.x, a.z)


func put_in(s: Dictionary) -> void:
	super(s)
	put_at(s.pos, _stand_yaw())


func _take(dt: float) -> void:
	out_u = 0.0
	if cover == null or not cover.stands:
		leave(Vector3.ZERO)
		return
	var far := _comes_to(dt)
	if far < 0.0:
		return
	if far > 0.8 and (t < 1.2 or _end != 0.0):
		_swing(atan2(_to_go.x, _to_go.z), 14.0, 12.0, dt)
		_play("act/run", clampf(vel.length() / RUN_CLIP, 0.7, 1.3), 0.16)
		sway.tip_to = Vector3(sin(yaw), 0, cos(yaw)) * 0.2
		return
	var stand := _stand_yaw()
	_swing(stand, 13.0, 11.0, dt)
	sway.tip_to = Vector3.ZERO
	_hold(0.24)
	if far > 0.03:
		_stands(slot.pos, stand)
	if far < 0.06 and vel.length() < 0.4 and absf(angle_difference(yaw, stand)) < 0.3 or t > 1.6 and far < 0.5:
		_go(COVER)


func _hold(blend := 0.26) -> void:
	_play("idle_crouching" if cover != null and cover.low else "pistol/idle", 1.0, blend)


## Along something tall: he walks, and looks where he goes.
func _against(go: float, dt: float) -> void:
	if go != 0.0:
		_faces = signf(go)
	_swing(_stand_yaw(), 11.0, 8.0, dt)
	sway.tip_to = (slot.along as Vector3) * peek * lerpf(0.2, -0.08, _duck_w)
	sway.crouch_to = lerpf(0.04, 0.16, _duck_w)
	_bend_to = lerpf(0.03, 0.1, _duck_w)
	if go != 0.0:
		_play("pistol/walk", clampf(absf(vel.dot(slot.along)) / WALK_CLIP, 0.5, 1.5), 0.22)
	else:
		_hold(0.28)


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
	if go != 0.0 and (u * signf(go) >= half - 0.02 or not _room(u + signf(go) * 0.08)):
		go = 0.0
		_edge += dt
		if _edge > 0.24:
			leave(want)
			return
	else:
		_edge = maxf(0.0, _edge - dt * 3.0)
	u = clampf(u + go * dt, -maxf(half, absf(u)), maxf(half, absf(u)))
	_to_place((slot.mid as Vector3) + along * u + out * KNEEL, dt)
	_swing(_in_yaw(), 13.0, 11.0, dt)
	# (his eyes are over the top of it till somebody fires at them)
	sway.tip_to = Vector3.ZERO
	sway.crouch_to = lerpf(0.02, 0.24, _duck_w)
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
	_to_place((slot.mid as Vector3) + (slot.along as Vector3) * u + (slot.out as Vector3) * KNEEL, dt)
	_face_it(dt)
	sway.tip_to = Vector3.ZERO
	sway.crouch_to = 0.05
	_bend_to = 0.13
	if not aiming:
		# (it comes in over the top of it before he goes down)
		if aim_w() < 0.45 or out_u < 0.4:
			_hold(0.26)
	else:
		_play("idle_aiming", 1.0, 0.22)
		_stands(pos, yaw)


## A step past the end of it and a quarter turn, the rest he leans.
func _past(dt: float) -> void:
	var along: Vector3 = slot.along
	var half := float(slot.half) + cover.margin
	if aiming and out_u < 0.12:
		var s := _open_side()
		if absf(s) < 1.0:
			# (something stands at both ends of it: he stays where he is)
			out_u = 0.0
			_against(0.0, dt)
			return
		_out_side = signf(s)
		_faces = _out_side
	var end := _out_side * float(slot.half)
	# (far from its end he goes there first)
	if aiming and absf(end - u) > 0.35:
		out_u = minf(out_u, 0.1)
		u = move_toward(u, end, 3.4 * dt)
		_to_place((slot.mid as Vector3) + along * u + (slot.out as Vector3) * STANDS, dt)
		_swing(_stand_yaw(), 12.0, 10.0, dt)
		sway.tip_to = along * _out_side * 0.14
		var pace := absf(vel.dot(along))
		if pace > 2.2 or absf(end - u) > 0.9:
			_play("pistol/run", clampf(pace / RUN_CLIP, 0.7, 1.3), 0.18)
		else:
			_play("pistol/walk", clampf(pace / WALK_CLIP, 0.6, 1.6), 0.18)
		return
	u = move_toward(u, end, 1.2 * dt)
	var k := smoothstep(0.0, 1.0, out_u)
	var to: Vector3 = (slot.mid as Vector3) + along * lerpf(u, _out_side * (half + STEP_OUT), k) + (slot.out as Vector3) * (STANDS + 0.07 * k)
	var at: Vector3 = (slot.mid as Vector3) + along * (_out_side * (half + STEP_OUT) if aiming else u) + (slot.out as Vector3) * (STANDS + (0.07 if aiming else 0.0))
	_to_place(to, dt)
	sway.tip_to = along * _out_side * 0.17 * k
	sway.crouch_to = 0.04
	_bend_to = 0.05
	if aiming:
		_face_it(dt)
		_play("idle_aiming", 1.0, 0.26)
		_stands(at, _yaw_at())
	else:
		_swing(_stand_yaw(), 11.0, 8.0, dt)
		_hold(0.3)
		_stands(at, _stand_yaw())


## Which way he stands when he aims from there: at it, but no further round
## than a right angle from the thing itself; the rest his back turns, as far as
## a back does.
func _yaw_at() -> float:
	var to := aim_to - pos
	var off := angle_difference(_in_yaw(), atan2(to.x, to.z))
	return _in_yaw() + signf(off) * maxf(minf(absf(off), 1.35), absf(off) - 0.7)


func _face_it(dt: float) -> void:
	_swing(_yaw_at(), 11.0, 8.0, dt)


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
