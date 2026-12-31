class_name VetFieldsMan
extends RefCounted
## One of the men out on the crystal plain, while the place itself moves him:
## he walks a way of his own at his own pace, turns on his feet, looks at
## things, leans down, and lays his hands on what he's told to, each of it
## starting and stopping softly. CrewBody keeps his boots on the ground and
## CrewFlow takes him from one clip to the next, as aboard the ship.
##
## He's only moved while something is asked of him here. In between he stands
## as he was left, and the story may walk him off somewhere else.

enum {STAY, TURN, WALK, FACE}

const Wrist := preload("res://scripts/veteran/vet_flat_wrist.gd")
const PUSH := 1.5             # m/s2 he gets going with
const BRAKE := 0.9            # and slows with
const BACK_IN := 0.21
const VEER := 2.4             # rad/s he turns at as he walks, at most

var rig: TrooperRig
var body: CrewBody
var floor_at := Callable()
var gait := "plain"
var pace := 1.15
var stand := "gest/idle_neutral"
var doing := STAY
var hurry := 1.0
var back_first := false       # he walks backwards (somebody's shoulders in his hands)
var back_clip := "loco/walk_backward"
var over := Callable()        # what else has his body once he's posed: over.call(delta)
var step_db := -8.0
var careful := false          # his elbows turn the way they bend, and his wrists go no further than a wrist does

var yaw := 0.0
var speed := 0.0
var gone := 0.0
var total := 0.0
var way := PackedVector2Array()
var _spin := 0.0
var _turn := {}
var _face := NAN
var _first := 0.0
var _steps := 0.0
var _last := Transform3D.IDENTITY
var _hands := {}              # "l", "r" -> {to: Callable, from: Array, u, secs, w, on, arc}
var _bones := {}              # bone key -> [now, wanted, secs, from, u]
var _bow := [0.0, 0.0, 1.0, 0.0, 1.0]
var _low := 0.0
var _low_v := 0.0
var _knee := 0.0
var _knee_v := 0.0
var _kneel_t := 0.0
var _squat_t := 2.0
var _foot: AudioStreamPlayer3D
var _clip := ""


func _init(r: TrooperRig, ground := Callable()) -> void:
	rig = r
	floor_at = ground
	yaw = r.rotation.y
	_last = r.transform
	own()


## His boots and his back are his own again (if the story had him).
func own() -> void:
	if body == null or not is_instance_valid(body):
		body = CrewBody.on_rig(rig)
		if body != null:
			body.upright = true
			body.loose = true
			body.after = _after
	if rig.position.distance_to(_last.origin) > 0.01 or absf(angle_difference(rig.rotation.y, yaw)) > 0.02:
		yaw = rig.rotation.y
		speed = 0.0


func at() -> Vector3:
	return rig.position


func busy() -> bool:
	return doing != STAY


## Walk along these points (x, z), then turn to face `then` (radians; NAN: as
## he comes).
func go(points: Array, then := NAN, quick := 1.0) -> void:
	own()
	way = PackedVector2Array([Vector2(rig.position.x, rig.position.z)])
	for p in points:
		way.append(p if p is Vector2 else Vector2(p.x, p.z))
	total = CrewPaths.length(way)
	gone = 0.0
	_face = then
	hurry = quick
	if total < 0.05:
		doing = FACE
		return
	var to := CrewPaths.at(way, minf(0.8, total)) - way[0]
	var want := _way(atan2(to.x, to.y))
	if doing == WALK or absf(angle_difference(yaw, want)) < 0.7:
		doing = WALK
	else:
		doing = TURN
		_face_to(want)


func _way(h: float) -> float:
	return h + PI if back_first else h


## Turn on the spot to look along `to` (radians).
func face(to: float) -> void:
	own()
	doing = FACE
	_face = to


func face_at(p: Vector3) -> void:
	face(atan2(p.x - rig.position.x, p.z - rig.position.z))


## Look at a point in the world (Vector3.INF: ahead).
func look(p: Vector3) -> void:
	if body != null and is_instance_valid(body):
		body.gaze = p


func play(clip: String, blend := 0.5, from := -1.0, k := 1.0) -> void:
	_clip = clip
	rig.play_anim(clip, blend, from)
	rig.clip_speed(k)


