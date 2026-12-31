class_name VetFloorMan
extends VetDashMan
## One of your two men on the floor of the flat, under the rifle across the
## street: he goes bent double and waits on one knee, and when he has to he runs
## for you upright. Built on the pilot's way of moving (VetDashMan); what is new
## is the low walk, the kneeling, and hands that are given things to do and get
## there and back without a jump (reach, let_hand).

const Wrist := preload("res://scripts/veteran/vet_flat_wrist.gd")
const LOOKS_ROUND := 68.0        ## degrees his head goes round from the way he faces
const LOOKS_UP := 38.0           ## and up from the way his chest does
const LOW_WALK := "walk_crouching_forward"
const LOW_CLIP := 1.95           # metres a second the low walk was made for

var low := true                  ## bent double, and on one knee when he waits
var armed := false               ## he has his rifle: he stands and walks as a soldier does
var turn_to: Variant = null      ## where he turns to when he stands still (world)
var facing := false              ## he turns to it on the way too, and quickly
var goal: Variant = null         ## where he goes by himself (world)
var bend := false                ## his back goes down after his hands
var squat := -1.0                ## how far into picking something up he is (a part of the clip), -1 = he isn't
var squat_to := -1.0             ## ... and where he goes on to
var _squat_v := 0.0
var squat_rate := 0.75           ## of the clip a second
var idle_w := 1.0
var _own := {}                   # side -> {"how": Callable, "w", "to", "secs"}
var _walk_k := 0.0
var _last_step := 0.0            # how long he has been taking the last step of a low walk
var _phase := 0.0
var _was := {}
var far := {"hand": 0.0, "foot": 0.0, "hips": 0.0, "head": 0.0}    ## the furthest anything went in one tick (metres)
var far_when := {}
var _last := {}
var clock := 0.0
var _watch: Watch
var _squat_len := 0.0


func setup(r: TrooperRig, p: LivePlace, s: VetDashSolids, at_: Transform3D) -> VetDashMan:
	super(r, p, s, at_)
	_watch = Watch.new()
	_watch.man = self
	r._sk.add_child(_watch)
	# (his elbows bend the way elbows do, wherever his hands are)
	r.hinged["l"] = true
	r.hinged["r"] = true
	return self


## Where a part of him is as you see him (a bone key, or "l_palm", "r_palm").
func part(key: String) -> Vector3:
	return rig.global_transform * (_watch.at[key] as Vector3) if _watch.at.has(key) else rig.bone_pos(key)


## Boots that stay where he puts them, while he picks something up too; the knee
## he is down on lies on the floor (VetDashMan.Footing).
class Soles extends VetDashMan.Footing:
	func step(sk: Skeleton3D, dt: float, clip: String, goes: bool, mine: bool, goal = null) -> void:
		super(sk, dt, clip, goes, mine or clip == "rescue/pick_up", goal)


## The last thing in his skeleton: it notes where everything ended up, after
## the clips are blended and his hands are where they were told to be.
class Watch extends SkeletonModifier3D:
	const KEYS := ["l_upper", "r_upper", "l_calf", "r_calf", "l_hand", "r_hand", "l_foot", "r_foot", "pelvis", "chest", "head"]
	var man: VetFloorMan
	var at := {}

	func _process_modification_with_delta(_delta: float) -> void:
		if man == null:
			return
		var inv := man.rig.global_transform.affine_inverse()
		for k in KEYS:
			at[k] = inv * man.rig.bone_pos(k)
		at["ahead"] = (inv.basis * man.rig.bone_moved("chest").basis.z).normalized()
		at["l_palm"] = inv * man.rig.palm_point("l")
		at["r_palm"] = inv * man.rig.palm_point("r")


## Give a hand something to do. how: -> [point, fingers, palm, grip, elbow].
## arc: how far out of the straight line it goes on the way there (his own space).
func reach(s: String, how: Callable, secs := 0.35, arc := Vector3.ZERO) -> void:
	var o := {"how": how, "w": 0.0, "to": 1.0, "secs": maxf(secs, 0.02), "mix": 1.0, "arc": arc}
	if _own.has(s) and _own[s].has("now"):
		# (from what it was doing, not by way of nothing)
		o.w = float(_own[s].w)
		o.mix = 0.0
		o.from = _own[s].now
	_own[s] = o


func let_hand(s: String, secs := 0.4) -> void:
	if _own.has(s):
		_own[s].to = 0.0
		_own[s].secs = maxf(secs, 0.02)


