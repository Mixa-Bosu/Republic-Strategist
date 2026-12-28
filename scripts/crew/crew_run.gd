extends SkeletonModifier3D
## How a man runs, on top of the clip he runs in (CrewLife.RUNNERS): the lean
## he has, his elbows, his shoulders, how high he picks his feet up, a limp.
## Casper, Dec 24, on five men running for the Mixoo-1: "make sure they're not
## all running the same, they've all got the same pose in the still".
##
## Its place is after the player and CrewFlow and before CrewBody, which then
## puts his boots on the deck. While he doesn't run it does nothing.

const CrewRun := preload("res://scripts/crew/crew_run.gd")
const COMES := 0.35           # seconds till he runs his own way, and till he's back out of it
const LEAN := 8.0             # how quickly his weight goes forward or back (a spring's pull)
const THROWN := 0.62          # how much he leans into getting going, of what it would take not to fall over
const HELD := 0.45            # and back against it as he brakes
const SITS := 0.025           # metres his hips go down into it, braking as hard as he can
const BANKS := 0.55           # the same for a bend
const BANKED := 13.0          # ... and degrees at the most, however sharp it is
const CLEARS := 0.06          # metres a boot is off the deck, half way through its swing, at the least
const STAYS := 1.02           # metres he gets past a boot that's down
const TOES := 0.22            # metres behind him his heel comes off the deck at the latest
const QUICK := 45.0           # how quickly it gets there
const COMES_DOWN := [28.0, 11.0]      # and how quickly his boots come down once he runs no more: the one he lands on, the other
const G := 9.8
const LEG := 0.86             # metres from his hip to the ground, running
const BEARS := 42.0           # degrees his knee is bent at the most while he's on that leg: more, and he runs sitting down
const RIDES := [-0.01, 0.075]          # metres his hips may be higher for it
const BOBS := 0.095           # metres he goes up and down at the most, with nothing of his own in it
const FOLDS := 108.0          # degrees his knee folds up at least, as that leg comes through under him
const HEELS := 0.13           # metres his boot goes up for it, at the most
const LEANS := 4.0            # degrees he leans forward, whoever the clip came off (his own is on top of that)
const NODS := 0.4             # how much of the clip's nodding of his back is left: he holds it still
const REACH := 0.985          # how nearly straight a leg gets before his heel comes up for it
const ROUND := 32             # how finely his clip is looked at
const FISTS := 0.72           # how far his hands are shut, loosely (in the clips the left one is a claw)

var rig: TrooperRig
var body: CrewBody
var way := {}                 # CrewLife.RUNNERS: how he does it
var on := false               # he's in a run now
var push := 0.0               # m/s2 he speeds up with, or brakes with (below 0)
var speed := 0.0              # m/s he goes at
var bend := 0.0               # and what pulls at him in a bend, to his left

var _w := 0.0
var _lean := Vector2.ZERO     # degrees forward and to his left that his weight is over, and how fast that changes
var _lean_v := Vector2.ZERO
var _chin := 0.0              # how far down he looks, evened out over a few steps
var _set := false
var _clip := ""
var _u := 0.0                 # how far through a round he is, 0 (his left boot lands) to 1, and rounds a second
var _rate := 1.4
var _steps := [0.0, 0.25, 0.5, 0.25]     # when his left boot lands and how long he's on it, and his right
var _goes := [0.0, 0.0]       # how far along his way it was a frame ago
var _tip := [0.0, 0.0]        # radians it's more on its toes
var _high := [0.0, 0.0]       # metres each boot is higher than his clip has it
var _mean := {}               # bone -> the middle of its swing in this clip
var _legs_do := {}            # what his legs do in it (`_look_at_legs`)
var _rides := 0.0             # metres his hips are higher than his clip has them
var _rides_to := 0.0
var _rides_at := -1.0         # ... worked out for strides this long
var _b := {}
var _runs := false            # ... and the clip he's in is one
var _own := {}                # arm bone -> what's his own in it, on top of the clip, as he last ran ...
var _own_w := 1.0             # ... and how much of his way he was in then