# ---------------------------------------------------------------- every frame

func tick(delta: float) -> void:
	if delta <= 0.0 or not is_instance_valid(rig):
		return
	match doing:
		TURN:
			if _turning(delta):
				doing = WALK
		FACE:
			if is_nan(_face):
				doing = STAY
			else:
				if _turn.is_empty():
					_face_to(_face)
				if _turning(delta):
					doing = STAY
		WALK:
			_walk(delta)
		STAY:
			_left_alone(delta)
	# (the clip he kneels by has both his boots off the ground, the front one more so on his knee)
	var kneels := rig.anim == "life/kneel"
	var low := -0.028 if kneels else 0.0
	if rig.anim == "rescue/pick_up":    # (and the one he lifts something by, down on his heels)
		if rig._player.current_animation == "rescue/pick_up":
			_squat_t = rig._player.current_animation_position
		low = -0.052 * smoothstep(0.15, 0.6, _squat_t) * (1.0 - smoothstep(1.15, 1.6, _squat_t))
	_kneel_t = rig._player.current_animation_position if kneels and rig._player.current_animation == "life/kneel" else 0.0
	var dt := minf(delta, 0.04)
	_knee_v += ((smoothstep(0.9, 1.8, _kneel_t) - _knee) * 81.0 - _knee_v * 18.0) * dt
	_knee += _knee_v * dt
	_low_v += ((low - _low) * 81.0 - _low_v * 18.0) * dt
	_low += _low_v * dt
	rig.position.y += _low_v * dt
	if body != null and is_instance_valid(body) and doing != STAY:
		body.walking = doing == WALK and speed > 0.05
		body.in_step = true
	_last = rig.transform


## The story has him: whoever moves him, his boots go along.
func _left_alone(delta: float) -> void:
	if body == null or not is_instance_valid(body):
		return
	var v := (rig.position - _last.origin).length() / delta
	body.walking = v > 0.2 and v < 6.0
	if body.walking:
		body.in_step = rig.playing().begins_with("walk/")


func _walk(delta: float) -> void:
	var here := CrewPaths.smooth(way, gone, total)
	var next := CrewPaths.smooth(way, minf(gone + 0.22, total), total)
	var dir := (next - here).normalized() if next.distance_to(here) > 0.01 else Vector2(sin(_way(yaw)), cos(_way(yaw)))
	var want := minf(pace * hurry, sqrt(2.0 * BRAKE * maxf(0.0, total - gone - 0.02)) + 0.04)
	var bend := CrewPaths.smooth(way, minf(gone + 0.9, total), total) - CrewPaths.smooth(way, minf(gone + 0.6, total), total)
	if bend.length() > 0.05:
		want *= 1.0 - 0.35 * clampf(absf(dir.angle_to(bend)) / 1.4, 0.0, 1.0)
	speed = move_toward(speed, want, PUSH * delta * (2.0 if want < speed else 1.0))
	var off := angle_difference(yaw, _way(atan2(dir.x, dir.y)))
	_spin += clampf(64.0 * off - 16.0 * _spin, -16.0, 16.0) * minf(delta, 0.05)
	_spin = clampf(_spin, -VEER, VEER)
	yaw = wrapf(yaw + _spin * delta, -PI, PI)
	var on := speed * clampf(1.25 - absf(off) / 1.1, 0.08, 1.0)
	gone = minf(gone + on * delta, total)
	_put(CrewPaths.smooth(way, gone, total), delta)
	var g: Array = CrewLife.GAITS.get(gait, [1.2, 1.1])
	var walk := "walk/" + gait
	if back_first:
		g = [1.68, 1.0]              # (as his boots go by on the ground in that clip)
		walk = _backwards()
	if rig.anim != walk:
		play(walk, 0.4, 0.6 if body != null and body.left_first() else 0.1)
	var k := maxf(on, 0.12) / float(g[0])
	var stride := clampf(sqrt(k), 0.35, 1.12)
	if body != null and is_instance_valid(body):
		body.stride = stride
	rig.clip_speed(clampf(k / stride, 0.5, 1.5))
	_steps += on * delta
	if _steps >= float(g[0]) * float(g[1]) * 0.5 * stride:
		_steps = 0.0
		_footfall()
	var early := 0.03
	if not is_nan(_face) and absf(angle_difference(yaw, _face)) > 0.7 and total > 1.0:
		early = 0.24
	if gone >= total - early:
		speed = 0.0
		_steps = 0.0
		play(stand, 0.6)
		rig.clip_speed(1.0)
		doing = STAY if is_nan(_face) else FACE
		_turn = {}