## How far his palm is from where it should be, once it's there (tests).
func misses(s: String) -> float:
	if not reached(s) or not _own[s].has("now") or float(_own[s].mix) < 1.0:
		return -1.0
	return part(s + "_palm").distance_to(rig.global_transform * (_own[s].now[0] as Vector3))


func reached(s: String) -> bool:
	return _own.has(s) and float(_own[s].w) >= 0.999


func at(p: Vector3, near := 0.12) -> bool:
	return Vector2(p.x - pos.x, p.z - pos.z).length() < near


func fore() -> Vector3:
	return Vector3(sin(yaw), 0, cos(yaw))


func right() -> Vector3:
	return Vector3(-cos(yaw), 0, sin(yaw))


func tick(dt: float) -> void:
	clock += dt
	if not _watch.at.is_empty():
		_measure()
	if rig.body != null and not rig.body.boots is Soles:
		rig.body.boots = Soles.new(rig)
	if goal is Vector3 and mode == FREE:
		var to: Vector3 = goal - pos
		to.y = 0.0
		var d := to.length()
		want = Vector3.ZERO if d < 0.05 else to / d * clampf(d / (0.35 if low else 0.6), 0.16, 1.0)
	var at_what: Variant = look
	look = _seen_from_here(dt)
	super(dt)
	look = at_what
	_arms(dt)


var _eye := Vector2.ZERO         ## where his eyes are going, round and up (radians, his own space), and how fast
var _eye_v := Vector2.ZERO
var _behind := false

## What he looks at, as far as his neck goes and no quicker than a head turns.
## Something that gets behind him he lets go of: his head doesn't go from one
## shoulder to the other for it.
func _seen_from_here(dt: float) -> Variant:
	var head: Vector3 = _watch.at.get("head", Vector3(0, 1.6, 0))
	var goal := Vector2.ZERO
	if look is Vector3:
		var d: Vector3 = (rig.global_transform.affine_inverse() * (look as Vector3) - head).normalized()
		goal = Vector2(atan2(d.x, d.z), asin(clampf(d.y, -1.0, 1.0)))
		_behind = absf(goal.x) > deg_to_rad(118.0 if _behind else 142.0)
		if _behind:
			goal = Vector2.ZERO
	var chest: Vector3 = _watch.at.get("ahead", Vector3.BACK)
	# (bent over, his neck is a level one: it goes round less far)
	var round := deg_to_rad(LOOKS_ROUND) * (1.0 - 0.62 * clampf(-chest.y, 0.0, 1.0))
	goal.x = clampf(goal.x, -round, round)
	goal.y = minf(goal.y, asin(clampf(chest.y, -1.0, 1.0)) + deg_to_rad(LOOKS_UP))
	dt = minf(dt, 0.05)
	_eye_v += ((goal - _eye) * 60.0 - _eye_v * 15.5) * dt
	_eye += _eye_v * dt
	# (bent down for something, his eyes are where his clip has them: on it)
	if look == null or squat_to >= 0.0:
		return null
	return rig.global_transform * (head + Vector3(sin(_eye.x) * cos(_eye.y), sin(_eye.y), cos(_eye.x) * cos(_eye.y)) * 2.0)