static var _means := {}
static var _all_legs := {}


static func on_rig(r: TrooperRig, b: CrewBody) -> Node:
	var sk := r.skeleton()
	for c in sk.get_children():
		if c is CrewRun:
			(c as CrewRun).body = b
			sk.move_child(c, b.get_index())
			return c
	var m := CrewRun.new()
	m.rig = r
	m.body = b
	for i in sk.get_bone_count():
		var n := sk.get_bone_name(i)
		if n.contains("Bip01_"):
			m._b[n.get_slice("Bip01_", 1)] = i
	sk.add_child(m)
	sk.move_child(m, b.get_index())
	return m


## Has he anything of a run in him?
func busy() -> bool:
	return on or _w > 0.0


func off() -> void:
	on = false
	_w = 0.0
	_set = false
	_own = {}


func _process_modification_with_delta(delta: float) -> void:
	if not on and _w <= 0.0:
		return
	var sk := get_skeleton()
	if sk == null or rig == null or body == null or body._feet.is_empty() or delta <= 0.0:
		return
	var clip := rig.playing()
	# (he may have stopped since he was told: his next clip isn't a run)
	_runs = on and clip.begins_with("run/")
	_w = move_toward(_w, 1.0 if _runs else 0.0, delta / COMES)
	var w := smoothstep(0.0, 1.0, _w)
	if w <= 0.0:
		_set = false
		return
	# (his weight and his legs are in it from the first step on, his arms a moment later)
	var soon := smoothstep(0.0, 1.0, minf(1.0, _w * 2.5))
	if _runs and clip != _clip:
		_clip = clip
		_learn(clip)
	var me := rig.global_transform.orthonormalized()
	var left := me.basis.x
	var ahead := me.basis.z
	var at := sk.global_transform
	var world := at.basis.get_rotation_quaternion()
	# (out of it again, his shoulders go on as they were going)
	_u = rig.clip_phase() if _runs else fposmod(_u + delta * _rate, 1.0)
	if _runs:
		_rate = rig._player.speed_scale / maxf(rig._player.current_animation_length, 0.1)
	var u := _u
	var beat: Array = CrewLife.RUNS.get(_clip.trim_prefix("run/").trim_suffix("_gun"), [])
	if beat.size() > 5:
		_steps = [0.0, float(beat[3]), float(beat[4]), fposmod(float(beat[5]) - float(beat[4]), 1.0)]
		# (long strides: he can't stay on a boot longer than his leg reaches)
		var most := STAYS / (float(beat[0]) * float(beat[1]) * maxf(body.stride, 0.2))
		for k in [1, 3]:
			var over := maxf(0.0, float(_steps[k]) - most)
			_steps[k - 1] += over * 0.35
			_steps[k] -= over
	var l_mid := float(_steps[0]) + float(_steps[1]) * 0.5
	var r_mid := float(_steps[2]) + float(_steps[3]) * 0.5
	var on_left := cos(TAU * (u - l_mid))            # 1 as he bears on his left leg, -1 on his right
	var on_right := cos(TAU * (u - r_mid))
	var side := (on_left - on_right) * 0.5

	# His weight: into it as he gets going, back as he brakes, and into a bend.
	var throws := rad_to_deg(atan(push / G)) * (THROWN if push > 0.0 else HELD)
	var to := Vector2(throws, BANKED * tanh(rad_to_deg(atan(bend / G)) * BANKS / BANKED))
	var dt := minf(delta, 0.05)
	_lean_v += ((to - _lean) * LEAN * LEAN - _lean_v * 2.0 * LEAN) * dt
	_lean += _lean_v * dt
	var brakes := clampf(-_lean.x / 16.0, 0.0, 1.0)

	# Where his clip has his boots: they stay there, whatever his hips do.
	var boots := []
	for f: CrewBody.Foot in body._feet:
		var foot := at * sk.get_bone_global_pose(f.foot)
		var low := minf(minf((foot * f.heel).y, (foot * f.ball).y), (at * sk.get_bone_global_pose(f.toe) * f.tip).y) - me.origin.y
		boots.append([foot, low, foot * f.heel, foot * f.ball])

	var hips: int = _b.Pelvis
	var up_by := sk.get_bone_parent(hips)
	var hip_to := (at * sk.get_bone_global_pose(up_by)).basis if up_by >= 0 else at.basis
	var shift := ahead * (sin(deg_to_rad(_lean.x)) * LEG * 0.42) + left * (sin(deg_to_rad(_lean.y)) * LEG * 0.7)
	_ride(delta)
	shift += Vector3.DOWN * (_p("sit") + brakes * SITS - _rides)
	shift += left * side * deg_to_rad(_p("roll")) * 0.32
	if _mean.has(hips) and _bobs() != 1.0:
		var high := (hip_to * (sk.get_bone_pose_position(hips) - Vector3(_mean[hips]))).y
		shift.y += high * (_bobs() - 1.0)
	var bad := _p("limp")
	if bad != 0.0:
		# (he's quickly over the bad leg, 1 the left, and drops onto the good one)
		shift.y += absf(bad) * 0.022 * (on_left if bad > 0.0 else on_right)
	sk.set_bone_pose_position(hips, sk.get_bone_pose_position(hips) + hip_to.inverse() * shift * soon)

	var holds := 0.0
	if not _legs_do.is_empty():
		var back := me.basis.inverse() * (at * sk.get_bone_global_pose(_b.Spine4).origin - at * sk.get_bone_global_pose(hips).origin)
		var stoops := rad_to_deg(atan2(back.z, back.y))
		holds = LEANS + (stoops - float(_legs_do.leans)) * NODS - stoops
	var lean := (_lean.x + _p("lean") + holds) * soon
	var tips := (_lean.y + side * _p("roll") + (absf(bad) * 5.0 * (on_left if bad > 0.0 else -on_right))) * w
	var turns := _p("twist") * cos(TAU * u) * w
	_turn(sk, world, "Pelvis", Quaternion(left, deg_to_rad(lean * 0.5)) * Quaternion(ahead, -deg_to_rad(_lean.y * w * 0.6)))
	var third := Quaternion(left, deg_to_rad(lean * 0.5 / 3.0)) * Quaternion(ahead, -deg_to_rad((tips - _lean.y * w * 0.6) / 3.0)) * Quaternion(Vector3.UP, deg_to_rad(turns / 3.0))
	for b in ["Spine", "Spine1", "Spine2"]:
		_turn(sk, world, b, third)

	_legs(sk, at, world, me, boots, u, w, delta)
	if not rig.armed or rig.gun_away or (rig.gun_node() != null and not rig.gun_node().visible):
		_arms(sk, at, world, me, w)
	elif _p("port") != 0.0:
		# (both arms round the line through his shoulders: the rifle stays in both hands)
		var chest := world * sk.get_bone_global_pose(_b.Spine4).basis.get_rotation_quaternion() * sk.get_bone_global_rest(_b.Spine4).basis.get_rotation_quaternion().inverse() * world.inverse()
		var across := (chest * left).normalized()
		for s in ["L_UpperArm", "R_UpperArm"]:
			_turn(sk, world, s, Quaternion(across, -deg_to_rad(_p("port") * w)))
	_head(sk, world, me, u, turns, w, delta)
	# (CrewBody holds a man upright who walks; this one leans as he likes)
	body._tall = minf(body._tall, 1.0 - soon)