## His walk backwards as the other walks are: his left boot comes down at 0.
## (the clip it's made from has that a fifth of the way in)
func _backwards() -> String:
	var called := "back/" + back_clip.get_file()
	if rig._player.has_animation(called) or not rig._player.has_animation(back_clip):
		return called if rig._player.has_animation(called) else back_clip
	var b := begins_at(rig._player.get_animation(back_clip), BACK_IN)
	var lib := AnimationLibrary.new()
	lib.add_animation(back_clip.get_file(), b)
	rig._player.add_animation_library("back", lib)
	return called


## The same walk, begun that far into it (0 to 1).
static func begins_at(a: Animation, part: float) -> Animation:
	var b := a.duplicate(true) as Animation
	var n := maxi(8, roundi(a.length * 30.0))
	for i in a.get_track_count():
		while b.track_get_key_count(i) > 0:
			b.track_remove_key(i, 0)
		for k in n + 1:
			var t := a.length * k / n
			var from := fposmod(t + part * a.length, a.length)
			match a.track_get_type(i):
				Animation.TYPE_ROTATION_3D: b.rotation_track_insert_key(i, t, a.rotation_track_interpolate(i, from))
				Animation.TYPE_POSITION_3D: b.position_track_insert_key(i, t, a.position_track_interpolate(i, from))
				Animation.TYPE_SCALE_3D: b.scale_track_insert_key(i, t, a.scale_track_interpolate(i, from))
	b.loop_mode = Animation.LOOP_LINEAR
	return b


func _put(p: Vector2, delta: float) -> void:
	var y := 0.0
	if floor_at.is_valid():
		var d := Vector2(sin(yaw), cos(yaw)) * 0.18
		y = (float(floor_at.call(p)) + float(floor_at.call(p + d)) + float(floor_at.call(p - d))) / 3.0
	rig.position = Vector3(p.x, lerpf(rig.position.y, y, 1.0 - exp(-14.0 * delta)), p.y)
	rig.rotation = Vector3(0, yaw, 0)


## Round on his own feet, in his own time (as the crew aboard do it).
func _face_to(want: float) -> void:
	var by := _round(angle_difference(yaw, want))
	var secs := (0.5 + 0.62 * absf(by) / (PI / 2.0)) * clampf(float((CrewLife.GAITS.get(gait, [1.2, 1.1]) as Array)[1]) / 1.1, 0.88, 1.2)
	_turn = {"from": yaw, "by": by, "v": _spin, "secs": secs, "t": 0.0}
	if body != null and is_instance_valid(body):
		body.walking = false
		body.turn(by, secs)
	if absf(by) > 0.4 and rig.anim != stand:
		play(stand, 0.5)


## The way round he takes: the short one, unless he knows better.
func _round(by: float) -> float:
	return by


func _turning(delta: float) -> bool:
	if _turn.is_empty():
		return true
	_turn.t = minf(1.0, float(_turn.t) + delta / float(_turn.secs))
	var u := float(_turn.t)
	var v := float(_turn.v) * float(_turn.secs)
	var go_on := (u * u * u - 2.0 * u * u + u) * v + u * u * (3.0 - 2.0 * u) * float(_turn.by)
	_spin = ((3.0 * u * u - 4.0 * u + 1.0) * v + 6.0 * u * (1.0 - u) * float(_turn.by)) / float(_turn.secs)
	yaw = wrapf(float(_turn.from) + go_on, -PI, PI)
	rig.rotation = Vector3(0, yaw, 0)
	if u < 1.0:
		return false
	_turn = {}
	_spin = 0.0
	return true


func _footfall() -> void:
	if _foot == null:
		_foot = AudioStreamPlayer3D.new()
		_foot.stream = Sfx.stream("step_ground")
		_foot.unit_size = 3.0
		_foot.max_distance = 22.0
		_foot.max_polyphony = 2
		_foot.volume_db = step_db
		rig.add_child(_foot)
	if Sfx.muted or _foot.stream == null or not _foot.is_inside_tree():
		return
	_foot.pitch_scale = randf_range(0.93, 1.05)
	_foot.play()