func _free(dt: float) -> void:
	var w := want.limit_length(1.0)
	var was := vel
	vel = vel.move_toward(w * top, (7.0 if low else 15.0) * dt)
	_move(dt)
	var v := vel.length()
	var off := 0.0
	if w.length() > 0.1 and not facing:
		_swing(atan2(w.x, w.z), 7.5 if low else 9.0, 4.6 if low else 7.0, dt)
	elif turn_to is Vector3 and Vector2(turn_to.x - pos.x, turn_to.z - pos.z).length() > 0.05:
		var to := atan2(turn_to.x - pos.x, turn_to.z - pos.z)
		off = absf(angle_difference(yaw, to))
		if facing:
			_swing(to, 13.0, 10.0, dt)
		else:
			_swing(to, 6.0, 3.4, dt)
	else:
		_swing(yaw, 9.0, 7.0, dt)
	# (turning round where he is, he steps)
	var steps_on := v > 0.22 or off > 0.35 and absf(_yaw_v) > 0.4
	_walk_k = move_toward(_walk_k, 1.0 if steps_on else 0.0, dt * 4.0)
	if squat_to >= 0.0 and not steps_on:
		_squat_v = move_toward(_squat_v, clampf((squat_to - squat) * 5.5, -squat_rate, squat_rate) * 1.2, dt * 4.5)
		squat = maxf(squat, 0.06) + _squat_v * dt
		if _squat_len <= 0.0:
			_squat_len = TrooperRig.anim_lib("rescue").get_animation("pick_up").length
		rig.drive_to("rescue/pick_up", squat * _squat_len, 0.0, 0.3, 0.0)
	elif low:
		# (on one knee his left boot is ahead: he gets up onto that one, and goes
		# down when it's there again, or his legs would change places on the way)
		var walks := rig.playing().ends_with(LOW_WALK)
		var u := rig.clip_phase()
		_last_step = 0.0 if steps_on or not walks else _last_step + dt
		if steps_on or walks and (u < 0.30 or u > 0.52) and _last_step < 0.8:
			if not walks:
				rig.play_anim(LOW_WALK, 0.34, 0.38)
			_play(LOW_WALK, clampf(v / LOW_CLIP, 0.5, 1.5) if steps_on else 0.95, 0.28)
		else:
			_play("idle_crouching", 1.0, 0.36)
	elif armed:
		_play("run_forward" if v > 2.6 else ("walk_forward" if v > 0.3 else "idle"), clampf(v / 1.9, 0.6, 1.5) if v > 0.3 and v <= 2.6 else 1.0, 0.3)
	elif v > 2.6:
		_play("act/run", clampf(v / RUN_CLIP, 0.7, 1.35), 0.2)
	elif steps_on:
		_play("act/walk", clampf(v / WALK_CLIP, 0.5, 1.6), 0.24)
	else:
		_play("gest/idle_neutral", 1.0, 0.36)
	var acc := (vel - was) / maxf(dt, 0.001)
	sway.tip_to = fore() * (0.17 * clampf(v / RUN, 0.0, 1.0)) + (acc * 0.008).limit_length(0.1)
	if _nurse > 0.0:
		_nurse -= dt
		if _nurse <= 0.0:
			let_hand("l", 0.6)
	if _cower > 0.0:
		_cower -= dt
		sway.tip_to += fore() * 0.42
		if _cower <= 0.0:
			let_hand("l", 0.5)
			let_hand("r", 0.45)
	sway.crouch_to = 0.14 if low and threat else (0.02 if low else (0.0 if v > 0.5 else 0.03))


var _nurse := 0.0

## His left hand on his other shoulder, where it got him.
func nurse(secs := 4.0) -> void:
	_nurse = secs
	reach("l", _on_wound, 0.5)


func _on_wound() -> Array:
	var f := fore()
	var r := right()
	return [part("r_upper") + Vector3.DOWN * 0.05 + f * 0.105 + r * 0.02, (r * 0.85 + Vector3.UP * 0.45).normalized(), (-f * 0.95 - r * 0.2).normalized(), 0.5, (-r * 0.5 + Vector3.DOWN * 0.8 + f * 0.4).normalized()]


var _cower := 0.0

## Something goes past his head: down, and both hands over it.
func cower(secs := 1.1) -> void:
	_cower = secs
	for s in ["l", "r"]:
		reach(s, _over_head.bind(s), 0.24)


func _over_head(s: String) -> Array:
	var r := right() * (1.0 if s == "r" else -1.0)
	var f := fore()
	return [part("head") + r * 0.13 + Vector3.UP * 0.21 + f * 0.02, (-f + Vector3.UP * 0.3 - r * 0.4).normalized(), (Vector3.DOWN - r * 0.4).normalized(), 0.25, (r + f * 0.8).normalized()]


# ================================================================ his hands

## What an arm does by itself while he is down: on one knee a hand lies on it
## and the other hangs; bent double both hang before him and swing a little.
func _idle_hand(s: String) -> Array:
	var k := 1.0 if s == "r" else -1.0
	var f := fore()
	var r := right()
	var sh := part(s + "_upper")
	var kn := part(s + "_calf")
	var other := part(("l" if s == "r" else "r") + "_calf")
	var ahead := smoothstep(-0.06, 0.12, (kn - other).dot(f))
	# (his knee: a hand lies on it, not in it)
	var on := kn + Vector3.UP * 0.115 - f * 0.05
	var reach_k := on - sh
	if reach_k.length() > 0.56:
		on = sh + reach_k.normalized() * 0.56
	var hang := sh + Vector3.DOWN * 0.50 + f * 0.13 + r * k * 0.05
	var p := hang.lerp(on, ahead)
	var fing := Vector3.DOWN.lerp((f * 0.85 + Vector3.DOWN * 0.6).normalized(), ahead)
	var palm := (-r * k).lerp(Vector3.DOWN * 0.8 - f * 0.3, ahead)
	var sw := sin(_phase + (0.0 if s == "l" else PI))
	var go := sh + Vector3.DOWN * 0.42 + f * (0.24 + 0.10 * sw) - r * k * 0.03
	p = p.lerp(go, _walk_k)
	fing = fing.lerp((Vector3.DOWN + f * 0.6).normalized(), _walk_k).normalized()
	palm = palm.lerp(-r * k, _walk_k).normalized()
	return [p, fing, palm, 0.45, (r * k * 0.7 - f * 0.6 + Vector3.DOWN * 0.3).normalized()]