func _p(what: String, else_ := 0.0) -> float:
	return float(way.get(what, else_))


func _turn(sk: Skeleton3D, world: Quaternion, bone: String, by: Quaternion) -> void:
	if _b.has(bone):
		body._twist(sk, world, _b[bone], by)


## What his legs do in a clip, looked at once: where each hip and ankle is (in his
## own frame, metres), how low the lowest of that boot is, and how much further
## up it has to come for his knee to fold as a runner's does.
func _look_at_legs(clip: String) -> void:
	var sk := get_skeleton()
	var to_me := rig.global_transform.orthonormalized().affine_inverse() * sk.global_transform
	var key := "%s %.2f" % [clip, to_me.basis.get_scale().y]
	_rides_at = -1.0
	if _all_legs.has(key):
		_legs_do = _all_legs[key]
		return
	_legs_do = {}
	var a := rig._player.get_animation(clip) if rig._player.has_animation(clip) else null
	if a == null or body._feet.is_empty():
		return
	var turns := {}
	var moves := {}
	for t in a.get_track_count():
		var b := sk.find_bone(String(a.track_get_path(t)).get_slice(":", 1))
		if a.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			turns[b] = t
		elif a.track_get_type(t) == Animation.TYPE_POSITION_3D:
			moves[b] = t
	var on := func(b: int, u: float) -> Transform3D:
		var out := Transform3D.IDENTITY
		while b >= 0:
			var own := sk.get_bone_rest(b)
			if turns.has(b):
				own.basis = Basis(a.rotation_track_interpolate(turns[b], a.length * u))
			if moves.has(b):
				own.origin = a.position_track_interpolate(moves[b], a.length * u)
			out = own * out
			b = sk.get_bone_parent(b)
		return to_me * out
	var legs := []
	for i in 2:
		var f: CrewBody.Foot = body._feet[i]
		var hips := PackedVector3Array()
		var ankles := PackedVector3Array()
		var lows := PackedFloat32Array()
		var thigh := 0.0
		var calf := 0.0
		var least := INF
		var at := 0.0
		for k in ROUND:
			var u := k / float(ROUND)
			var h: Vector3 = (on.call(f.thigh, u) as Transform3D).origin
			var n: Vector3 = (on.call(f.calf, u) as Transform3D).origin
			var foot: Transform3D = on.call(f.foot, u)
			var toe: Transform3D = on.call(f.toe, u)
			hips.append(h)
			ankles.append(foot.origin)
			lows.append(minf(minf((foot * f.heel).y, (foot * f.ball).y), (toe * f.tip).y))
			thigh = h.distance_to(n)
			calf = n.distance_to(foot.origin)
			if h.distance_to(foot.origin) < least:
				least = h.distance_to(foot.origin)
				at = u
		legs.append({"hips": hips, "ankles": ankles, "lows": lows, "thigh": thigh, "calf": calf, "folds": at,
				"heel": clampf(least - _far(thigh, calf, FOLDS), 0.0, HEELS)})
	var highs := []
	var mid := 0.0
	var leans := 0.0
	for k in ROUND:
		var back: Vector3 = (on.call(_b.Spine4, k / float(ROUND)) as Transform3D).origin - (on.call(_b.Pelvis, k / float(ROUND)) as Transform3D).origin
		leans += rad_to_deg(atan2(back.z, back.y)) / ROUND
		highs.append(((legs[0].hips[k] as Vector3).y + (legs[1].hips[k] as Vector3).y) * 0.5)
		mid += float(highs[k]) / ROUND
	_legs_do = {"legs": legs, "mid": mid, "leans": leans, "bobs": float(highs.max()) - float(highs.min())}
	_all_legs[key] = _legs_do