# ---------------------------------------------------------------- his hands, his back, his bones

## A hand goes to something. to.call() -> [where the middle of his palm goes,
## which way his fingers lie, which way the palm faces, elbow (in his own
## space), how far it's closed], all in the world, asked anew every frame.
## arc: how far out of the straight line it swings on its way there.
func hand(s: String, to: Callable, secs := 0.6, arc := Vector3.ZERO) -> void:
	var was: Dictionary = _hands.get(s, {})
	var from: Array = []
	if not was.is_empty() and float(was.w) > 0.02:
		from = _hand_now(was)
	_hands[s] = {"to": to, "from": from, "u": 0.0, "secs": maxf(secs, 0.01), "w": was.get("w", 0.0), "from_w": was.get("w", 0.0), "goal": 1.0, "arc": arc}
	if not from.is_empty() and careful:
		_hands[s].own = _to_own(from)


## And back to where his clip has it, `arc` out of the straight line on its way.
func let_go(s: String, secs := 0.6, arc := Vector3.ZERO) -> void:
	if not _hands.has(s):
		return
	var h: Dictionary = _hands[s]
	var now := _hand_now(h)
	h.to = func() -> Array: return now
	h.from = []
	if careful:
		h.own = _to_own(now)
	h.from_w = h.w
	h.arc = arc
	h.erase("round")
	h.erase("rolls")
	h.goal = 0.0
	h.u = 0.0
	h.secs = maxf(secs, 0.01)


## A hand's place and lie in his own space, and back: what he let go of is
## behind him, but his hand comes along.
func _to_own(a: Array) -> Array:
	var t := rig.global_transform.orthonormalized().affine_inverse()
	return [t * (a[0] as Vector3), t.basis * (a[1] as Vector3), t.basis * (a[2] as Vector3), a[3], a[4]]


func _to_world(a: Array) -> Array:
	var t := rig.global_transform.orthonormalized()
	return [t * (a[0] as Vector3), t.basis * (a[1] as Vector3), t.basis * (a[2] as Vector3), a[3], a[4]]


## How his clip has that hand in this frame: [palm, fingers, palm's way, elbow, grip].
func _as_clip(s: String) -> Array:
	var sk := rig.skeleton()
	var i: int = rig._bone[s + "_hand"]
	var low: int = rig._fingers.get(s + "_pinky", -1)
	var k := (sk.get_bone_rest(rig._fingers[s + "_index"]).origin - sk.get_bone_rest(low).origin).normalized()
	var mid := sk.get_bone_rest(rig._fingers[s + "_mid1"]).origin
	var f := (mid - k * mid.dot(k)).normalized()
	var n := f.cross(k) * (-1.0 if s == "r" else 1.0)
	var b := (sk.global_transform.basis * rig._bone_global(i).basis).orthonormalized()
	var sh := rig.bone_pos(s + "_upper")
	var out := rig.bone_pos(s + "_fore") - (sh + rig.bone_pos(s + "_hand")) * 0.5
	# (an arm that hangs straight has its elbow nowhere: then a little out and behind him)
	var elbow := (rig.global_basis.orthonormalized().inverse() * out + Vector3(0.7 if s == "l" else -0.7, -0.5, -0.5) * 0.012).normalized()
	return [rig.palm_point(s), b * f, b * n, elbow, 0.3]