func _arms(dt: float) -> void:
	var b := rig.body
	if b == null or mode == DUCK:
		return
	if _loose and mode == FREE:
		_loose = false
	_phase += dt * 5.2 * clampf(speed / LOW_CLIP, 0.0, 1.6)
	idle_w = move_toward(idle_w, 1.0 if low and squat_to < 0.0 and mode == FREE else 0.0, dt * 3.0)
	# (he bends for what is too far down)
	b.lean_in = move_toward(b.lean_in, 1.0 if bend and not _own.is_empty() else 0.0, dt * 4.0)
	for s in ["l", "r"]:
		var o: Dictionary = _own.get(s, {})
		var w := 0.0
		if not o.is_empty():
			o.w = move_toward(float(o.w), float(o.to), dt / float(o.secs))
			if float(o.w) <= 0.0 and float(o.to) <= 0.0:
				_own.erase(s)
				o = {}
			else:
				w = TrooperRig.ease(float(o.w))
		var h: Array
		if o.is_empty():
			if idle_w <= 0.0:
				b.hands.erase(s)
				continue
			h = _idle_hand(s)
		else:
			h = o.how.call()
			if float(o.mix) < 1.0:
				o.mix = minf(1.0, float(o.mix) + dt / float(o.secs))
				h = _between(_out(o.from), h, TrooperRig.ease(float(o.mix)))
				h[0] += rig.global_basis.orthonormalized() * ((o.arc as Vector3) * sin(TrooperRig.ease(float(o.mix)) * PI))
			o.now = _in(h)
			if idle_w > 0.0 and w < 1.0:
				h = _between(_idle_hand(s), h, w)
		var k := 1.0 - (1.0 - TrooperRig.ease(idle_w)) * (1.0 - w)
		# (BodyLayer eases the weight once more: undo it, so that two halves are a whole)
		# (an elbow is told in his own space)
		h = Wrist.within(rig, s, [h[0], h[1], h[2], h[3], rig.global_basis.orthonormalized().inverse() * (h[4] as Vector3)], part(s + "_upper"))
		b.hands[s] = [h[0], _unease(k), 0.0, {"fingers": h[1], "palm": h[2], "elbow": h[4], "grip": h[3]}]


static func _between(a: Array, b: Array, k: float) -> Array:
	return [a[0].lerp(b[0], k), a[1].lerp(b[1], k).normalized(), a[2].lerp(b[2], k).normalized(), lerpf(a[3], b[3], k), a[4].lerp(b[4], k).normalized()]


## The same, as it is to him (he may turn or walk while a hand is on its way).
func _in(h: Array) -> Array:
	var x := rig.global_transform.affine_inverse()
	return [x * (h[0] as Vector3), x.basis * h[1], x.basis * h[2], h[3], x.basis * h[4]]


func _out(h: Array) -> Array:
	var x := rig.global_transform
	return [x * (h[0] as Vector3), x.basis * h[1], x.basis * h[2], h[3], x.basis * h[4]]


static func _unease(y: float) -> float:
	if y <= 0.0 or y >= 1.0:
		return clampf(y, 0.0, 1.0)
	var lo := 0.0
	var hi := 1.0
	for i in 12:
		var m := (lo + hi) / 2.0
		if TrooperRig.ease(m) < y:
			lo = m
		else:
			hi = m
	return (lo + hi) / 2.0


# ================================================================ tests

func _measure() -> void:
	for e in [["hand", ["l_palm", "r_palm"]], ["foot", ["l_foot", "r_foot"]], ["hips", ["pelvis"]], ["head", ["head"]]]:
		for b in e[1]:
			var p := rig.global_transform * (_watch.at[b] as Vector3)
			if _last.has(b):
				var d := p.distance_to(_last[b])
				if d > float(far[e[0]]):
					far[e[0]] = d
					far_when[e[0]] = "%.2f" % clock
			_last[b] = p


func forget() -> void:
	for k in far:
		far[k] = 0.0