## How much of his clip's up and down he has.
func _bobs() -> float:
	return _p("bounce", 1.0) * (minf(1.0, BOBS / maxf(float(_legs_do.bobs), 0.01)) if not _legs_do.is_empty() else 1.0)


## From his hip to his ankle with his knee bent so many degrees.
static func _far(thigh: float, calf: float, bent: float) -> float:
	return sqrt(thigh * thigh + calf * calf + 2.0 * thigh * calf * cos(deg_to_rad(bent)))


## How high he rides: so that the leg he's on is bent as a runner's is, no more.
## These clips came off people of another build, and his strides are shorter or
## longer than theirs: as they are his knees stay bent all the way round.
func _ride(delta: float) -> void:
	if _legs_do.is_empty() or not _runs:
		return
	var long := body.stride
	if absf(long - _rides_at) > 0.02:
		_rides_at = long
		var up := 0.0
		for i in 2:
			var leg: Dictionary = _legs_do.legs[i]
			var want := _far(leg.thigh, leg.calf, BEARS)
			var most := -INF
			for k in ROUND:
				var since := fposmod(k / float(ROUND) - float(_steps[i * 2]), 1.0) / float(_steps[i * 2 + 1])
				if since < 0.15 or since > 0.75:
					continue
				var h: Vector3 = leg.hips[k]
				var a: Vector3 = leg.ankles[k]
				var flat := Vector2(a.x - h.x, a.z * long - h.z).length()
				var high := h.y + (h.y - float(_legs_do.mid)) * (_bobs() - 1.0)
				most = maxf(most, sqrt(maxf(want * want - flat * flat, 0.0)) - (high - a.y + float(leg.lows[k])))
			up += most * 0.5
		_rides_to = clampf(up, RIDES[0], RIDES[1])
	_rides = lerpf(_rides, _rides_to, 1.0 - exp(-8.0 * delta)) if _set else _rides_to