## On its way from where the clip has it, or back there, a hand goes as a hand
## goes: a place and a lie in between, not an arm turned bone by bone.
func _careful_hand(h: Dictionary, s: String) -> Array:
	var clip := _as_clip(s)
	var e := TrooperRig.ease(h.u)
	var a: Array
	var b: Array
	if float(h.goal) > 0.0:
		a = _to_world(h.own) if h.has("own") else clip
		b = (h.to as Callable).call()
		h.w = 1.0 if h.has("own") and float(h.from_w) > 0.9 else maxf(float(h.from_w), smoothstep(0.0, 0.55, float(h.u)))
	else:
		a = _to_world(h.own)
		b = clip
		h.w = float(h.from_w) * (1.0 - smoothstep(0.45, 1.0, float(h.u)))
	if e >= 1.0:
		return b
	# (there are two ways round: he takes the one his wrist can go, and stays on it)
	var qa := _lie(a)
	var qb := _lie(b)
	if h.has("round"):
		qa = -qa if qa.dot(h.round[0]) < 0.0 else qa
		qb = -qb if qb.dot(h.round[1]) < 0.0 else qb
	else:
		if qa.dot(qb) < 0.0:
			qb = -qb
		if _worst(s, a, b, qa, -qb) + 0.35 < _worst(s, a, b, qa, qb):
			qb = -qb
		h.flips = _flips(s, a, b, qa, qb)
	h.round = [qa, qb]
	# (and where neither can be gone, his hand keeps to his forearm all the way)
	if h.get("flips", false):
		if not h.has("rolls"):
			h.rolls = []
		return Wrist.between(rig, s, a, b, e, (h.arc as Vector3) * sin(PI * e), h.rolls)
	var lies := qa.slerpni(qb, e).normalized()
	return [(a[0] as Vector3).lerp(b[0], e) + (h.arc as Vector3) * sin(PI * e), lies * Vector3.RIGHT, lies * Vector3.UP, (a[3] as Vector3).lerp(b[3], e), lerpf(a[4], b[4], e)]


## How far his wrist would be rolled at its worst, that way round.
func _worst(s: String, a: Array, b: Array, qa: Quaternion, qb: Quaternion) -> float:
	var most := 0.0
	for e: float in [0.3, 0.5, 0.7]:
		var q := qa.slerpni(qb, e).normalized()
		most = maxf(most, absf(Wrist.roll_at(rig, s, [(a[0] as Vector3).lerp(b[0], e), q * Vector3.RIGHT, q * Vector3.UP, 0.0, (a[3] as Vector3).lerp(b[3], e)])))
	return most


## Whether his hand would go round about his forearm at once somewhere on that way.
func _flips(s: String, a: Array, b: Array, qa: Quaternion, qb: Quaternion) -> bool:
	var was := NAN
	for i in 21:
		var e := i / 20.0
		var q := qa.slerpni(qb, e).normalized()
		var roll: float = Wrist.roll_at(rig, s, [(a[0] as Vector3).lerp(b[0], e), q * Vector3.RIGHT, q * Vector3.UP, 0.0, (a[3] as Vector3).lerp(b[3], e)])
		if not is_nan(was) and absf(roll - was) > 0.9:
			return true
		was = roll
	return false


## Which way a hand lies, as one turn: +x its fingers, +y where its palm looks.
static func _lie(a: Array) -> Quaternion:
	var f := (a[1] as Vector3).normalized()
	var n: Vector3 = a[2]
	n = n - f * n.dot(f)
	if n.length() < 0.01:
		n = f.cross(Vector3.UP if absf(f.y) < 0.9 else Vector3.RIGHT)
	n = n.normalized()
	return Basis(f, n, f.cross(n)).get_rotation_quaternion()


func hand_there(s: String) -> bool:
	return _hands.has(s) and float(_hands[s].u) >= 1.0


func _hand_now(h: Dictionary) -> Array:
	if careful and h.has("last"):
		return h.last
	var to: Array = (h.to as Callable).call()
	var from: Array = h.from
	if from.is_empty() or float(h.u) >= 1.0:
		return to
	var e := TrooperRig.ease(h.u)
	var out := []
	out.append((from[0] as Vector3).lerp(to[0], e) + (h.arc as Vector3) * sin(PI * e))
	for i in [1, 2]:
		out.append(_swing(from[i], to[i], e))
	out.append((from[3] as Vector3).lerp(to[3], e))
	out.append(lerpf(from[4], to[4], e))
	return out


static func _swing(a: Vector3, b: Vector3, e: float) -> Vector3:
	a = a.normalized()
	b = b.normalized()
	if a.dot(b) < -0.98 or a.dot(b) > 0.9995:
		return a.lerp(b, e).normalized() if a.dot(b) > 0.0 else (a if e < 0.5 else b)
	return a.slerp(b, e)


