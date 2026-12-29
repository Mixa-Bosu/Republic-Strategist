class_name RidgeTrenchMan
extends SoiMan
## A man in our trench while they come over the back of it (RidgeTrench): Rook,
## whom you play, and the ones with him. He runs with his DC-15S in both hands,
## goes any way he likes with it at his shoulder, and gets down behind the lip
## and up again to fire over it.
##
##   man.want = ..; man.aiming = true; man.aim_to = point; man.low = ..; man.tick(dt)
##   if man.ready(): man.shot()

const AIM_RUN := 3.0             ## metres a second with it up
const AIM_LOW := 1.7
const CLIP := 4.3                ## what the running clips were made for, and the low ones
const CLIP_LOW := 2.0
const WIDE := 0.22               ## as far as he is in somebody else's way (metres)

var aiming := false              ## he has it up, or is on his way
var aim_to := Vector3.ZERO       ## where at (the world)
var down := false                ## he keeps behind the lip when he isn't firing
var hands_full := false          ## he has something else to do with them (the handset)
var _way := ""                   # which way his legs go, with it up


func setup(r: TrooperRig, p: LivePlace, s: VetDashSolids, at_: Transform3D) -> VetDashMan:
	super(r, p, s, at_)
	style = "pump"
	pace = 1.3
	return self


func tick(dt: float) -> void:
	if mode == FREE:
		crouched = down and not aiming
	super(dt)


## It is up and on it.
func ready() -> bool:
	return aiming and mode == FREE and rig.body != null and rig.body.aim_w > 0.8 and _k < 0.35


## How far it is up, 0 to 1.
func aim_w() -> float:
	return rig.body.aim_w if rig.body != null else 0.0


func shot() -> void:
	rig.recoil()


## Nobody outside the trench sees him.
func hidden() -> bool:
	return mode == FREE and _k > 0.6


func _free(dt: float) -> void:
	if not aiming:
		_way = ""
		foe = null
		super(dt)
		return
	# He faces what he aims at, and goes whichever way he likes.
	foe = aim_to
	var low_ := _k > 0.5
	var w := want.limit_length(1.0)
	var was := vel
	vel = vel.move_toward(w * (AIM_LOW if low_ else AIM_RUN), (15.0 if not low_ else 9.0) * dt)
	_move(dt)
	var to := aim_to - pos
	var at_ := atan2(to.x, to.z)
	_swing(at_, 11.0, 8.5, dt)
	var v := vel.length()
	if v < 0.35 and w.length() < 0.1:
		_way = ""
		_gait = "stand"
		_play("idle_crouching_aiming" if low_ else "idle_aiming", 1.0, 0.24)
	else:
		var a := angle_difference(yaw, atan2(vel.x, vel.z))
		# (which way that is for his legs; the one he is in holds on a little longer)
		var ways := {"forward": 0.0, "left": PI / 2.0, "backward": PI, "right": -PI / 2.0}
		var best := ""
		var least := INF
		for k: String in ways:
			var off := absf(angle_difference(a, ways[k])) - (0.25 if k == _way else 0.0)
			if off < least:
				least = off
				best = k
		_way = best
		_gait = "aims"
		if low_:
			_play("walk_crouching_" + best, clampf(v / CLIP_LOW, 0.5, 1.2), 0.2)
		else:
			_play("run_" + best, clampf(v / CLIP, 0.55, 1.2), 0.18)
	if rig.body != null:
		rig.body.aim_at = foe
		rig.body.aim_rate = 8.0
	var acc := (vel - was) / dt
	sway.tip_to = (acc * 0.010).limit_length(0.10)
	sway.crouch_to = 0.05


## How far along a shot it meets him, or -1.
func struck(from: Vector3, way: Vector3, kindly := 0.0) -> float:
	if mode == DEAD:
		return -1.0
	return HubWalk.ray_cylinder(from, way, pos, 0.24 + kindly, lerpf(1.84, 1.24, _k))