## The middle of his arms' swing in a clip, and of his hips.
func _learn(clip: String) -> void:
	_look_at_legs(clip)
	if _means.has(clip):
		_mean = _means[clip]
		return
	_mean = {}
	var a := rig._player.get_animation(clip) if rig._player.has_animation(clip) else null
	if a == null:
		return
	for t in a.get_track_count():
		var n := String(a.track_get_path(t)).get_slice("Bip01_", 1)
		if a.track_get_type(t) == Animation.TYPE_POSITION_3D and n == "Pelvis":
			var sum := Vector3.ZERO
			for k in 24:
				sum += a.position_track_interpolate(t, a.length * k / 24.0)
			_mean[_b[n]] = sum / 24.0
		elif a.track_get_type(t) == Animation.TYPE_ROTATION_3D and n in ["L_UpperArm", "R_UpperArm", "L_Forearm", "R_Forearm"]:
			var first := a.rotation_track_interpolate(t, 0.0)
			var sum := Vector4.ZERO
			for k in 24:
				var q := a.rotation_track_interpolate(t, a.length * k / 24.0)
				if q.dot(first) < 0.0:
					q = -q
				sum += Vector4(q.x, q.y, q.z, q.w)
			sum = sum.normalized()
			_mean[_b[n]] = Quaternion(sum.x, sum.y, sum.z, sum.w)
	_means[clip] = _mean