## A bone turned further than his clip has it: degrees forward, to his left,
## over to his right (TrooperRig.nudge). It eases there in `secs`.
func turn_bone(key: String, by: Vector3, secs := 0.6) -> void:
	var was: Array = _bones.get(key, [Vector3.ZERO, Vector3.ZERO, 1.0, Vector3.ZERO, 1.0])
	_bones[key] = [was[0], by, maxf(secs, 0.01), was[0], 0.0]


## A boot that much lower than his clip has it: his knee opens on its hinge and
## his leg turns at his hip, his boot lies as it lay. Call it once he's posed.
func boot_down(s: String, by: float) -> void:
	if by < 0.0005:
		return
	var sk := rig.skeleton()
	var world := sk.global_transform.basis.get_rotation_quaternion()
	var hip := rig.bone_pos(s + "_thigh")
	var thigh := rig.bone_pos(s + "_calf") - hip
	var shin := rig.bone_pos(s + "_foot") - hip - thigh
	var hinge := thigh.cross(shin)
	if hinge.length() < 0.001:
		return
	var lies := world * sk.get_bone_global_pose(rig._bone[s + "_foot"]).basis.get_rotation_quaternion()
	var to := thigh + shin + Vector3.DOWN * by
	var a := thigh.length()
	var b := shin.length()
	var far := minf(to.length(), (a + b) * 0.998)
	var bent := acos(clampf((far * far - a * a - b * b) / (2.0 * a * b), -1.0, 1.0))
	CrewBody._twist(sk, world, rig._bone[s + "_calf"], Quaternion(hinge.normalized(), bent - thigh.angle_to(shin)))
	CrewBody._twist(sk, world, rig._bone[s + "_thigh"], Quaternion((rig.bone_pos(s + "_foot") - hip).normalized(), to.normalized()))
	var up := world * sk.get_bone_global_pose(rig._bone[s + "_calf"]).basis.get_rotation_quaternion()
	sk.set_bone_pose_rotation(rig._bone[s + "_foot"], (up.inverse() * lies).normalized())


## Bent forward from his waist, in degrees.
func bow(by: float, secs := 0.6) -> void:
	_bow = [_bow[0], by, maxf(secs, 0.01), _bow[0], 0.0]


func _after(delta: float) -> void:
	if not is_instance_valid(rig):
		return
	_bow[4] = minf(1.0, float(_bow[4]) + delta / float(_bow[2]))
	_bow[0] = lerpf(_bow[3], _bow[1], TrooperRig.ease(_bow[4]))
	if body != null and is_instance_valid(body):
		body.bow = _bow[0]
	if _knee > 0.01:
		rig.put_foot("l", rig.bone_pos("l_foot") + Vector3.DOWN * 0.044 * _knee)
	# (and the other one goes back over the ground, not along it)
	if _kneel_t > 1.1 and _kneel_t < 1.95:
		rig.put_foot("r", rig.bone_pos("r_foot") + Vector3.UP * 0.04 * pow(sin(PI * (_kneel_t - 1.1) / 0.85), 2.0))
	for k: String in _bones:
		var b: Array = _bones[k]
		b[4] = minf(1.0, float(b[4]) + delta / float(b[2]))
		b[0] = (b[3] as Vector3).lerp(b[1], TrooperRig.ease(b[4]))
		var v: Vector3 = b[0]
		if v.length() > 0.01:
			rig.nudge(k, v.x, v.y, v.z)
	if over.is_valid():
		over.call(delta)
	for s: String in _hands.keys():
		var h: Dictionary = _hands[s]
		h.u = minf(1.0, float(h.u) + delta / float(h.secs))
		h.w = lerpf(h.from_w, h.goal, TrooperRig.ease(h.u))
		var lies: Array = _careful_hand(h, s) if careful else []
		if float(h.w) <= 0.001:
			if float(h.goal) <= 0.0:
				_hands.erase(s)
			continue
		var a := _hand_now(h) if lies.is_empty() else lies
		if careful:
			rig.hinged[s] = true
			var can: Array = Wrist.within(rig, s, [a[0], a[1], a[2], a[4], a[3]])
			a = [can[0], can[1], can[2], can[4], can[3]]
			h.last = lies
		rig.lay_hand(s, a[0], a[1], a[2], a[3], a[4], -1.0, h.w)