## His boots back where they were, a little wider or higher if that's his way:
## flat on the deck as long as he's on them, and clear of it as they swing past.
func _legs(sk: Skeleton3D, at: Transform3D, world: Quaternion, me: Transform3D, boots: Array, u: float, w: float, delta: float) -> void:
	# (his boots mind the deck from the first step on)
	w = smoothstep(0.0, 1.0, minf(1.0, _w * 2.5))
	# (getting going, or slowing down, he doesn't kick up his heels)
	var kick := _p("lift", 1.0) * lerpf(0.4, 1.0, smoothstep(0.2, 0.85, body.stride))
	var lands := 0 if float(boots[0][1]) + float(_high[0]) < float(boots[1][1]) + float(_high[1]) else 1
	for i in 2:
		var f: CrewBody.Foot = body._feet[i]
		var foot: Transform3D = boots[i][0]
		var low: float = boots[i][1]
		var way := foot.basis.get_rotation_quaternion()
		var to := foot.origin
		var on: float = _steps[i * 2 + 1]
		var since := fposmod(u - float(_steps[i * 2]), 1.0)
		var up := -low
		var folds := 0.0
		if since > on and _runs:
			var v := (since - on) / (1.0 - on)
			var mid := smoothstep(0.0, 0.3, v) * smoothstep(1.0, 0.7, v)
			up = maxf(CLEARS * minf(1.0, sin(PI * v) * 2.0) - low, 0.0) + (maxf(low, 0.0) * (kick - 1.0) + _rides) * mid
			if not _legs_do.is_empty():
				# (his knee folds right up as it comes through)
				var top := fposmod(float(_legs_do.legs[i].folds) - float(_steps[i * 2]) - on, 1.0) / (1.0 - on)
				var fold := smoothstep(top - 0.45, top, v) * (1.0 - smoothstep(top, top + 0.45, v)) * float(_legs_do.legs[i].heel) * minf(kick, 1.0)
				up += fold
				folds = fold / 0.39
		# (it doesn't bear him while it's still on its way forward)
		var goes := (to - me.origin).dot(me.basis.z) * body.stride + me.origin.dot(me.basis.z)
		if _runs and since < on * 0.6 and (goes - float(_goes[i])) / delta > maxf(0.5, speed * 0.55):
			up = maxf(up, CLEARS * 0.6 - low)
		_goes[i] = goes
		var there := clampf(up, -0.35, 0.2)
		var quick := QUICK if _runs or there > float(_high[i]) else float(COMES_DOWN[0 if i == lands else 1])
		_high[i] = lerpf(_high[i], there, 1.0 - exp(-quick * delta)) if _w > delta / COMES else up
		# (a boot far behind him is on its toes)
		var heel: Vector3 = boots[i][2]
		var ball: Vector3 = boots[i][3]
		var behind := -(ball - me.origin).dot(me.basis.z) * body.stride
		var tip := minf((behind - TOES) * 1.7, 0.8) - asin(clampf((heel.y - ball.y) / maxf(heel.distance_to(ball), 0.01), -1.0, 1.0))
		tip = maxf(tip, 0.0) if _runs and since < on + 0.08 else folds
		if _runs and since > on * 0.4 and since < on + 0.12:
			tip = maxf(tip, _heel_up(at * sk.get_bone_global_pose(f.thigh).origin, to + Vector3(0, float(_high[i]), 0), ball + Vector3(0, float(_high[i]), 0), me))
		_tip[i] = lerpf(_tip[i], tip, 1.0 - exp(-QUICK * 0.5 * delta))
		if float(_tip[i]) > 0.01:
			var by := Quaternion(me.basis.x, float(_tip[i]) * w)
			to = ball + by * (to - ball)
			way = by * way
		to += me.basis.x * f.side * _p("wide") * w
		to.y += float(_high[i]) * w
		var keep := f.turn
		f.turn = 0.0
		body._reach(sk, at, world, f, to, way)
		f.turn = keep


## How far his heel comes up, the ball of his foot staying where it is, for that
## leg to reach (radians).
func _heel_up(hip: Vector3, ankle: Vector3, ball: Vector3, me: Transform3D) -> float:
	var most := 0.0
	for long: float in [1.0, body.stride]:
		var by := me.basis.z * ((ankle - me.origin).dot(me.basis.z) * (long - 1.0))
		var h := hip - by
		var far := (float(_legs_do.legs[0].thigh) + float(_legs_do.legs[0].calf)) * REACH if not _legs_do.is_empty() else INF
		var tip := 0.0
		while tip < 0.7 and h.distance_to(ball + Quaternion(me.basis.x, tip) * (ankle - ball)) > far:
			tip += 0.05
		most = maxf(most, tip)
	return most


const ARMS := ["L_UpperArm", "L_Forearm", "R_UpperArm", "R_Forearm"]

func _arms(sk: Skeleton3D, at: Transform3D, world: Quaternion, me: Transform3D, w: float) -> void:
	for s in ["l", "r"]:
		var open := {}
		for b in rig._fist_shut.get(s, {}):
			open[b] = sk.get_bone_pose_rotation(b)
		rig.close_hand(s, _p("fists", FISTS))
		for b in open:
			sk.set_bone_pose_rotation(b, (open[b] as Quaternion).slerp(sk.get_bone_pose_rotation(b), w))
	if not _runs:
		# (his arms are in another clip by now: what was his own in them goes away by itself)
		for b in _own:
			sk.set_bone_pose_rotation(b, sk.get_bone_pose_rotation(b) * Quaternion.IDENTITY.slerp(_own[b], clampf(w / _own_w, 0.0, 1.0)))
		return
	var were := {}
	for n in ARMS:
		were[_b[n]] = sk.get_bone_pose_rotation(_b[n])
	_run_arms(sk, at, world, me, w)
	_own_w = maxf(w, 0.01)
	for b in were:
		_own[b] = ((were[b] as Quaternion).inverse() * sk.get_bone_pose_rotation(b)).normalized()


func _run_arms(sk: Skeleton3D, at: Transform3D, world: Quaternion, me: Transform3D, w: float) -> void:
	var swing := lerpf(1.0, _p("swing", 1.0), w)
	for s in ["L_", "R_"]:
		var sg := 1.0 if s == "L_" else -1.0
		var upper: int = _b[s + "UpperArm"]
		var fore: int = _b[s + "Forearm"]
		if absf(swing - 1.0) > 0.01 and _mean.has(upper) and _mean.has(fore):
			sk.set_bone_pose_rotation(upper, _further(_mean[upper], sk.get_bone_pose_rotation(upper), swing))
			sk.set_bone_pose_rotation(fore, _further(_mean[fore], sk.get_bone_pose_rotation(fore), lerpf(1.0, swing, 0.6)))
		var out := _p("elbows") * w
		if absf(out) > 0.1:
			_turn(sk, world, s + "UpperArm", Quaternion(me.basis.z, sg * deg_to_rad(out)))
			_turn(sk, world, s + "Forearm", Quaternion(Vector3.UP, -sg * deg_to_rad(out * 0.75)))
		var raise := _p("reach") * w
		if absf(raise) > 0.1:
			_turn(sk, world, s + "UpperArm", Quaternion(me.basis.x, -deg_to_rad(raise)))
		var fold := _p("fold") * w
		if absf(fold) > 0.1:
			var a := (at * sk.get_bone_global_pose(upper)).origin
			var b := (at * sk.get_bone_global_pose(fore)).origin
			var c := (at * sk.get_bone_global_pose(_b[s + "Hand"])).origin
			var hinge := (b - a).cross(c - b)
			if hinge.length() > 0.004:
				var now := (b - a).angle_to(c - b)
				var by := clampf(now + deg_to_rad(fold), 0.1, 2.35) - now
				_turn(sk, world, s + "Forearm", Quaternion(hinge.normalized(), by))


## A turn as far away from the middle of its swing as it is, times `k`.
static func _further(mid: Quaternion, q: Quaternion, k: float) -> Quaternion:
	var d := (mid.inverse() * q).normalized()
	if d.w < 0.0:
		d = -d
	var ang := d.get_angle()
	if ang < 0.0005:
		return q
	return (mid * Quaternion(d.get_axis().normalized(), ang * k)).normalized()


## His eyes stay on the way ahead, however his back goes.
func _head(sk: Skeleton3D, world: Quaternion, me: Transform3D, u: float, turns: float, w: float, delta: float) -> void:
	var h: int = _b.Head1
	var looks := world * (sk.get_bone_global_pose(h).basis.get_rotation_quaternion() * sk.get_bone_global_rest(h).basis.get_rotation_quaternion().inverse() * (world.inverse() * me.basis.z))
	var down := rad_to_deg(asin(clampf(-looks.y, -1.0, 1.0)))
	if not _set:
		_set = true
		_chin = down
	_chin = lerpf(_chin, down, 1.0 - exp(-4.0 * delta))
	var by := (_p("chin") - _chin) * w + _p("bob") * sin(2.0 * TAU * u) * w
	var half := Quaternion(me.basis.x, deg_to_rad(by * 0.5)) * Quaternion(Vector3.UP, -deg_to_rad(turns * 0.5))
	_turn(sk, world, "Neck1", half)
	_turn(sk, world, "Head1", half)
